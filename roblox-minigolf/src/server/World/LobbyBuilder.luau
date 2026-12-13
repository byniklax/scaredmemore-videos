-- Die Lobby: der erste Eindruck. Runder Platz mit Brunnen und Pokal, 10 Portale zu den Welten,
-- Shop, Ranglisten, tägliche Belohnung und tanzende Figuren.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Themes = require(Shared.Themes)
local Props = require(script.Parent.Props)
local Creatures = require(script.Parent.Creatures)
local WorldBuilder = require(script.Parent.WorldBuilder)
local CourseBuilder = require(script.Parent.CourseBuilder)

local LobbyBuilder = {}

local rgb = Color3.fromRGB
local M = Enum.Material
local box, ball, cyl = Props.box, Props.ball, Props.cyl

local GROUND = 2
local PLAZA_Y = GROUND + 0.6
local PORTAL_RADIUS = 88
LobbyBuilder.PlazaY = PLAZA_Y

local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	for k, v in props do
		(l :: any)[k] = v
	end
	l.Parent = parent
	return l
end

local function surfaceBoard(parent, cf, size, title, color)
	local board = Props.part({
		Name = "Tafel_" .. title,
		Size = size,
		CFrame = cf,
		Color = rgb(25, 30, 50),
		Material = M.SmoothPlastic,
		Parent = parent,
	})
	local frame = Props.box(parent, cf * CFrame.new(0, 0, 0.2), size + Vector3.new(1, 1, 0.2), color, M.Neon, { CastShadow = false })
	frame.Name = "Rahmen"
	for _, s in { -1, 1 } do
		Props.cyl(parent, cf * CFrame.new(s * (size.X / 2 - 1), -size.Y / 2 - 3, 0.3), 7, 0.8, rgb(60, 60, 70), M.Metal)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.LightInfluence = 0
	gui.Parent = board
	return board, gui
end

local function buildLeaderboard(parent, cf, key, title, color)
	local size = Vector3.new(16, 20, 0.6)
	local board, gui = surfaceBoard(parent, cf, size, key, color)
	local titleLabel = label(gui, {
		Name = "Titel",
		Size = UDim2.new(1, 0, 0.13, 0),
		Text = title,
		TextColor3 = color,
	})
	titleLabel.Position = UDim2.fromScale(0, 0.02)
	local rows = {}
	for i = 1, 10 do
		local y = 0.17 + (i - 1) * 0.079
		local bg = Instance.new("Frame")
		bg.Name = "Zeile" .. i
		bg.Size = UDim2.new(0.94, 0, 0.07, 0)
		bg.Position = UDim2.new(0.03, 0, y, 0)
		bg.BackgroundColor3 = i == 1 and rgb(255, 200, 60) or (i == 2 and rgb(200, 210, 225) or (i == 3 and rgb(215, 140, 80) or rgb(45, 52, 80)))
		bg.BackgroundTransparency = i <= 3 and 0.2 or 0.35
		bg.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.3, 0)
		corner.Parent = bg
		label(bg, { Name = "Rang", Size = UDim2.new(0.12, 0, 0.9, 0), Position = UDim2.fromScale(0.01, 0.05), Text = tostring(i) })
		local nameLabel = label(bg, { Name = "Name", Size = UDim2.new(0.58, 0, 0.8, 0), Position = UDim2.fromScale(0.14, 0.1), Text = "-", TextXAlignment = Enum.TextXAlignment.Left })
		local valueLabel = label(bg, { Name = "Wert", Size = UDim2.new(0.26, 0, 0.8, 0), Position = UDim2.fromScale(0.72, 0.1), Text = "", TextXAlignment = Enum.TextXAlignment.Right })
		rows[i] = { name = nameLabel, value = valueLabel }
	end
	label(gui, { Name = "Hinweis", Size = UDim2.new(1, 0, 0.04, 0), Position = UDim2.fromScale(0, 0.955), Text = "Wird alle paar Minuten aktualisiert", TextColor3 = rgb(170, 180, 210) })
	return { board = board, rows = rows, title = titleLabel }
end

