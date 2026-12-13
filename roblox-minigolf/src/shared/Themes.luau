-- Aussehen der 10 Welten: Farben, Materialien, Licht, Wetter und Texte.
-- Server (Bahnen bauen) und Client (Licht, Wetter, Menüs) nutzen diese Tabelle.
local rgb = Color3.fromRGB
local M = Enum.Material

local Themes = {}

Themes.classic = {
	icon = "🏝️",
	accent = rgb(80, 210, 120),
	floor = { A = rgb(96, 192, 82), B = rgb(84, 176, 72), Material = M.Grass },
	wall = { A = rgb(150, 98, 58), B = rgb(170, 115, 70), Material = M.WoodPlanks },
	sand = { Color = rgb(238, 214, 150), Material = M.Sand },
	mud = { Color = rgb(110, 80, 50), Material = M.Mud },
	ice = { Color = rgb(190, 230, 255), Material = M.Ice },
	island = { Color = rgb(246, 226, 170), Material = M.Sand },
	hazard = { Color = rgb(45, 150, 235), Material = M.Glass, Transparency = 0.25, Text = "Platsch! Wasser: +1 Schlag" },
	chasm = { Color = rgb(35, 40, 55), Text = "Abgestürzt! +1 Schlag" },
	boost = rgb(255, 196, 40),
	arrow = rgb(255, 120, 20),
	jump = rgb(175, 90, 255),
	bumper = rgb(255, 70, 120),
	obstacle = { Spinner = rgb(245, 245, 245), Slider = rgb(90, 200, 255), Gate = rgb(230, 80, 80), Pendulum = rgb(120, 80, 50) },
	terrain = { Ground = M.Grass, Shore = M.Sand, Hill = M.LeafyGrass },
	weather = "leaves",
	lighting = {
		ClockTime = 14.5, Brightness = 2.6, Ambient = rgb(70, 70, 80), OutdoorAmbient = rgb(150, 150, 160),
		FogColor = rgb(200, 230, 255), FogEnd = 100000,
		Atmosphere = { Density = 0.28, Haze = 0.8, Color = rgb(200, 230, 255), Decay = rgb(120, 160, 200), Glare = 0.2 },
		Tint = rgb(255, 255, 255), Saturation = 0.15, Contrast = 0.05,
	},
}

Themes.coast = {
	icon = "🌊",
	accent = rgb(80, 190, 255),
	floor = { A = rgb(120, 200, 110), B = rgb(105, 185, 98), Material = M.Grass },
	wall = { A = rgb(245, 245, 245), B = rgb(60, 120, 200), Material = M.WoodPlanks },
	sand = { Color = rgb(240, 222, 170), Material = M.Sand },
	mud = { Color = rgb(110, 90, 60), Material = M.Mud },
	ice = { Color = rgb(190, 230, 255), Material = M.Ice },
	island = { Color = rgb(240, 225, 180), Material = M.Sand },
	hazard = { Color = rgb(30, 130, 210), Material = M.Glass, Transparency = 0.2, Text = "Ab ins Meer! +1 Schlag" },
	chasm = { Color = rgb(30, 45, 70), Text = "Über Bord! +1 Schlag" },
	boost = rgb(255, 220, 80),
	arrow = rgb(255, 140, 40),
	jump = rgb(80, 200, 255),
	bumper = rgb(255, 110, 80),
	obstacle = { Spinner = rgb(240, 240, 240), Slider = rgb(200, 60, 60), Gate = rgb(60, 120, 200), Pendulum = rgb(80, 60, 40) },
	terrain = { Ground = M.Grass, Shore = M.Sand, Hill = M.Rock },
	weather = "wind",
	lighting = {
		ClockTime = 15.5, Brightness = 3, Ambient = rgb(80, 90, 110), OutdoorAmbient = rgb(160, 170, 190),
		FogColor = rgb(200, 225, 245), FogEnd = 100000,
		Atmosphere = { Density = 0.33, Haze = 1.2, Color = rgb(210, 235, 255), Decay = rgb(140, 180, 220), Glare = 0.4 },
		Tint = rgb(245, 250, 255), Saturation = 0.1, Contrast = 0.08,
	},
}

