-- Ballphysik: Schlag, Bremsen, Wind, Turbo, Sprung, Portale, Loch und Strafen.
-- Die Bälle gehören dem Server, damit niemand schummeln kann.
--
-- Schutz gegen Endlosschleifen (früherer Bug auf Bahn 7):
--  * Turbo-Felder schieben nur rollende Bälle in ihre Richtung, nie gegen die Bewegung,
--    und pro Schlag höchstens Config.BoostBudget Sekunden lang.
--  * Kommt ein Ball nicht vom Fleck oder rollt zu lange, wird er auf die nächste sichere Kachel gelegt.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local TileMap = require(Shared.TileMap)

local BallService = {}

local Ball = {}
Ball.__index = Ball

local RADIUS = Config.BallDiameter / 2
local BALL_PHYSICS = PhysicalProperties.new(2, 0.3, 0.5, 1, 1)

local active = {}
local ballFolder = Instance.new("Folder")
ballFolder.Name = "Balls"
ballFolder.Parent = workspace
BallService.folder = ballFolder

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { ballFolder }
rayParams.CollisionGroup = "Balls"
rayParams.IgnoreWater = true

local function horizontal(v: Vector3)
	return Vector3.new(v.X, 0, v.Z)
end

local function setState(self, state)
	self.state = state
	self.part:SetAttribute("State", state)
	self.part:SetAttribute("Ready", state == "ready")
end

-- callbacks: onRest(ball), onSunk(ball), onHazard(ball, kind), onPortal(ball, from, to), onJump(ball), onImpact(ball)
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

	-- Namensschild
	local gui = Instance.new("BillboardGui")
	gui.Name = "Name"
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
	pcall(function()
		p:SetNetworkOwner(nil)
	end)

	local self = setmetatable({
		owner = owner,
		part = p,
		hole = hole,
		callbacks = callbacks,
		state = "ready",
		lastRest = hole.teeSpawn,
		restTimer = 0,
		movingTime = 0,
		boostTime = 0,
		jumpCooldown = 0,
		portalCooldown = 0,
		airborne = false,
		airTime = 0,
		stuckClock = 0,
		stuckFrom = hole.teeSpawn,
		shotId = 0,
	}, Ball)
	setState(self, "ready")
	active[self] = true
	return self
end

function Ball:isReady()
	return self.state == "ready"
end

-- Schlag: erst holt die Figur aus, nach SwingImpactDelay trifft der Schläger den Ball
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
	self.shotId += 1
	local shotId = self.shotId
	setState(self, "swinging")
	task.delay(Config.SwingImpactDelay, function()
		if self.state ~= "swinging" or self.shotId ~= shotId or not self.part.Parent then
			return
		end
		self.lastRest = self.part.Position
		self.restTimer = 0
		self.movingTime = 0
		self.boostTime = 0
		self.stuckClock = 0
		self.stuckFrom = self.part.Position
		self.part.Anchored = false
		self.part.AssemblyAngularVelocity = Vector3.zero
		self.part.AssemblyLinearVelocity = dir.Unit * speed
		setState(self, "moving")
		if self.callbacks.onImpact then
			self.callbacks.onImpact(self, power)
		end
	end)
	return true
end

function Ball:freeze()
	setState(self, "frozen")
	self.part.Anchored = true
end

function Ball:resetTo(position: Vector3)
	local p = self.part
	p.Anchored = false
	p.AssemblyLinearVelocity = Vector3.zero
	p.AssemblyAngularVelocity = Vector3.zero
	p.CFrame = CFrame.new(position)
	p.Transparency = 0
	self.restTimer = 0
	self.airborne = false
	self.lastRest = position
	setState(self, "ready")
end

-- Neue Bahn: Ball an den Abschlag
function Ball:moveToHole(hole)
	self.hole = hole
	self:resetTo(hole.teeSpawn)
end

function Ball:sink()
	setState(self, "sunk")
	local p = self.part
	p.Anchored = true
	p.AssemblyLinearVelocity = Vector3.zero
	local cup = self.hole.cupPos
	TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		CFrame = CFrame.new(cup.X, cup.Y - 0.9, cup.Z),
		Transparency = 0.6,
	}):Play()
	self.callbacks.onSunk(self)
end

function Ball:destroy()
	active[self] = nil
	if self.part then
		self.part:Destroy()
	end
end

-- Ball sicher hinlegen (nächste sichere Kachel, falls er auf etwas Unpassendem liegt)
function Ball:settle()
	local p = self.part
	p.AssemblyLinearVelocity = Vector3.zero
	p.AssemblyAngularVelocity = Vector3.zero
	local hole = self.hole
	local kind = hole.tileAt(p.Position)
	if not TileMap.isSafe(kind) and kind ~= "cup" then
		local safe = hole.safePosition(p.Position)
		p.CFrame = CFrame.new(safe)
	end
	self.lastRest = p.Position
	self.airborne = false
	setState(self, "ready")
	self.callbacks.onRest(self)
end

