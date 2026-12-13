-- Bewegliche Hindernisse: Drehkreuz, Schieber, Tor und Pendel.
-- Sie werden vom Server simuliert und stoßen nur mit Bällen zusammen (Kollisionsgruppe "Obstacles").
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Props = require(script.Parent.Props)

local Obstacles = {}

local T = Config.TileSize
local rgb = Color3.fromRGB
local M = Enum.Material
local HEAVY = PhysicalProperties.new(40, 0.2, 0.55, 1, 100)
local UP_AXIS = CFrame.Angles(0, 0, math.pi / 2) -- Attachment-X zeigt nach oben

-- Alle laufenden Hindernisse werden in einer gemeinsamen Schleife gesteuert
local active = {}
local loopStarted = false
local ballsFolder = nil

local function startLoop()
	if loopStarted then
		return
	end
	loopStarted = true
	RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		for i = #active, 1, -1 do
			local ob = active[i]
			if not ob.alive() then
				table.remove(active, i)
			else
				ob.step(now)
			end
		end
	end)
end

local function register(ob)
	table.insert(active, ob)
	startLoop()
end

function Obstacles.setBallsFolder(folder)
	ballsFolder = folder
end

local function physicsPart(props)
	local p = Props.part(props)
	p.Anchored = false
	p.CollisionGroup = "Obstacles"
	p.CustomPhysicalProperties = HEAVY
	return p
end

-- Deko, die mit einem beweglichen Teil mitfährt
local function attachDecor(host, props)
	props.Anchored = nil
	local d = Props.decor(props)
	d.Anchored = false
	d.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = host
	weld.Part1 = d
	weld.Parent = d
	return d
end

local function anchorPart(model, cf)
	return Props.part({
		Name = "Anker",
		Size = Vector3.new(0.4, 0.4, 0.4),
		CFrame = cf,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = model,
	})
end

local function serverOwned(part)
	pcall(function()
		part:SetNetworkOwner(nil)
	end)
end

local function aliveFn(model)
	return function()
		return model.Parent ~= nil
	end
end

---------------------------------------------------------------------------
-- Drehkreuz
---------------------------------------------------------------------------
function Obstacles.spinner(hole, parent, ob, theme)
	local model = Props.model("Drehkreuz", parent)
	local center = hole.tileCenter(ob.tile[1], ob.tile[2])
	local y = hole.floorTop + 0.65
	local color = theme.obstacle.Spinner
	local base = anchorPart(model, CFrame.new(center.X, y, center.Z))
	local bar = physicsPart({
		Name = "Balken",
		Size = Vector3.new(ob.length * T, 1.2, 0.8),
		CFrame = CFrame.new(center.X, y, center.Z),
		Color = color,
		Material = M.SmoothPlastic,
		Parent = model,
	})
	-- Streifen an den Enden
	for _, s in { -1, 1 } do
		attachDecor(bar, {
			Size = Vector3.new(1.2, 1.25, 0.85),
			CFrame = CFrame.new(center.X + s * (ob.length * T / 2 - 0.7), y, center.Z),
			Color = theme.accent,
			Material = M.Neon,
			Parent = model,
		})
	end
	attachDecor(bar, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.6, 2, 2),
		CFrame = CFrame.new(center.X, y + 0.3, center.Z) * UP_AXIS,
		Color = theme.accent,
		Material = M.SmoothPlastic,
		Parent = model,
	})
	-- Mast mit Kappe (steht still)
	Props.cyl(model, CFrame.new(center.X, y + 2.4, center.Z), 3, 0.5, rgb(230, 230, 235), M.Metal)
	Props.ball(model, CFrame.new(center.X, y + 4.1, center.Z), 1.3, theme.accent, M.Neon)

	local a0 = Instance.new("Attachment")
	a0.CFrame = UP_AXIS
	a0.Parent = base
	local a1 = Instance.new("Attachment")
	a1.CFrame = UP_AXIS
	a1.Parent = bar
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = a0
	hinge.Attachment1 = a1
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.AngularVelocity = ob.speed or 1.4
	hinge.MotorMaxTorque = 1e8
	hinge.MotorMaxAcceleration = 1e4
	hinge.Parent = bar
	serverOwned(bar)
	return model
end