Themes.dino = {
	icon = "🦖",
	accent = rgb(140, 200, 60),
	floor = { A = rgb(90, 160, 60), B = rgb(78, 145, 52), Material = M.LeafyGrass },
	wall = { A = rgb(120, 110, 100), B = rgb(105, 95, 85), Material = M.Slate },
	sand = { Color = rgb(200, 180, 130), Material = M.Sand },
	mud = { Color = rgb(95, 70, 45), Material = M.Mud },
	ice = { Color = rgb(190, 230, 255), Material = M.Ice },
	island = { Color = rgb(120, 95, 65), Material = M.Ground },
	hazard = { Color = rgb(40, 30, 25), Material = M.Mud, Transparency = 0, Text = "Teergrube! +1 Schlag" },
	chasm = { Color = rgb(40, 30, 25), Text = "In die Schlucht! +1 Schlag" },
	boost = rgb(240, 200, 60),
	arrow = rgb(200, 90, 30),
	jump = rgb(255, 150, 40),
	bumper = rgb(130, 120, 110),
	obstacle = { Spinner = rgb(240, 235, 220), Slider = rgb(110, 150, 90), Gate = rgb(245, 240, 225), Pendulum = rgb(90, 130, 70) },
	terrain = { Ground = M.LeafyGrass, Shore = M.Mud, Hill = M.Rock },
	weather = "leaves",
	lighting = {
		ClockTime = 16, Brightness = 2.3, Ambient = rgb(70, 80, 60), OutdoorAmbient = rgb(140, 150, 120),
		FogColor = rgb(190, 210, 170), FogEnd = 100000,
		Atmosphere = { Density = 0.4, Haze = 1.6, Color = rgb(210, 225, 180), Decay = rgb(150, 160, 110), Glare = 0.1 },
		Tint = rgb(255, 250, 235), Saturation = 0.2, Contrast = 0.08,
	},
}

Themes.brainrot = {
	icon = "🦈",
	accent = rgb(255, 80, 200),
	floor = { A = rgb(120, 230, 255), B = rgb(255, 150, 230), Material = M.SmoothPlastic },
	wall = { A = rgb(255, 230, 60), B = rgb(140, 90, 255), Material = M.SmoothPlastic },
	sand = { Color = rgb(255, 200, 120), Material = M.Sand },
	mud = { Color = rgb(150, 100, 70), Material = M.Mud },
	ice = { Color = rgb(200, 240, 255), Material = M.Ice },
	island = { Color = rgb(255, 120, 200), Material = M.SmoothPlastic },
	hazard = { Color = rgb(110, 255, 80), Material = M.Neon, Transparency = 0.15, Text = "Glibber-Schleim! +1 Schlag" },
	chasm = { Color = rgb(60, 20, 90), Text = "Ins Brainrot-Loch! +1 Schlag" },
	boost = rgb(255, 240, 60),
	arrow = rgb(255, 60, 160),
	jump = rgb(80, 255, 200),
	bumper = rgb(255, 60, 120),
	obstacle = { Spinner = rgb(120, 150, 180), Slider = rgb(200, 200, 210), Gate = rgb(90, 200, 70), Pendulum = rgb(250, 250, 250) },
	terrain = { Ground = M.Grass, Shore = M.Sand, Hill = M.LeafyGrass },
	weather = "sparkles",
	lighting = {
		ClockTime = 13, Brightness = 3, Ambient = rgb(110, 90, 130), OutdoorAmbient = rgb(190, 160, 210),
		FogColor = rgb(255, 210, 250), FogEnd = 100000,
		Atmosphere = { Density = 0.3, Haze = 1, Color = rgb(255, 200, 250), Decay = rgb(200, 120, 255), Glare = 0.5 },
		Tint = rgb(255, 245, 255), Saturation = 0.45, Contrast = 0.1,
	},
}

