-- Speichert den Fortschritt jedes Spielers (DataStore).
-- In Roblox Studio funktioniert das nur mit "Enable Studio Access to API Services"
-- (Game Settings > Security). Ohne das läuft alles, wird aber nicht gespeichert.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared.Items)
local Progression = require(Shared.Progression)

local DataService = {}

local STORE_NAME = "PuttParty_v2"
local OLD_STORE_NAME = "PuttParty_v1"

local function defaults()
	return {
		version = 2,
		coins = 0,
		coinsEarned = 0,
		wins = 0,
		rounds = 0,
		holes = 0,
		holeInOnes = 0,
		xp = 0,
		playtime = 0, -- Sekunden
		owned = {},
		equipped = table.clone(Items.Defaults),
		daily = { last = 0, streak = 0 },
		completed = {},
		best = {},
		purchases = {},
		tutorialDone = false,
		welcomeGiven = false,
		groupReward = false,
		firstJoin = os.time(),
		lastJoin = os.time(),
	}
end

local function getStore(name)
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(name)
	end)
	if ok then
		return result
	end
	warn("DataStore nicht verfügbar, Fortschritt wird nicht gespeichert:", result)
	return nil
end

local store = getStore(STORE_NAME)
local oldStore = nil

local profiles = {} -- [Player] = { data, canSave, dirty, joinedAt }
local listeners = {}

local function key(player: Player)
	return "u_" .. player.UserId
end

local function retry(fn, attempts)
	local lastErr
	for i = 1, attempts or 3 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		task.wait(i)
	end
	return false, lastErr
end

local function merge(target, source)
	for k, v in source do
		if type(v) == "table" and type(target[k]) == "table" then
			merge(target[k], v)
		else
			target[k] = v
		end
	end
end

local function notify(player, what)
	for _, fn in listeners do
		task.spawn(fn, player, what)
	end
end

function DataService.onChanged(fn)
	table.insert(listeners, fn)
end

local function syncAttributes(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local d = profile.data
	local level, rest, need = Progression.fromXp(d.xp)
	player:SetAttribute("Coins", d.coins)
	player:SetAttribute("Level", level)
	player:SetAttribute("XP", rest)
	player:SetAttribute("XPNeed", need)
	player:SetAttribute("Wins", d.wins)
	player:SetAttribute("HoleInOnes", d.holeInOnes)
	player:SetAttribute("Title", d.equipped.title)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local lv = stats:FindFirstChild("Level")
		if lv then
			lv.Value = level
		end
		local c = stats:FindFirstChild("Münzen")
		if c then
			c.Value = d.coins
		end
		local w = stats:FindFirstChild("Siege")
		if w then
			w.Value = d.wins
		end
	end
end
DataService.syncAttributes = syncAttributes

function DataService.load(player: Player)
	local data = defaults()
	local canSave = false
	if store then
		local ok, result = retry(function()
			return store:GetAsync(key(player))
		end, 3)
		if ok then
			canSave = true
			if type(result) == "table" then
				merge(data, result)
			else
				-- Alte Spielstände (Version 1) übernehmen
				oldStore = oldStore or getStore(OLD_STORE_NAME)
				if oldStore then
					local okOld, old = pcall(function()
						return oldStore:GetAsync(key(player))
					end)
					if okOld and type(old) == "table" then
						data.coins = old.coins or 0
						data.coinsEarned = old.coins or 0
						data.holeInOnes = old.holeInOnes or 0
						data.rounds = old.roundsPlayed or 0
						data.wins = old.wins or 0
						data.welcomeGiven = true
					end
				end
			end
		else
			warn("Konnte Daten nicht laden (in Studio: API-Zugriff aktivieren):", result)
		end
	end
	if not player.Parent then
		return nil
	end
	data.lastJoin = os.time()
	for category, id in Items.Defaults do
		if not Items.get(data.equipped[category]) then
			data.equipped[category] = id
		end
	end

	local profile = { data = data, canSave = canSave, dirty = false, joinedAt = os.clock() }
	profiles[player] = profile

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Level", "Münzen", "Siege" } do
		local v = Instance.new("IntValue")
		v.Name = name
		v.Parent = stats
	end
	stats.Parent = player
	syncAttributes(player)
	player:SetAttribute("DataLoaded", true)
	notify(player, "loaded")
	return profile
end

function DataService.get(player: Player)
	local profile = profiles[player]
	return profile and profile.data or nil
end

function DataService.canSave(player: Player)
	local profile = profiles[player]
	return profile ~= nil and profile.canSave and store ~= nil
end

function DataService.isLoaded(player: Player)
	return profiles[player] ~= nil
end

function DataService.markDirty(player: Player, what: string?)
	local profile = profiles[player]
	if profile then
		profile.dirty = true
		syncAttributes(player)
		notify(player, what or "data")
	end
end

-- Münzen gutschreiben. earned=false für gekaufte Münzen (zählen nicht für die Rangliste)
function DataService.addCoins(player: Player, amount: number, earned: boolean?)
	local d = DataService.get(player)
	if not d or amount == 0 then
		return 0
	end
	amount = math.floor(amount)
	d.coins += amount
	if amount > 0 and earned ~= false then
		d.coinsEarned += amount
	end
	DataService.markDirty(player, "coins")
	return amount
end

function DataService.spend(player: Player, amount: number)
	local d = DataService.get(player)
	if not d or amount < 0 or d.coins < amount then
		return false
	end
	d.coins -= amount
	DataService.markDirty(player, "coins")
	return true
end

-- XP vergeben; gibt (neues Level, aufgestiegen?) zurück
function DataService.addXp(player: Player, amount: number)
	local d = DataService.get(player)
	if not d then
		return 1, false
	end
	local before = Progression.fromXp(d.xp)
	d.xp += math.floor(amount)
	local after = Progression.fromXp(d.xp)
	DataService.markDirty(player, "xp")
	return after, after > before
end

function DataService.level(player: Player)
	local d = DataService.get(player)
	return d and (Progression.fromXp(d.xp)) or 1
end

function DataService.increment(player: Player, field: string, amount: number?)
	local d = DataService.get(player)
	if not d then
		return
	end
	d[field] = (d[field] or 0) + (amount or 1)
	DataService.markDirty(player, field)
end

-- Spielzeit seit dem letzten Speichern verbuchen
local function flushPlaytime(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local now = os.clock()
	local elapsed = math.max(0, now - profile.joinedAt)
	profile.joinedAt = now
	profile.data.playtime += math.floor(elapsed)
	profile.dirty = true
end

function DataService.save(player: Player)
	local profile = profiles[player]
	if not profile then
		return false
	end
	flushPlaytime(player)
	if not profile.canSave or not profile.dirty or not store then
		return false
	end
	local snapshot = profile.data
	local ok, err = retry(function()
		store:UpdateAsync(key(player), function()
			return snapshot
		end)
	end, 3)
	if ok then
		profile.dirty = false
	else
		warn("Speichern fehlgeschlagen:", err)
	end
	return ok
end

function DataService.all()
	return profiles
end

Players.PlayerRemoving:Connect(function(player)
	DataService.save(player)
	profiles[player] = nil
end)

game:BindToClose(function()
	local pending = 0
	for player in profiles do
		pending += 1
		task.spawn(function()
			DataService.save(player)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 20 do
		task.wait(0.2)
	end
end)

task.spawn(function()
	while true do
		task.wait(90)
		for player in profiles do
			task.spawn(DataService.save, player)
		end
	end
end)

return DataService