---------------------------------------------------------------------------
-- Schieber (fährt waagerecht hin und her)
---------------------------------------------------------------------------
function Obstacles.slider(hole, parent, ob, theme)
	local model = Props.model("Schieber", parent)
	local w, d = ob.size[1], ob.size[2]
	local function blockCenter(tile)
		return hole.origin + Vector3.new((tile[1] - 1 + w / 2) * T, 0, (tile[2] - 1 + d / 2) * T)
	end
	local fromPos, toPos = blockCenter(ob.from), blockCenter(ob.to)
	local delta = toPos - fromPos
	local distance = delta.Magnitude
	if distance < 0.01 then
		return model
	end
	local dir = delta.Unit
	local y = hole.floorTop + 0.9
	local base = anchorPart(model, CFrame.new(fromPos.X, y, fromPos.Z))
	local size = Vector3.new(w * T - 0.6, 1.7, d * T - 0.6)
	local block = physicsPart({
		Name = "Block",
		Size = size,
		CFrame = CFrame.new(fromPos.X, y, fromPos.Z),
		Color = theme.obstacle.Slider,
		Material = M.SmoothPlastic,
		Parent = model,
	})
	-- Warnstreifen oben
	attachDecor(block, {
		Size = Vector3.new(size.X - 0.4, 0.12, size.Z - 0.4),
		CFrame = CFrame.new(fromPos.X, y + 0.9, fromPos.Z),
		Color = theme.accent,
		Material = M.Neon,
		Parent = model,
	})
	-- Schiene am Boden zeigt den Weg
	local railMid = (fromPos + toPos) / 2
	local railLen = distance + math.max(size.X, size.Z)
	Props.box(model, CFrame.lookAt(Vector3.new(railMid.X, hole.floorTop + 0.03, railMid.Z), Vector3.new(toPos.X, hole.floorTop + 0.03, toPos.Z)), Vector3.new(0.5, 0.05, railLen), rgb(60, 60, 70), M.Metal, { CastShadow = false })

	local axis = CFrame.fromMatrix(Vector3.zero, dir, Vector3.yAxis)
	local a0 = Instance.new("Attachment")
	a0.CFrame = axis
	a0.Parent = base
	local a1 = Instance.new("Attachment")
	a1.CFrame = axis
	a1.Parent = block
	local prismatic = Instance.new("PrismaticConstraint")
	prismatic.Attachment0 = a0
	prismatic.Attachment1 = a1
	prismatic.ActuatorType = Enum.ActuatorType.Servo
	prismatic.ServoMaxForce = 5e6
	local period = ob.period or 3.5
	prismatic.Speed = math.pi * distance / period * 1.6
	prismatic.LimitsEnabled = true
	prismatic.LowerLimit = 0
	prismatic.UpperLimit = distance
	prismatic.Parent = block
	serverOwned(block)

	local phase = ob.phase or 0
	register({
		alive = aliveFn(model),
		step = function(now)
			local t = (now / period + phase) * math.pi * 2
			prismatic.TargetPosition = distance * (0.5 - 0.5 * math.cos(t))
		end,
	})
	return model
end

---------------------------------------------------------------------------
-- Tor (hebt und senkt sich, schließt nie auf einem Ball)
---------------------------------------------------------------------------
local GATE_OPEN_HEIGHT = 2.8

