-- Baut die Bahnen aus den ASCII-Karten als echte Roblox-Teile auf.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local TileMap = require(Shared.TileMap)

local CourseBuilder = {}

local T = Config.TileSize
local MARGIN = 8

local COLORS = {
	GrassA = Color3.fromRGB(96, 192, 82),
	GrassB = Color3.fromRGB(84, 176, 72),
	Sand = Color3.fromRGB(238, 214, 150),
	Beach = Color3.fromRGB(246, 226, 170),
	Wall = Color3.fromRGB(150, 98, 58),
	Water = Color3.fromRGB(45, 150, 235),
	Chasm = Color3.fromRGB(35, 40, 55),
	Boost = Color3.fromRGB(255, 196, 40),
	BoostArrow = Color3.fromRGB(255, 120, 20),
	Jump = Color3.fromRGB(175, 90, 255),
	Bumper = Color3.fromRGB(255, 70, 120),
	Spinner = Color3.fromRGB(240, 240, 240),
	Slider = Color3.fromRGB(90, 200, 255),
}

local FLOOR_PHYSICS = PhysicalProperties.new(1, 0.4, 0, 1, 100)
local WALL_PHYSICS = PhysicalProperties.new(0.7, 0.1, 0.75, 1, 100)
local BUMPER_PHYSICS = PhysicalProperties.new(1, 0.1, 1, 1, 100)
local HEAVY_PHYSICS = PhysicalProperties.new(50, 0.2, 0.6, 1, 100)

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

-- Rein dekorative Teile: nicht anfassbar, nicht vom Ball-Raycast getroffen
local function decor(props)
	local p = part(props)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = props.CastShadow ~= false
	return p
end

function CourseBuilder.palm(parent, position, seed)
	local rng = Random.new(seed)
	local height = rng:NextNumber(9, 15)
	local lean = rng:NextNumber(-0.25, 0.25)
	local model = Instance.new("Model")
	model.Name = "Palme"
	local trunkCf = CFrame.new(position) * CFrame.Angles(lean, rng:NextNumber(0, math.pi * 2), 0)
	decor({
		Name = "Stamm",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, 1.1, 1.1),
		CFrame = trunkCf * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(140, 100, 60),
		Material = Enum.Material.Wood,
		Parent = model,
	})
	local top = trunkCf * CFrame.new(0, height, 0)
	for i = 1, 6 do
		decor({
			Name = "Blatt",
			Size = Vector3.new(1.4, 0.2, 7),
			CFrame = top * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.Angles(-0.35, 0, 0) * CFrame.new(0, 0, -3.2),
			Color = Color3.fromRGB(50, 160, 70),
			Material = Enum.Material.Grass,
			Parent = model,
		})
	end
	decor({
		Name = "Kokosnuss",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.2, 1.2, 1.2),
		CFrame = top * CFrame.new(0.5, -0.6, 0.3),
		Color = Color3.fromRGB(110, 70, 40),
		Parent = model,
	})
	model.Parent = parent
	return model
end

local function billboard(parent, text, size, offsetY, color)
	local anchor = decor({
		Name = "Schild",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CFrame = parent,
	})
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = 140
	gui.LightInfluence = 0
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(20, 30, 45)
	label.BackgroundTransparency = 0.25
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.Parent = label
	return anchor, label
end
CourseBuilder.billboard = billboard

