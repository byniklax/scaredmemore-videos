-- Startpunkt des Servers: Lobby bauen, Spieler laden, Welten im Hintergrund bauen, Runden starten.
local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

Players.CharacterAutoLoads = false

-- Kollisionsgruppen
-- Balls: rollen durch andere Bälle und Figuren. Obstacles: treffen nur Bälle.
PhysicsService:RegisterCollisionGroup("Balls")
PhysicsService:RegisterCollisionGroup("Characters")
PhysicsService:RegisterCollisionGroup("Obstacles")
PhysicsService:CollisionGroupSetCollidable("Balls", "Balls", false)
PhysicsService:CollisionGroupSetCollidable("Balls", "Characters", false)
PhysicsService:CollisionGroupSetCollidable("Characters", "Characters", false)
PhysicsService:CollisionGroupSetCollidable("Characters", "Obstacles", false)
PhysicsService:CollisionGroupSetCollidable("Obstacles", "Default", false)
PhysicsService:CollisionGroupSetCollidable("Obstacles", "Obstacles", false)

-- Kommunikation mit den Spielern
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(class, name)
	local r = Instance.new(class)
	r.Name = name
	r.Parent = remotes
	return r
end
local shoot = remote("RemoteEvent", "Shoot")
local aim = remote("RemoteEvent", "Aim")
local gameEvent = remote("RemoteEvent", "GameEvent")
local request = remote("RemoteFunction", "Request")
remotes.Parent = ReplicatedStorage

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CourseList = require(Shared.CourseList)
local Items = require(Shared.Items)
local Progression = require(Shared.Progression)

local Server = script.Parent
local World = Server:WaitForChild("World")
local LobbyBuilder = require(World.LobbyBuilder)
local WorldBuilder = require(World.WorldBuilder)
local Obstacles = require(World.Obstacles)
local BallService = require(Server.BallService)
local DataService = require(Server.DataService)
local Analytics = require(Server.Analytics)
local MonetizationService = require(Server.MonetizationService)
local CosmeticsService = require(Server.CosmeticsService)
local ShopService = require(Server.ShopService)
local RewardService = require(Server.RewardService)
local LeaderboardService = require(Server.LeaderboardService)
local RoundService = require(Server.RoundService)

-- Grundlicht (der Client passt Stimmung je nach Insel an)
Lighting.ClockTime = 14.5
Lighting.Brightness = 2.6
Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 160)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.6
Lighting.GlobalShadows = true
if not Lighting:FindFirstChildOfClass("Atmosphere") then
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.22
	atmosphere.Haze = 0.6
	atmosphere.Color = Color3.fromRGB(200, 230, 255)
	atmosphere.Decay = Color3.fromRGB(110, 160, 200)
	atmosphere.Parent = Lighting
end
if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
	local color = Instance.new("ColorCorrectionEffect")
	color.Saturation = 0.15
	color.Contrast = 0.05
	color.Parent = Lighting
end
if not Lighting:FindFirstChildOfClass("BloomEffect") then
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 26
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
end

local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	baseplate:Destroy()
end

-- Welt: zuerst die Lobby, damit Spieler sofort beitreten können
local worldFolder = Instance.new("Folder")
worldFolder.Name = "Welt"
worldFolder.Parent = workspace

local lobby = LobbyBuilder.build(CourseList.list, worldFolder)
Obstacles.setBallsFolder(BallService.folder)
ShopService.setCourseCount(CourseList.count())
RoundService.init(CourseList.list, lobby, gameEvent)
LeaderboardService.init(lobby.boards)

shoot.OnServerEvent:Connect(RoundService.onShoot)
aim.OnServerEvent:Connect(RoundService.onAim)

local function send(player: Player, payload)
	if player.Parent then
		gameEvent:FireClient(player, payload)
	end
end

-- Proximity-Prompts in der Lobby öffnen Menüs auf dem Client
local function hookPrompt(prompt: ProximityPrompt?, menu: string)
	if prompt then
		prompt.Triggered:Connect(function(player)
			if not RoundService.isInRound(player) then
				send(player, { t = "OpenMenu", menu = menu })
			end
		end)
	end
end
hookPrompt(lobby.shopPrompt, "shop")
hookPrompt(lobby.dailyPrompt, "daily")

-- Profil für die Oberfläche
local function profile(player: Player)
	local d = DataService.get(player)
	if not d then
		return nil
	end
	local level, rest, need = Progression.fromXp(d.xp)
	return {
		coins = d.coins,
		coinsEarned = d.coinsEarned,
		level = level,
		xp = rest,
		xpNeed = need,
		wins = d.wins,
		rounds = d.rounds,
		holes = d.holes,
		holeInOnes = d.holeInOnes,
		playtime = d.playtime,
		equipped = table.clone(d.equipped),
		tutorialDone = d.tutorialDone,
		firstJoin = d.firstJoin,
		passes = MonetizationService.passes(player),
		monetization = Config.Monetization,
		courses = RoundService.courseList(player),
		daily = RewardService.dailyStatus(player),
		gifts = RewardService.giftStatus(player),
	}
end

-- Anfragen der Oberfläche (RemoteFunction)
local requestLimit = {} -- [Player] = { t, n }
local handlers = {}

handlers.GetProfile = function(player)
	return profile(player)