Themes.candy = {
	icon = "🍭",
	accent = rgb(255, 130, 200),
	floor = { A = rgb(255, 190, 220), B = rgb(255, 175, 210), Material = M.SmoothPlastic },
	wall = { A = rgb(255, 255, 255), B = rgb(235, 50, 80), Material = M.SmoothPlastic },
	sand = { Color = rgb(200, 240, 255), Material = M.Fabric }, -- Zuckerwatte
	mud = { Color = rgb(120, 70, 40), Material = M.SmoothPlastic },
	ice = { Color = rgb(255, 240, 250), Material = M.Glass }, -- Zuckerguss
	island = { Color = rgb(250, 240, 200), Material = M.Sand },
	hazard = { Color = rgb(110, 60, 30), Material = M.SmoothPlastic, Transparency = 0, Text = "Schokofluss! +1 Schlag" },
	chasm = { Color = rgb(255, 120, 170), Text = "Im Zuckerloch! +1 Schlag" },
	boost = rgb(120, 255, 200),
	arrow = rgb(255, 60, 160),
	jump = rgb(255, 220, 60),
	bumper = rgb(255, 80, 120),
	obstacle = { Spinner = rgb(255, 255, 255), Slider = rgb(240, 160, 90), Gate = rgb(120, 220, 80), Pendulum = rgb(255, 80, 160) },
	terrain = { Ground = M.Grass, Shore = M.Sand, Hill = M.Salt },
	weather = "sparkles",
	lighting = {
		ClockTime = 14, Brightness = 2.8, Ambient = rgb(120, 90, 110), OutdoorAmbient = rgb(200, 170, 190),
		FogColor = rgb(255, 220, 240), FogEnd = 100000,
		Atmosphere = { Density = 0.3, Haze = 1.2, Color = rgb(255, 215, 235), Decay = rgb(255, 150, 200), Glare = 0.3 },
		Tint = rgb(255, 240, 248), Saturation = 0.3, Contrast = 0.05,
	},
}

Themes.winter = {
	icon = "⛄",
	accent = rgb(150, 220, 255),
	floor = { A = rgb(230, 240, 250), B = rgb(215, 230, 245), Material = M.Snow },
	wall = { A = rgb(110, 75, 50), B = rgb(130, 90, 60), Material = M.Wood },
	sand = { Color = rgb(250, 252, 255), Material = M.Snow }, -- Schneeverwehung
	mud = { Color = rgb(120, 110, 100), Material = M.Slate },
	ice = { Color = rgb(160, 215, 255), Material = M.Ice },
	island = { Color = rgb(240, 245, 255), Material = M.Snow },
	hazard = { Color = rgb(40, 110, 170), Material = M.Glass, Transparency = 0.2, Text = "Eiskalt erwischt! +1 Schlag" },
	chasm = { Color = rgb(60, 80, 110), Text = "In die Gletscherspalte! +1 Schlag" },
	boost = rgb(120, 220, 255),
	arrow = rgb(40, 120, 255),
	jump = rgb(255, 120, 140),
	bumper = rgb(255, 255, 255),
	obstacle = { Spinner = rgb(170, 220, 255), Slider = rgb(170, 220, 255), Gate = rgb(250, 250, 255), Pendulum = rgb(170, 220, 255) },
	terrain = { Ground = M.Snow, Shore = M.Glacier, Hill = M.Snow },
	weather = "snow",
	lighting = {
		ClockTime = 12.5, Brightness = 2.4, Ambient = rgb(90, 100, 120), OutdoorAmbient = rgb(170, 180, 200),
		FogColor = rgb(225, 235, 250), FogEnd = 100000,
		Atmosphere = { Density = 0.42, Haze = 1.8, Color = rgb(230, 240, 255), Decay = rgb(170, 190, 220), Glare = 0.2 },
		Tint = rgb(240, 248, 255), Saturation = -0.05, Contrast = 0.05,
	},
}