function Obstacles.gate(hole, parent, ob, theme)
	local model = Props.model("Tor", parent)
	local w, d = ob.size[1], ob.size[2]
	local center = hole.origin + Vector3.new((ob.tile[1] - 1 + w / 2) * T, 0, (ob.tile[2] - 1 + d / 2) * T)
	local size = Vector3.new(w * T - 0.3, 2.2, math.min(d * T - 0.6, 1.4))
	local closedY = hole.floorTop + size.Y / 2 + 0.05
	local base = anchorPart(model, CFrame.new(center.X, closedY, center.Z))
	local door = physicsPart({
		Name = "Tür",
		Size = size,
		CFrame = CFrame.new(center.X, closedY, center.Z),
		Color = theme.obstacle.Gate,
		Material = M.SmoothPlastic,
		Parent = model,
	})
	for i = 1, math.max(1, w * 2 - 1) do
		local x = center.X - size.X / 2 + i * size.X / (w * 2)
		attachDecor(door, {
			Size = Vector3.new(0.25, size.Y + 0.02, size.Z + 0.05),
			CFrame = CFrame.new(x, closedY, center.Z),
			Color = theme.accent,
			Material = M.Neon,
			Parent = model,
		})
	end
	-- Rahmen: zwei Pfosten und ein Balken (Deko)
	local frameColor = theme.wall.A
	for _, s in { -1, 1 } do
		Props.box(model, CFrame.new(center.X + s * (size.X / 2 + 0.35), hole.floorTop + 3, center.Z), Vector3.new(0.6, 6, 0.9), frameColor, theme.wall.Material)
	end
	Props.box(model, CFrame.new(center.X, hole.floorTop + 6.2, center.Z), Vector3.new(size.X + 1.4, 0.6, 0.9), frameColor, theme.wall.Material)
	local lamp = Props.ball(model, CFrame.new(center.X, hole.floorTop + 6.9, center.Z), 0.8, rgb(80, 255, 120), M.Neon)

	local a0 = Instance.new("Attachment")
	a0.CFrame = UP_AXIS
	a0.Parent = base
	local a1 = Instance.new("Attachment")
	a1.CFrame = UP_AXIS
	a1.Parent = door
	local prismatic = Instance.new("PrismaticConstraint")
	prismatic.Attachment0 = a0
	prismatic.Attachment1 = a1
	prismatic.ActuatorType = Enum.ActuatorType.Servo
	prismatic.ServoMaxForce = 3e6
	prismatic.Speed = 7
	prismatic.LimitsEnabled = true
	prismatic.LowerLimit = 0
	prismatic.UpperLimit = GATE_OPEN_HEIGHT
	prismatic.Parent = door
	serverOwned(door)

	local period = ob.period or 2.6
	local phase = ob.phase or 0
	local half = Vector3.new(size.X / 2 + 0.8, 0, size.Z / 2 + 0.8)
	local wasOpen = nil
	register({
		alive = aliveFn(model),
		step = function(now)
			local open = ((now / period + phase) % 1) < 0.5
			if not open and ballsFolder then
				-- Liegt ein Ball unter dem Tor? Dann offen lassen.
				for _, b in ballsFolder:GetChildren() do
					if b:IsA("BasePart") then
						local p = b.Position - center
						if math.abs(p.X) < half.X and math.abs(p.Z) < half.Z and p.Y < GATE_OPEN_HEIGHT + 3 then
							open = true
							break
						end
					end
				end
			end
			if open ~= wasOpen then
				wasOpen = open
				prismatic.TargetPosition = open and GATE_OPEN_HEIGHT or 0
				lamp.Color = open and rgb(80, 255, 120) or rgb(255, 70, 60)
			end
		end,
	})
	return model
end

---------------------------------------------------------------------------
-- Pendel
---------------------------------------------------------------------------
local PENDULUM_STYLE = {
	haunted = "blade",
	winter = "icicle",
	brainrot = "sneaker",
	dino = "bone",
	candy = "candy",
	volcano = "magma",
}

