-- Speichert Münzen und Statistiken (DataStore).
-- In Roblox Studio funktioniert das nur mit "Enable Studio Access to API Services"
-- (Game Settings > Security). Ohne das läuft alles, wird aber nicht gespeichert.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local DataService = {}

local DEFAULTS = {
	coins = 0,
	holeInOnes = 0,
	roundsPlayed = 0,
	wins = 0,
}

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("PuttParty_v1")
	end)
	if ok then
		store = result
	else
		warn("DataStore nicht verfügbar, Fortschritt wird nicht gespeichert:", result)
	end
end

local profiles = {} -- [Player] = { data = {...}, canSave = bool, dirty = bool }

local function key(player: Player)
	return "u_" .. player.UserId
end

local function updateLeaderstats(player: Player)
	local profile = profiles[player]
	local stats = player:FindFirstChild("leaderstats")
	if not profile or not stats then
		return
	end
	stats:FindFirstChild("Münzen").Value = profile.data.coins
	stats:FindFirstChild("Hole-in-One").Value = profile.data.holeInOnes
end

function DataService.load(player: Player)
	local data = table.clone(DEFAULTS)
	local canSave = false
	if store then
		local ok, result = pcall(function()
			return store:GetAsync(key(player))
		end)
		if ok then
			canSave = true
			if type(result) == "table" then
				for k, v in result do
					data[k] = v
				end
			end
		else
			warn("Konnte Daten nicht laden (in Studio: API-Zugriff aktivieren):", result)
		end
	end
	profiles[player] = { data = data, canSave = canSave, dirty = false }

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Münzen"
	coins.Parent = stats
	local hio = Instance.new("IntValue")
	hio.Name = "Hole-in-One"
	hio.Parent = stats
	stats.Parent = player
	updateLeaderstats(player)
end

function DataService.save(player: Player)
	local profile = profiles[player]
	if not profile or not profile.canSave or not profile.dirty or not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync(key(player), profile.data)
	end)
	if ok then
		profile.dirty = false
	else
		warn("Speichern fehlgeschlagen:", err)
	end
end

function DataService.add(player: Player, field: string, amount: number)
	local profile = profiles[player]
	if not profile then
		return
	end
	profile.data[field] = (profile.data[field] or 0) + amount
	profile.dirty = true
	updateLeaderstats(player)
end

function DataService.get(player: Player, field: string)
	local profile = profiles[player]
	return profile and profile.data[field] or 0
end

Players.PlayerRemoving:Connect(function(player)
	DataService.save(player)
	profiles[player] = nil
end)

game:BindToClose(function()
	for player in profiles do
		task.spawn(DataService.save, player)
	end
	task.wait(2)
end)

task.spawn(function()
	while true do
		task.wait(120)
		for player in profiles do
			task.spawn(DataService.save, player)
		end
	end
end)

return DataService
