-- Dünne Hülle um den Roblox-AnalyticsService. Die Daten erscheinen im Creator Dashboard
-- (Analytics > Funnels / Economy / Custom) und zeigen, wo Spieler aussteigen.
-- Fehler werden geschluckt, damit Analytics nie das Spiel stört.
local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}

local FUNNEL = {
	"Beigetreten",
	"Erste Runde gestartet",
	"Erste Bahn geschafft",
	"Erste Runde beendet",
	"Erster Shop-Kauf",
}
Analytics.Steps = {
	Joined = 1,
	FirstRound = 2,
	FirstHole = 3,
	FirstFinish = 4,
	FirstPurchase = 5,
}

local done = {} -- [Player] = { [step] = true }

function Analytics.funnel(player: Player, step: number)
	done[player] = done[player] or {}
	if done[player][step] then
		return
	end
	done[player][step] = true
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, FUNNEL[step])
	end)
end

function Analytics.coinsIn(player: Player, amount: number, balance: number, source: string)
	pcall(function()
		AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Source, "Coins", amount, balance, source)
	end)
end

function Analytics.coinsOut(player: Player, amount: number, balance: number, sku: string)
	pcall(function()
		AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Sink, "Coins", amount, balance, Enum.AnalyticsEconomyTransactionType.Shop.Name, sku)
	end)
end

function Analytics.courseStarted(player: Player, courseId: string, mode: string)
	pcall(function()
		AnalyticsService:LogProgressionStartEvent(player, "Kurs_" .. courseId, 1, mode)
	end)
end

function Analytics.courseCompleted(player: Player, courseId: string, mode: string)
	pcall(function()
		AnalyticsService:LogProgressionCompleteEvent(player, "Kurs_" .. courseId, 1, mode)
	end)
end

function Analytics.custom(player: Player, name: string, value: number?)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, name, value or 1)
	end)
end

function Analytics.forget(player: Player)
	done[player] = nil
end

return Analytics