Themes.western = {
	icon = "🤠",
	accent = rgb(230, 150, 60),
	floor = { A = rgb(200, 160, 100), B = rgb(190, 150, 92), Material = M.Ground },
	wall = { A = rgb(120, 80, 45), B = rgb(140, 95, 55), Material = M.WoodPlanks },
	sand = { Color = rgb(225, 195, 140), Material = M.Sand },
	mud = { Color = rgb(130, 90, 55), Material = M.Mud },
	ice = { Color = rgb(190, 230, 255), Material = M.Ice },
	island = { Color = rgb(215, 160, 100), Material = M.Sandstone },
	hazard = { Color = rgb(160, 120, 70), Material = M.Sand, Transparency = 0, Text = "Treibsand! +1 Schlag" },
	chasm = { Color = rgb(90, 55, 35), Text = "In den Canyon! +1 Schlag" },
	boost = rgb(255, 200, 60),
	arrow = rgb(200, 60, 30),
	jump = rgb(255, 120, 50),
	bumper = rgb(80, 150, 70),
	obstacle = { Spinner = rgb(170, 170, 170), Slider = rgb(110, 75, 45), Gate = rgb(140, 95, 55), Pendulum = rgb(90, 60, 35) },
	terrain = { Ground = M.Sandstone, Shore = M.Sand, Hill = M.Sandstone },
	weather = "dust",
	lighting = {
		ClockTime = 17, Brightness = 2.6, Ambient = rgb(100, 80, 60), OutdoorAmbient = rgb(190, 160, 130),
		FogColor = rgb(240, 210, 170), FogEnd = 100000,
		Atmosphere = { Density = 0.35, Haze = 1.4, Color = rgb(255, 220, 170), Decay = rgb(220, 140, 80), Glare = 0.6 },
		Tint = rgb(255, 238, 215), Saturation = 0.1, Contrast = 0.1,
	},
}

Themes.space = {
	icon = "🚀",
	accent = rgb(150, 120, 255),
	floor = { A = rgb(110, 110, 130), B = rgb(95, 95, 115), Material = M.DiamondPlate },
	wall = { A = rgb(60, 200, 255), B = rgb(160, 80, 255), Material = M.Neon },
	sand = { Color = rgb(160, 160, 170), Material = M.Slate }, -- Mondstaub
	mud = { Color = rgb(90, 80, 100), Material = M.Basalt },
	ice = { Color = rgb(180, 220, 255), Material = M.Glass },
	island = { Color = rgb(150, 150, 160), Material = M.Slate },
	hazard = { Color = rgb(20, 10, 40), Material = M.Neon, Transparency = 0.3, Text = "Ins All gefallen! +1 Schlag" },
	chasm = { Color = rgb(10, 5, 25), Text = "Ins Schwarze Loch! +1 Schlag" },
	boost = rgb(60, 255, 220),
	arrow = rgb(255, 60, 220),
	jump = rgb(255, 230, 60),
	bumper = rgb(255, 80, 200),
	obstacle = { Spinner = rgb(255, 40, 60), Slider = rgb(200, 200, 220), Gate = rgb(80, 180, 255), Pendulum = rgb(120, 110, 130) },
	terrain = { Ground = M.Slate, Shore = M.Basalt, Hill = M.Rock },
	weather = "stars",
	lighting = {
		ClockTime = 0.5, Brightness = 1.5, Ambient = rgb(90, 80, 130), OutdoorAmbient = rgb(140, 130, 190),
		FogColor = rgb(20, 15, 40), FogEnd = 100000,
		Atmosphere = { Density = 0.2, Haze = 0, Color = rgb(60, 40, 120), Decay = rgb(40, 20, 90), Glare = 0 },
		Tint = rgb(230, 225, 255), Saturation = 0.2, Contrast = 0.15,
	},
}

