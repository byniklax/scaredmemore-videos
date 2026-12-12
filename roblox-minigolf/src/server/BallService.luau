-- Ballphysik: Schlag, Bremsen, Turbo, Sprung, Loch und Strafen.
-- Die Bälle gehören dem Server, damit niemand schummeln kann.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local BallService = {}

local Ball = {}
Ball.__index = Ball

local RADIUS = Config.BallDiameter / 2
local BALL_PHYSICS = PhysicalProperties.new(2, 0.3, 0.5, 1, 1)

local active = {}
local ballFolder = Instance.new("Folder")
ballFolder.Name = "Balls"
ballFolder.Parent = workspace

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { ballFolder }
rayParams.CollisionGroup = "Balls"
rayParams.IgnoreWater = true

local function horizontal(v: Vector3)
	return Vector3.new(v.X, 0, v.Z)
end

-- callbacks: onRest(ball), onSunk(ball), onHazard(ball, kind)
function BallService.create(owner: Player, hole, color: Color3, callbacks)
	local p = Instance.new("Part")
	p.Name = "Ball_" .. owner.UserId
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(Config.BallDiameter, Config.BallDiameter, Config.BallDiameter)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CustomPhysicalProperties = BALL_PHYSICS
	p.CollisionGroup = "Balls"
	p.CFrame = CFrame.new(hole.teeSpawn)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("Owner", owner.UserId)
	p:SetAttribute("Ready", true)

	-- Schweif
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.3, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.3, 0)
	a1.Parent = p
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(color)
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.Lifetime = 0.35
	trail.MinLength = 0.05
	trail.LightEmission = 0.3
	trail.Parent = p

	-- Namensschild
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 22)
	gui.StudsOffset = Vector3.new(0, 1.4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = owner.DisplayName
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = p

	p.Parent = ballFolder
	p:SetNetworkOwner(nil)

	local self = setmetatable({
		owner = owner,
		part = p,
		hole = hole,
		callbacks = callbacks,
		state = "ready", -- ready | moving | sunk | frozen
		lastRest = hole.teeSpawn,
		restTimer = 0,
		movingTime = 0,
		jumpCooldown = 0,
	}, Ball)
	active[self] = true
	return self
end

function Ball:isReady()
	return self.state == "ready"
end

function Ball:shoot(direction: Vector3, power: number)
	if self.state ~= "ready" then
		return false
	end
	local dir = horizontal(direction)
	if dir.Magnitude < 1e-3 or dir.Magnitude ~= dir.Magnitude then
		return false
	end
	power = math.clamp(power, 0, 1)
	local speed = Config.MinShotSpeed + (Config.MaxShotSpeed - Config.MinShotSpeed) * power
	self.lastRest = self.part.Position
	self.state = "moving"
	self.restTimer = 0
	self.movingTime = 0
	self.part:SetAttribute("Ready", false)
	self.part.AssemblyAngularVelocity = Vector3.zero
	self.part.AssemblyLinearVelocity = dir.Unit * speed
	return true
end

function Ball:freeze()
	self.state = "frozen"
	self.part.Anchored = true
	self.part:SetAttribute("Ready", false)
end

function Ball:resetTo(position: Vector3)
	self.part.AssemblyLinearVelocity = Vector3.zero
	self.part.AssemblyAngularVelocity = Vector3.zero
	self.part.CFrame = CFrame.new(position)
	self.state = "ready"
	self.restTimer = 0
	self.part:SetAttribute("Ready", true)
end

function Ball:sink()
	self.state = "sunk"
	local p = self.part
	p:SetAttribute("Ready", false)
	p.Anchored = true
	p.AssemblyLinearVelocity = Vector3.zero
	local cup = self.hole.cupPos
	local tween = TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		CFrame = CFrame.new(cup.X, cup.Y - 0.9, cup.Z),
		Transparency = 0.6,
	})
	tween:Play()
	self.callbacks.onSunk(self)
end

function Ball:destroy()
	active[self] = nil
	if self.part then
		self.part:Destroy()
	end
end

