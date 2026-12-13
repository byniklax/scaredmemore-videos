-- Baut die Bahnen aus den ASCII-Karten als echte Roblox-Teile – im Look der jeweiligen Welt.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local TileMap = require(Shared.TileMap)
local Themes = require(Shared.Themes)
local Props = require(script.Parent.Props)
local Obstacles = require(script.Parent.Obstacles)
local ThemeDecor = require(script.Parent.ThemeDecor)

local CourseBuilder = {}

local T = Config.TileSize
local MARGIN = 3
local rgb = Color3.fromRGB
local M = Enum.Material
local UP = CFrame.Angles(0, 0, math.pi / 2)

local FLOOR_PHYSICS = PhysicalProperties.new(1, 0.4, 0, 1, 100)
local ICE_PHYSICS = PhysicalProperties.new(1, 0.02, 0, 100, 100)
local WALL_PHYSICS = PhysicalProperties.new(0.7, 0.1, 0.75, 1, 100)
local BUMPER_PHYSICS = PhysicalProperties.new(1, 0.1, 1, 1, 100)

local part, decor = Props.part, Props.decor

local function billboard(parent, cf, text, size, offsetY, color, maxDistance)
	local anchor = decor({
		Name = "Schild",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CFrame = cf,
		Parent = parent,
	})
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = maxDistance or 110
	gui.LightInfluence = 0
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = rgb(20, 24, 40)
	label.BackgroundTransparency = 0.2
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	pad.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Color3.new(1, 1, 1)
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = label
	return anchor, label
end
CourseBuilder.billboard = billboard

local function arrows(model, center, dir, color)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	for _, shift in { 0.9, -0.5 } do
		local tip = center + dir * shift
		for _, s in { 1, -1 } do
			local tail = tip - dir * 1.1 + side * (1.1 * s)
			local mid = (tip + tail) / 2
			decor({
				Name = "Pfeil",
				Size = Vector3.new(0.4, 0.1, (tip - tail).Magnitude + 0.4),
				CFrame = CFrame.lookAt(mid, tip),
				Color = color,
				Material = M.Neon,
				CastShadow = false,
				Parent = model,
			})
		end
	end
end

local PORTAL_COLORS = {
	["1"] = { rgb(80, 200, 255), rgb(200, 240, 255) },
	["3"] = { rgb(255, 90, 220), rgb(255, 210, 250) },
}

local function portalVisual(model, center, colors, isExit)
	local m = Props.model(isExit and "PortalAusgang" or "Portal", model, CFrame.new(center))
	local y = center.Y
	if isExit then
		Props.cyl(m, CFrame.new(center.X, y + 0.06, center.Z), 0.08, T - 0.6, colors[1], M.Neon, { Transparency = 0.5, CastShadow = false })
		Props.cyl(m, CFrame.new(center.X, y + 0.08, center.Z), 0.08, T - 1.4, rgb(30, 30, 40), M.SmoothPlastic, { CastShadow = false })
		return m
	end
	local swirl = Props.joint(m, m, "Wirbel", center, "spin", "Y", 0, 3, 0)
	Props.cyl(swirl, CFrame.new(center.X, y + 0.05, center.Z), 0.06, T - 0.2, colors[1], M.Neon, { CastShadow = false })
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2
		local p = Vector3.new(center.X + math.cos(a) * 0.9, y + 0.09, center.Z + math.sin(a) * 0.9)
		Props.box(swirl, CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a))), Vector3.new(0.35, 0.05, 2), colors[2], M.Neon, { CastShadow = false })
	end
	local ring = Props.cyl(m, CFrame.new(center.X, y + 0.04, center.Z), 0.05, T + 0.2, rgb(255, 255, 255), M.SmoothPlastic, { CastShadow = false })
	Props.light(ring, colors[1], 10, 1.5)
	Props.particles(ring, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(colors[1], colors[2]),
		LightEmission = 1,
		Size = NumberSequence.new(0.5, 0),
		Lifetime = NumberRange.new(0.8, 1.4),
		Rate = 10,
		Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Top,
	})
	Props.animate(m, "none")
	return m
