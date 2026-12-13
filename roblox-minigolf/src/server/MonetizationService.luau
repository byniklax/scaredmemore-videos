-- Robux-Einnahmen: Gamepasses (dauerhaft) und Entwicklerprodukte (Münzpakete).
-- IDs in Config.Monetization eintragen (Creator Dashboard > Monetarisierung). 0 = aus.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local Analytics = require(script.Parent.Analytics)

local MonetizationService = {}

local passCache = {} -- [Player] = { VIP = true, ... }
local passListeners = {}

local productById = {}
for key, product in Config.Monetization.Products do
	if product.id and product.id ~= 0 then
		productById[product.id] = { key = key, coins = product.coins }
	end
end

function MonetizationService.passes(player: Player)
	return passCache[player] or {}
end

function MonetizationService.has(player: Player, passKey: string)
	local p = passCache[player]
	return p ~= nil and p[passKey] == true
end

function MonetizationService.onPassesChanged(fn)
	table.insert(passListeners, fn)
end

local function setPass(player, passKey, owned)
	passCache[player] = passCache[player] or {}
	passCache[player][passKey] = owned
	player:SetAttribute("Pass_" .. passKey, owned)
	for _, fn in passListeners do
		task.spawn(fn, player)
	end
end

function MonetizationService.loadPasses(player: Player)
	passCache[player] = passCache[player] or {}
	for passKey, id in Config.Monetization.GamePasses do
		if id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
			end)
			if ok and owns then
				setPass(player, passKey, true)
			end
		end
	end
end

-- Multiplikator für verdiente Münzen
function MonetizationService.coinMultiplier(player: Player)
	return MonetizationService.has(player, "DoubleCoins") and 2 or 1
end

function MonetizationService.xpMultiplier(player: Player)
	return MonetizationService.has(player, "VIP") and 1.5 or 1
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	for passKey, id in Config.Monetization.GamePasses do
		if id == passId then
			setPass(player, passKey, true)
			Analytics.custom(player, "GamepassGekauft_" .. passKey)
		end
	end
end)

-- Kauf von Münzpaketen. Jede Quittung wird nur einmal gutgeschrieben.
MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local product = productById[receipt.ProductId]
	if not player or not product then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = DataService.get(player)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, id in data.purchases do
		if id == receipt.PurchaseId then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	DataService.addCoins(player, product.coins, false)
	table.insert(data.purchases, receipt.PurchaseId)
	while #data.purchases > 100 do
		table.remove(data.purchases, 1)
	end
	DataService.markDirty(player, "coins")
	if not DataService.save(player) and DataService.canSave(player) then
		-- Konnte nicht speichern: Roblox fragt später erneut nach
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Analytics.coinsIn(player, product.coins, data.coins, "Robux")
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

Players.PlayerRemoving:Connect(function(player)
	passCache[player] = nil
end)

return MonetizationService