local function prompt(parent, actionText, objectText, key)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = actionText
	p.ObjectText = objectText
	p.HoldDuration = 0
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.KeyboardKeyCode = Enum.KeyCode.E
	p:SetAttribute("PromptKey", key)
	p.Parent = parent
	return p
end

-- Eine kleine Vorschau-Figur pro Welt neben dem Portal
local PREVIEW = {
	classic = function(p, cf, rng)
		return Creatures.flamingo(p, cf, rng)
	end,
	coast = function(p, cf, rng)
		return Creatures.crab(p, cf, rng)
	end,
	dino = function(p, cf, rng)
		return Creatures.trex(p, cf, rng, 0.5)
	end,
	brainrot = function(p, cf, rng)
		return Creatures.squalo(p, cf, rng, 0.8)
	end,
	candy = function(p, cf, rng)
		return Creatures.gummyBear(p, cf, rng, 0.9)
	end,
	winter = function(p, cf, rng)
		return Creatures.penguin(p, cf, rng, 1.1)
	end,
	western = function(p, cf, rng)
		return Creatures.coolCactus(p, cf, rng)
	end,
	space = function(p, cf, rng)
		return Creatures.alien(p, cf, rng, 1)
	end,
	haunted = function(p, cf, rng)
		return Creatures.pumpkinHead(p, cf, rng)
	end,
	volcano = function(p, cf, rng)
		return Creatures.lavaBlob(p, cf, rng)
	end,
}

local function buildPortal(parent, courseDef, angle, rng)
	local theme = Themes.get(courseDef.theme)
	local dir = Vector3.new(math.sin(angle), 0, -math.cos(angle))
	local p = dir * PORTAL_RADIUS
	local cf = CFrame.lookAt(Vector3.new(p.X, PLAZA_Y, p.Z), Vector3.new(0, PLAZA_Y, 0))
	local m = Props.model("Portal_" .. courseDef.id, parent, cf)
	m:SetAttribute("CourseId", courseDef.id)

	-- Sockel und Bogen
	cyl(m, cf * CFrame.new(0, 0.4, 0), 0.8, 20, rgb(235, 235, 240), M.SmoothPlastic)
	cyl(m, cf * CFrame.new(0, 0.85, 0), 0.15, 20.4, theme.accent, M.Neon, { CastShadow = false })
	local pillarColor = theme.wall.A
	for _, s in { -1, 1 } do
		box(m, cf * CFrame.new(s * 7, 8, 0), Vector3.new(2.2, 15, 2.2), pillarColor, M.SmoothPlastic)
		box(m, cf * CFrame.new(s * 7, 0.9, 0), Vector3.new(3, 1.2, 3), theme.accent, M.SmoothPlastic)
	end
	for i = 0, 10 do
		local a = i / 10 * math.pi
		box(m, cf * CFrame.new(math.cos(a) * 7, 15.5 + math.sin(a) * 6, 0) * CFrame.Angles(0, 0, a), Vector3.new(2.2, 2.4, 2.2), i % 2 == 0 and theme.accent or pillarColor, M.SmoothPlastic)
	end
	-- Wirbel im Bogen
	local center = (cf * CFrame.new(0, 10, 0)).Position
	local swirl = Props.joint(m, m, "Wirbel", center, "spin", "Z", 0, 1.6, 0)
	cyl(swirl, cf * CFrame.new(0, 10, 0) * CFrame.Angles(math.pi / 2, 0, 0), 0.3, 12.5, theme.accent, M.Neon, { Transparency = 0.35, CastShadow = false })
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2
		box(swirl, cf * CFrame.new(math.cos(a) * 3, 10 + math.sin(a) * 3, -0.2) * CFrame.Angles(0, 0, a + 0.6), Vector3.new(5, 0.6, 0.2), rgb(255, 255, 255), M.Neon, { Transparency = 0.2, CastShadow = false })
	end
	local glow = ball(m, CFrame.new(center), 1, theme.accent, M.Neon, { Transparency = 1, CastShadow = false })
	Props.light(glow, theme.accent, 24, 2)
	Props.particles(glow, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(theme.accent, rgb(255, 255, 255)),
		LightEmission = 1,
		Size = NumberSequence.new(0.8, 0),
		Lifetime = NumberRange.new(1, 2),
		Rate = 12,
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180),
	})
	Props.animate(m, "none")

	-- Startfeld vor dem Portal
	local padCf = cf * CFrame.new(0, 0, -10)
	local pad = Props.part({
		Name = "Startfeld",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 12, 12),
		CFrame = padCf * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = theme.accent,
		Material = M.Neon,
		Transparency = 0.35,
		CanCollide = false,
		CastShadow = false,
		Parent = m,
	})
	pad:SetAttribute("CourseId", courseDef.id)

	-- Schild
	local unlockText = courseDef.unlockLevel > 1 and `🔒 ab Level {courseDef.unlockLevel}` or "Frei für alle!"
	local signAnchor, signLabel = CourseBuilder.billboard(m, cf * CFrame.new(0, 22, 0), `{theme.icon} {courseDef.name}`, UDim2.fromOffset(300, 54), 2, theme.accent, 260)
	signAnchor.Name = "PortalSchild"
	local info = Instance.new("BillboardGui")
	info.Name = "Info"
	info.Size = UDim2.fromOffset(260, 60)
	info.StudsOffset = Vector3.new(0, 3, 0)
	info.MaxDistance = 90
	info.LightInfluence = 0
	info.Parent = pad
	local infoLabel = label(info, {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		Text = `{unlockText}\n{courseDef.tagline}`,
		TextStrokeTransparency = 0.3,
	})

	local preview = PREVIEW[courseDef.theme]
	if preview then
		pcall(preview, m, cf * CFrame.new(10.5, 0.8, -2) * CFrame.Angles(0, math.pi + 0.5, 0), rng)
	end

	return {
		model = m,
		pad = pad,
		position = pad.CFrame.Position,
		radius = 6.5,
		infoLabel = infoLabel,
		signLabel = signLabel,
		courseId = courseDef.id,
		baseText = unlockText,
	}
