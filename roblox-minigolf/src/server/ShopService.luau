-- Shop: Gegenstände mit Münzen kaufen, ausrüsten und täglich wechselnde Angebote.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Progression = require(Shared.Progression)
local DataService = require(script.Parent.DataService)
local MonetizationService = require(script.Parent.MonetizationService)
local CosmeticsService = require(script.Parent.CosmeticsService)
local Analytics = require(script.Parent.Analytics)

local ShopService = {}

local courseCount = 10
function ShopService.setCourseCount(n)
	courseCount = n
end

local function profileView(d)
	return {
		level = (Progression.fromXp(d.xp)),
		holeInOnes = d.holeInOnes,
		wins = d.wins,
		completed = d.completed,
		coinsEarned = d.coinsEarned,
	}
end

function ShopService.featuredIds(day)
	local ids = {}
	for _, item in Items.featured(day or Items.today(), Config.ShopFeaturedCount) do
		ids[item.id] = true
	end
	return ids
end

function ShopService.priceOf(item, day)
	if not item.price or item.price <= 0 then
		return 0
	end
	if ShopService.featuredIds(day)[item.id] then
		return math.floor(item.price * (1 - Config.ShopFeaturedDiscount) / 10 + 0.5) * 10
	end
	return item.price
end

function ShopService.owns(player: Player, item)
	local d = DataService.get(player)
	if not d or not item then
		return false
	end
	if d.owned[item.id] or Items.isFree(item) then
		return true
	end
	if item.unlock then
		return Items.meetsUnlock(item, profileView(d), MonetizationService.passes(player), courseCount)
	end
	return false
end

-- Alles, was der Shop auf dem Client anzeigen muss
function ShopService.inventory(player: Player)
	local d = DataService.get(player)
	if not d then
		return nil
	end
	local owned = {}
	for _, item in Items.List do
		if ShopService.owns(player, item) then
			owned[item.id] = true
		end
	end
	local day = Items.today()
	local featured = {}
	for _, item in Items.featured(day, Config.ShopFeaturedCount) do
		table.insert(featured, { id = item.id, price = ShopService.priceOf(item, day) })
	end
	return {
		owned = owned,
		equipped = table.clone(d.equipped),
		featured = featured,
		day = day,
		secondsToNewDay = 86400 - (os.time() % 86400),
		coins = d.coins,
	}
end

function ShopService.buy(player: Player, itemId: string)
	local d = DataService.get(player)
	local item = Items.get(itemId)
	if not d or not item then
		return { ok = false, reason = "Unbekannter Gegenstand" }
	end
	if ShopService.owns(player, item) then
		return { ok = false, reason = "Hast du schon" }
	end
	if item.unlock or not item.price or item.price <= 0 then
		return { ok = false, reason = Items.unlockText(item) or "Nicht käuflich" }
	end
	local price = ShopService.priceOf(item)
	if not DataService.spend(player, price) then
		return { ok = false, reason = `Dir fehlen {price - d.coins} Münzen` }
	end
	d.owned[item.id] = true
	d.equipped[item.category] = item.id
	DataService.markDirty(player, "inventory")
	Analytics.coinsOut(player, price, d.coins, item.id)
	Analytics.funnel(player, Analytics.Steps.FirstPurchase)
	return { ok = true, coins = d.coins, equipped = item.id }
end

function ShopService.equip(player: Player, itemId: string)
	local d = DataService.get(player)
	local item = Items.get(itemId)
	if not d or not item then
		return { ok = false, reason = "Unbekannter Gegenstand" }
	end
	if not ShopService.owns(player, item) then
		return { ok = false, reason = Items.unlockText(item) or "Noch nicht gekauft" }
	end
	d.equipped[item.category] = item.id
	DataService.markDirty(player, "inventory")
	return { ok = true, equipped = item.id }
end

-- Nach dem Ausrüsten Optik aktualisieren
function ShopService.refreshLooks(player: Player, ballPart)
	CosmeticsService.refresh(player, ballPart)
end

return ShopService
