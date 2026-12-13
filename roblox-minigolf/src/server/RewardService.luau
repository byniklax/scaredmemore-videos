-- Belohnungen, die Spieler wiederkommen lassen: Tagesbonus mit Serie, Geschenke für Spielzeit,
-- Willkommensgeschenk und Bonus für Gruppenmitglieder.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local Analytics = require(script.Parent.Analytics)

local RewardService = {}

local sessions = {} -- [Player] = { start = os.clock(), claimed = {} }

local function today()
	return math.floor(os.time() / 86400)
end

function RewardService.startSession(player: Player)
	sessions[player] = { start = os.clock(), claimed = {} }
end

function RewardService.dailyStatus(player: Player)
	local d = DataService.get(player)
	if not d then
		return nil
	end
	local t = today()
	local available = d.daily.last < t
	local streak = d.daily.streak
	local nextStreak = (d.daily.last == t - 1) and streak + 1 or 1
	if not available then
		nextStreak = streak + 1
	end
	local rewards = Config.DailyRewards
	return {
		available = available,
		streak = streak,
		nextDay = ((nextStreak - 1) % #rewards) + 1,
		rewards = rewards,
		secondsUntil = available and 0 or (86400 - (os.time() % 86400)),
	}
end

function RewardService.claimDaily(player: Player)
	local d = DataService.get(player)
	if not d then
		return { ok = false, reason = "Daten werden noch geladen" }
	end
	local t = today()
	if d.daily.last >= t then
		return { ok = false, reason = "Heute schon abgeholt", status = RewardService.dailyStatus(player) }
	end
	local streak = (d.daily.last == t - 1) and d.daily.streak + 1 or 1
	local rewards = Config.DailyRewards
	local amount = rewards[((streak - 1) % #rewards) + 1]
	d.daily.last = t
	d.daily.streak = streak
	DataService.addCoins(player, amount)
	Analytics.coinsIn(player, amount, d.coins, "Tagesbonus")
	return { ok = true, amount = amount, streak = streak, status = RewardService.dailyStatus(player) }
end

function RewardService.giftStatus(player: Player)
	local s = sessions[player]
	if not s then
		return {}
	end
	local elapsed = os.clock() - s.start
	local list = {}
	for i, gift in Config.PlaytimeGifts do
		table.insert(list, {
			index = i,
			coins = gift.coins,
			seconds = gift.minutes * 60,
			remaining = math.max(0, gift.minutes * 60 - elapsed),
			claimed = s.claimed[i] == true,
		})
	end
	return list
end

function RewardService.claimGift(player: Player, index: number)
	local s = sessions[player]
	local gift = Config.PlaytimeGifts[index]
	if not s or not gift then
		return { ok = false }
	end
	if s.claimed[index] then
		return { ok = false, reason = "Schon abgeholt" }
	end
	if os.clock() - s.start < gift.minutes * 60 - 1 then
		return { ok = false, reason = "Noch nicht so weit" }
	end
	s.claimed[index] = true
	DataService.addCoins(player, gift.coins)
	local d = DataService.get(player)
	Analytics.coinsIn(player, gift.coins, d and d.coins or 0, "Spielzeit-Geschenk")
	return { ok = true, amount = gift.coins, gifts = RewardService.giftStatus(player) }
end

-- Einmalige Geschenke beim Beitreten
function RewardService.onJoin(player: Player)
	local d = DataService.get(player)
	if not d then
		return nil
	end
	local granted = {}
	if not d.welcomeGiven then
		d.welcomeGiven = true
		DataService.addCoins(player, Config.Coins.WelcomeGift)
		table.insert(granted, { kind = "welcome", amount = Config.Coins.WelcomeGift })
	end
	if Config.GroupId ~= 0 and not d.groupReward then
		local ok, inGroup = pcall(function()
			return player:IsInGroup(Config.GroupId)
		end)
		if ok and inGroup then
			d.groupReward = true
			DataService.addCoins(player, Config.GroupRewardCoins)
			table.insert(granted, { kind = "group", amount = Config.GroupRewardCoins })
		end
	end
	return granted
end

Players.PlayerRemoving:Connect(function(player)
	sessions[player] = nil
end)

return RewardService