function Obstacles.pendulum(hole, parent, ob, theme, themeKey)
	local model = Props.model("Pendel", parent)
	local center = hole.tileCenter(ob.tile[1], ob.tile[2])
	local pivotY = hole.floorTop + 7.5
	local bobDiameter = 2.2
	local bobY = hole.floorTop + bobDiameter / 2 + 0.05
	local length = pivotY - bobY
	local reach = math.max(1, ob.span * T / 2 - 1)
	local maxAngle = math.deg(math.asin(math.clamp(reach / length, 0.2, 0.94)))
	local swingAxis = ob.axis == "x" and Vector3.xAxis or Vector3.zAxis
	local side = ob.axis == "x" and Vector3.zAxis or Vector3.xAxis -- in diese Richtung schwingt das Pendel

	-- Galgen (Deko)
	local frameColor = theme.wall.A
	local postOffset = side * (ob.span * T / 2 + 0.6)
	for _, s in { -1, 1 } do
		local p = center + postOffset * s
		Props.box(model, CFrame.new(p.X, hole.floorTop + 4, p.Z), Vector3.new(0.7, 8, 0.7), frameColor, theme.wall.Material)
	end
	local beamLen = ob.span * T + 2
	Props.box(model, CFrame.lookAt(Vector3.new(center.X, pivotY + 0.4, center.Z), Vector3.new(center.X, pivotY + 0.4, center.Z) + side), Vector3.new(0.8, 0.8, beamLen), frameColor, theme.wall.Material)

	local pivotCf = CFrame.new(center.X, pivotY, center.Z)
	local base = anchorPart(model, pivotCf)
	local arm = physicsPart({
		Name = "Arm",
		Size = Vector3.new(0.35, length, 0.35),
		CFrame = CFrame.new(center.X, pivotY - length / 2, center.Z),
		Color = rgb(70, 70, 80),
		Material = M.Metal,
		Parent = model,
	})
	arm.CustomPhysicalProperties = PhysicalProperties.new(5, 0.2, 0.5, 1, 100)
	local bob = physicsPart({
		Name = "Gewicht",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(bobDiameter, bobDiameter, bobDiameter),
		CFrame = CFrame.new(center.X, bobY, center.Z),
		Color = theme.obstacle.Pendulum,
		Material = M.SmoothPlastic,
		Parent = model,
	})
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = arm
	weld.Part1 = bob
	weld.Parent = bob

	-- Themen-Optik am Gewicht
	local style = PENDULUM_STYLE[themeKey]
	local bobCf = CFrame.new(center.X, bobY, center.Z)
	local look = CFrame.lookAt(Vector3.zero, side)
	if style == "blade" then
		attachDecor(bob, { ClassName = "WedgePart", Size = Vector3.new(0.2, 1.6, 3.6), CFrame = bobCf * look * CFrame.new(0, 0.4, 0), Color = rgb(200, 205, 215), Material = M.Metal, Parent = model })
	elseif style == "icicle" then
		for i = 0, 2 do
			attachDecor(bob, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 2.4 - i * 0.6, 2.4 - i * 0.6), CFrame = bobCf * CFrame.new(0, -0.2 - i * 0.5, 0) * UP_AXIS, Color = rgb(180, 230, 255), Material = M.Glass, Transparency = 0.2, Parent = model })
		end
	elseif style == "sneaker" then
		attachDecor(bob, { Size = Vector3.new(2.2, 1.4, 3.6), CFrame = bobCf * look, Color = rgb(40, 120, 255), Material = M.SmoothPlastic, Parent = model })
		attachDecor(bob, { Size = Vector3.new(2.3, 0.35, 3.7), CFrame = bobCf * look * CFrame.new(0, -0.75, 0), Color = rgb(255, 255, 255), Material = M.SmoothPlastic, Parent = model })
	elseif style == "bone" then
		attachDecor(bob, { Size = Vector3.new(0.8, 0.8, 3.6), CFrame = bobCf * look, Color = rgb(245, 240, 225), Material = M.SmoothPlastic, Parent = model })
		for _, s in { -1, 1 } do
			attachDecor(bob, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), CFrame = bobCf * look * CFrame.new(0, 0, s * 1.8), Color = rgb(245, 240, 225), Material = M.SmoothPlastic, Parent = model })
		end
	elseif style == "candy" then
		attachDecor(bob, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 3, 3), CFrame = bobCf * look * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(255, 255, 255), Material = M.SmoothPlastic, Parent = model })
		attachDecor(bob, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.65, 1.8, 1.8), CFrame = bobCf * look * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(255, 80, 160), Material = M.SmoothPlastic, Parent = model })
	elseif style == "magma" then
		bob.Material = M.CrackedLava
		bob.Color = rgb(255, 120, 40)
		Props.light(bob, rgb(255, 120, 40), 10, 1.5)
	end

	local axisCf = CFrame.fromMatrix(Vector3.zero, swingAxis, Vector3.yAxis)
	local a0 = Instance.new("Attachment")
	a0.CFrame = axisCf
	a0.Parent = base
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, length / 2, 0)
	a1.CFrame = CFrame.new(0, length / 2, 0) * axisCf
	a1.Parent = arm
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = a0
	hinge.Attachment1 = a1
	hinge.ActuatorType = Enum.ActuatorType.Servo
	hinge.ServoMaxTorque = 1e8
	local period = ob.period or 2.4
	hinge.AngularSpeed = math.rad(maxAngle) * math.pi * 2 / period * 1.6
	hinge.LimitsEnabled = false
	hinge.Parent = arm
	serverOwned(arm)

	local phase = ob.phase or 0
	register({
		alive = aliveFn(model),
		step = function(now)
			hinge.TargetAngle = maxAngle * math.sin((now / period + phase) * math.pi * 2)
		end,
	})
	return model
end

function Obstacles.build(hole, parent, ob, theme, themeKey)
	local fn = Obstacles[ob.kind]
	if type(fn) ~= "function" or ob.kind == "build" or ob.kind == "setBallsFolder" then
		warn("Unbekanntes Hindernis: " .. tostring(ob.kind))
		return nil
	end
	return fn(hole, parent, ob, theme, themeKey)
end

return Obstacles
