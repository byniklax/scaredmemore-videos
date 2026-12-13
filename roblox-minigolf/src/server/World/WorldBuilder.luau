-- Baut die ganze Welt: Meer, die Lobby-Insel in der Mitte und 10 Kurs-Inseln im Kreis darum.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Themes = require(Shared.Themes)
local Props = require(script.Parent.Props)
local Landmarks = require(script.Parent.Landmarks)
local ThemeDecor = require(script.Parent.ThemeDecor)
local CourseBuilder = require(script.Parent.CourseBuilder)

local WorldBuilder = {}

local rgb = Color3.fromRGB
local M = Enum.Material
local GROUND_Y = 2 -- Oberkante des Inselbodens
local SEA_Y = 0

local function terrain()
	local ok, t = pcall(function()
		return workspace.Terrain
	end)
	if ok and t and typeof(t) == "Instance" and t:IsA("Terrain") then
		return t
	end
	return nil
end

local function terrainCall(fn)
	local t = terrain()
	if not t then
		return false
	end
	local ok, err = pcall(fn, t)
	if not ok then
		warn("Terrain: " .. tostring(err))
	end
	return ok
end

-- Richtung, in der Kurs i von der Lobby aus liegt (0° = Norden, Lücke im Süden für den Spawn)
function WorldBuilder.courseAngle(index, count)
	count = count or 10
	local spread = math.rad(300)
	return -spread / 2 + (index - 1) * spread / math.max(1, count - 1)
end

function WorldBuilder.islandCenter(index, count)
	local a = WorldBuilder.courseAngle(index, count)
	local r = Config.IslandRingRadius
	return Vector3.new(math.sin(a) * r, 0, -math.cos(a) * r), a
end

function WorldBuilder.buildOcean()
	terrainCall(function(t)
		t.WaterColor = rgb(30, 165, 200)
		t.WaterTransparency = 0.35
		t.WaterReflectance = 0.6
		t.WaterWaveSize = 0.18
		t.WaterWaveSpeed = 9
		pcall(function()
			t.Decoration = true
		end)
		local half = 1500
		local step = 500
		for x = -half, half - step, step do
			for z = -half, half - step, step do
				t:FillBlock(CFrame.new(x + step / 2, SEA_Y - 8, z + step / 2), Vector3.new(step, 16, step), M.Water)
				t:FillBlock(CFrame.new(x + step / 2, SEA_Y - 20, z + step / 2), Vector3.new(step, 8, step), M.Sand)
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

-- Inselboden aus Terrain (Strand, Boden, Hügel)
function WorldBuilder.buildIslandTerrain(center, radius, theme, rng, keepOut)
	terrainCall(function(t)
		local base = CFrame.new(center.X, (SEA_Y - 14 + GROUND_Y) / 2, center.Z)
		local height = GROUND_Y - (SEA_Y - 14)
		t:FillCylinder(base, height - 1.5, radius + 14, theme.terrain.Shore)
		t:FillCylinder(base, height, radius, theme.terrain.Ground)
		-- Hügel am Rand, außerhalb der Bahnen
		for i = 1, 14 do
			local a = i / 14 * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local dist = keepOut(dir) + rng:NextNumber(22, 34)
			if dist < radius + 10 then
				local p = center + dir * dist
				t:FillBall(Vector3.new(p.X, GROUND_Y - 6, p.Z), rng:NextNumber(11, 16), theme.terrain.Hill)
			end
		end
	end)
end

local function insideRect(rect, p, margin)
	return p.X > rect.minX - margin and p.X < rect.maxX + margin and p.Z > rect.minZ - margin and p.Z < rect.maxZ + margin
end

-- Freie Stellen auf der Insel (nicht auf Bahnen, nicht zu dicht beieinander)
local function freeSpots(center, radius, holes, avoid, count, rng, spacing)
	local spots = {}
	local tries = 0
	while #spots < count and tries < count * 30 do
		tries += 1
		local a = rng:NextNumber(0, math.pi * 2)
		local r = math.sqrt(rng:NextNumber()) * radius
		local p = center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local ok = true
		for _, hole in holes do
			if insideRect(hole.rect, p, 1) then
				ok = false
				break
			end
		end
		if ok then
			for _, av in avoid do
				if (p - av.pos).Magnitude < av.radius then
					ok = false
					break
				end
			end
		end
		if ok then
			for _, s in spots do
				if (s - p).Magnitude < spacing then
					ok = false
					break
				end
			end
		end
		if ok then
			table.insert(spots, p)
		end
	end
	return spots
end

local function safeBuild(fn, ...)
	local ok, result = xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback() end, ...)
	if not ok then
		warn("Deko-Fehler: " .. tostring(result))
		return nil
	end
	return result
end

