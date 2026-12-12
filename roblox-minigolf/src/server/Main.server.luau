-- Startpunkt des Servers: Welt bauen, Spieler laden, Runden starten.
local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

Players.CharacterAutoLoads = false

-- Kollisionsgruppen: Bälle gehen durch andere Bälle und durch Spielfiguren
PhysicsService:RegisterCollisionGroup("Balls")
PhysicsService:RegisterCollisionGroup("Characters")
PhysicsService:CollisionGroupSetCollidable("Balls", "Balls", false)
PhysicsService:CollisionGroupSetCollidable("Balls", "Characters", false)

-- Kommunikation mit den Spielern
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local shoot = Instance.new("RemoteEvent")
shoot.Name = "Shoot"
shoot.Parent = remotes
local gameEvent = Instance.new("RemoteEvent")
gameEvent.Name = "GameEvent"
gameEvent.Parent = remotes
remotes.Parent = ReplicatedStorage

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Tropical = require(Shared.Courses.Tropical)
local CourseBuilder = require(script.Parent.CourseBuilder)
local LobbyBuilder = require(script.Parent.LobbyBuilder)
local DataService = require(script.Parent.DataService)
local RoundService = require(script.Parent.RoundService)

-- Licht und Stimmung: sonniger Nachmittag
Lighting.ClockTime = 14.5
Lighting.Brightness = 2.6
Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 160)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.6
local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.25
atmosphere.Haze = 0.6
atmosphere.Color = Color3.fromRGB(200, 230, 255)
atmosphere.Parent = Lighting
local color = Instance.new("ColorCorrectionEffect")
color.Saturation = 0.15
color.Contrast = 0.05
color.Parent = Lighting

-- Ozean
local terrain = workspace.Terrain
terrain.WaterColor = Color3.fromRGB(30, 170, 210)
terrain.WaterTransparency = 0.6
terrain.WaterWaveSize = 0.15
terrain:FillBlock(CFrame.new(0, -10, 80), Vector3.new(1100, 20, 700), Enum.Material.Water)

-- Alte Baseplate entfernen, falls vorhanden
local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	baseplate:Destroy()
end

-- Welt bauen
local lobby = LobbyBuilder.build()
local course = CourseBuilder.buildCourse(Tropical, Vector3.new(0, Config.FloorTop, 72))
RoundService.init(course, lobby, gameEvent)

shoot.OnServerEvent:Connect(RoundService.onShoot)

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

	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Connect(function()
		task.wait(3)
		if player.Parent then
			player:LoadCharacter()
		end
	end)

	RoundService.onCharacterAdded(player)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	task.spawn(DataService.load, player)
	player:LoadCharacter()
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(RoundService.onPlayerRemoving)

print(`{Config.GameName} ist bereit! {#course.holes} Bahnen gebaut.`)
