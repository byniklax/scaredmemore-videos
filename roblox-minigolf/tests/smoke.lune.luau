-- Rauchtest mit Lune (https://lune-org.github.io): lädt die gebaute Place-Datei,
-- führt die Server-Module mit nachgebildeten Roblox-Diensten aus und baut Lobby und Bahnen.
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

local services = {
	RunService = { Heartbeat = signal(), RenderStepped = signal(), Stepped = signal() },
	TweenService = {
		Create = function()
			return { Play = function() end }
		end,
	},
	Players = {
		PlayerAdded = signal(),
		PlayerRemoving = signal(),
		GetPlayers = function()
			return {}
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
	},
}

-- Echte Instanz, aber mit WaitForChild (Lune kann nicht warten)
local function withWait(inst)
	return setmetatable({}, {
		__index = function(_, key)
			if key == "WaitForChild" then
				return function(_, name)
					return assert(inst:FindFirstChild(name), "Kind fehlt: " .. name)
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

local FakeRaycastParams = {
	new = function()
		return {}
	end,
}

local baseEnv = {
	game = fakeGame,
	workspace = Workspace,
	task = fakeTask,
	warn = function(...)
		print("[warn]", ...)
	end,
	Random = FakeRandom,
	RaycastParams = FakeRaycastParams,
	TweenInfo = {
		new = function()
			return {}
		end,
	},
}
for _, name in {
	"Instance", "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Enum",
	"PhysicalProperties", "ColorSequence", "NumberSequence", "BrickColor",
} do
	baseEnv[name] = (roblox :: any)[name]
end
for name, value in {
	math = math, string = string, table = table, coroutine = coroutine, utf8 = utf8,
	bit32 = bit32, pairs = pairs, ipairs = ipairs, next = next, select = select,
	type = type, typeof = typeof, tostring = tostring, tonumber = tonumber,
	setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget,
	rawset = rawset, rawequal = rawequal, error = error, assert = assert,
	pcall = pcall, xpcall = xpcall, print = print,
} do
	baseEnv[name] = value
end

-- Nachgebautes require für ModuleScripts ------------------------------------
local cache = {}
local function requireModule(inst)
	if cache[inst] ~= nil then
		return cache[inst]
	end
	assert(typeof(inst) == "Instance" and inst:IsA("ModuleScript"), "require braucht ein ModuleScript")
	local env = table.clone(baseEnv)
	env.script = inst
	env.require = requireModule
	local chunk = luau.load(inst.Source, { debugName = inst:GetFullName(), environment = env })
	local result = chunk()
	cache[inst] = result
	return result
end
baseEnv.require = requireModule

-- Tests ----------------------------------------------------------------------
local Shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local Server = game:GetService("ServerScriptService"):FindFirstChild("Server")

local function try(label, f)
	local ok, err = pcall(f)
	if ok then
		print("ok  " .. label)
	else
		fail(label .. ": " .. tostring(err))
	end
end

local Config, Tropical
try("Shared-Module laden", function()
	Config = requireModule(Shared:FindFirstChild("Config"))
	Tropical = requireModule(Shared:FindFirstChild("Courses"):FindFirstChild("Tropical"))
	requireModule(Shared:FindFirstChild("TileMap"))
end)

local course
try("Bahnen bauen", function()
	local CourseBuilder = requireModule(Server:FindFirstChild("CourseBuilder"))
	course = CourseBuilder.buildCourse(Tropical, roblox.Vector3.new(0, Config.FloorTop, 72))
end)

if course then
	for i, hole in course.holes do
		local kind = hole.tileAt(hole.cupPos)
		if kind ~= "cup" then
			fail(`Bahn {i}: Loch-Position liegt auf '{kind}'`)
		end
		if hole.tileAt(hole.teeSpawn) ~= "tee" then
			fail(`Bahn {i}: Abschlag-Position falsch`)
		end
		local parts = 0
		for _, d in hole.model:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
		print(`    Bahn {i} {hole.name}: {parts} Teile`)
	end
end

try("Lobby bauen", function()
	local LobbyBuilder = requireModule(Server:FindFirstChild("LobbyBuilder"))
	local lobby = LobbyBuilder.build()
	assert(lobby.pads.solo and lobby.pads.ffa and lobby.pads.teams, "Spielfelder fehlen")
end)

try("Ball-, Daten- und Rundenmodul laden", function()
	requireModule(Server:FindFirstChild("BallService"))
	requireModule(Server:FindFirstChild("DataService"))
	requireModule(Server:FindFirstChild("RoundService"))
end)

-- Oberfläche (Client): Lune kennt keine Events wie .Activated, daher endet Hud.init
-- dort erwartungsgemäß. Alles davor und alle Anzeigen danach werden geprüft.
local fakePlayerGui = roblox.Instance.new("PlayerGui")
services.Players.LocalPlayer = {
	UserId = 1,
	DisplayName = "Tester",
	WaitForChild = function()
		return fakePlayerGui
	end,
}
services.UserInputService = { TouchEnabled = false, MouseEnabled = true }
services.SocialService = {}

try("Oberfläche aufbauen und anzeigen", function()
	-- Lune kennt keine Bildschirmgröße: Workspace für den Client als Attrappe
	baseEnv.workspace = {
		CurrentCamera = nil,
		GetServerTimeNow = function()
			return 0
		end,
	}
	local Client = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"):FindFirstChild("Client")
	local Hud = requireModule(Client:FindFirstChild("Hud"))
	local ok, err = pcall(Hud.init)
	if not ok and not string.find(tostring(err), "Activated", 1, true) then
		error("Hud.init: " .. tostring(err))
	end
	Hud.setMode("round")
	Hud.setHole({ hole = 3, holeCount = 9, name = "Sandbank", par = 3, deadline = 0 })
	Hud.setStrokes(2)
	Hud.setPower(0.7)
	Hud.setHint(Hud.aimHint())
	Hud.toast("Birdie!", roblox.Color3.new(0, 1, 0), true)
	Hud.toast("Platsch!", nil, false)
	for i = 1, 8 do
		Hud.feed("Meldung " .. i)
	end
	local card = {
		holeIndex = 2,
		pars = { 2, 2, 3 },
		rows = {
			{ userId = 1, name = "Tester", strokes = { 2, 3 }, total = 5, toPar = 1, color = roblox.Color3.new(1, 1, 1) },
			{ userId = 2, name = "Freund", team = 2, strokes = { 1, 2 }, total = 3, toPar = -1, color = roblox.Color3.new(1, 0, 0) },
		},
		teams = {
			{ name = "Team Kokos", color = roblox.Color3.new(0.5, 0.3, 0.2), strokes = { 2, 3 }, total = 5, members = 1 },
			{ name = "Team Ananas", color = roblox.Color3.new(1, 0.8, 0.1), strokes = { 1, 2 }, total = 3, members = 1 },
		},
	}
	Hud.showScorecard(card)
	Hud.showResults({ card = card, winnerText = "Freund gewinnt!", isWinner = true, coins = 35, duration = 10 })
	Hud.setMode("lobby")
	local count = #fakePlayerGui:GetDescendants()
	assert(count > 50, "zu wenige Oberflächen-Elemente: " .. count)
	print(`    {count} Oberflächen-Elemente`)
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