function Ball:step(dt: number)
	local state = self.state
	if state == "sunk" or state == "frozen" then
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

	-- Wasser, Lava oder Schlucht?
	local outside = math.abs(pos.X - hole.center.X) > hole.size.X / 2 + 12 or math.abs(pos.Z - hole.center.Z) > hole.size.Z / 2 + 12
	if pos.Y < hole.floorTop - Config.HazardDepth or outside then
		local kind = hole.tileAt(pos)
		self:resetTo(self.lastRest)
		self.callbacks.onHazard(self, kind)
		return
	end

	-- Loch
	local toCup = Vector3.new(hole.cupPos.X - pos.X, 0, hole.cupPos.Z - pos.Z)
	local dist = toCup.Magnitude
	local nearFloor = pos.Y < hole.floorTop + RADIUS + 0.4
	if state == "moving" and nearFloor and dist < Config.CupRadius and hv.Magnitude < Config.CupSinkMaxSpeed then
		self:sink()
		return
	end

	-- Bodenkontakt und Untergrund
	local result = workspace:Raycast(pos, Vector3.new(0, -(RADIUS + 0.35), 0), rayParams)
	local grounded = result ~= nil
	self.jumpCooldown = math.max(0, self.jumpCooldown - dt)
	self.portalCooldown = math.max(0, self.portalCooldown - dt)
	local vy = v.Y
	local gravityScale = hole.gravityScale or 1

	if self.airborne then
		self.airTime += dt
		if grounded and self.airTime > 0.15 and vy <= 1 then
			self.airborne = false
			hv *= Config.JumpLandDamping
			p.AssemblyLinearVelocity = Vector3.new(hv.X, math.min(vy, 0), hv.Z)
			v = p.AssemblyLinearVelocity
		end
	end

	-- Weniger Schwerkraft (Mondbasis): in der Luft ein Teil der Schwerkraft ausgleichen
	if not grounded and gravityScale < 1 then
		vy += Config.Gravity * (1 - gravityScale) * dt
		p.AssemblyLinearVelocity = Vector3.new(hv.X, vy, hv.Z)
	end

	if state == "moving" then
		-- Wind schiebt rollende Bälle
		if hole.wind and hole.wind.Magnitude > 0 then
			hv += hole.wind * Config.WindScale * dt
		end

		if grounded then
			local floor = result.Instance
			local surface = floor:GetAttribute("Surface") or "Grass"

			if surface == "Boost" and self.boostTime < Config.BoostBudget then
				local d = floor:GetAttribute("BoostDir")
				if typeof(d) == "Vector3" then
					local along = hv:Dot(d)
					if along >= -1 and along < Config.BoostSpeed then
						hv += d * (Config.BoostSpeed - along)
						self.boostTime += dt
					end
				end
			elseif surface == "Jump" and self.jumpCooldown <= 0 and not self.airborne and hv.Magnitude >= Config.JumpMinSpeed then
				hv = hv.Unit * Config.JumpForward
				vy = Config.JumpVelocity * math.sqrt(gravityScale)
				self.jumpCooldown = 0.6
				self.airborne = true
				self.airTime = 0
				if self.callbacks.onJump then
					self.callbacks.onJump(self)
				end
			elseif surface == "Portal" and self.portalCooldown <= 0 then
				local target = floor:GetAttribute("PortalTo")
				if typeof(target) == "Vector3" then
					local from = pos
					local speed = math.max(hv.Magnitude * 0.9, 8)
					local dir = hv.Magnitude > 0.1 and hv.Unit or Vector3.new(0, 0, -1)
					p.CFrame = CFrame.new(target)
					hv = dir * speed
					vy = 0
					self.portalCooldown = Config.PortalCooldown
					self.stuckFrom = target
					if self.callbacks.onPortal then
						self.callbacks.onPortal(self, from, target)
					end
				end
			end

			-- Bremsen (Roblox-Kugeln rollen sonst fast ewig)
			local speed = hv.Magnitude
			if speed > 0 and surface ~= "Boost" and not self.airborne then
				local k = Config.Friction[surface] or Config.Friction.Grass
				local decel = surface == "Ice" and Config.RollingDecel * 0.15 or Config.RollingDecel
				local newSpeed = math.max(0, speed * math.exp(-k * dt) - decel * dt)
				local factor = newSpeed / speed
				hv *= factor
				p.AssemblyAngularVelocity *= factor
			end

			-- Magnet: langsame Bälle kurz vor dem Loch fallen leichter hinein
			if dist < Config.CupMagnetRadius and dist > 0.05 and hv.Magnitude < 10 then
				hv += toCup.Unit * Config.CupMagnetStrength * dt
			end
		end

		p.AssemblyLinearVelocity = Vector3.new(hv.X, vy, hv.Z)

		-- Ruhe erkennen
		self.movingTime += dt
		local resting = grounded and not self.airborne and hv.Magnitude < Config.RestSpeed and math.abs(vy) < 1.5
		if resting then
			self.restTimer += dt
		else
			self.restTimer = 0
		end

		-- Wächter: kommt der Ball nicht vom Fleck, obwohl er sich bewegt?
		self.stuckClock += dt
		local stuck = false
		if self.stuckClock >= Config.StuckCheckTime then
			if (p.Position - self.stuckFrom).Magnitude < Config.StuckDistance and self.movingTime > Config.StuckCheckTime then
				stuck = true
			end
			self.stuckClock = 0
			self.stuckFrom = p.Position
		end

		if self.restTimer >= Config.RestTime or self.movingTime > Config.MaxRollTime or stuck then
			self:settle()
		end
	elseif state == "ready" then
		if hv.Magnitude > 2.5 and grounded then
			-- Von einem Hindernis angeschoben
			setState(self, "moving")
			self.restTimer = 0
			self.movingTime = 0
			self.boostTime = Config.BoostBudget -- angeschobene Bälle bekommen keinen Turbo
			self.stuckClock = 0
			self.stuckFrom = p.Position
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