function WorldBuilder.buildIsland(courseDef, index, count, parent)
	local center, angle = WorldBuilder.islandCenter(index, count)
	local themeKey = courseDef.theme
	local theme = Themes.get(themeKey)
	local decorSet = ThemeDecor.get(themeKey)
	local rng = Random.new(courseDef.order * 7717 + 3)

	local island = Props.model("Insel_" .. courseDef.id, parent, CFrame.new(center))
	island:SetAttribute("CourseId", courseDef.id)

	local cell = Config.HoleCellSize
	local halfX, halfZ = cell.X * 1.5 + 4, cell.Y * 1.5 + 4
	local function keepOut(dir)
		local sx = math.abs(dir.X) > 1e-3 and halfX / math.abs(dir.X) or math.huge
		local sz = math.abs(dir.Z) > 1e-3 and halfZ / math.abs(dir.Z) or math.huge
		return math.min(sx, sz)
	end
	local radius = Config.IslandRadius
	WorldBuilder.buildIslandTerrain(center, radius, theme, rng, keepOut)

	-- Bahnen
	local course = CourseBuilder.buildCourse(courseDef, center, island)

	-- Wahrzeichen auf der Außenseite der Insel
	local outward = Vector3.new(math.sin(angle), 0, -math.cos(angle))
	local landmarkPos = center + outward * (keepOut(outward) + 48)
	terrainCall(function(t)
		t:FillCylinder(CFrame.new(landmarkPos.X, (SEA_Y - 14 + GROUND_Y) / 2, landmarkPos.Z), GROUND_Y - SEA_Y + 14, 50, theme.terrain.Ground)
		t:FillCylinder(CFrame.new(landmarkPos.X, (SEA_Y - 14 + GROUND_Y) / 2 - 0.75, landmarkPos.Z), GROUND_Y - SEA_Y + 12.5, 62, theme.terrain.Shore)
	end)
	local landmarkFn = Landmarks[themeKey] or Landmarks.classic
	local landmarkCf = CFrame.lookAt(Vector3.new(landmarkPos.X, GROUND_Y, landmarkPos.Z), Vector3.new(center.X, GROUND_Y, center.Z))
	safeBuild(landmarkFn, island, landmarkCf, rng)
	RunService.Heartbeat:Wait()

	local decorFolder = Props.model("Deko", island)
	local avoid = { { pos = landmarkPos, radius = 40 } }

	-- Großer Kurs-Name über dem Wahrzeichen
	local signAnchor = CourseBuilder.billboard(decorFolder, CFrame.new(landmarkPos + Vector3.new(0, 30, 0)), `{theme.icon} {courseDef.name}`, UDim2.fromOffset(420, 70), 30, theme.accent, 1600)
	signAnchor:SetAttribute("CourseSign", courseDef.id)

	-- Requisiten
	local spots = freeSpots(center, radius - 10, course.holes, avoid, 70, rng, 7)
	for _, p in spots do
		local fn = ThemeDecor.pick(decorSet.scatter, rng)
		safeBuild(fn, decorFolder, CFrame.new(p.X, GROUND_Y, p.Z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0), rng)
	end
	RunService.Heartbeat:Wait()

	-- Laternen an den Bahnen (sieht nachts toll aus)
	for i, hole in course.holes do
		if i % 2 == 1 then
			local p = Vector3.new(hole.rect.minX - 1.5, GROUND_Y, hole.rect.minZ - 1.5)
			safeBuild(Props.lamp, decorFolder, CFrame.new(p), decorSet.lamp)
		end
	end

	-- Figuren
	for _, entry in decorSet.creatures do
		local fn, n = entry[1], entry[2]
		local places = freeSpots(center, radius - 12, course.holes, avoid, n, rng, 10)
		for _, p in places do
			local face = CFrame.lookAt(Vector3.new(p.X, GROUND_Y, p.Z), Vector3.new(center.X, GROUND_Y, center.Z)) * CFrame.Angles(0, rng:NextNumber(-1.2, 1.2), 0)
			safeBuild(fn, decorFolder, face, rng)
		end
	end
	RunService.Heartbeat:Wait()

	for _, entry in decorSet.flyers do
		local fn, n, h = entry[1], entry[2], entry[3]
		for _ = 1, n do
			local p = center + Vector3.new(rng:NextNumber(-90, 90), GROUND_Y + h + rng:NextNumber(0, 15), rng:NextNumber(-110, 110))
			safeBuild(fn, decorFolder, CFrame.new(p), rng)
		end
	end

	for _, entry in decorSet.sea do
		local fn, n = entry[1], entry[2]
		for _ = 1, n do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(radius + 25, radius + 90)
			local p = center + Vector3.new(math.cos(a) * r, SEA_Y, math.sin(a) * r)
			safeBuild(fn, decorFolder, CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0), rng)
		end
	end

	if themeKey ~= "space" and themeKey ~= "haunted" and themeKey ~= "volcano" then
		for _ = 1, 4 do
			local p = center + Vector3.new(rng:NextNumber(-200, 200), rng:NextNumber(90, 130), rng:NextNumber(-200, 200))
			safeBuild(Props.cloud, decorFolder, CFrame.new(p), rng)
		end
	end

	course.island = island
	course.landmarkPos = landmarkPos
	course.angle = angle
	return course
end

-- Baut alle Kurse nacheinander. onCourseReady(course) wird für jeden fertigen Kurs aufgerufen.
function WorldBuilder.buildCourses(courseList, parent, onCourseReady)
	local count = #courseList
	for i, def in courseList do
		local ok, result = pcall(WorldBuilder.buildIsland, def, i, count, parent)
		if ok then
			if onCourseReady then
				onCourseReady(result)
			end
		else
			warn(`Kurs {def.id} konnte nicht gebaut werden: {result}`)
		end
		RunService.Heartbeat:Wait()
	end
end

return WorldBuilder