end

local function buildFountain(parent, rng)
	local m = Props.model("Brunnen", parent, CFrame.new(0, PLAZA_Y, 0))
	local stone = rgb(230, 225, 215)
	cyl(m, CFrame.new(0, PLAZA_Y + 0.9, 0), 1.8, 30, stone)
	cyl(m, CFrame.new(0, PLAZA_Y + 1.6, 0), 0.6, 27.5, rgb(60, 180, 230), M.Glass, { Transparency = 0.25 })
	cyl(m, CFrame.new(0, PLAZA_Y + 3.5, 0), 4, 4, stone)
	cyl(m, CFrame.new(0, PLAZA_Y + 5.8, 0), 1, 14, stone)
	cyl(m, CFrame.new(0, PLAZA_Y + 6.2, 0), 0.4, 12.5, rgb(60, 180, 230), M.Glass, { Transparency = 0.25 })
	cyl(m, CFrame.new(0, PLAZA_Y + 8, 0), 4, 2.4, stone)
	local spout = ball(m, CFrame.new(0, PLAZA_Y + 10, 0), 2.6, rgb(255, 215, 0), M.Metal, { Reflectance = 0.3 })
	Props.particles(spout, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(rgb(220, 245, 255)),
		Size = NumberSequence.new(0.8, 1.6),
		Transparency = NumberSequence.new(0.2, 1),
		Lifetime = NumberRange.new(1, 1.4),
		Rate = 40,
		Speed = NumberRange.new(14, 18),
		SpreadAngle = Vector2.new(22, 22),
		Acceleration = Vector3.new(0, -30, 0),
		EmissionDirection = Enum.NormalId.Top,
	})
	-- Riesiger drehender Pokal
	local trophy = Props.model("Pokal", m, CFrame.new(0, PLAZA_Y + 22, 0))
	local gold = rgb(255, 200, 40)
	local tc = CFrame.new(0, PLAZA_Y + 22, 0)
	cyl(trophy, tc * CFrame.new(0, -6.5, 0), 1.2, 6, rgb(80, 50, 30), M.Wood)
	cyl(trophy, tc * CFrame.new(0, -4.8, 0), 2.4, 1.4, gold, M.Metal, { Reflectance = 0.4 })
	Props.egg(trophy, tc * CFrame.new(0, -1.5, 0), Vector3.new(6, 6, 6), gold, M.Metal, { Reflectance = 0.4 })
	cyl(trophy, tc * CFrame.new(0, 0.6, 0), 1.4, 7, gold, M.Metal, { Reflectance = 0.4 })
	for _, s in { -1, 1 } do
		Props.rod(trophy, tc.Position + Vector3.new(s * 3, 0, 0), tc.Position + Vector3.new(s * 4.6, -2.4, 0), 0.8, gold, M.Metal)
		Props.rod(trophy, tc.Position + Vector3.new(s * 4.6, -2.4, 0), tc.Position + Vector3.new(s * 2.8, -3.6, 0), 0.8, gold, M.Metal)
	end
	local star = ball(trophy, tc * CFrame.new(0, 3, 0), 2.2, rgb(255, 255, 200), M.Neon)
	Props.light(star, rgb(255, 220, 120), 40, 2)
	Props.particles(star, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(255, 230, 120)),
		LightEmission = 1,
		Size = NumberSequence.new(1, 0),
		Lifetime = NumberRange.new(1, 2),
		Rate = 10,
		Speed = NumberRange.new(3, 6),
		SpreadAngle = Vector2.new(180, 180),
	})
	Props.animate(trophy, "spin", { Speed = 0.6, Amp = 0.8, Bob = true })
	return m