Themes.haunted = {
	icon = "👻",
	accent = rgb(170, 110, 255),
	floor = { A = rgb(60, 80, 55), B = rgb(52, 70, 48), Material = M.Grass },
	wall = { A = rgb(70, 70, 80), B = rgb(85, 85, 95), Material = M.Cobblestone },
	sand = { Color = rgb(90, 80, 75), Material = M.Ground },
	mud = { Color = rgb(60, 45, 35), Material = M.Mud },
	ice = { Color = rgb(170, 200, 230), Material = M.Ice },
	island = { Color = rgb(55, 50, 50), Material = M.Ground },
	hazard = { Color = rgb(120, 255, 120), Material = M.Neon, Transparency = 0.35, Text = "Geisterschleim! +1 Schlag" },
	chasm = { Color = rgb(15, 10, 20), Text = "Ins offene Grab! +1 Schlag" },
	boost = rgb(170, 110, 255),
	arrow = rgb(255, 140, 40),
	jump = rgb(255, 140, 40),
	bumper = rgb(255, 130, 30),
	obstacle = { Spinner = rgb(90, 90, 100), Slider = rgb(80, 55, 40), Gate = rgb(130, 130, 140), Pendulum = rgb(180, 180, 190) },
	terrain = { Ground = M.Ground, Shore = M.Mud, Hill = M.Rock },
	weather = "fireflies",
	lighting = {
		ClockTime = 23.5, Brightness = 1.2, Ambient = rgb(70, 60, 100), OutdoorAmbient = rgb(100, 90, 140),
		FogColor = rgb(40, 30, 60), FogStart = 60, FogEnd = 520,
		Atmosphere = { Density = 0.45, Haze = 2.2, Color = rgb(90, 70, 130), Decay = rgb(50, 30, 80), Glare = 0 },
		Tint = rgb(225, 215, 255), Saturation = -0.1, Contrast = 0.15,
	},
}

Themes.volcano = {
	icon = "🌋",
	accent = rgb(255, 100, 40),
	floor = { A = rgb(80, 75, 75), B = rgb(70, 65, 65), Material = M.Basalt },
	wall = { A = rgb(40, 35, 40), B = rgb(55, 45, 50), Material = M.Basalt },
	sand = { Color = rgb(60, 55, 55), Material = M.Pebble }, -- Asche
	mud = { Color = rgb(70, 45, 35), Material = M.Mud },
	ice = { Color = rgb(30, 25, 40), Material = M.Glass }, -- Obsidian
	island = { Color = rgb(50, 45, 45), Material = M.Basalt },
	hazard = { Color = rgb(255, 90, 20), Material = M.Neon, Transparency = 0, Text = "Autsch, Lava! +1 Schlag" },
	chasm = { Color = rgb(255, 60, 10), Text = "In den Krater! +1 Schlag" },
	boost = rgb(255, 160, 40),
	arrow = rgb(255, 40, 20),
	jump = rgb(255, 220, 60),
	bumper = rgb(255, 80, 30),
	obstacle = { Spinner = rgb(255, 120, 40), Slider = rgb(60, 50, 50), Gate = rgb(255, 90, 30), Pendulum = rgb(50, 45, 45) },
	terrain = { Ground = M.Basalt, Shore = M.CrackedLava, Hill = M.Basalt },
	weather = "embers",
	lighting = {
		ClockTime = 18.2, Brightness = 2, Ambient = rgb(110, 60, 50), OutdoorAmbient = rgb(170, 100, 80),
		FogColor = rgb(120, 60, 40), FogEnd = 100000,
		Atmosphere = { Density = 0.45, Haze = 2, Color = rgb(255, 150, 100), Decay = rgb(160, 60, 30), Glare = 0.5 },
		Tint = rgb(255, 225, 205), Saturation = 0.15, Contrast = 0.15,
	},
}

-- Lobby-Licht (wird beim Zurückkehren wiederhergestellt)
Themes.lobby = Themes.classic

function Themes.get(key: string)
	return Themes[key] or Themes.classic
end

return Themes
