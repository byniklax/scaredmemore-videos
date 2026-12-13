-- Welche Deko und welche Figuren auf welcher Welt stehen.
-- Jede Funktion bekommt (parent, cf, rng) und baut etwas am Boden bei cf.
local Props = require(script.Parent.Props)
local Creatures = require(script.Parent.Creatures)

local rgb = Color3.fromRGB
local M = Enum.Material

local ThemeDecor = {}

local function scale(fn, s)
	return function(parent, cf, rng)
		return fn(parent, cf, rng, s)
	end
end

local tropicalBush = function(parent, cf, rng)
	return Props.bush(parent, cf, rng, rgb(60, 160, 70))
end

ThemeDecor.classic = {
	scatter = {
		{ Props.palm, 5 },
		{ tropicalBush, 4 },
		{ Props.flowers, 4 },
		{ Props.umbrella, 1 },
		{ function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(150, 145, 135))
		end, 2 },
	},
	small = { tropicalBush, Props.flowers },
	creatures = { { Creatures.flamingo, 6 }, { Creatures.crab, 3 } },
	flyers = { { function(p, cf, rng)
		return Creatures.bird(p, cf, rng, "parrot")
	end, 4, 30 } },
	sea = { { Props.sailboat, 2 }, { Props.buoy, 4 }, { Creatures.dolphin, 2 } },
	lamp = rgb(255, 230, 160),
}

ThemeDecor.coast = {
	scatter = {
		{ Props.umbrella, 3 },
		{ function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(140, 140, 145))
		end, 4 },
		{ Props.palm, 2 },
		{ Props.barrel, 2 },
		{ Props.crate, 2 },
		{ function(p, cf, rng)
			return Props.bush(p, cf, rng, rgb(110, 170, 90))
		end, 3 },
	},
	small = {
		function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(150, 150, 155), nil, 0.5)
		end,
		Props.flowers,
	},
	creatures = { { Creatures.crab, 8 } },
	flyers = { { function(p, cf, rng)
		return Creatures.bird(p, cf, rng, "gull")
	end, 10, 26 } },
	sea = { { Props.sailboat, 5 }, { Props.buoy, 8 }, { Creatures.dolphin, 5 } },
	lamp = rgb(255, 240, 200),
}

ThemeDecor.dino = {
	scatter = {
		{ function(p, cf, rng)
			return Props.roundTree(p, cf, rng, rgb(60, 140, 50), 1.3)
		end, 4 },
		{ Props.palm, 3 },
		{ function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(120, 105, 90), nil, 1.4)
		end, 4 },
		{ function(p, cf, rng)
			return Props.bush(p, cf, rng, rgb(70, 130, 50), 1.4)
		end, 4 },
		{ function(p, cf, rng)
			return Props.mushroom(p, cf, rng, rgb(230, 120, 40))
		end, 1 },
	},
	small = {
		function(p, cf, rng)
			return Props.bush(p, cf, rng, rgb(70, 130, 50), 0.6)
		end,
		function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(120, 105, 90), nil, 0.5)
		end,
	},
	creatures = {
		{ Creatures.trex, 3 },
		{ Creatures.triceratops, 4 },
		{ scale(Creatures.brachio, 1), 2 },
		{ Creatures.dinoNest, 3 },
	},
	flyers = { { function(p, cf, rng)
		return Creatures.bird(p, cf, rng, "ptero", rng:NextNumber(30, 60))
	end, 5, 40 } },
	sea = { { Props.buoy, 2 } },
	lamp = rgb(255, 200, 120),
}

local brainrotStanding = {
	Creatures.squalo,
	Creatures.bananito,
	Creatures.cappuccino,
	Creatures.brokkoli,
	Creatures.pinguino,
}

