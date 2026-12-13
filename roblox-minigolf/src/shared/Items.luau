-- Alle Kosmetik-Gegenstände: Bälle, Schweife, Schläger, Einloch-Effekte und Titel.
-- price = Münzen. unlock = Freischaltung durch Level, Erfolg oder Gamepass.
local rgb = Color3.fromRGB
local M = Enum.Material

local Items = {}

Items.Rarities = {
	common = { name = "Gewöhnlich", color = rgb(190, 195, 205), order = 1 },
	rare = { name = "Selten", color = rgb(70, 160, 255), order = 2 },
	epic = { name = "Episch", color = rgb(180, 90, 255), order = 3 },
	legendary = { name = "Legendär", color = rgb(255, 190, 40), order = 4 },
	mythic = { name = "Mythisch", color = rgb(255, 70, 130), order = 5 },
}

Items.Categories = {
	{ key = "ball", name = "Bälle", icon = "⚪" },
	{ key = "trail", name = "Schweife", icon = "💫" },
	{ key = "club", name = "Schläger", icon = "🏌️" },
	{ key = "effect", name = "Einloch-Effekte", icon = "🎆" },
	{ key = "title", name = "Titel", icon = "🏷️" },
}

Items.Defaults = {
	ball = "ball_white",
	trail = "trail_none",
	club = "club_classic",
	effect = "fx_none",
	title = "title_rookie",
}