end

-- Baut eine einzelne Bahn. origin = Ecke links oben auf Höhe der Spielfläche.
function CourseBuilder.buildHole(def, index, origin, parent, themeKey, courseDef)
	local theme = Themes.get(themeKey)
	local decorSet = ThemeDecor.get(themeKey)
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
		theme = themeKey,
		hazardText = theme.hazard.Text,
		chasmText = theme.chasm.Text,
		gravityScale = courseDef and courseDef.gravityScale or 1,
		wind = def.wind and Vector3.new(def.wind[1], 0, def.wind[2]) or Vector3.zero,
		portals = {},
	}
	hole.center = origin + Vector3.new(map.width * T / 2, 0, map.height * T / 2)
	hole.rect = {
		minX = origin.X - MARGIN - 2,
		maxX = origin.X + map.width * T + MARGIN + 2,
		minZ = origin.Z - MARGIN - 2,
		maxZ = origin.Z + map.height * T + MARGIN + 2,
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

	function hole.safePosition(position)
		local _, c, r = hole.tileAt(position)
		local sc, sr = TileMap.nearestSafe(map, c, r)
		return hole.tileCenter(sc, sr) + Vector3.new(0, Config.BallDiameter / 2 + 0.05, 0)
	end

	local radius = Config.BallDiameter / 2
	hole.teeSpawn = hole.tileCenter(map.tee[1], map.tee[2]) + Vector3.new(0, radius + 0.05, 0)
	hole.cupPos = hole.tileCenter(map.cup[1], map.cup[2])
	local toCup = hole.cupPos - hole.teeSpawn
	hole.startYaw = math.atan2(-toCup.X, -toCup.Z) -- Kamera schaut vom Abschlag zum Loch

	for entry, info in map.portals do
		hole.portals[entry] = hole.tileCenter(info.exit[1], info.exit[2]) + Vector3.new(0, radius + 0.05, 0)
	end

	-- Sockel unter der Bahn
	local thick = Config.FloorThickness
	local baseHeight = 3
	part({
		Name = "Sockel",
		Size = Vector3.new(map.width * T + MARGIN * 2, baseHeight, map.height * T + MARGIN * 2),
		CFrame = CFrame.new(hole.center + Vector3.new(0, -thick - baseHeight / 2, 0)),
		Color = theme.island.Color,
		Material = theme.island.Material,
		Parent = model,
	})
	-- Leuchtende Kante am Sockel
	part({
		Name = "Kante",
		Size = Vector3.new(map.width * T + MARGIN * 2 + 0.3, 0.35, map.height * T + MARGIN * 2 + 0.3),
		CFrame = CFrame.new(hole.center + Vector3.new(0, -thick - baseHeight + 0.25, 0)),
		Color = theme.accent,
		Material = M.Neon,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = model,
	})

	-- Böden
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
		local s = run.surface
		if s == "Grass" or s == "Portal" then
			floor.Material = theme.floor.Material
			floor.Color = (run.row % 2 == 0) and theme.floor.A or theme.floor.B
		elseif s == "Sand" then
			floor.Material = theme.sand.Material
			floor.Color = theme.sand.Color
		elseif s == "Mud" then
			floor.Material = theme.mud.Material
			floor.Color = theme.mud.Color
		elseif s == "Ice" then
			floor.Material = theme.ice.Material
			floor.Color = theme.ice.Color
			floor.Reflectance = 0.15
			floor.CustomPhysicalProperties = ICE_PHYSICS
		elseif s == "Jump" then
			floor.Material = M.SmoothPlastic
			floor.Color = theme.jump
			for c = run.c1, run.c2 do
				local tc = hole.tileCenter(c, run.row)
				-- Rampe zeigt Richtung Loch (kleinere Zeile)
				decor({
					ClassName = "WedgePart",
					Name = "Rampe",
					Size = Vector3.new(T - 0.2, 0.6, T - 0.2),
					-- Keil ist hinten hoch: um 180° drehen, damit er zum Loch hin ansteigt
					CFrame = CFrame.new(tc + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, math.pi, 0),
					Color = theme.jump,
					Material = M.Neon,
					CastShadow = false,
					Parent = model,
				})
			end
		elseif s == "Boost" then
			floor.Material = M.SmoothPlastic
			floor.Color = theme.boost
			local d = TileMap.BoostDirections[run.char]
			local dir = Vector3.new(d[1], 0, d[2])
			floor:SetAttribute("BoostDir", dir)
			for c = run.c1, run.c2 do
				arrows(model, hole.tileCenter(c, run.row) + Vector3.new(0, 0.07, 0), dir, theme.arrow)
			end
		end
		if s == "Portal" then
			local exitPos = hole.portals[run.char]
			floor:SetAttribute("PortalTo", exitPos)
			for c = run.c1, run.c2 do
				portalVisual(model, hole.tileCenter(c, run.row), PORTAL_COLORS[run.char] or PORTAL_COLORS["1"], false)
			end
		end
	end

	-- Portal-Ausgänge markieren
	for entry, info in map.portals do
		portalVisual(model, hole.tileCenter(info.exit[1], info.exit[2]), PORTAL_COLORS[entry] or PORTAL_COLORS["1"], true)
	end

	-- Gefahren (Wasser, Lava, Schleim, Treibsand …)
	for _, run in TileMap.kindRuns(map, "water") do
		local len = run.c2 - run.c1 + 1
		local hazard = decor({
			Name = "Gefahr",
			Size = Vector3.new(len * T, 0.3, T),
			CFrame = CFrame.new(origin + Vector3.new((run.c1 - 1 + len / 2) * T, -0.75, (run.row - 0.5) * T)),
			Color = theme.hazard.Color,
			Material = theme.hazard.Material,
			Transparency = theme.hazard.Transparency,
			CastShadow = false,
			Parent = model,
		})
		if themeKey == "volcano" and run.c1 % 3 == 1 then
			Props.light(hazard, rgb(255, 110, 30), 12, 1.2)
		end
	end

	-- Schlucht: dunkler Boden ganz unten
	for _, run in TileMap.kindRuns(map, "chasm") do
		local len = run.c2 - run.c1 + 1
		decor({
			Name = "Schlucht",
			Size = Vector3.new(len * T, 0.1, T),
			CFrame = CFrame.new(origin + Vector3.new((run.c1 - 1 + len / 2) * T, -thick + 0.06, (run.row - 0.5) * T)),
			Color = theme.chasm.Color,
			Material = themeKey == "volcano" and M.Neon or M.Slate,
			Parent = model,
		})
	end

	-- Banden
	local wt, wh = Config.WallThickness, Config.WallHeight
	local wallY = floorTop + (wh - thick) / 2
	for i, seg in TileMap.wallSegments(map) do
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
			Color = (i % 2 == 0) and theme.wall.A or theme.wall.B,
			Material = theme.wall.Material,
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
					CFrame = CFrame.new(tc + Vector3.new(0, h / 2, 0)) * UP,
					Color = theme.bumper,
					Material = M.Neon,
					CustomPhysicalProperties = BUMPER_PHYSICS,
					Parent = model,
				})
				decor({
					Name = "BumperKappe",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.3, 2.4, 2.4),
					CFrame = CFrame.new(tc + Vector3.new(0, h + 0.1, 0)) * UP,
					Color = rgb(255, 255, 255),
					Material = M.SmoothPlastic,
					Parent = model,
				})
			elseif kind == "tee" then
				decor({
					Name = "Abschlag",
					Size = Vector3.new(T - 0.8, 0.06, T - 0.8),
					CFrame = CFrame.new(tc + Vector3.new(0, 0.03, 0)),
					Color = theme.accent,
					Material = M.SmoothPlastic,
					Transparency = 0.3,
					CastShadow = false,
					Parent = model,
				})
			elseif kind == "cup" then
				decor({
					Name = "LochRand",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.04, Config.CupRadius * 2 + 0.5, Config.CupRadius * 2 + 0.5),
					CFrame = CFrame.new(tc + Vector3.new(0, 0.02, 0)) * UP,
					Color = rgb(255, 255, 255),
					Material = M.SmoothPlastic,
					CastShadow = false,
					Parent = model,
				})
				decor({
					Name = "Loch",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.05, Config.CupRadius * 2, Config.CupRadius * 2),
					CFrame = CFrame.new(tc + Vector3.new(0, 0.03, 0)) * UP,
					Color = rgb(10, 10, 12),
					Material = M.SmoothPlastic,
					CastShadow = false,
					Parent = model,
				})
				local flag = Props.model("Fahne", model, CFrame.new(tc))
				Props.cyl(flag, CFrame.new(tc + Vector3.new(0, 3.5, 0)), 7, 0.18, rgb(255, 255, 255))
				local cloth = Props.joint(flag, flag, "Tuch", tc + Vector3.new(0, 6.3, 0), "hinge", "Y", 0.3, 2.5, index)
				Props.box(cloth, CFrame.new(tc + Vector3.new(0, 6.3, 1.05)), Vector3.new(0.08, 1.3, 2), theme.accent, M.Fabric)
				local top = Props.ball(flag, CFrame.new(tc + Vector3.new(0, 7.1, 0)), 0.45, rgb(255, 230, 80), M.Neon)
				Props.light(top, theme.accent, 8, 1)
				Props.animate(flag, "none")
			end
		end
	end

	-- Schild am Abschlag
	local teeTile = hole.tileCenter(map.tee[1], map.tee[2])
	local signAnchor = billboard(model, CFrame.new(teeTile + Vector3.new(0, 0, T * 0.9)), `{index} · {def.name} · Par {def.par}`, UDim2.fromOffset(240, 40), 6, Color3.new(1, 1, 1))
	signAnchor:SetAttribute("HoleSign", true)

	model.Parent = parent

	-- Hindernisse (brauchen Workspace für die Physik)
	for _, ob in def.obstacles or {} do
		Obstacles.build(hole, model, ob, theme, themeKey)
	end

	-- Kleine Deko auf leeren Feldern in der Bahn
	local rng = Random.new(index * 97 + #def.name * 13 + (courseDef and courseDef.order or 0) * 1009)
	local small = decorSet.small
	if small and #small > 0 then
		for r = 1, map.height do
			for c = 1, map.width do
				if TileMap.get(map, c, r) == "void" and rng:NextNumber() < 0.35 then
					local fn = small[rng:NextInteger(1, #small)]
					local p = hole.tileCenter(c, r) + Vector3.new(0, -thick, 0)
					local ok, err = xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback() end, model, CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), rng)
					if not ok then
						warn("Deko-Fehler: " .. tostring(err))
					end
				end
			end
		end
	end

	return hole
end

-- Baut alle 9 Bahnen eines Kurses im 3x3-Raster um center.
function CourseBuilder.buildCourse(courseDef, center: Vector3, parent)
	local folder = Instance.new("Model")
	folder.Name = "Kurs_" .. courseDef.id
	folder.Parent = parent

	local cell = Config.HoleCellSize
	local course = { id = courseDef.id, def = courseDef, name = courseDef.name, holes = {}, folder = folder, center = center }
	for i, def in courseDef.holes do
		local row = math.ceil(i / 3)
		local col = (i - 1) % 3 + 1
		if row == 2 then
			col = 4 - col -- Schlangenlinie: 1-2-3, 6-5-4, 7-8-9
		end
		local cellCenter = center + Vector3.new((col - 2) * cell.X, 0, (row - 2) * cell.Y)
		local map = TileMap.parse(def.map)
		local origin = Vector3.new(cellCenter.X - map.width * T / 2, Config.FloorTop, cellCenter.Z - map.height * T / 2)
		course.holes[i] = CourseBuilder.buildHole(def, i, origin, folder, courseDef.theme, courseDef)
		if i % 3 == 0 then
			RunService.Heartbeat:Wait()
		end
	end
	return course
end

return CourseBuilder