ThemeDecor.brainrot = {
	scatter = {
		{ function(p, cf, rng)
			return Props.balloon(p, cf, ({ rgb(255, 80, 160), rgb(80, 200, 255), rgb(255, 230, 60) })[rng:NextInteger(1, 3)], rng)
		end, 3 },
		{ function(p, cf, rng)
			return Props.mushroom(p, cf, rng, ({ rgb(255, 80, 200), rgb(120, 230, 255), rgb(255, 240, 80) })[rng:NextInteger(1, 3)], 1.4)
		end, 3 },
		{ function(p, cf, rng)
			return Props.bush(p, cf, rng, rgb(255, 120, 220))
		end, 3 },
		{ Props.palm, 2 },
		{ function(p, cf, rng)
			return Props.crystal(p, cf, rng, rgb(255, 90, 230))
		end, 1 },
	},
	small = {
		function(p, cf, rng)
			return Props.bush(p, cf, rng, rgb(255, 120, 220), 0.6)
		end,
		Props.flowers,
	},
	creatures = {
		{ function(p, cf, rng)
			return brainrotStanding[rng:NextInteger(1, #brainrotStanding)](p, cf, rng, rng:NextNumber(1, 1.6))
		end, 12 },
	},
	flyers = {
		{ function(p, cf, rng)
			return Creatures.toasterino(p, cf, rng, 1.2)
		end, 4, 22 },
		{ function(p, cf, rng)
			return Creatures.gurkino(p, cf, rng, 1)
		end, 4, 28 },
	},
	sea = { { Props.buoy, 3 } },
	lamp = rgb(255, 120, 230),
}

ThemeDecor.candy = {
	scatter = {
		{ Props.lollipop, 4 },
		{ Props.candyCane, 3 },
		{ Props.gumdrop, 4 },
		{ Props.donut, 2 },
		{ function(p, cf, rng)
			return Props.mushroom(p, cf, rng, rgb(255, 120, 180), 1.3)
		end, 2 },
	},
	small = {
		function(p, cf, rng)
			return Props.gumdrop(p, cf, rng, 0.6)
		end,
		function(p, cf, rng)
			return Props.candyCane(p, cf, rng, 0.5)
		end,
	},
	creatures = { { Creatures.gummyBear, 10 } },
	flyers = { { function(p, cf, rng)
		return Props.balloon(p, cf, ({ rgb(255, 120, 200), rgb(140, 220, 255), rgb(255, 240, 120) })[rng:NextInteger(1, 3)], rng)
	end, 6, 18 } },
	sea = { { Props.buoy, 3 } },
	lamp = rgb(255, 170, 220),
}

ThemeDecor.winter = {
	scatter = {
		{ function(p, cf, rng)
			return Props.pine(p, cf, rng, true, 1.2)
		end, 6 },
		{ Props.snowPile, 3 },
		{ Props.iceSpike, 2 },
		{ Props.present, 2 },
		{ function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(160, 170, 185))
		end, 2 },
	},
	small = {
		Props.snowPile,
		Props.present,
	},
	creatures = { { Creatures.snowman, 4 }, { Creatures.penguin, 10 } },
	flyers = {},
	sea = { { Props.iceSpike, 6 } },
	lamp = rgb(200, 230, 255),
}

ThemeDecor.western = {
	scatter = {
		{ Props.cactus, 6 },
		{ function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(190, 120, 75), M.Sandstone, 1.3)
		end, 4 },
		{ Props.haybale, 2 },
		{ Props.barrel, 2 },
		{ Props.skull, 1 },
		{ Props.deadTree, 1 },
	},
	small = {
		function(p, cf, rng)
			return Props.cactus(p, cf, rng, 0.5)
		end,
		function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(190, 120, 75), M.Sandstone, 0.5)
		end,
	},
	creatures = { { Creatures.cow, 4 }, { Creatures.tumbleweed, 4 }, { Creatures.coolCactus, 3 } },
	flyers = { { function(p, cf, rng)
		return Creatures.bird(p, cf, rng, "vulture")
	end, 4, 34 } },
	sea = { { Props.buoy, 2 } },
	lamp = rgb(255, 200, 120),
}

ThemeDecor.space = {
	scatter = {
		{ Props.moonRock, 5 },
		{ function(p, cf, rng)
			return Props.crystal(p, cf, rng, ({ rgb(120, 220, 255), rgb(200, 120, 255) })[rng:NextInteger(1, 2)])
		end, 4 },
		{ Props.antenna, 2 },
		{ Props.crate, 1 },
	},
	small = {
		function(p, cf, rng)
			return Props.crystal(p, cf, rng, rgb(120, 220, 255), 0.5)
		end,
		function(p, cf, rng)
			return Props.moonRock(p, cf, rng, 0.5)
		end,
	},
	creatures = { { Creatures.alien, 6 }, { Creatures.astronaut, 4 } },
	flyers = { { function(p, cf, rng)
		return Creatures.ufo(p, cf, rng)
	end, 3, 40 } },
	sea = {},
	lamp = rgb(140, 220, 255),
}

ThemeDecor.haunted = {
	scatter = {
		{ Props.deadTree, 5 },
		{ Props.gravestone, 6 },
		{ Props.pumpkin, 3 },
		{ Props.torch, 2 },
		{ function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(80, 80, 90))
		end, 2 },
	},
	small = {
		Props.gravestone,
		function(p, cf, rng)
			return Props.pumpkin(p, cf, rng, 0.6)
		end,
	},
	creatures = { { Creatures.ghost, 8 }, { Creatures.pumpkinHead, 4 } },
	flyers = { { function(p, cf, rng)
		return Creatures.bird(p, cf, rng, "bat", rng:NextNumber(10, 30))
	end, 10, 20 } },
	sea = {},
	lamp = rgb(170, 255, 140),
}

ThemeDecor.volcano = {
	scatter = {
		{ function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(50, 45, 45), M.Basalt, 1.4)
		end, 5 },
		{ Props.lavaVent, 3 },
		{ function(p, cf, rng)
			return Props.crystal(p, cf, rng, rgb(255, 80, 40))
		end, 3 },
		{ Props.deadTree, 2 },
	},
	small = {
		function(p, cf, rng)
			return Props.rock(p, cf, rng, rgb(50, 45, 45), M.Basalt, 0.5)
		end,
		function(p, cf, rng)
			return Props.crystal(p, cf, rng, rgb(255, 80, 40), 0.5)
		end,
	},
	creatures = { { Creatures.lavaBlob, 10 } },
	flyers = { { function(p, cf, rng)
		return Creatures.bird(p, cf, rng, "bat")
	end, 4, 30 } },
	sea = {},
	lamp = rgb(255, 140, 60),
}

function ThemeDecor.get(key)
	return ThemeDecor[key] or ThemeDecor.classic
end

function ThemeDecor.pick(list, rng)
	local total = 0
	for _, entry in list do
		total += entry[2]
	end
	local roll = rng:NextNumber(0, total)
	for _, entry in list do
		roll -= entry[2]
		if roll <= 0 then
			return entry[1]
		end
	end
	return list[#list][1]
end

return ThemeDecor