Items.List = {
	-- Bälle ---------------------------------------------------------------
	{ id = "ball_white", category = "ball", name = "Klassik", rarity = "common", price = 0, ball = { Color = rgb(255, 255, 255), Material = M.SmoothPlastic } },
	{ id = "ball_red", category = "ball", name = "Feuerrot", rarity = "common", price = 150, ball = { Color = rgb(235, 60, 60), Material = M.SmoothPlastic } },
	{ id = "ball_blue", category = "ball", name = "Ozean", rarity = "common", price = 150, ball = { Color = rgb(60, 140, 255), Material = M.SmoothPlastic } },
	{ id = "ball_green", category = "ball", name = "Limette", rarity = "common", price = 150, ball = { Color = rgb(120, 230, 70), Material = M.SmoothPlastic } },
	{ id = "ball_pink", category = "ball", name = "Bubblegum", rarity = "common", price = 200, ball = { Color = rgb(255, 130, 210), Material = M.SmoothPlastic } },
	{ id = "ball_black", category = "ball", name = "Mitternacht", rarity = "common", price = 250, ball = { Color = rgb(30, 30, 40), Material = M.SmoothPlastic } },
	{ id = "ball_wood", category = "ball", name = "Holzkugel", rarity = "rare", price = 500, ball = { Color = rgb(170, 120, 70), Material = M.Wood } },
	{ id = "ball_neon", category = "ball", name = "Neon", rarity = "rare", price = 650, ball = { Color = rgb(90, 255, 120), Material = M.Neon } },
	{ id = "ball_marble", category = "ball", name = "Marmor", rarity = "rare", price = 750, ball = { Color = rgb(235, 235, 240), Material = M.Marble } },
	{ id = "ball_glass", category = "ball", name = "Kristall", rarity = "rare", price = 900, ball = { Color = rgb(170, 230, 255), Material = M.Glass, Transparency = 0.25 } },
	{ id = "ball_squalo", category = "ball", name = "Squalo-Ball", rarity = "epic", price = 2200, ball = { Color = rgb(110, 140, 170), Material = M.SmoothPlastic, Special = "fin" } },
	{ id = "ball_eye", category = "ball", name = "Augapfel", rarity = "epic", price = 2600, ball = { Color = rgb(250, 250, 250), Material = M.SmoothPlastic, Special = "eye" } },
	{ id = "ball_ice", category = "ball", name = "Eiskugel", rarity = "epic", price = 2000, ball = { Color = rgb(170, 220, 255), Material = M.Ice, Special = "sparkle" } },
	{ id = "ball_lava", category = "ball", name = "Lavakugel", rarity = "epic", price = 2400, ball = { Color = rgb(255, 100, 20), Material = M.Neon, Special = "fire" } },
	{ id = "ball_gold", category = "ball", name = "Goldball", rarity = "legendary", price = 8000, ball = { Color = rgb(255, 200, 50), Material = M.Metal, Reflectance = 0.35 } },
	{ id = "ball_diamond", category = "ball", name = "Diamant", rarity = "legendary", price = 12000, ball = { Color = rgb(150, 240, 255), Material = M.Glass, Transparency = 0.15, Reflectance = 0.3, Special = "sparkle" } },
	{ id = "ball_rainbow", category = "ball", name = "Regenbogen", rarity = "legendary", price = 15000, ball = { Color = rgb(255, 80, 80), Material = M.Neon, Special = "rainbow" } },
	{ id = "ball_galaxy", category = "ball", name = "Galaxie", rarity = "mythic", unlock = { level = 25 }, ball = { Color = rgb(110, 50, 200), Material = M.Neon, Special = "galaxy" } },
	{ id = "ball_vip", category = "ball", name = "VIP-Gold", rarity = "mythic", unlock = { pass = "VIP" }, ball = { Color = rgb(255, 215, 0), Material = M.Neon, Special = "sparkle" } },

	-- Schweife ------------------------------------------------------------
	{ id = "trail_none", category = "trail", name = "Kein Schweif", rarity = "common", price = 0, trail = { Colors = { rgb(255, 255, 255), rgb(255, 255, 255) }, Off = true } },
	{ id = "trail_white", category = "trail", name = "Wolke", rarity = "common", price = 100, trail = { Colors = { rgb(255, 255, 255), rgb(220, 220, 220) } } },
	{ id = "trail_red", category = "trail", name = "Kirsche", rarity = "common", price = 200, trail = { Colors = { rgb(255, 70, 70), rgb(160, 20, 40) } } },
	{ id = "trail_blue", category = "trail", name = "Welle", rarity = "common", price = 200, trail = { Colors = { rgb(80, 180, 255), rgb(30, 80, 200) } } },
	{ id = "trail_green", category = "trail", name = "Kleeblatt", rarity = "common", price = 200, trail = { Colors = { rgb(120, 255, 120), rgb(30, 160, 60) } } },
	{ id = "trail_toxic", category = "trail", name = "Giftig", rarity = "rare", price = 900, trail = { Colors = { rgb(170, 255, 40), rgb(40, 200, 40) }, Light = 1 } },
	{ id = "trail_ice", category = "trail", name = "Frost", rarity = "rare", price = 900, trail = { Colors = { rgb(230, 250, 255), rgb(100, 190, 255) }, Light = 0.6 } },
	{ id = "trail_candy", category = "trail", name = "Zuckerwatte", rarity = "rare", price = 1200, trail = { Colors = { rgb(255, 150, 220), rgb(150, 220, 255) } } },
	{ id = "trail_fire", category = "trail", name = "Feuer", rarity = "epic", price = 2200, trail = { Colors = { rgb(255, 240, 80), rgb(255, 50, 10) }, Light = 1, Width = 1.4 } },
	{ id = "trail_galaxy", category = "trail", name = "Galaxie", rarity = "legendary", price = 9000, trail = { Colors = { rgb(255, 120, 255), rgb(60, 40, 200) }, Light = 1, Width = 1.5, Sparkle = true } },
	{ id = "trail_rainbow", category = "trail", name = "Regenbogen", rarity = "legendary", price = 10000, trail = { Colors = { rgb(255, 60, 60), rgb(60, 120, 255) }, Rainbow = true, Light = 0.8, Width = 1.5 } },
	{ id = "trail_gold", category = "trail", name = "Goldstaub", rarity = "mythic", unlock = { pass = "VIP" }, trail = { Colors = { rgb(255, 240, 140), rgb(255, 170, 20) }, Light = 1, Width = 1.4, Sparkle = true } },

	-- Schläger ------------------------------------------------------------
	{ id = "club_classic", category = "club", name = "Standard-Putter", rarity = "common", price = 0, club = { Style = "putter", Shaft = rgb(200, 200, 205), ShaftMaterial = M.Metal, Head = rgb(40, 40, 45), HeadMaterial = M.Metal } },
	{ id = "club_wood", category = "club", name = "Holz-Putter", rarity = "common", price = 300, club = { Style = "putter", Shaft = rgb(150, 100, 60), ShaftMaterial = M.Wood, Head = rgb(110, 70, 40), HeadMaterial = M.Wood } },
	{ id = "club_red", category = "club", name = "Rennsport", rarity = "common", price = 350, club = { Style = "putter", Shaft = rgb(30, 30, 30), ShaftMaterial = M.SmoothPlastic, Head = rgb(230, 40, 40), HeadMaterial = M.SmoothPlastic } },
	{ id = "club_bone", category = "club", name = "Dino-Knochen", rarity = "rare", price = 900, club = { Style = "bone", Shaft = rgb(240, 235, 215), ShaftMaterial = M.SmoothPlastic, Head = rgb(240, 235, 215), HeadMaterial = M.SmoothPlastic } },
	{ id = "club_icicle", category = "club", name = "Eiszapfen", rarity = "rare", price = 1000, club = { Style = "putter", Shaft = rgb(190, 230, 255), ShaftMaterial = M.Ice, Head = rgb(160, 215, 255), HeadMaterial = M.Glass } },
	{ id = "club_cactus", category = "club", name = "Kaktus", rarity = "rare", price = 1100, club = { Style = "cactus", Shaft = rgb(80, 160, 70), ShaftMaterial = M.Grass, Head = rgb(80, 160, 70), HeadMaterial = M.Grass } },
	{ id = "club_fish", category = "club", name = "Fischkeule", rarity = "rare", price = 1200, club = { Style = "fish", Shaft = rgb(150, 110, 70), ShaftMaterial = M.Wood, Head = rgb(110, 170, 220), HeadMaterial = M.SmoothPlastic } },
	{ id = "club_candycane", category = "club", name = "Zuckerstange", rarity = "epic", price = 2200, club = { Style = "candycane", Shaft = rgb(255, 255, 255), ShaftMaterial = M.SmoothPlastic, Head = rgb(230, 40, 60), HeadMaterial = M.SmoothPlastic } },
	{ id = "club_neon", category = "club", name = "Neon-Putter", rarity = "epic", price = 2500, club = { Style = "putter", Shaft = rgb(60, 255, 220), ShaftMaterial = M.Neon, Head = rgb(255, 60, 220), HeadMaterial = M.Neon } },
	{ id = "club_banana", category = "club", name = "Banane", rarity = "epic", price = 3000, club = { Style = "banana", Shaft = rgb(255, 225, 60), ShaftMaterial = M.SmoothPlastic, Head = rgb(110, 80, 40), HeadMaterial = M.SmoothPlastic } },
	{ id = "club_gold", category = "club", name = "Goldener Putter", rarity = "legendary", price = 9000, club = { Style = "putter", Shaft = rgb(255, 210, 60), ShaftMaterial = M.Metal, Head = rgb(255, 190, 30), HeadMaterial = M.Metal } },
	{ id = "club_laser", category = "club", name = "Laser-Putter", rarity = "legendary", price = 12000, club = { Style = "laser", Shaft = rgb(255, 40, 60), ShaftMaterial = M.Neon, Head = rgb(60, 60, 70), HeadMaterial = M.Metal } },
	{ id = "club_diamond", category = "club", name = "Diamant-Putter", rarity = "legendary", price = 14000, club = { Style = "putter", Shaft = rgb(150, 240, 255), ShaftMaterial = M.Glass, Head = rgb(150, 240, 255), HeadMaterial = M.Glass } },
	{ id = "club_vip", category = "club", name = "VIP-Zepter", rarity = "mythic", unlock = { pass = "VIP" }, club = { Style = "putter", Shaft = rgb(255, 215, 0), ShaftMaterial = M.Neon, Head = rgb(140, 60, 255), HeadMaterial = M.Neon } },

	-- Einloch-Effekte -------------------------------------------------------
	{ id = "fx_none", category = "effect", name = "Standard", rarity = "common", price = 0, effect = { Style = "sparkle", Colors = { rgb(255, 255, 255) } } },
	{ id = "fx_confetti", category = "effect", name = "Konfetti", rarity = "common", price = 500, effect = { Style = "confetti", Colors = { rgb(255, 80, 80), rgb(80, 170, 255), rgb(255, 220, 60), rgb(100, 230, 120) } } },
	{ id = "fx_hearts", category = "effect", name = "Herzchen", rarity = "rare", price = 1000, effect = { Style = "sparkle", Colors = { rgb(255, 90, 160), rgb(255, 160, 200) } } },
	{ id = "fx_snow", category = "effect", name = "Schneesturm", rarity = "rare", price = 1200, effect = { Style = "sparkle", Colors = { rgb(255, 255, 255), rgb(170, 220, 255) } } },
	{ id = "fx_coins", category = "effect", name = "Goldregen", rarity = "rare", price = 1500, effect = { Style = "confetti", Colors = { rgb(255, 215, 60), rgb(255, 170, 30) } } },
	{ id = "fx_fireworks", category = "effect", name = "Feuerwerk", rarity = "epic", price = 2500, effect = { Style = "fireworks", Colors = { rgb(255, 80, 80), rgb(255, 220, 60), rgb(80, 170, 255) } } },
	{ id = "fx_lightning", category = "effect", name = "Blitz", rarity = "epic", price = 3000, effect = { Style = "lightning", Colors = { rgb(150, 220, 255), rgb(255, 255, 255) } } },
	{ id = "fx_rainbow", category = "effect", name = "Regenbogen-Explosion", rarity = "legendary", price = 8000, effect = { Style = "fireworks", Colors = { rgb(255, 60, 60), rgb(255, 160, 40), rgb(255, 240, 60), rgb(60, 220, 90), rgb(60, 140, 255), rgb(170, 80, 255) } } },

	-- Titel ---------------------------------------------------------------
	{ id = "title_rookie", category = "title", name = "Anfänger", rarity = "common", price = 0, title = { Text = "Anfänger", Color = rgb(220, 220, 220) } },
	{ id = "title_fun", category = "title", name = "Spaßvogel", rarity = "common", price = 400, title = { Text = "Spaßvogel", Color = rgb(255, 200, 80) } },
	{ id = "title_putter", category = "title", name = "Putt-Profi", rarity = "rare", unlock = { level = 5 }, title = { Text = "Putt-Profi", Color = rgb(90, 200, 255) } },
	{ id = "title_ace", category = "title", name = "Hole-in-One-Held", rarity = "epic", unlock = { holeInOnes = 1 }, title = { Text = "Hole-in-One-Held", Color = rgb(255, 215, 60) } },
	{ id = "title_champ", category = "title", name = "Champion", rarity = "epic", unlock = { wins = 10 }, title = { Text = "Champion", Color = rgb(255, 120, 60) } },
	{ id = "title_brainrot", category = "title", name = "Brainrot-König", rarity = "epic", unlock = { course = "brainrot" }, title = { Text = "Brainrot-König", Color = rgb(255, 80, 200) } },
	{ id = "title_dino", category = "title", name = "Dino-Bändiger", rarity = "epic", unlock = { course = "dino" }, title = { Text = "Dino-Bändiger", Color = rgb(140, 210, 70) } },
	{ id = "title_rich", category = "title", name = "Münz-Magnat", rarity = "legendary", unlock = { coinsEarned = 50000 }, title = { Text = "Münz-Magnat", Color = rgb(255, 200, 40) } },
	{ id = "title_legend", category = "title", name = "Golf-Legende", rarity = "legendary", unlock = { level = 20 }, title = { Text = "Golf-Legende", Color = rgb(255, 170, 40) } },
	{ id = "title_explorer", category = "title", name = "Weltenbummler", rarity = "mythic", unlock = { allCourses = true }, title = { Text = "Weltenbummler", Color = rgb(120, 255, 220) } },
	{ id = "title_vip", category = "title", name = "VIP", rarity = "mythic", unlock = { pass = "VIP" }, title = { Text = "⭐ VIP", Color = rgb(255, 215, 0) } },
}