local function buildSpinner(hole, model, ob)
	local center = hole.tileCenter(ob.tile[1], ob.tile[2])
	local y = hole.floorTop + 0.65
	local base = part({
		Name = "SpinnerBasis",
		Size = Vector3.new(0.5, 0.5, 0.5),
		CFrame = CFrame.new(center.X, y, center.Z),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		Parent = model,
	})
	local bar = part({
		Name = "Spinner",
		Anchored = false,
		Size = Vector3.new(ob.length * T, 1.2, 0.7),
		CFrame = CFrame.new(center.X, y, center.Z),
		Color = COLORS.Spinner,
		Material = Enum.Material.SmoothPlastic,
		CustomPhysicalProperties = HEAVY_PHYSICS,
		Parent = model,
	})
	-- Windmühlen-Optik: Mittelpfosten
	decor({
		Name = "Mast",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(6, 0.8, 0.8),
		CFrame = CFrame.new(center.X, y + 3.6, center.Z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(200, 60, 60),
		Parent = model,
	})

	-- Die Hauptachse (X) des Attachments zeigt nach oben: Drehung um die Senkrechte
	local a0 = Instance.new("Attachment")
	a0.CFrame = CFrame.Angles(0, 0, math.pi / 2)
	a0.Parent = base
	local a1 = Instance.new("Attachment")
	a1.CFrame = CFrame.Angles(0, 0, math.pi / 2)
	a1.Parent = bar

	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = a0
	hinge.Attachment1 = a1
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.AngularVelocity = ob.speed or 1.4
	hinge.MotorMaxTorque = 1e9
	hinge.MotorMaxAcceleration = 1e9
	hinge.Parent = bar

	pcall(function()
		bar:SetNetworkOwner(nil)
	end)
end

local function buildSlider(hole, model, ob)
	local w, d = ob.size[1], ob.size[2]
	local function blockCenter(tile)
		return hole.origin + Vector3.new((tile[1] - 1 + w / 2) * T, 0, (tile[2] - 1 + d / 2) * T)
	end
	local fromPos = blockCenter(ob.from)
	local toPos = blockCenter(ob.to)
	local delta = toPos - fromPos
	local distance = delta.Magnitude
	if distance < 0.01 then
		return
	end
	local dir = delta.Unit
	local y = hole.floorTop + 0.85

	local base = part({
		Name = "SliderBasis",
		Size = Vector3.new(0.5, 0.5, 0.5),
		CFrame = CFrame.new(fromPos.X, y, fromPos.Z),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		Parent = model,
	})
	local block = part({
		Name = "Slider",
		Anchored = false,
		Size = Vector3.new(w * T - 0.6, 1.6, d * T - 0.6),
		CFrame = CFrame.new(fromPos.X, y, fromPos.Z),
		Color = COLORS.Slider,
		Material = Enum.Material.SmoothPlastic,
		CustomPhysicalProperties = HEAVY_PHYSICS,
		Parent = model,
	})

	-- Die Hauptachse (X) des Attachments zeigt in Fahrtrichtung
	local axisFrame = CFrame.fromMatrix(Vector3.zero, dir, Vector3.yAxis)
	local a0 = Instance.new("Attachment")
	a0.CFrame = axisFrame
	a0.Parent = base
	local a1 = Instance.new("Attachment")
	a1.CFrame = axisFrame
	a1.Parent = block

	local prismatic = Instance.new("PrismaticConstraint")
	prismatic.Attachment0 = a0
	prismatic.Attachment1 = a1
	prismatic.ActuatorType = Enum.ActuatorType.Servo
	prismatic.ServoMaxForce = 1e9
	prismatic.Speed = distance / ((ob.period or 3.5) / 2)
	prismatic.LowerLimit = 0
	prismatic.UpperLimit = distance
	prismatic.LimitsEnabled = true
	prismatic.TargetPosition = 0
	prismatic.Parent = block

	pcall(function()
		block:SetNetworkOwner(nil)
	end)

	task.spawn(function()
		local half = (ob.period or 3.5) / 2
		while block.Parent do
			prismatic.TargetPosition = distance
			task.wait(half)
			prismatic.TargetPosition = 0
			task.wait(half)
		end
	end)
end

-- Baut eine einzelne Bahn. origin = Ecke links oben auf Höhe der Spielfläche.
function CourseBuilder.buildHole(def, index, origin, parent)
	local map = TileMap.parse(def.map)
	local floorTop = origin.Y
	local model = Instance.new("Model")
	model.Name = string.format("Bahn%02d", index)

	local hole = {
		index = index,
		name = def.name,
		par = def.par,
		map = map,
		origin = origin,
		floorTop = floorTop,
		model = model,
		size = Vector3.new(map.width * T, 0, map.height * T),
	}

	function hole.tileCenter(c, r)
		return origin + Vector3.new((c - 0.5) * T, 0, (r - 0.5) * T)
	end

	function hole.tileAt(position)
		local c = math.floor((position.X - origin.X) / T) + 1
		local r = math.floor((position.Z - origin.Z) / T) + 1
		return TileMap.get(map, c, r), c, r
	end

	function hole.isSolidAt(position)
		return TileMap.isSolid((hole.tileAt(position)))
	end

	local radius = Config.BallDiameter / 2
	hole.teeSpawn = hole.tileCenter(map.tee[1], map.tee[2]) + Vector3.new(0, radius + 0.05, 0)
	hole.cupPos = hole.tileCenter(map.cup[1], map.cup[2])

	-- Sandinsel unter der Bahn
	local islandSize = Vector3.new(map.width * T + MARGIN * 2, 8, map.height * T + MARGIN * 2)
	local islandTop = floorTop - Config.FloorThickness
	part({
		Name = "Insel",
		Size = islandSize,
		CFrame = CFrame.new(origin + Vector3.new(map.width * T / 2, -Config.FloorThickness - 4, map.height * T / 2)),
		Color = COLORS.Beach,
		Material = Enum.Material.Sand,
		Parent = model,
	})

	-- Böden
	local thick = Config.FloorThickness
	for _, run in TileMap.floorRuns(map) do
		local len = run.c2 - run.c1 + 1
		local center = origin + Vector3.new((run.c1 - 1 + len / 2) * T, -thick / 2, (run.row - 0.5) * T)
		local floor = part({
			Name = "Boden_" .. run.surface,
			Size = Vector3.new(len * T, thick, T),
			CFrame = CFrame.new(center),
			CustomPhysicalProperties = FLOOR_PHYSICS,
			Parent = model,
		})
		floor:SetAttribute("Surface", run.surface)
		if run.surface == "Grass" then
			floor.Material = Enum.Material.Grass
			floor.Color = (run.row % 2 == 0) and COLORS.GrassA or COLORS.GrassB
		elseif run.surface == "Sand" then
			floor.Material = Enum.Material.Sand
			floor.Color = COLORS.Sand
		elseif run.surface == "Jump" then
			floor.Material = Enum.Material.Neon
			floor.Color = COLORS.Jump
		elseif run.surface == "Boost" then
			floor.Material = Enum.Material.SmoothPlastic
			floor.Color = COLORS.Boost
			local d = TileMap.BoostDirections[run.char]
			local dir = Vector3.new(d[1], 0, d[2])
			floor:SetAttribute("BoostDir", dir)
			-- Pfeile (zwei Winkel ">>") auf jedem Feld
			local side = Vector3.new(-dir.Z, 0, dir.X)
			for c = run.c1, run.c2 do
				local tc = hole.tileCenter(c, run.row) + Vector3.new(0, 0.07, 0)
				for _, shift in { 0.9, -0.5 } do
					local tip = tc + dir * shift
					for _, s in { 1, -1 } do
						local tail = tip - dir * 1.1 + side * (1.1 * s)
						local mid = (tip + tail) / 2
						decor({
							Name = "Pfeil",
							Size = Vector3.new(0.4, 0.1, (tip - tail).Magnitude + 0.4),
							CFrame = CFrame.lookAt(mid, tip),
							Color = COLORS.BoostArrow,
							Material = Enum.Material.Neon,
							Parent = model,
						})
					end
				end
			end
		end
	end

	-- Wasser
	for _, run in TileMap.kindRuns(map, "water") do
		local len = run.c2 - run.c1 + 1
		decor({
			Name = "Wasser",
			Size = Vector3.new(len * T, 0.3, T),
			CFrame = CFrame.new(origin + Vector3.new((run.c1 - 1 + len / 2) * T, -0.75, (run.row - 0.5) * T)),
			Color = COLORS.Water,
			Material = Enum.Material.Glass,
			Transparency = 0.25,
			CastShadow = false,
			Parent = model,
		})
	end

	-- Schlucht: dunkler Boden
	for _, run in TileMap.kindRuns(map, "chasm") do
		local len = run.c2 - run.c1 + 1
		decor({
			Name = "Schlucht",
			Size = Vector3.new(len * T, 0.1, T),
			CFrame = CFrame.new(origin + Vector3.new((run.c1 - 1 + len / 2) * T, islandTop - floorTop + 0.06, (run.row - 0.5) * T)),
			Color = COLORS.Chasm,
			Material = Enum.Material.Slate,
			Parent = model,
		})
	end

	-- Banden
	local wt, wh = Config.WallThickness, Config.WallHeight
	local wallY = floorTop + (wh - thick) / 2
	for _, seg in TileMap.wallSegments(map) do
		local len = (seg.to - seg.from + 1) * T + wt
		local mid = (seg.from - 1 + seg.to) / 2 * T + T / 2
		local size, pos
		if seg.dir == "h" then
			size = Vector3.new(len, wh + thick, wt)
			pos = Vector3.new(origin.X + mid, wallY, origin.Z + seg.line * T)
		else
			size = Vector3.new(wt, wh + thick, len)
			pos = Vector3.new(origin.X + seg.line * T, wallY, origin.Z + mid)
		end
		part({
			Name = "Bande",
			Size = size,
			CFrame = CFrame.new(pos),
			Color = COLORS.Wall,
			Material = Enum.Material.WoodPlanks,
			CustomPhysicalProperties = WALL_PHYSICS,
			Parent = model,
		})
	end

	-- Bumper, Abschlag, Loch
	for r = 1, map.height do
		for c = 1, map.width do
			local kind = TileMap.get(map, c, r)
			local tc = hole.tileCenter(c, r)
			if kind == "bumper" then
				local h = wh + 0.6
				part({
					Name = "Bumper",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(h, 2.2, 2.2),
					CFrame = CFrame.new(tc + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
					Color = COLORS.Bumper,
					Material = Enum.Material.Neon,
					CustomPhysicalProperties = BUMPER_PHYSICS,
					Parent = model,
				})
			elseif kind == "tee" then
				decor({
					Name = "Abschlag",
					Size = Vector3.new(T - 0.8, 0.06, T - 0.8),
					CFrame = CFrame.new(tc + Vector3.new(0, 0.03, 0)),
					Color = Color3.fromRGB(150, 230, 130),
					Material = Enum.Material.SmoothPlastic,
					Parent = model,
				})
			elseif kind == "cup" then
				decor({
					Name = "LochRand",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.04, Config.CupRadius * 2 + 0.5, Config.CupRadius * 2 + 0.5),
					CFrame = CFrame.new(tc + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.pi / 2),
					Color = Color3.new(1, 1, 1),
					Material = Enum.Material.SmoothPlastic,
					Parent = model,
				})
				decor({
					Name = "Loch",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.05, Config.CupRadius * 2, Config.CupRadius * 2),
					CFrame = CFrame.new(tc + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, 0, math.pi / 2),
					Color = Color3.fromRGB(15, 15, 15),
					Material = Enum.Material.SmoothPlastic,
					Parent = model,
				})
				decor({
					Name = "Fahnenmast",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(7, 0.18, 0.18),
					CFrame = CFrame.new(tc + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
					Color = Color3.new(1, 1, 1),
					Parent = model,
				})
				decor({
					Name = "Fahne",
					Size = Vector3.new(0.08, 1.3, 2),
					CFrame = CFrame.new(tc + Vector3.new(0, 6.3, 1.05)),
					Color = Color3.fromRGB(255, 60, 60),
					Material = Enum.Material.Fabric,
					Parent = model,
				})
			end
		end
	end

	-- Schild am Abschlag
	local teeTile = hole.tileCenter(map.tee[1], map.tee[2])
	local signAnchor = billboard(
		CFrame.new(teeTile + Vector3.new(0, 0, T * 0.9)),
		`Bahn {index} · {def.name} · Par {def.par}`,
		UDim2.fromOffset(260, 44),
		6
	)
	signAnchor.Parent = model

	model.Parent = parent

	-- Hindernisse (brauchen Workspace für die Physik)
	for _, ob in def.obstacles or {} do
		if ob.kind == "spinner" then
			buildSpinner(hole, model, ob)
		elseif ob.kind == "slider" then
			buildSlider(hole, model, ob)
		end
	end

	-- Palmen auf leeren Feldern und am Rand
	local rng = Random.new(index * 97 + 13)
	for r = 1, map.height do
		for c = 1, map.width do
			if TileMap.get(map, c, r) == "void" and rng:NextNumber() < 0.3 then
				CourseBuilder.palm(model, hole.tileCenter(c, r) + Vector3.new(0, islandTop - floorTop, 0), rng:NextInteger(1, 1e6))
			end
		end
	end
	for _ = 1, 4 do
		local side = rng:NextInteger(0, 1) == 0 and -MARGIN * 0.6 or map.width * T + MARGIN * 0.6
		local z = rng:NextNumber(0, map.height * T)
		CourseBuilder.palm(model, origin + Vector3.new(side, islandTop - floorTop, z), rng:NextInteger(1, 1e6))
	end

	return hole
end

-- Baut eine ganze Welt. Die Bahnen liegen nebeneinander entlang der X-Achse.
function CourseBuilder.buildCourse(courseDef, start: Vector3)
	local folder = Instance.new("Folder")
	folder.Name = "Welt_" .. courseDef.name
	folder.Parent = workspace

	local gap = MARGIN * 2 + 6
	local totalWidth = 0
	local maps = {}
	for i, def in courseDef.holes do
		maps[i] = TileMap.parse(def.map)
		totalWidth += maps[i].width * T
	end
	totalWidth += gap * (#courseDef.holes - 1)

	local course = { name = courseDef.name, holes = {}, folder = folder }
	local x = start.X - totalWidth / 2
	for i, def in courseDef.holes do
		local origin = Vector3.new(x, start.Y, start.Z)
		course.holes[i] = CourseBuilder.buildHole(def, i, origin, folder)
		x += maps[i].width * T + gap
		if i % 3 == 0 then
			RunService.Heartbeat:Wait()
		end
	end
	return course
end

return CourseBuilder
