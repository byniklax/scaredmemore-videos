-- Rauchtest mit Lune (https://lune-org.github.io): lädt die gebaute Place-Datei,
-- führt Server- und Client-Module mit nachgebildeten Roblox-Diensten aus, baut Lobby und
-- alle 10 Welten, testet Kosmetik, Shop, Belohnungen und die Oberfläche.
-- Lune prüft dabei jeden Klassennamen und jede gesetzte Eigenschaft gegen die Roblox-API.
--
--   rojo build default.project.json -o PuttParty.rbxlx
--   lune run tests/smoke.lune.luau PuttParty.rbxlx

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local placePath = process.args[1] or "PuttParty.rbxlx"
local game = roblox.deserializePlace(fs.readFile(placePath))
local Workspace = game:GetService("Workspace")
local Instance, Vector3, Color3, Enum = roblox.Instance, roblox.Vector3, roblox.Color3, roblox.Enum

local errors = 0
local function fail(msg)
	errors += 1
	print("FEHLER: " .. msg)
end

-- Nachgebildete Dienste ------------------------------------------------------
local function signal()
	return {
		Connect = function()
			return { Disconnect = function() end }
		end,
		Wait = function()
			return 0
		end,
	}
end

local sent = {} -- Nachrichten an Clients
local services = {
	RunService = {
		Heartbeat = signal(),
		RenderStepped = signal(),
		Stepped = signal(),
		PreSimulation = signal(),
		BindToRenderStep = function() end,
		IsStudio = function()
			return true
		end,
	},
	TweenService = {
		Create = function()
			return { Play = function() end, Completed = signal() }
		end,
	},
	Players = {
		PlayerAdded = signal(),
		PlayerRemoving = signal(),
		GetPlayers = function()
			return {}
		end,
		GetPlayerByUserId = function()
			return nil
		end,
	},
	PhysicsService = {
		RegisterCollisionGroup = function() end,
		CollisionGroupSetCollidable = function() end,
	},
	DataStoreService = {
		GetDataStore = function()
			error("kein DataStore im Test")
		end,
		GetOrderedDataStore = function()
			error("kein DataStore im Test")
		end,
	},
	MarketplaceService = {
		PromptGamePassPurchaseFinished = signal(),
		UserOwnsGamePassAsync = function()
			return false
		end,
	},
	AnalyticsService = setmetatable({}, {
		__index = function()
			return function() end
		end,
	}),
	CollectionService = {
		GetTagged = function()
			return {}
		end,
		GetInstanceAddedSignal = function()
			return signal()
		end,
		GetInstanceRemovedSignal = function()
			return signal()
		end,
	},
	UserInputService = {
		TouchEnabled = false,
		MouseEnabled = true,
		InputBegan = signal(),
		InputEnded = signal(),
		InputChanged = signal(),
		TouchRotate = signal(),
		TouchPinch = signal(),
		GetMouseLocation = function()
			return roblox.Vector2.new(0, 0)
		end,
	},
	GuiService = {
		GetGuiInset = function()
			return roblox.Vector2.new(0, 36)
		end,
	},
	SocialService = {},
	Debris = { AddItem = function() end },
}

-- Echte Instanz, aber mit WaitForChild (Lune kann nicht warten)
local realOf = setmetatable({}, { __mode = "k" })
local function withWait(inst)
	local proxy
	proxy = setmetatable({}, {
		__index = function(_, key)
			if key == "WaitForChild" then
				return function(_, name)
					return withWait(assert(inst:FindFirstChild(name), "Kind fehlt: " .. name))
				end
			end
			local value = inst[key]
			if type(value) == "function" then
				return function(_, ...)
					return value(inst, ...)
				end
			end
			return value
		end,
	})
	realOf[proxy] = inst
	return proxy
end

local fakeGame = {
	GetService = function(_, name)
		if services[name] then
			return services[name]
		end
		local real = game:GetService(name)
		if name == "ReplicatedStorage" then
			return withWait(real)
		end
		return real
	end,
	BindToClose = function() end,
}

local threads = {}
local fakeTask = {
	spawn = function(f, ...)
		local co = coroutine.create(f)
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			fail("Fehler in task.spawn: " .. tostring(err))
		end
		table.insert(threads, co)
		return co
	end,
	wait = function()
		if coroutine.isyieldable() then
			coroutine.yield()
		end
		return 0
	end,
	delay = function() end,
	defer = function() end,
}

local FakeRandom = {}
function FakeRandom.new(seed)
	local state = seed or 1
	local function nextValue()
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
	return {
		NextNumber = function(_, a, b)
			a, b = a or 0, b or 1
			return a + (b - a) * nextValue()
		end,
		NextInteger = function(_, a, b)
			return math.floor(a + (b - a + 1) * nextValue())
		end,
	}
end

local baseEnv = {
	game = fakeGame,
	workspace = Workspace,
	task = fakeTask,
	warn = function(...)
		print("[warn]", ...)
	end,
	Random = FakeRandom,
	RaycastParams = {
		new = function()
			return {}
		end,
	},
	TweenInfo = {
		new = function()
			return {}
		end,
	},
	os = os,
	DateTime = nil,
}
for _, name in {
	"Instance", "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Enum",
	"PhysicalProperties", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence",
	"NumberSequenceKeypoint", "NumberRange", "BrickColor", "Font", "Rect",
} do
	baseEnv[name] = (roblox :: any)[name]
end
for name, value in {
	math = math, string = string, table = table, coroutine = coroutine, utf8 = utf8,
	bit32 = bit32, pairs = pairs, ipairs = ipairs, next = next, select = select,
	type = type, typeof = typeof, tostring = tostring, tonumber = tonumber,
	setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget,
	rawset = rawset, rawequal = rawequal, error = error, assert = assert,
	pcall = pcall, xpcall = xpcall, print = print, debug = debug,
} do
	baseEnv[name] = value
end

-- Nachgebautes require für ModuleScripts ------------------------------------
local cache = {}
local currentEnv = baseEnv
local function requireModule(inst)
	inst = realOf[inst] or inst
	if cache[inst] ~= nil then
		return cache[inst]
	end
	assert(typeof(inst) == "Instance" and inst:IsA("ModuleScript"), "require braucht ein ModuleScript: " .. tostring(inst))
	local env = table.clone(currentEnv)
	env.script = inst
	env.require = requireModule
	local chunk = luau.load(inst.Source, { debugName = inst:GetFullName(), environment = env })
	local result = chunk()
	cache[inst] = result
	return result
end
baseEnv.require = requireModule

local function try(label, f)
	local ok, err = pcall(f)
	if ok then
		print("ok  " .. label)
	else
		fail(label .. ": " .. tostring(err))
	end
	return ok
end

-- Module finden -----------------------------------------------------------------
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:FindFirstChild("Shared")
local Server = game:GetService("ServerScriptService"):FindFirstChild("Server")
local World = Server:FindFirstChild("World")
local Client = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"):FindFirstChild("Client")

-- Remotes wie im Server-Main
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, spec in { { "RemoteEvent", "Shoot" }, { "RemoteEvent", "Aim" }, { "RemoteEvent", "GameEvent" }, { "RemoteFunction", "Request" } } do
	local r = Instance.new(spec[1])
	r.Name = spec[2]
	r.Parent = remotes
end
remotes.Parent = ReplicatedStorage

-- Gemeinsame Module ----------------------------------------------------------------
local Config, CourseList, Items
try("Gemeinsame Module laden", function()
	Config = requireModule(Shared:FindFirstChild("Config"))
	requireModule(Shared:FindFirstChild("Themes"))
	Items = requireModule(Shared:FindFirstChild("Items"))
	requireModule(Shared:FindFirstChild("Progression"))
	requireModule(Shared:FindFirstChild("TileMap"))
	CourseList = requireModule(Shared:FindFirstChild("CourseList"))
	assert(CourseList.count() == 10, "erwartet 10 Kurse")
end)

-- Welt bauen ---------------------------------------------------------------------------
local worldFolder = Instance.new("Folder")
worldFolder.Name = "Welt"
worldFolder.Parent = Workspace

local lobby
try("Lobby bauen", function()
	local LobbyBuilder = requireModule(World:FindFirstChild("LobbyBuilder"))
	lobby = LobbyBuilder.build(CourseList.list, worldFolder)
	for _, def in CourseList.list do
		local pad = lobby.pads[def.id]
		assert(pad and pad.position and pad.infoLabel and pad.baseText, "Portal fehlt: " .. def.id)
	end
	assert(lobby.pads.team, "Team-Feld fehlt")
	assert(lobby.shopPrompt and lobby.dailyPrompt, "Prompts fehlen")
	local boards = 0
	for _, b in lobby.boards do
		assert(#b.rows == 10, "Rangliste braucht 10 Zeilen")
		boards += 1
	end
	assert(boards == 4, "erwartet 4 Ranglisten, gefunden " .. boards)
	assert(lobby.spawn and lobby.spawn:IsA("SpawnLocation"), "Spawn fehlt")
end)

local courses = {}
try("Ozean und 10 Welten bauen", function()
	local WorldBuilder = requireModule(World:FindFirstChild("WorldBuilder"))
	WorldBuilder.buildOcean()
	WorldBuilder.buildCourses(CourseList.list, worldFolder, function(course)
		table.insert(courses, course)
	end)
	assert(#courses == 10, `nur {#courses} von 10 Welten gebaut`)
end)

for _, course in courses do
	local parts = 0
	for _, d in course.island:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	assert(#course.holes == 9, course.id .. ": 9 Bahnen erwartet")
	for i, hole in course.holes do
		if hole.tileAt(hole.cupPos) ~= "cup" then
			fail(`{course.id} Bahn {i}: Loch-Position liegt auf '{tostring(hole.tileAt(hole.cupPos))}'`)
		end
		if hole.tileAt(hole.teeSpawn) ~= "tee" then
			fail(`{course.id} Bahn {i}: Abschlag-Position falsch`)
		end
		if not hole.isSolidAt(hole.teeSpawn) then
			-- Abschlag ist Boden, nicht Wand
		end
		if type(hole.startYaw) ~= "number" or hole.startYaw ~= hole.startYaw then
			fail(`{course.id} Bahn {i}: startYaw fehlt`)
		end
	end
	print(`    {course.def.name}: {parts} Teile`)
end

-- Inseln dürfen sich nicht überlappen und nicht in die Lobby ragen
do
	for i, a in courses do
		local ca = Vector3.new(a.center.X, 0, a.center.Z)
		if ca.Magnitude - Config.IslandRadius < 200 then
			fail(a.id .. ": Insel zu nah an der Lobby")
		end
		for j, b in courses do
			if j > i then
				local cb = Vector3.new(b.center.X, 0, b.center.Z)
				if (ca - cb).Magnitude < Config.IslandRadius * 2 then
					fail(`Inseln {a.id} und {b.id} überlappen`)
				end
			end
		end
	end
end

-- Animierte Deko prüfen
local animModels = {}
for _, d in Workspace:GetDescendants() do
	if d:IsA("Model") and d:HasTag("Anim") then
		table.insert(animModels, d)
	end
	if d:IsA("Model") and d:GetAttribute("Joint") ~= nil then
		local pivot = d:GetAttribute("PivotPos")
		if typeof(pivot) ~= "Vector3" then
			fail("Gelenk ohne PivotPos: " .. d:GetFullName())
		end
		local axis = d:GetAttribute("Axis")
		if axis ~= "X" and axis ~= "Y" and axis ~= "Z" then
			fail("Gelenk mit falscher Achse: " .. d:GetFullName())
		end
	end
end
print(`    {#animModels} animierte Modelle`)

-- Server-Dienste ---------------------------------------------------------------------
local S = {}
try("Server-Dienste laden", function()
	for _, name in { "Analytics", "DataService", "MonetizationService", "BallService", "CosmeticsService", "ShopService", "RewardService", "LeaderboardService", "RoundService" } do
		S[name] = requireModule(Server:FindFirstChild(name))
	end
	local Obstacles = requireModule(World:FindFirstChild("Obstacles"))
	Obstacles.setBallsFolder(S.BallService.folder)
end)

-- Echter Spieler (Instanz), damit Attribute und leaderstats funktionieren
local holder = Instance.new("Folder")
holder.Name = "Spieler"
holder.Parent = game:GetService("ReplicatedStorage")
local player = Instance.new("Player")
player.Name = "Tester"
player.UserId = 1
player.DisplayName = "Tester"
player.Parent = holder

try("Profil laden (ohne DataStore)", function()
	local profile = S.DataService.load(player)
	assert(profile, "kein Profil")
	assert(player:FindFirstChild("leaderstats"), "leaderstats fehlen")
	assert(player:GetAttribute("DataLoaded") == true, "DataLoaded fehlt")
	local granted = S.RewardService.onJoin(player)
	assert(granted and #granted >= 1, "Willkommensgeschenk fehlt")
	assert(S.DataService.get(player).coins == Config.Coins.WelcomeGift, "Willkommens-Münzen falsch")
end)

try("Tagesbonus und Geschenke", function()
	S.RewardService.startSession(player)
	local status = S.RewardService.dailyStatus(player)
	assert(status.available, "Tagesbonus sollte verfügbar sein")
	local r = S.RewardService.claimDaily(player)
	assert(r.ok and r.amount == Config.DailyRewards[1], "Tagesbonus falsch")
	local again = S.RewardService.claimDaily(player)
	assert(not again.ok, "Tagesbonus doppelt abholbar")
	local gifts = S.RewardService.giftStatus(player)
	assert(#gifts == #Config.PlaytimeGifts, "Geschenke fehlen")
	assert(not S.RewardService.claimGift(player, 1).ok, "Geschenk zu früh abholbar")
end)

try("Shop: kaufen, ausrüsten, Angebote", function()
	local d = S.DataService.get(player)
	d.coins = 100000
	local inv = S.ShopService.inventory(player)
	assert(#inv.featured == Config.ShopFeaturedCount, "Tagesangebote fehlen")
	for _, f in inv.featured do
		local item = Items.get(f.id)
		assert(f.price < item.price, "Angebot nicht billiger: " .. f.id)
	end
	local r = S.ShopService.buy(player, "ball_red")
	assert(r.ok, "Kauf fehlgeschlagen: " .. tostring(r.reason))
	assert(d.equipped.ball == "ball_red", "nicht ausgerüstet")
	assert(not S.ShopService.buy(player, "ball_red").ok, "doppelt gekauft")
	assert(not S.ShopService.buy(player, "ball_galaxy").ok, "Freischalt-Item käuflich")
	assert(not S.ShopService.equip(player, "ball_galaxy").ok, "gesperrtes Item ausrüstbar")
	local level = S.DataService.level(player)
	S.DataService.addXp(player, 100000)
	assert(S.DataService.level(player) > level, "Level steigt nicht")
	assert(S.ShopService.equip(player, "ball_galaxy").ok, "Galaxie-Ball trotz Level nicht ausrüstbar")
end)

-- Kosmetik: jeden Ball, Schweif, Schläger und Titel einmal anwenden
try("Alle Kosmetik-Gegenstände anwenden", function()
	local d = S.DataService.get(player)
	local ballPart = Instance.new("Part")
	ballPart.Shape = Enum.PartType.Ball
	ballPart.Parent = Workspace
	local char = Instance.new("Model")
	char.Name = "Tester"
	local hand = Instance.new("Part")
	hand.Name = "RightHand"
	hand.Parent = char
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Parent = char
	char.Parent = Workspace
	local counts = {}
	for _, item in Items.List do
		d.equipped[item.category] = item.id
		if item.category == "ball" or item.category == "trail" then
			S.CosmeticsService.applyBall(ballPart, player)
		elseif item.category == "club" then
			S.CosmeticsService.giveClub(char, player)
			assert(char:FindFirstChild("Schläger"), "Schläger fehlt: " .. item.id)
		elseif item.category == "title" then
			S.CosmeticsService.applyTitle(char, player)
		end
		counts[item.category] = (counts[item.category] or 0) + 1
	end
	S.CosmeticsService.removeClub(char)
	assert(not char:FindFirstChild("Schläger"), "Schläger nicht entfernt")
	for k, v in table.clone(Items.Defaults) do
		d.equipped[k] = v
	end
	local text = {}
	for k, v in counts do
		table.insert(text, `{k} {v}`)
	end
	print("    " .. table.concat(text, ", "))
end)

try("Ball auf einer Bahn erzeugen", function()
	local hole = courses[1].holes[1]
	local ball = S.BallService.create(player, hole, Color3.new(1, 1, 1), {
		onRest = function() end,
		onSunk = function() end,
		onHazard = function() end,
	})
	assert(ball.part.Parent == S.BallService.folder, "Ball nicht im Ordner")
	assert(ball:isReady(), "Ball sollte bereit sein")
	ball:moveToHole(courses[2].holes[3])
	ball:destroy()
end)

try("Runden-Dienst: Kursliste und Start", function()
	local gameEvent = {
		FireClient = function(_, _, payload)
			table.insert(sent, payload)
		end,
	}
	S.RoundService.init(CourseList.list, lobby, gameEvent)
	for _, c in courses do
		S.RoundService.addCourse(c)
	end
	local list = S.RoundService.courseList(player)
	assert(#list == 10, "Kursliste unvollständig")
	local r = S.RoundService.playSolo(player, "classic")
	assert(r.ok, "Solo-Start fehlgeschlagen: " .. tostring(r.reason))
	local gotStart = false
	for _, p in sent do
		if p.t == "RoundStart" then
			gotStart = true
		end
	end
	assert(gotStart, "RoundStart nicht gesendet")
	assert(S.RoundService.isInRound(player), "Spieler nicht in der Runde")
	assert(not S.RoundService.playSolo(player, "classic").ok, "Doppelstart möglich")
end)

try("Ranglisten-Formatierung", function()
	S.LeaderboardService.init(lobby.boards)
end)

-- Client-Module ------------------------------------------------------------------------
local fakePlayerGui = Instance.new("PlayerGui")
local playerScripts = Instance.new("Folder")
services.Players.LocalPlayer = {
	UserId = 1,
	DisplayName = "Tester",
	Name = "Tester",
	Character = nil,
	CharacterAdded = signal(),
	GetAttribute = function()
		return nil
	end,
	WaitForChild = function(_, name)
		if name == "PlayerGui" then
			return fakePlayerGui
		end
		return playerScripts
	end,
}

local clientEnv = table.clone(baseEnv)
local moved = 0
clientEnv.workspace = {
	CurrentCamera = nil,
	GetServerTimeNow = function()
		return 1000
	end,
	BulkMoveTo = function(_, parts, cframes)
		for i, p in parts do
			p.CFrame = cframes[i]
		end
		moved += #parts
	end,
	Raycast = function()
		return nil
	end,
	FindFirstChild = function()
		return nil
	end,
	WaitForChild = function()
		return Instance.new("Folder")
	end,
}
currentEnv = clientEnv

local C = {}
try("Client-Module laden", function()
	for _, name in { "UIKit", "CameraController", "ShotController", "GolferAnimator", "DecorAnimator", "Ambience", "Effects", "Hud", "Menus" } do
		C[name] = requireModule(Client:FindFirstChild(name))
	end
	-- Lune kennt keine GUI-Ereignisse
	C.UIKit.onClick = function() end
	C.UIKit.onHold = function() end
	C.UIKit.hoverEffects = function() end
end)

try("Deko-Animationen berechnen", function()
	local DecorAnimator = C.DecorAnimator
	for _, m in animModels do
		DecorAnimator.register(m)
	end
	for _, t in { 0.5, 3.2, 17.9 } do
		DecorAnimator.stepAll(t)
	end
	assert(moved > 0, "nichts bewegt")
	-- Kein Teil darf durch die Animation ins Unendliche fliegen
	for _, m in animModels do
		local base = m.WorldPivot.Position
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				local dist = (d.CFrame.Position - base).Magnitude
				if dist ~= dist or dist > 400 then
					fail(`Animation schiebt {d:GetFullName()} {dist} Studs weg`)
					break
				end
			end
		end
	end
	print(`    {moved} Teil-Bewegungen berechnet`)
end)

try("Oberfläche aufbauen und anzeigen", function()
	local Hud = C.Hud
	Hud.init()
	Hud.setProfile({ coins = 1234, level = 3, xp = 40, xpNeed = 120 })
	Hud.setBadges({ daily = true, gifts = false })
	Hud.setPadStatus({ pad = "classic", name = "Tropeninsel", count = 2, seconds = 9, text = "Start in 9s · 2 Spieler", canStart = true })
	Hud.setMode("round")
	Hud.setHole({ hole = 3, holeCount = 9, name = "Sandbank", par = 3, deadline = 0, wind = Vector3.new(3, 0, 1), icon = "🌊", courseName = "Windige Küste" })
	Hud.setStrokes(2)
	Hud.setPower(0.7)
	Hud.setHint(Hud.aimHint())
	Hud.setSpectating("Warte …")
	Hud.toast("Birdie!", Color3.new(0, 1, 0), true)
	for i = 1, 8 do
		Hud.feed("Meldung " .. i)
		Hud.toast("Meldung " .. i)
	end
	local card = {
		courseName = "Tropeninsel",
		holeIndex = 2,
		pars = { 2, 2, 3, 3, 4, 3, 2, 3, 4 },
		rows = {
			{ userId = 1, name = "Tester", strokes = { 2, 3 }, total = 5, toPar = 1, color = Color3.new(1, 1, 1) },
			{ userId = 2, name = "Freund", team = 2, strokes = { 1, 2 }, total = 3, toPar = -1, color = Color3.new(1, 0, 0) },
		},
		teams = {
			{ name = "Team Kokos", color = Color3.new(0.5, 0.3, 0.2), strokes = { 2, 3 }, total = 5, members = 1 },
			{ name = "Team Ananas", color = Color3.new(1, 0.8, 0.1), strokes = { 1, 2 }, total = 3, members = 1 },
		},
		duration = 6,
	}
	Hud.showScorecard(card)
	Hud.showResults({
		card = card,
		winnerText = "Freund gewinnt!",
		isWinner = true,
		coins = 135,
		breakdown = { { label = "Mitgespielt", amount = 15 }, { label = "Sieg", amount = 25 } },
		xp = 80,
		levelUp = true,
		newLevel = 4,
		unlockedCourses = { "Dino-Tal" },
		firstTime = true,
		courseId = "classic",
	})
	Hud.popup("Willkommen!", "Test", "OK")
	Hud.setMode("lobby")
	local count = #fakePlayerGui:GetDescendants()
	assert(count > 150, "zu wenige Oberflächen-Elemente: " .. count)
	print(`    {count} Oberflächen-Elemente`)
end)

try("Menüs aufbauen", function()
	local Menus = C.Menus
	Menus.init({ toast = function() end })
	local d = S.DataService.get(player)
	d.coins = 5000
	Menus.invoke = function(action, ...)
		if action == "Courses" then
			return S.RoundService.courseList(player)
		elseif action == "Inventory" then
			return S.ShopService.inventory(player)
		elseif action == "DailyStatus" then
			return S.RewardService.dailyStatus(player)
		elseif action == "GiftStatus" then
			return S.RewardService.giftStatus(player)
		end
		return nil
	end
	Menus.openPlay(function() end)
	for _, tab in { "featured", "ball", "trail", "club", "effect", "title", "robux" } do
		Menus.openShop(tab)
	end
	Menus.openDaily()
	Menus.openGifts()
	Menus.close()
end)

local total = 0
for _, d in Workspace:GetDescendants() do
	if d:IsA("BasePart") then
		total += 1
	end
end
print(`Teile in der Welt insgesamt: {total}`)

if errors > 0 then
	print(`{errors} Fehler`)
	process.exit(1)
end
print("Rauchtest bestanden")