end
handlers.Inventory = function(player)
	return ShopService.inventory(player)
end
handlers.Buy = function(player, itemId)
	if type(itemId) ~= "string" then
		return { ok = false }
	end
	local result = ShopService.buy(player, itemId)
	if result.ok then
		ShopService.refreshLooks(player, RoundService.ballOf(player) and RoundService.ballOf(player).part)
	end
	return result
end
handlers.Equip = function(player, itemId)
	if type(itemId) ~= "string" then
		return { ok = false }
	end
	local result = ShopService.equip(player, itemId)
	if result.ok then
		ShopService.refreshLooks(player, RoundService.ballOf(player) and RoundService.ballOf(player).part)
	end
	return result
end
handlers.ClaimDaily = function(player)
	return RewardService.claimDaily(player)
end
handlers.DailyStatus = function(player)
	return RewardService.dailyStatus(player)
end
handlers.GiftStatus = function(player)
	return RewardService.giftStatus(player)
end
handlers.ClaimGift = function(player, index)
	if type(index) ~= "number" then
		return { ok = false }
	end
	return RewardService.claimGift(player, math.floor(index))
end
handlers.PlaySolo = function(player, courseId)
	if type(courseId) ~= "string" then
		return { ok = false }
	end
	return RoundService.playSolo(player, courseId)
end
handlers.StartNow = function(player)
	return { ok = RoundService.startNow(player) }
end
handlers.LeaveRound = function(player)
	return { ok = RoundService.leave(player) }
end
handlers.GoToPortal = function(player, courseId)
	if type(courseId) ~= "string" then
		return { ok = false }
	end
	return { ok = RoundService.goToPortal(player, courseId) }
end
handlers.Courses = function(player)
	return RoundService.courseList(player)
end
handlers.TutorialDone = function(player)
	local d = DataService.get(player)
	if d and not d.tutorialDone then
		d.tutorialDone = true
		DataService.markDirty(player, "tutorial")
	end
	return { ok = true }
end

request.OnServerInvoke = function(player: Player, action, ...)
	if type(action) ~= "string" or not handlers[action] then
		return nil
	end
	-- Einfacher Schutz gegen Spam: höchstens 20 Anfragen pro Sekunde
	local t = os.clock()
	local lim = requestLimit[player]
	if not lim or t - lim.t > 1 then
		lim = { t = t, n = 0 }
		requestLimit[player] = lim
	end
	lim.n += 1
	if lim.n > 20 then
		return nil
	end
	if not DataService.isLoaded(player) and action ~= "GetProfile" then
		return { ok = false, reason = "Daten werden noch geladen …" }
	end
	local ok, result = pcall(handlers[action], player, ...)
	if not ok then
		warn(`Anfrage {action} fehlgeschlagen:`, result)
		return { ok = false, reason = "Fehler" }
	end
	return result
end

-- Änderungen am Profil an den Client schicken (Münzen, Level …)
DataService.onChanged(function(player)
	local d = DataService.get(player)
	if d then
		local level, rest, need = Progression.fromXp(d.xp)
		send(player, { t = "Profile", coins = d.coins, level = level, xp = rest, xpNeed = need, equipped = d.equipped })
	end
end)
MonetizationService.onPassesChanged(function(player)
	send(player, { t = "Passes", passes = MonetizationService.passes(player) })
	CosmeticsService.applyTitle(player.Character, player)
end)

-- Spieler
local function setCollisionGroup(instance: Instance)
	if instance:IsA("BasePart") then
		instance.CollisionGroup = "Characters"
	end
end

local function onCharacterAdded(player: Player, character: Model)
	for _, d in character:GetDescendants() do
		setCollisionGroup(d)
	end
	character.DescendantAdded:Connect(setCollisionGroup)

	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.Died:Connect(function()
			task.wait(3)
			if player.Parent then
				player:LoadCharacter()
			end
		end)
	end
	task.defer(CosmeticsService.applyTitle, character, player)
	RoundService.onCharacterAdded(player)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	player:LoadCharacter()
	Analytics.funnel(player, Analytics.Steps.Joined)

	DataService.load(player)
	MonetizationService.loadPasses(player)
	RewardService.startSession(player)
	local granted = RewardService.onJoin(player)
	CosmeticsService.applyTitle(player.Character, player)
	send(player, { t = "Welcome", granted = granted, profile = profile(player) })
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	RoundService.onPlayerRemoving(player)
	requestLimit[player] = nil
	Analytics.forget(player)
end)

-- Die zehn Welten im Hintergrund bauen; jeder fertige Kurs wird sofort spielbar
task.spawn(function()
	WorldBuilder.buildOcean()
	local built = 0
	WorldBuilder.buildCourses(CourseList.list, worldFolder, function(course)
		built += 1
		RoundService.addCourse(course)
	end)
	print(`{Config.GameName} ist bereit! {built} Kurse mit {built * 9} Bahnen gebaut.`)
	-- Alle Spieler über die fertigen Welten informieren
	for _, player in Players:GetPlayers() do
		send(player, { t = "Courses", courses = RoundService.courseList(player) })
	end
end)

-- Items wird hier geladen, damit Fehler in der Item-Liste beim Start auffallen
assert(#Items.List > 0, "Keine Items definiert")
