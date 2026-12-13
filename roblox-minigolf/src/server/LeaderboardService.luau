-- Ranglisten in der Lobby (alle Server): Siege, verdiente Münzen, Spielzeit und Hole-in-Ones.
-- Ohne DataStore-Zugriff (z. B. Studio ohne API-Zugriff) zeigen sie die Spieler auf diesem Server.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local DataService = require(script.Parent.DataService)

local LeaderboardService = {}

local BOARDS = {
	wins = { store = "LB_Wins_v1", value = function(d)
		return d.wins
	end },
	coins = { store = "LB_Coins_v1", value = function(d)
		return d.coinsEarned
	end },
	time = { store = "LB_Time_v1", value = function(d)
		return math.floor(d.playtime / 60)
	end },
	holeInOnes = { store = "LB_HIO_v1", value = function(d)
		return d.holeInOnes
	end },
}

local stores = {}
local boards = {}
local nameCache = {}

local function format(key, value)
	value = math.floor(value)
	if key == "time" then
		if value >= 60 then
			return `{math.floor(value / 60)} Std {value % 60} Min`
		end
		return `{value} Min`
	end
	local s = tostring(value)
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if out:sub(1, 1) == "." then
		out = out:sub(2)
	end
	return out
end
LeaderboardService.format = format

local function nameOf(userId)
	if nameCache[userId] then
		return nameCache[userId]
	end
	local player = Players:GetPlayerByUserId(userId)
	if player then
		nameCache[userId] = player.DisplayName
		return player.DisplayName
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	name = ok and name or ("Spieler " .. userId)
	nameCache[userId] = name
	return name
end

local function render(key, entries)
	local board = boards[key]
	if not board then
		return
	end
	for i, row in board.rows do
		local e = entries[i]
		row.name.Text = e and e.name or "-"
		row.value.Text = e and format(key, e.value) or ""
	end
end

local function localEntries(key)
	local list = {}
	for player, profile in DataService.all() do
		table.insert(list, { name = player.DisplayName, value = BOARDS[key].value(profile.data) })
	end
	table.sort(list, function(a, b)
		return a.value > b.value
	end)
	return list
end

function LeaderboardService.pushPlayer(player: Player)
	local d = DataService.get(player)
	if not d then
		return
	end
	for key, def in BOARDS do
		local store = stores[key]
		if store then
			local value = math.floor(def.value(d))
			if value > 0 then
				pcall(function()
					store:SetAsync("u_" .. player.UserId, value)
				end)
			end
		end
	end
end

function LeaderboardService.refresh()
	for key in BOARDS do
		local store = stores[key]
		local entries = nil
		if store then
			local ok, pages = pcall(function()
				return store:GetSortedAsync(false, 10)
			end)
			if ok and pages then
				entries = {}
				local okPage, page = pcall(function()
					return pages:GetCurrentPage()
				end)
				if okPage then
					for _, item in page do
						local userId = tonumber(string.match(item.key, "%d+"))
						if userId then
							table.insert(entries, { name = nameOf(userId), value = item.value })
						end
					end
				end
			end
		end
		render(key, entries or localEntries(key))
	end
end

function LeaderboardService.init(boardGuis)
	boards = boardGuis or {}
	for key, def in BOARDS do
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(def.store)
		end)
		if ok then
			stores[key] = store
		end
	end
	task.spawn(function()
		task.wait(5)
		while true do
			for _, player in Players:GetPlayers() do
				LeaderboardService.pushPlayer(player)
			end
			LeaderboardService.refresh()
			task.wait(150)
		end
	end)
	Players.PlayerRemoving:Connect(LeaderboardService.pushPlayer)
end

return LeaderboardService