function Ball:step(dt: number)
	if self.state == "sunk" or self.state == "frozen" then
		return
	end
	local p = self.part
	if not p.Parent then
		active[self] = nil
		return
	end

	local pos = p.Position
	local v = p.AssemblyLinearVelocity
	local hv = horizontal(v)
	local hole = self.hole

	-- Wasser oder Schlucht?
	if pos.Y < hole.floorTop - Config.HazardDepth then
		local kind = hole.tileAt(pos)
		self:resetTo(self.lastRest)
		self.callbacks.onHazard(self, kind)
		return
	end

	-- Loch
	local toCup = Vector3.new(hole.cupPos.X - pos.X, 0, hole.cupPos.Z - pos.Z)
	local dist = toCup.Magnitude
	local nearFloor = pos.Y < hole.floorTop + RADIUS + 0.4
	if nearFloor and dist < Config.CupRadius and hv.Magnitude < Config.CupSinkMaxSpeed then
		self:sink()
		return
	end

	-- Bodenkontakt und Untergrund
	local result = workspace:Raycast(pos, Vector3.new(0, -(RADIUS + 0.35), 0), rayParams)
	local grounded = result ~= nil
	self.jumpCooldown = math.max(0, self.jumpCooldown - dt)

	if grounded then
		local surface = result.Instance:GetAttribute("Surface") or "Grass"
		local vy = v.Y

		if surface == "Boost" then
			local d = result.Instance:GetAttribute("BoostDir")
			if typeof(d) == "Vector3" then
				local along = hv:Dot(d)
				if along < Config.BoostSpeed then
					hv += d * (Config.BoostSpeed - along)
				end
				if self.state == "ready" then
					self.state = "moving"
					p:SetAttribute("Ready", false)
				end
			end
		elseif surface == "Jump" and self.jumpCooldown <= 0 and hv.Magnitude > 3 then
			local forward = math.max(hv.Magnitude, Config.JumpForwardMin)
			hv = hv.Unit * forward
			vy = Config.JumpVelocity
			self.jumpCooldown = 0.5
		end

		-- Bremsen (Roblox-Kugeln rollen sonst fast ewig)
		local speed = hv.Magnitude
		if speed > 0 and surface ~= "Boost" then
			local k = Config.Friction[surface] or Config.Friction.Grass
			local newSpeed = math.max(0, speed * math.exp(-k * dt) - Config.RollingDecel * dt)
			local factor = newSpeed / speed
			hv *= factor
			p.AssemblyAngularVelocity *= factor
		end

		-- Magnet: langsame Bälle kurz vor dem Loch fallen leichter hinein
		if dist < Config.CupMagnetRadius and dist > 0.05 and hv.Magnitude < 10 and self.state == "moving" then
			hv += toCup.Unit * Config.CupMagnetStrength * dt
		end

		p.AssemblyLinearVelocity = Vector3.new(hv.X, vy, hv.Z)
		v = p.AssemblyLinearVelocity
	end

	-- Ruhe erkennen
	if self.state == "moving" then
		self.movingTime += dt
		local resting = grounded and hv.Magnitude < Config.RestSpeed and math.abs(v.Y) < 1.5
		if resting then
			self.restTimer += dt
		else
			self.restTimer = 0
		end
		if self.restTimer >= Config.RestTime or self.movingTime > Config.MaxRollTime then
			p.AssemblyLinearVelocity = Vector3.zero
			p.AssemblyAngularVelocity = Vector3.zero
			if not hole.isSolidAt(p.Position) then
				-- Liegt irgendwo, wo er nicht sein darf: zurück
				self:resetTo(self.lastRest)
			else
				self.state = "ready"
				self.lastRest = p.Position
				p:SetAttribute("Ready", true)
			end
			self.callbacks.onRest(self)
		end
	elseif self.state == "ready" then
		if hv.Magnitude > 2 then
			-- Von einem Hindernis angeschoben
			self.state = "moving"
			self.restTimer = 0
			self.movingTime = 0
			p:SetAttribute("Ready", false)
		elseif grounded then
			p.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0), 0)
			p.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	for ball in active do
		local ok, err = pcall(ball.step, ball, dt)
		if not ok then
			warn("Ball-Fehler:", err)
		end
	end
end)

return BallService