end

local function buildPlaza(parent)
	local m = Props.model("Platz", parent, CFrame.new(0, PLAZA_Y, 0))
	local colors = { rgb(240, 232, 215), rgb(225, 210, 185), rgb(240, 232, 215), rgb(120, 200, 140), rgb(240, 232, 215) }
	local radii = { 104, 98, 72, 66, 60 }
	for i, r in radii do
		Props.part({
			Name = "Platte" .. i,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.8 + i * 0.02, r * 2, r * 2),
			CFrame = CFrame.new(0, PLAZA_Y - 0.4 + i * 0.01, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Color = colors[i],
			Material = i == 4 and M.Grass or M.Pavement,
			Parent = m,
		})
	end
	-- Weg zum Spawn
	Props.part({ Name = "Weg", Size = Vector3.new(18, 0.8, 72), CFrame = CFrame.new(0, PLAZA_Y - 0.38, 136), Color = rgb(225, 210, 185), Material = M.Pavement, Parent = m })
	return m
end

function LobbyBuilder.build(courseList, parent)
	local lobby = Props.model("Lobby", parent, CFrame.new(0, PLAZA_Y, 0))
	lobby.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local rng = Random.new(2026)
	local result = { model = lobby, pads = {}, portals = {} }

	-- Insel aus Terrain
	pcall(function()
		local t = workspace.Terrain
		t:FillCylinder(CFrame.new(0, -6, 0), 16, 190, M.Sand)
		t:FillCylinder(CFrame.new(0, -5.5, 0), 15, 176, M.Grass)
		for i = 1, 16 do
			local a = i / 16 * math.pi * 2
			local r = rng:NextNumber(150, 168)
			if not (a > math.pi * 0.42 and a < math.pi * 0.58) then
				t:FillBall(Vector3.new(math.cos(a) * r, -3, math.sin(a) * r), rng:NextNumber(10, 16), M.LeafyGrass)
			end
		end
	end)

	-- Spawn: im Süden, Blick nach Norden auf Brunnen und Portale
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(14, 1, 14)
	spawn.CFrame = CFrame.new(0, PLAZA_Y - 0.3, 142)
	spawn.Color = rgb(255, 255, 255)
	spawn.Material = M.SmoothPlastic
	spawn.Transparency = 0.2
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = lobby
	local decal = Instance.new("Decal")
	decal.Texture = ""
	decal.Face = Enum.NormalId.Top
	decal.Parent = spawn
	result.spawn = spawn

	buildPlaza(lobby)
	buildFountain(lobby, rng)

	-- Willkommens-Bogen über dem Weg
	local gate = Props.model("Willkommen", lobby, CFrame.new(0, PLAZA_Y, 118))
	for _, s in { -1, 1 } do
		box(gate, CFrame.new(s * 10, PLAZA_Y + 7, 118), Vector3.new(2, 14, 2), rgb(255, 255, 255))
		Props.balloon(gate, CFrame.new(s * 10, PLAZA_Y + 10, 118), s > 0 and rgb(255, 80, 160) or rgb(80, 200, 255), rng)
	end
	local banner = box(gate, CFrame.new(0, PLAZA_Y + 14, 118), Vector3.new(22, 4.5, 0.6), rgb(30, 40, 70))
	local bannerGui = Instance.new("SurfaceGui")
	bannerGui.Face = Enum.NormalId.Back
	bannerGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	bannerGui.PixelsPerStud = 30
	bannerGui.LightInfluence = 0
	bannerGui.Parent = banner
	label(bannerGui, { Size = UDim2.fromScale(1, 1), Text = `⛳ {Config.GameName} ⛳`, TextColor3 = rgb(255, 220, 80) })

	-- Portale zu den Welten
	for i, def in courseList do
		local angle = WorldBuilder.courseAngle(i, #courseList)
		local portal = buildPortal(lobby, def, angle, rng)
		result.pads[def.id] = portal
		table.insert(result.portals, portal)
	end

	-- Team-Duell-Feld (zufälliger Kurs, zwei Teams)
	local teamCf = CFrame.lookAt(Vector3.new(-22, PLAZA_Y, 50), Vector3.new(0, PLAZA_Y, 110))
	local team = Props.model("TeamDuell", lobby, teamCf)
	local teamColors = { Config.Teams[1].Color, Config.Teams[2].Color }
	for i, s in { -1, 1 } do
		box(team, teamCf * CFrame.new(s * 3, 3, 4), Vector3.new(5, 6, 0.8), teamColors[i], M.SmoothPlastic)
	end
	local teamPad = Props.part({
		Name = "Startfeld",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 12, 12),
		CFrame = teamCf * CFrame.new(0, 0.15, -2) * CFrame.Angles(0, 0, math.pi / 2),
		Color = rgb(255, 255, 255),
		Material = M.Neon,
		Transparency = 0.35,
		CanCollide = false,
		CastShadow = false,
		Parent = team,
	})
	teamPad:SetAttribute("CourseId", "team")
	local teamInfo = Instance.new("BillboardGui")
	teamInfo.Name = "Info"
	teamInfo.Size = UDim2.fromOffset(280, 70)
	teamInfo.StudsOffset = Vector3.new(0, 7, 0)
	teamInfo.MaxDistance = 120
	teamInfo.LightInfluence = 0
	teamInfo.Parent = teamPad
	local teamLabel = label(teamInfo, { Name = "Text", Size = UDim2.fromScale(1, 1), Text = "⚔️ TEAM-DUELL\nZufälliger Kurs · ab 2 Spielern", TextStrokeTransparency = 0.3 })
	result.pads.team = { pad = teamPad, position = teamPad.CFrame.Position, radius = 6.5, infoLabel = teamLabel, courseId = "team", baseText = "⚔️ TEAM-DUELL", model = team }

	-- Pro-Shop
	local shopCf = CFrame.lookAt(Vector3.new(-40, PLAZA_Y, 138), Vector3.new(0, PLAZA_Y, 138))
	local shop = Props.model("ProShop", lobby, shopCf)
	box(shop, shopCf * CFrame.new(0, 4, 0), Vector3.new(14, 8, 8), rgb(255, 250, 240), M.SmoothPlastic)
	for i = -3, 3 do
		Props.wedge(shop, shopCf * CFrame.new(i * 2, 9, -2.5) * CFrame.Angles(0, math.pi, 0), Vector3.new(2, 2, 5), i % 2 == 0 and rgb(255, 80, 120) or rgb(255, 255, 255), M.Fabric)
	end
	box(shop, shopCf * CFrame.new(0, 1.8, -4.6), Vector3.new(12, 3.6, 1.4), rgb(160, 110, 70), M.WoodPlanks)
	local shopSign = box(shop, shopCf * CFrame.new(0, 11, -0.5), Vector3.new(12, 2.6, 0.4), rgb(30, 40, 70))
	local shopGui = Instance.new("SurfaceGui")
	shopGui.Face = Enum.NormalId.Front
	shopGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	shopGui.PixelsPerStud = 30
	shopGui.LightInfluence = 0
	shopGui.Parent = shopSign
	label(shopGui, { Size = UDim2.fromScale(1, 1), Text = "🛒 PRO-SHOP", TextColor3 = rgb(255, 220, 80) })
	for i = -1, 1 do
		ball(shop, shopCf * CFrame.new(i * 3, 4.3, -4.6), 1.2, ({ rgb(255, 80, 80), rgb(80, 200, 255), rgb(255, 220, 60) })[i + 2], M.Neon)
	end
	local shopPromptPart = box(shop, shopCf * CFrame.new(0, 3, -5.5), Vector3.new(1, 1, 1), rgb(255, 255, 255), M.SmoothPlastic, { Transparency = 1 })
	result.shopPrompt = prompt(shopPromptPart, "Shop öffnen", "Pro-Shop", "shop")
	Creatures.pinguino(shop, shopCf * CFrame.new(5, 0, -7) * CFrame.Angles(0, math.pi, 0), rng, 1.3)

	-- Tägliche Belohnung (Schatztruhe)
	local chestCf = CFrame.lookAt(Vector3.new(38, PLAZA_Y, 138), Vector3.new(0, PLAZA_Y, 138))
	local chest = Props.model("Truhe", lobby, chestCf)
	box(chest, chestCf * CFrame.new(0, 1.6, 0), Vector3.new(6, 3.2, 4), rgb(150, 95, 50), M.WoodPlanks)
	local lid = Props.joint(chest, chest, "Deckel", (chestCf * CFrame.new(0, 3.2, 2)).Position, "hinge", "X", 0.12, 2, 0)
	box(lid, chestCf * CFrame.new(0, 3.8, 0), Vector3.new(6.2, 1.2, 4.2), rgb(170, 110, 60), M.WoodPlanks)
	box(chest, chestCf * CFrame.new(0, 2.2, -2.05), Vector3.new(1, 1.2, 0.2), rgb(255, 210, 60), M.Metal)
	local coinGlow = ball(chest, chestCf * CFrame.new(0, 4.6, 0), 1.6, rgb(255, 220, 60), M.Neon, { Transparency = 0.3 })
	Props.light(coinGlow, rgb(255, 210, 80), 16, 2)
	Props.particles(coinGlow, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(255, 230, 100)),
		LightEmission = 1,
		Size = NumberSequence.new(0.8, 0),
		Lifetime = NumberRange.new(1, 1.6),
		Rate = 15,
		Speed = NumberRange.new(3, 6),
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top,
	})
	Props.animate(chest, "none")
	result.dailyPrompt = prompt(box(chest, chestCf * CFrame.new(0, 2, -2.5), Vector3.new(1, 1, 1), rgb(255, 255, 255), M.SmoothPlastic, { Transparency = 1 }), "Belohnung holen", "Tägliche Truhe", "daily")
	local chestBill = Instance.new("BillboardGui")
	chestBill.Size = UDim2.fromOffset(220, 40)
	chestBill.StudsOffset = Vector3.new(0, 6.5, 0)
	chestBill.MaxDistance = 80
	chestBill.LightInfluence = 0
	chestBill.Parent = coinGlow
	label(chestBill, { Size = UDim2.fromScale(1, 1), Text = "🎁 Tägliche Belohnung", TextStrokeTransparency = 0.3, TextColor3 = rgb(255, 230, 120) })

	-- Ranglisten neben dem Weg
	result.boards = {}
	local boardDefs = {
		{ key = "wins", title = "🏆 Meiste Siege", color = rgb(255, 200, 60), x = -20, z = 126 },
		{ key = "coins", title = "🪙 Meiste Münzen", color = rgb(120, 230, 120), x = 20, z = 126 },
		{ key = "time", title = "⏱️ Längste Spielzeit", color = rgb(120, 200, 255), x = -20, z = 156 },
		{ key = "holeInOnes", title = "⛳ Hole-in-One-Könige", color = rgb(255, 120, 200), x = 20, z = 156 },
	}
	for _, def in boardDefs do
		local cf = CFrame.lookAt(Vector3.new(def.x, PLAZA_Y + 13, def.z), Vector3.new(0, PLAZA_Y + 13, def.z + 6))
		result.boards[def.key] = buildLeaderboard(lobby, cf, def.key, def.title, def.color)
	end

	-- Bühne mit tanzenden Brainrot-Figuren (Hingucker beim ersten Betreten)
	local stageCf = CFrame.lookAt(Vector3.new(24, PLAZA_Y, 50), Vector3.new(0, PLAZA_Y, 110))
	local stage = Props.model("Bühne", lobby, stageCf)
	cyl(stage, stageCf * CFrame.new(0, 0.6, 0), 1.2, 18, rgb(60, 40, 90))
	cyl(stage, stageCf * CFrame.new(0, 1.25, 0), 0.1, 18.3, rgb(255, 80, 200), M.Neon, { CastShadow = false })
	Creatures.squalo(stage, stageCf * CFrame.new(-4, 1.3, 0), rng, 1.2)
	Creatures.brokkoli(stage, stageCf * CFrame.new(4, 1.3, 1), rng, 1.1)
	Creatures.bananito(stage, stageCf * CFrame.new(0, 1.3, 4), rng, 1)
	for _, s in { -1, 1 } do
		local spot = ball(stage, stageCf * CFrame.new(s * 9, 10, 4), 1.4, rgb(255, 255, 200), M.Neon)
		Props.light(spot, s > 0 and rgb(255, 120, 220) or rgb(120, 220, 255), 26, 3)
		box(stage, stageCf * CFrame.new(s * 9, 5, 4), Vector3.new(0.5, 10, 0.5), rgb(40, 40, 50), M.Metal)
	end
	Creatures.toasterino(stage, stageCf * CFrame.new(0, 16, 0), rng, 1, 10)

	-- Deko rund um den Platz
	for i = 1, 24 do
		local a = i / 24 * math.pi * 2
		local r = 112 + rng:NextNumber(-3, 6)
		local p = Vector3.new(math.cos(a) * r, GROUND, math.sin(a) * r)
		if p.Z < 95 or math.abs(p.X) > 50 then
			if i % 3 == 0 then
				Props.lamp(lobby, CFrame.new(p.X, PLAZA_Y - 0.4, p.Z), rgb(255, 230, 160))
			else
				Props.palm(lobby, CFrame.new(p), rng, 1.1)
			end
		end
	end
	for i = 1, 40 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(115, 150)
		local p = Vector3.new(math.cos(a) * r, GROUND, math.sin(a) * r)
		if p.Z < 100 or math.abs(p.X) > 55 then
			if i % 2 == 0 then
				Props.flowers(lobby, CFrame.new(p), rng)
			else
				Props.bush(lobby, CFrame.new(p), rng)
			end
		end
	end
	for i = 1, 10 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(30, 60)
		Props.balloon(lobby, CFrame.new(math.cos(a) * r, PLAZA_Y + 8, math.sin(a) * r), ({ rgb(255, 80, 160), rgb(80, 200, 255), rgb(255, 230, 60), rgb(120, 230, 120) })[i % 4 + 1], rng)
	end
	for _ = 1, 6 do
		Creatures.bird(lobby, CFrame.new(rng:NextNumber(-80, 80), PLAZA_Y + rng:NextNumber(30, 45), rng:NextNumber(-80, 80)), rng, "gull", rng:NextNumber(30, 70))
	end
	for _ = 1, 3 do
		Creatures.dolphin(lobby, CFrame.new(rng:NextNumber(-260, 260), 0, rng:NextNumber(200, 260)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rng)
	end
	for _ = 1, 5 do
		Props.cloud(lobby, CFrame.new(rng:NextNumber(-250, 250), rng:NextNumber(80, 120), rng:NextNumber(-250, 250)), rng)
	end

	return result
end

return LobbyBuilder