Items.ById = {}
for _, item in Items.List do
	assert(Items.ById[item.id] == nil, "Doppelte Item-ID: " .. item.id)
	Items.ById[item.id] = item
end

function Items.get(id: string?)
	return id and Items.ById[id] or nil
end

function Items.isFree(item)
	return item.price == 0 and item.unlock == nil
end

-- Beschreibt, wie man einen Gegenstand bekommt (für die Shop-Anzeige)
function Items.unlockText(item)
	local u = item.unlock
	if not u then
		return nil
	end
	if u.level then
		return `Ab Level {u.level}`
	elseif u.pass then
		return "VIP-Gamepass"
	elseif u.holeInOnes then
		return "Schaffe ein Hole-in-One"
	elseif u.wins then
		return `Gewinne {u.wins} Runden`
	elseif u.course then
		return "Schaffe den Kurs"
	elseif u.coinsEarned then
		return `Verdiene {u.coinsEarned} Münzen`
	elseif u.allCourses then
		return "Schaffe alle 10 Kurse"
	end
	return "Freischaltbar"
end

-- Erfüllt ein Profil die Freischalt-Bedingung? passes = { VIP = true, ... }
function Items.meetsUnlock(item, profile, passes, courseCount: number?)
	local u = item.unlock
	if not u then
		return false
	end
	if u.level then
		return (profile.level or 1) >= u.level
	elseif u.pass then
		return passes and passes[u.pass] == true
	elseif u.holeInOnes then
		return (profile.holeInOnes or 0) >= u.holeInOnes
	elseif u.wins then
		return (profile.wins or 0) >= u.wins
	elseif u.course then
		return profile.completed and profile.completed[u.course] == true
	elseif u.coinsEarned then
		return (profile.coinsEarned or 0) >= u.coinsEarned
	elseif u.allCourses then
		local n = 0
		for _ in profile.completed or {} do
			n += 1
		end
		return n >= (courseCount or 10)
	end
	return false
end

-- Tagesangebote: jeden Tag (UTC) andere Gegenstände mit Rabatt, für alle Server gleich
function Items.featured(day: number, count: number)
	local pool = {}
	for _, item in Items.List do
		if item.price and item.price > 0 and item.category ~= "title" then
			table.insert(pool, item)
		end
	end
	table.sort(pool, function(a, b)
		return a.id < b.id
	end)
	local rng = Random.new(day * 7919 + 17)
	local chosen = {}
	for _ = 1, math.min(count, #pool) do
		local index = rng:NextInteger(1, #pool)
		table.insert(chosen, pool[index])
		table.remove(pool, index)
	end
	return chosen
end

function Items.today()
	return math.floor(os.time() / 86400)
end

return Items
