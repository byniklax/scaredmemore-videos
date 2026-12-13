-- Animierte Figuren aus Grundformen. Die Bewegung läuft auf dem Client (DecorAnimator):
-- Das Hauptmodell bekommt einen AnimType, Körperteile sind Gelenk-Untermodelle (Props.joint).
-- cf = Standpunkt am Boden, LookVector = Blickrichtung der Figur.
--
-- Die Brainrot-Figuren sind eigene Erfindungen im Stil des Trends (keine fremden Figuren).
local Props = require(script.Parent.Props)

local Creatures = {}

local rgb = Color3.fromRGB
local M = Enum.Material
local box, egg, ball, cyl, rod, wedge = Props.box, Props.egg, Props.ball, Props.cyl, Props.rod, Props.wedge

local function at(cf, x, y, z)
	return cf * CFrame.new(x, y, z)
end

local function pos(cf, x, y, z)
	return (cf * CFrame.new(x, y, z)).Position
end

local function scaled(cf, s)
	-- Hilfsfunktion: Koordinaten in Figuren-Einheiten
	return function(x, y, z)
		return cf * CFrame.new(x * s, y * s, z * s)
	end
end

---------------------------------------------------------------------------
-- Dinos
---------------------------------------------------------------------------

function Creatures.trex(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("TRex", parent, cf)
	local green, belly, dark = rgb(95, 165, 70), rgb(200, 220, 140), rgb(60, 110, 45)

	for _, side in { -1, 1 } do
		egg(m, P(side * 1.7, 5, 0.6) * CFrame.Angles(0.3, 0, 0), Vector3.new(2.4, 4.5, 3.4) * s, green)
		rod(m, P(side * 1.7, 3.6, 0.9).Position, P(side * 1.7, 0.6, 0).Position, 1.2 * s, green)
		box(m, P(side * 1.7, 0.3, -0.6), Vector3.new(1.6, 0.6, 2.6) * s, dark)
	end
	egg(m, P(0, 7.8, 0) * CFrame.Angles(-0.35, 0, 0), Vector3.new(4.6, 5.6, 8.5) * s, green)
	egg(m, P(0, 7.4, -1.8) * CFrame.Angles(-0.35, 0, 0), Vector3.new(3.6, 4.4, 4.6) * s, belly)

	local tail = Props.joint(m, m, "Schwanz", P(0, 7.4, 3.5).Position, "hinge", "Y", 0.25, 1.4, rng:NextNumber(0, 6))
	for i = 1, 4 do
		local d = 3.4 - i * 0.6
		egg(tail, P(0, 7.2 - i * 0.6, 3.2 + i * 2) * CFrame.Angles(0.15, 0, 0), Vector3.new(d, d, 3.2) * s, green)
	end

	local head = Props.joint(m, m, "Kopf", P(0, 10.5, -3).Position, "hinge", "Y", 0.35, 0.6, rng:NextNumber(0, 6))
	egg(head, P(0, 11, -3.2), Vector3.new(2.8, 3.2, 3) * s, green)
	local skull = P(0, 12, -5.6)
	egg(head, skull, Vector3.new(3.2, 2.4, 5.2) * s, green)
	for _, side in { -1, 1 } do
		box(head, P(side * 1.1, 11.5, -7) , Vector3.new(0.15, 0.35, 2.4) * s, rgb(255, 255, 255))
	end
	Props.eyes(head, P(0, 12.9, -6.2), 2.2 * s, 0.9 * s)
	local jaw = Props.joint(m, head, "Kiefer", P(0, 11.2, -4.2).Position, "hinge", "X", 0.22, 2.6, 0)
	egg(jaw, P(0, 10.7, -6), Vector3.new(2.6, 1.1, 4.2) * s, belly)
	for _, side in { -1, 1 } do
		box(jaw, P(side * 0.9, 11.2, -6.4), Vector3.new(0.15, 0.3, 2.2) * s, rgb(255, 255, 255))
	end

	for _, side in { -1, 1 } do
		local arm = Props.joint(m, m, "Arm", P(side * 1.8, 8.6, -3).Position, "hinge", "X", 0.6, 4, side > 0 and 0 or 1.5)
		rod(arm, P(side * 1.8, 8.6, -3).Position, P(side * 2, 7.6, -4.4).Position, 0.6 * s, green)
		ball(arm, P(side * 2, 7.5, -4.5), 0.7 * s, dark)
	end
	-- Rückenzacken
	for i = 1, 4 do
		wedge(m, P(0, 10.6 - i * 0.5, -1.5 + i * 1.4) * CFrame.Angles(0, math.pi, 0), Vector3.new(0.4, 1, 1.2) * s, dark)
	end
	Props.animate(m, "none")
	return m
end

function Creatures.brachio(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("Brachiosaurus", parent, cf)
	local skin, spots, belly = rgb(120, 175, 160), rgb(90, 140, 130), rgb(190, 215, 200)
	for _, x in { -2.6, 2.6 } do
		for _, z in { -3, 5 } do
			cyl(m, P(x, 3.6, z), 7.2 * s, 2.3 * s, skin)
			cyl(m, P(x, 0.3, z), 0.6 * s, 2.6 * s, spots)
		end
	end
	egg(m, P(0, 9.5, 1), Vector3.new(7.5, 7, 14) * s, skin)
	egg(m, P(0, 8.3, 1), Vector3.new(6, 4.5, 11) * s, belly)
	for i = 1, 6 do
		ball(m, P(rng:NextNumber(-2.6, 2.6), rng:NextNumber(10.5, 12.5), rng:NextNumber(-3, 5)), rng:NextNumber(1, 1.8) * s, spots)
	end
	local neck = Props.joint(m, m, "Hals", P(0, 11, -4).Position, "hinge", "X", 0.1, 0.5, rng:NextNumber(0, 6))
	for i = 1, 7 do
		local t = i / 7
		local d = 3.4 - t * 1.4
		ball(neck, P(0, 11.5 + t * 13, -5 - t * 4.5), d * s, skin)
	end
	local head = Props.joint(m, neck, "Kopf", P(0, 25, -9.5).Position, "hinge", "Y", 0.4, 0.7, 0)
	egg(head, P(0, 25.6, -10.6), Vector3.new(2.4, 2.2, 3.6) * s, skin)
	Props.eyes(head, P(0, 26.3, -11.6), 1.8 * s, 0.7 * s)
	box(head, P(0, 25.1, -12.2), Vector3.new(1.2, 0.15, 0.4) * s, rgb(60, 40, 40))
	local tail = Props.joint(m, m, "Schwanz", P(0, 9, 7.5).Position, "hinge", "Y", 0.2, 0.8, rng:NextNumber(0, 6))
	for i = 1, 6 do
		local d = 3 - i * 0.4
		ball(tail, P(0, 9 - i * 0.9, 8 + i * 2.2), d * s, skin)
	end
	Props.animate(m, "none")
	return m
end

function Creatures.triceratops(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("Triceratops", parent, cf)
	local skin, frill, horn = rgb(175, 125, 85), rgb(230, 140, 60), rgb(245, 240, 225)
	for _, x in { -1.8, 1.8 } do
		for _, z in { -2, 2.5 } do
			cyl(m, P(x, 1.4, z), 2.8 * s, 1.5 * s, skin)
		end
	end
	egg(m, P(0, 3.8, 0.3), Vector3.new(5, 4.4, 8) * s, skin)
	local tail = Props.joint(m, m, "Schwanz", P(0, 3.8, 3.8).Position, "hinge", "Y", 0.3, 1.2, 0)
	egg(tail, P(0, 3.3, 5.6) * CFrame.Angles(0.3, 0, 0), Vector3.new(1.6, 1.6, 4) * s, skin)
	local head = Props.joint(m, m, "Kopf", P(0, 4.4, -3.6).Position, "hinge", "X", 0.15, 1.1, rng:NextNumber(0, 6))
	egg(head, P(0, 4.2, -5.4), Vector3.new(3.2, 2.8, 4) * s, skin)
	cyl(head, P(0, 5.8, -4) * CFrame.Angles(math.pi / 2 - 0.35, 0, 0), 0.5 * s, 6.4 * s, frill)
	for _, x in { -1, 1 } do
		rod(head, P(x * 0.9, 5.4, -6).Position, P(x * 1.1, 6.8, -8.6).Position, 0.45 * s, horn)
	end
	rod(head, P(0, 4.8, -7).Position, P(0, 5.6, -7.8).Position, 0.4 * s, horn)
	Props.eyes(head, P(0, 5, -6.2), 1.8 * s, 0.6 * s)
	Props.animate(m, "none")
	return m
end

function Creatures.dinoNest(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("DinoNest", parent, cf)
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		rod(m, P(math.cos(a) * 3, 0.5, math.sin(a) * 3).Position, P(math.cos(a + 0.9) * 3, 0.6, math.sin(a + 0.9) * 3).Position, 0.6 * s, rgb(150, 110, 60), M.Wood)
	end
	local colors = { rgb(240, 235, 210), rgb(200, 230, 200), rgb(220, 200, 240) }
	for i = 1, 3 do
		local a = i * 2.1
		local eggModel = Props.model("Ei", m, P(math.cos(a) * 1.2, 0, math.sin(a) * 1.2))
		egg(eggModel, P(math.cos(a) * 1.2, 1.4, math.sin(a) * 1.2), Vector3.new(1.8, 2.5, 1.8) * s, colors[i])
		for _ = 1, 3 do
			ball(eggModel, P(math.cos(a) * 1.2 + rng:NextNumber(-0.5, 0.5), rng:NextNumber(1, 2), math.sin(a) * 1.2 - 0.85), 0.35 * s, rgb(120, 160, 120), M.SmoothPlastic, { CastShadow = false })
		end
		if i == 1 then
			Props.animate(eggModel, "sway", { Speed = 5, Amp = 0.12 })
		end
	end
	return m
end

---------------------------------------------------------------------------
-- Vögel (Möwe, Flugsaurier, Fledermaus, Geier, Papagei)
---------------------------------------------------------------------------

local BIRDS = {
	gull = { body = rgb(250, 250, 250), wing = rgb(170, 175, 185), beak = rgb(255, 190, 40), span = 4, size = 1, flap = 4 },
	ptero = { body = rgb(170, 110, 80), wing = rgb(140, 85, 60), beak = rgb(220, 190, 140), span = 9, size = 2.2, flap = 2.4, crest = true },
	bat = { body = rgb(40, 35, 45), wing = rgb(25, 20, 30), beak = rgb(40, 35, 45), span = 3.4, size = 0.9, flap = 9, ears = true },
	vulture = { body = rgb(70, 55, 45), wing = rgb(45, 35, 30), beak = rgb(230, 200, 160), span = 6, size = 1.5, flap = 2 },
	parrot = { body = rgb(230, 40, 40), wing = rgb(40, 120, 230), beak = rgb(255, 220, 80), span = 4, size = 1, flap = 6 },
}

function Creatures.bird(parent, cf, rng, kind, radius)
	local def = BIRDS[kind] or BIRDS.gull
	local s = def.size
	local P = scaled(cf, s)
	local m = Props.model("Vogel_" .. kind, parent, cf)
	egg(m, P(0, 0, 0), Vector3.new(1.2, 1.1, 2.8) * s, def.body)
	ball(m, P(0, 0.4, -1.4), 1 * s, def.body)
	wedge(m, P(0, 0.3, -2.3) * CFrame.Angles(0, math.pi, 0), Vector3.new(0.3, 0.35, 0.9) * s, def.beak)
	Props.eyes(m, P(0, 0.6, -1.75), 0.55 * s, 0.3 * s)
	if def.crest then
		wedge(m, P(0, 1, -0.6), Vector3.new(0.2, 0.9, 1.6) * s, def.wing)
	end
	if def.ears then
		for _, x in { -0.3, 0.3 } do
			wedge(m, P(x, 1, -1.3), Vector3.new(0.15, 0.6, 0.4) * s, def.body)
		end
	end
	for _, side in { -1, 1 } do
		local wing = Props.joint(m, m, "Flügel", P(side * 0.5, 0.2, -0.2).Position, "hinge", "Z", 0.65 * side, def.flap, 0)
		box(wing, P(side * (0.5 + def.span / 2), 0.2, -0.1), Vector3.new(def.span, 0.12, 1.6) * Vector3.new(1, s, s), def.wing)
		wedge(wing, P(side * (0.5 + def.span / 2), 0.2, 1.1) * CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(0, 0, 0), Vector3.new(0.12, def.span, 0.8 * s), def.wing)
	end
	Props.animate(m, "orbit", { Radius = radius or rng:NextNumber(20, 45), Speed = rng:NextNumber(0.15, 0.3) * (rng:NextNumber() < 0.5 and -1 or 1), Amp = 2, Phase = rng:NextNumber(0, 6) })
	return m
end

function Creatures.flamingo(parent, cf, rng)
	local m = Props.model("Flamingo", parent, cf)
	local pink, beak = rgb(255, 130, 170), rgb(40, 30, 30)
	rod(m, pos(cf, 0, 0, 0), pos(cf, 0, 3.4, 0), 0.22, pink)
	rod(m, pos(cf, 0, 1.6, 0), pos(cf, 0.4, 2.6, 0.5), 0.2, pink)
	egg(m, at(cf, 0, 4.2, 0.4), Vector3.new(1.6, 1.4, 2.6), pink)
	local neck = Props.joint(m, m, "Hals", pos(cf, 0, 4.5, -0.6), "hinge", "X", 0.25, 0.9, rng:NextNumber(0, 6))
	rod(neck, pos(cf, 0, 4.5, -0.6), pos(cf, 0, 6.2, -0.2), 0.35, pink)
	rod(neck, pos(cf, 0, 6.2, -0.2), pos(cf, 0, 7.2, -0.8), 0.35, pink)
	ball(neck, at(cf, 0, 7.4, -0.9), 0.8, pink)
	wedge(neck, at(cf, 0, 7.2, -1.6) * CFrame.Angles(0.6, math.pi, 0), Vector3.new(0.3, 0.3, 0.8), beak)
	Props.eyes(neck, at(cf, 0, 7.6, -1.2), 0.5, 0.25)
	Props.animate(m, "none")
	return m
end

---------------------------------------------------------------------------
-- Küste
---------------------------------------------------------------------------

function Creatures.crab(parent, cf, rng)
	local m = Props.model("Krabbe", parent, cf)
	local red = rgb(235, 80, 50)
	egg(m, at(cf, 0, 0.8, 0), Vector3.new(3, 1.3, 2.2), red)
	for _, side in { -1, 1 } do
		rod(m, pos(cf, side * 0.5, 1.2, -0.6), pos(cf, side * 0.5, 2, -0.8), 0.15, red)
		ball(m, at(cf, side * 0.5, 2.1, -0.85), 0.45, rgb(255, 255, 255))
		ball(m, at(cf, side * 0.5, 2.15, -1.05), 0.22, rgb(20, 20, 20))
		for i = -1, 1 do
			rod(m, pos(cf, side * 1.2, 0.7, i * 0.5), pos(cf, side * 2.1, 0, i * 0.7), 0.18, red)
		end
		local claw = Props.joint(m, m, "Schere", pos(cf, side * 1.2, 0.9, -0.8), "hinge", "Y", 0.35 * side, 3, side)
		rod(claw, pos(cf, side * 1.2, 0.9, -0.8), pos(cf, side * 1.8, 1.2, -1.8), 0.3, red)
		egg(claw, at(cf, side * 1.9, 1.3, -2.1), Vector3.new(0.8, 0.6, 1.1), red)
	end
	Props.animate(m, "patrol", { Speed = rng:NextNumber(0.4, 0.8), Amp = rng:NextNumber(2, 5), Phase = rng:NextNumber(0, 6) })
	return m
end

function Creatures.dolphin(parent, cf, rng)
	local m = Props.model("Delfin", parent, cf)
	local grey, bellyC = rgb(110, 140, 170), rgb(220, 230, 240)
	egg(m, at(cf, 0, 0, 0), Vector3.new(1.8, 1.8, 6), grey)
	egg(m, at(cf, 0, -0.35, -0.4), Vector3.new(1.4, 1.1, 4.4), bellyC)
	egg(m, at(cf, 0, -0.1, -3.3), Vector3.new(0.6, 0.5, 1.4), grey)
	wedge(m, at(cf, 0, 1.2, 0.3), Vector3.new(0.25, 1.2, 1.4), grey)
	box(m, at(cf, 0, 0, 3.3), Vector3.new(2.4, 0.2, 0.8), grey)
	Props.eyes(m, at(cf, 0, 0.35, -2.2), 1.3, 0.3)
	Props.animate(m, "leap", { Speed = rng:NextNumber(0.15, 0.25), Amp = 7, Radius = 10, Phase = rng:NextNumber(0, 1) })
	return m
end

---------------------------------------------------------------------------
-- Grusel
---------------------------------------------------------------------------

function Creatures.ghost(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("Geist", parent, cf)
	local white = rgb(235, 240, 255)
	local extra = { Transparency = 0.25, CastShadow = false }
	local body = egg(m, P(0, 4, 0), Vector3.new(3, 4, 3) * s, white, M.SmoothPlastic, extra)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		egg(m, P(math.cos(a) * 1, 2.1, math.sin(a) * 1), Vector3.new(1.1, 1.6, 1.1) * s, white, M.SmoothPlastic, extra)
	end
	for _, side in { -1, 1 } do
		local arm = Props.joint(m, m, "Arm", P(side * 1.3, 4.3, 0).Position, "hinge", "Z", 0.5 * side, 3, 0)
		egg(arm, P(side * 2, 4, -0.3) * CFrame.Angles(0, 0, side * 0.6), Vector3.new(0.8, 1.8, 0.8) * s, white, M.SmoothPlastic, extra)
		egg(m, P(side * 0.55, 4.9, -1.35), Vector3.new(0.55, 0.85, 0.2) * s, rgb(20, 20, 30), M.SmoothPlastic, { CastShadow = false })
	end
	egg(m, P(0, 4, -1.45), Vector3.new(0.7, 0.8, 0.2) * s, rgb(20, 20, 30), M.SmoothPlastic, { CastShadow = false })
	Props.light(body, rgb(170, 200, 255), 12, 0.8)
	Props.animate(m, "orbit", { Radius = rng:NextNumber(5, 12), Speed = rng:NextNumber(0.2, 0.4), Amp = 1.5, Phase = rng:NextNumber(0, 6) })
	return m
end

function Creatures.pumpkinHead(parent, cf, rng)
	local m = Props.pumpkin(parent, cf, rng, 1.6)
	Props.animate(m, "sway", { Speed = rng:NextNumber(1, 2), Amp = 0.08, Phase = rng:NextNumber(0, 6) })
	return m
end

---------------------------------------------------------------------------
-- Winter
---------------------------------------------------------------------------

function Creatures.snowman(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("Schneemann", parent, cf)
	local snow = rgb(250, 252, 255)
	ball(m, P(0, 2.3, 0), 4.8 * s, snow, M.Snow)
	ball(m, P(0, 5.6, 0), 3.6 * s, snow, M.Snow)
	local head = Props.joint(m, m, "Kopf", P(0, 7.2, 0).Position, "hinge", "Y", 0.3, 0.8, rng:NextNumber(0, 6))
	ball(head, P(0, 8.2, 0), 2.8 * s, snow, M.Snow)
	for _, side in { -1, 1 } do
		ball(head, P(side * 0.5, 8.6, -1.25), 0.4 * s, rgb(25, 25, 30))
	end
	rod(head, P(0, 8.2, -1.3).Position, P(0, 8.1, -2.6).Position, 0.4 * s, rgb(255, 140, 30))
	for i = -2, 2 do
		ball(head, P(i * 0.35, 7.5 + math.abs(i) * 0.12, -1.25), 0.25 * s, rgb(25, 25, 30))
	end
	cyl(head, P(0, 9.5, 0), 0.25 * s, 3.2 * s, rgb(30, 30, 35))
	cyl(head, P(0, 10.4, 0), 1.8 * s, 2.2 * s, rgb(30, 30, 35))
	cyl(head, P(0, 9.8, 0), 0.35 * s, 2.25 * s, rgb(220, 40, 50))
	cyl(m, P(0, 7.2, 0), 0.7 * s, 3 * s, rgb(220, 40, 50), M.Fabric)
	box(m, P(0.8, 6.4, -1.3) * CFrame.Angles(0, 0, 0.2), Vector3.new(0.6, 1.6, 0.2) * s, rgb(220, 40, 50), M.Fabric)
	for i = 0, 2 do
		ball(m, P(0, 4.8 + i * 0.6, -1.75), 0.35 * s, rgb(25, 25, 30))
	end
	for _, side in { -1, 1 } do
		local arm = Props.joint(m, m, "Arm", P(side * 1.5, 5.8, 0).Position, "hinge", "Z", side > 0 and 0.5 or 0.1, 3, 0)
		rod(arm, P(side * 1.5, 5.8, 0).Position, P(side * 3.6, 7, 0).Position, 0.25 * s, rgb(100, 70, 40), M.Wood)
		rod(arm, P(side * 3.1, 6.7, 0).Position, P(side * 3.6, 7.6, 0).Position, 0.18 * s, rgb(100, 70, 40), M.Wood)
	end
	Props.animate(m, "sway", { Speed = 1.2, Amp = 0.05, Phase = rng:NextNumber(0, 6) })
	return m
end

local function penguinBody(m, cf, s, rng)
	local P = scaled(cf, s)
	local black, white, orange = rgb(35, 35, 45), rgb(250, 250, 250), rgb(255, 150, 30)
	egg(m, P(0, 2, 0), Vector3.new(2.4, 3.6, 2.2) * s, black)
	egg(m, P(0, 1.9, -0.45), Vector3.new(1.8, 3, 1.4) * s, white)
	ball(m, P(0, 4.1, 0), 1.9 * s, black)
	egg(m, P(0, 4, -0.55), Vector3.new(1.4, 1.2, 0.9) * s, white)
	Props.eyes(m, P(0, 4.3, -0.85), 0.7 * s, 0.4 * s)
	wedge(m, P(0, 3.9, -1.2) * CFrame.Angles(0, math.pi, 0), Vector3.new(0.5, 0.35, 0.6) * s, orange)
	for _, side in { -1, 1 } do
		box(m, P(side * 0.6, 0.15, -0.5), Vector3.new(0.7, 0.3, 1.2) * s, orange)
	end
	local flippers = {}
	for _, side in { -1, 1 } do
		local f = Props.joint(m, m, "Flosse", P(side * 1.1, 2.9, 0).Position, "hinge", "Z", 0.5 * side, 5, 0)
		egg(f, P(side * 1.4, 2.1, 0) * CFrame.Angles(0, 0, side * 0.25), Vector3.new(0.4, 2, 1) * s, black)
		flippers[side] = f
	end
	return flippers
end

function Creatures.penguin(parent, cf, rng, s)
	s = s or 1
	local m = Props.model("Pinguin", parent, cf)
	penguinBody(m, cf, s, rng)
	Props.animate(m, "dance", { Speed = rng:NextNumber(2, 3), Amp = 0.12, Phase = rng:NextNumber(0, 6) })
	return m
end

---------------------------------------------------------------------------
-- Weltraum
---------------------------------------------------------------------------

function Creatures.ufo(parent, cf, rng, radius)
	local m = Props.model("UFO", parent, cf)
	cyl(m, at(cf, 0, 0, 0), 1, 12, rgb(190, 195, 210), M.Metal, { Reflectance = 0.2 })
	cyl(m, at(cf, 0, -0.6, 0), 0.6, 7, rgb(120, 125, 140), M.Metal)
	local dome = ball(m, at(cf, 0, 1, 0), 5.5, rgb(120, 255, 200), M.Glass, { Transparency = 0.35 })
	Props.light(dome, rgb(120, 255, 200), 20, 1.5)
	-- kleiner Pilot
	ball(m, at(cf, 0, 1.6, 0), 1.6, rgb(120, 230, 90))
	Props.eyes(m, at(cf, 0, 1.8, -0.7), 0.7, 0.45)
	local ring = Props.joint(m, m, "Lichter", cf.Position, "spin", "Y", 0, 2.5, 0)
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		ball(ring, at(cf, math.cos(a) * 5.6, -0.1, math.sin(a) * 5.6), 0.7, i % 2 == 0 and rgb(255, 240, 80) or rgb(255, 80, 200), M.Neon, { CastShadow = false })
	end
	cyl(m, at(cf, 0, -9, 0), 16, 5, rgb(160, 255, 210), M.Neon, { Transparency = 0.85, CastShadow = false })
	Props.animate(m, "orbit", { Radius = radius or rng:NextNumber(30, 60), Speed = rng:NextNumber(0.15, 0.3), Amp = 3, Phase = rng:NextNumber(0, 6) })
	return m
end

function Creatures.astronaut(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("Astronaut", parent, cf)
	local suit = rgb(245, 245, 250)
	egg(m, P(0, 3, 0), Vector3.new(2.4, 3, 1.8) * s, suit)
	box(m, P(0, 3.2, 1.1), Vector3.new(1.8, 2.2, 0.8) * s, rgb(200, 200, 210))
	ball(m, P(0, 5.2, 0), 2.4 * s, suit)
	egg(m, P(0, 5.25, -0.75), Vector3.new(1.7, 1.3, 1) * s, rgb(255, 190, 60), M.Glass, { Reflectance = 0.5 })
	box(m, P(0, 3.4, -0.9), Vector3.new(0.9, 0.6, 0.2) * s, rgb(230, 60, 60))
	for _, side in { -1, 1 } do
		rod(m, P(side * 0.6, 1.8, 0).Position, P(side * 0.7, 0.2, 0).Position, 0.9 * s, suit)
		local arm = Props.joint(m, m, "Arm", P(side * 1.2, 3.9, 0).Position, "hinge", "Z", 0.6 * side, 1.6, side)
		rod(arm, P(side * 1.2, 3.9, 0).Position, P(side * 2.4, 2.6, -0.3).Position, 0.75 * s, suit)
	end
	Props.animate(m, "float", { Speed = rng:NextNumber(0.6, 1), Amp = 1.2, Phase = rng:NextNumber(0, 6) })
	return m
end

function Creatures.alien(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("Alien", parent, cf)
	local green = rgb(120, 230, 90)
	egg(m, P(0, 1.6, 0), Vector3.new(1.8, 2.4, 1.5) * s, green)
	egg(m, P(0, 3.6, 0), Vector3.new(2.8, 2.4, 2.4) * s, green)
	for _, side in { -1, 1 } do
		egg(m, P(side * 0.65, 3.7, -1.05) * CFrame.Angles(0, 0, side * 0.35), Vector3.new(0.8, 1.2, 0.3) * s, rgb(15, 15, 20), M.SmoothPlastic, { Reflectance = 0.3 })
		local ant = Props.joint(m, m, "Fühler", P(side * 0.5, 4.6, 0).Position, "hinge", "Z", 0.35 * side, 3, side)
		rod(ant, P(side * 0.5, 4.6, 0).Position, P(side * 1, 6, 0).Position, 0.15 * s, green)
		ball(ant, P(side * 1, 6.1, 0), 0.5 * s, rgb(255, 80, 200), M.Neon)
	end
	Props.animate(m, "hop", { Speed = rng:NextNumber(2, 3), Amp = 1.2, Phase = rng:NextNumber(0, 6) })
	return m
end

---------------------------------------------------------------------------
-- Wilder Westen
---------------------------------------------------------------------------

function Creatures.cow(parent, cf, rng)
	local m = Props.model("Kuh", parent, cf)
	local white, black, pink = rgb(250, 250, 250), rgb(30, 30, 30), rgb(255, 180, 190)
	for _, x in { -1, 1 } do
		for _, z in { -1.8, 1.8 } do
			cyl(m, at(cf, x, 1, z), 2, 0.7, white)
		end
	end
	egg(m, at(cf, 0, 2.7, 0), Vector3.new(2.8, 2.4, 5), white)
	for _ = 1, 4 do
		egg(m, at(cf, rng:NextNumber(-1, 1), rng:NextNumber(2.6, 3.6), rng:NextNumber(-1.8, 1.8)), Vector3.new(1.2, 1, 1.4), black)
	end
	local head = Props.joint(m, m, "Kopf", pos(cf, 0, 3, -2.3), "hinge", "X", 0.3, 0.7, rng:NextNumber(0, 6))
	egg(head, at(cf, 0, 3.1, -3.2), Vector3.new(1.6, 1.6, 2), white)
	egg(head, at(cf, 0, 2.8, -4.1), Vector3.new(1.4, 1, 0.8), pink)
	Props.eyes(head, at(cf, 0, 3.6, -3.9), 0.9, 0.35)
	for _, side in { -1, 1 } do
		rod(head, pos(cf, side * 0.5, 3.8, -3), pos(cf, side * 1.1, 4.4, -3), 0.2, rgb(240, 230, 200))
	end
	local tail = Props.joint(m, m, "Schwanz", pos(cf, 0, 3.3, 2.4), "hinge", "Z", 0.4, 3, 0)
	rod(tail, pos(cf, 0, 3.3, 2.4), pos(cf, 0, 1.8, 2.7), 0.15, white)
	Props.animate(m, "none")
	return m
end

function Creatures.tumbleweed(parent, cf, rng)
	local m = Props.model("Steppenläufer", parent, cf)
	local center = at(cf, 0, 1.6, 0)
	local roll = Props.joint(m, m, "Rollen", center.Position, "spin", "X", 0, -4, 0)
	for _ = 1, 9 do
		local a = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		rod(roll, (center * a * CFrame.new(0, 1.5, 0)).Position, (center * a * CFrame.new(0, -1.5, 0)).Position, 0.12, rgb(170, 130, 80), M.Wood)
	end
	Props.animate(m, "orbit", { Radius = rng:NextNumber(12, 25), Speed = rng:NextNumber(0.2, 0.35), Amp = 0.2, Phase = rng:NextNumber(0, 6) })
	return m
end

function Creatures.coolCactus(parent, cf, rng)
	local m = Props.cactus(parent, cf, rng, 1.2)
	local top = (cf * CFrame.new(0, 6.5, -0.95))
	box(m, top, Vector3.new(2, 0.5, 0.15), rgb(20, 20, 25), M.SmoothPlastic, { Reflectance = 0.4 })
	box(m, cf * CFrame.new(0, 5.4, -0.95), Vector3.new(0.9, 0.2, 0.1), rgb(30, 30, 30))
	Props.animate(m, "dance", { Speed = 2.4, Amp = 0.1, Phase = rng:NextNumber(0, 6) })
	return m
end

---------------------------------------------------------------------------
-- Vulkan
---------------------------------------------------------------------------

function Creatures.dragon(parent, cf, rng, radius, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("Drache", parent, cf)
	local red, belly, horn = rgb(200, 40, 40), rgb(255, 200, 90), rgb(240, 230, 200)
	egg(m, P(0, 0, 0), Vector3.new(4, 3.6, 10) * s, red)
	egg(m, P(0, -0.8, -0.5), Vector3.new(3, 2.2, 8) * s, belly)
	local neck = Props.joint(m, m, "Hals", P(0, 0.8, -4.2).Position, "hinge", "X", 0.15, 1.2, 0)
	for i = 1, 3 do
		ball(neck, P(0, 0.8 + i * 0.7, -4.5 - i * 1.3), (2.4 - i * 0.2) * s, red)
	end
	local headCf = P(0, 3.4, -9.2)
	egg(neck, headCf, Vector3.new(2.6, 2.2, 4) * s, red)
	Props.eyes(neck, P(0, 4.2, -10), 1.6 * s, 0.6 * s, rgb(255, 200, 0))
	for _, side in { -1, 1 } do
		rod(neck, P(side * 0.7, 4.2, -8.6).Position, P(side * 1, 5.6, -7.4).Position, 0.4 * s, horn)
	end
	local mouth = box(neck, P(0, 3, -11.3), Vector3.new(0.8, 0.6, 0.4) * s, rgb(60, 20, 20), M.SmoothPlastic, { CastShadow = false })
	Props.particles(mouth, {
		Texture = "rbxasset://textures/particles/fire_main.dds",
		Color = ColorSequence.new(rgb(255, 230, 90), rgb(255, 60, 10)),
		LightEmission = 1,
		Size = NumberSequence.new(1.5 * s, 4 * s),
		Transparency = NumberSequence.new(0.1, 1),
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = 40,
		Speed = NumberRange.new(18, 24),
		SpreadAngle = Vector2.new(8, 8),
		EmissionDirection = Enum.NormalId.Front,
	})
	Props.light(mouth, rgb(255, 120, 40), 22, 2)
	for _, side in { -1, 1 } do
		local wing = Props.joint(m, m, "Flügel", P(side * 1.5, 1.2, -1).Position, "hinge", "Z", 0.55 * side, 2.6, 0)
		box(wing, P(side * 5.5, 1.2, -1), Vector3.new(8, 0.25, 2) * s, red)
		wedge(wing, P(side * 5.5, 1.2, 1.6) * CFrame.Angles(0, 0, side * math.pi / 2), Vector3.new(0.2, 8 * s, 3.2 * s), rgb(160, 30, 30))
	end
	local tail = Props.joint(m, m, "Schwanz", P(0, 0, 4.5).Position, "hinge", "Y", 0.3, 1.5, 0)
	for i = 1, 5 do
		ball(tail, P(0, -0.2 * i, 4.5 + i * 1.6), (2.4 - i * 0.35) * s, red)
	end
	wedge(tail, P(0, -1.2, 13.4), Vector3.new(0.2, 1.4, 1.6) * s, horn)
	Props.animate(m, "orbit", { Radius = radius or 70, Speed = 0.12, Amp = 6, Phase = rng:NextNumber(0, 6) })
	return m
end

function Creatures.lavaBlob(parent, cf, rng)
	local m = Props.model("Lavaklecks", parent, cf)
	local body = egg(m, at(cf, 0, 1.4, 0), Vector3.new(2.6, 2.4, 2.6), rgb(255, 110, 20), M.Neon, { CastShadow = false })
	Props.eyes(m, at(cf, 0, 1.9, -1.15), 0.9, 0.55)
	Props.light(body, rgb(255, 120, 40), 12, 1.5)
	Props.animate(m, "hop", { Speed = rng:NextNumber(1.6, 2.6), Amp = 1.6, Phase = rng:NextNumber(0, 6) })
	return m
end

---------------------------------------------------------------------------
-- Süßes
---------------------------------------------------------------------------

function Creatures.gummyBear(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("Gummibär", parent, cf)
	local colors = { rgb(255, 60, 80), rgb(255, 200, 40), rgb(90, 220, 90), rgb(255, 140, 40), rgb(120, 140, 255) }
	local c = colors[rng:NextInteger(1, #colors)]
	local extra = { Transparency = 0.2 }
	egg(m, P(0, 2.4, 0), Vector3.new(2.6, 3, 2.2) * s, c, M.Glass, extra)
	ball(m, P(0, 4.6, 0), 2.2 * s, c, M.Glass, extra)
	for _, side in { -1, 1 } do
		ball(m, P(side * 0.85, 5.5, 0), 0.8 * s, c, M.Glass, extra)
		egg(m, P(side * 0.75, 0.8, -0.2), Vector3.new(1, 1.6, 1.1) * s, c, M.Glass, extra)
		local arm = Props.joint(m, m, "Arm", P(side * 1.1, 3.2, 0).Position, "hinge", "Z", 0.7 * side, 4, 0)
		egg(arm, P(side * 1.6, 3.6, -0.1) * CFrame.Angles(0, 0, side * 0.7), Vector3.new(0.9, 1.6, 0.9) * s, c, M.Glass, extra)
	end
	Props.eyes(m, P(0, 4.8, -1), 0.7 * s, 0.35 * s)
	ball(m, P(0, 4.3, -1.05), 0.4 * s, rgb(40, 20, 20))
	Props.animate(m, "dance", { Speed = rng:NextNumber(2.5, 3.5), Amp = 0.18, Phase = rng:NextNumber(0, 6) })
	return m
end

---------------------------------------------------------------------------
-- Brainrot-Figuren (eigene Erfindungen)
---------------------------------------------------------------------------

local function sneakers(m, P, s, color)
	for _, side in { -1, 1 } do
		box(m, P(side * 0.9, 0.35, -0.3), Vector3.new(1.3, 0.7, 2.4) * s, color or rgb(40, 120, 255))
		box(m, P(side * 0.9, 0.08, -0.3), Vector3.new(1.4, 0.16, 2.5) * s, rgb(255, 255, 255))
		box(m, P(side * 0.9 + side * 0.66, 0.4, -0.3), Vector3.new(0.05, 0.25, 1.4) * s, rgb(255, 255, 255))
	end
end

-- Squalo Sneakerini: aufrechter Hai mit Turnschuhen
function Creatures.squalo(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("SqualoSneakerini", parent, cf)
	local grey, white = rgb(110, 140, 175), rgb(240, 245, 250)
	sneakers(m, P, s)
	for _, side in { -1, 1 } do
		local leg = Props.joint(m, m, "Bein", P(side * 0.9, 2.6, 0).Position, "hinge", "X", 0.35, 6, side > 0 and 0 or math.pi)
		rod(leg, P(side * 0.9, 2.6, 0).Position, P(side * 0.9, 0.7, 0).Position, 0.6 * s, grey)
	end
	egg(m, P(0, 5.4, 0), Vector3.new(3.6, 6.4, 3.2) * s, grey)
	egg(m, P(0, 5, -0.7), Vector3.new(2.6, 5, 2) * s, white)
	wedge(m, P(0, 7.4, 1.5) * CFrame.Angles(-0.5, 0, 0), Vector3.new(0.35, 2.2, 2) * s, grey)
	box(m, P(0, 6.6, -1.45), Vector3.new(1.8, 0.5, 0.2) * s, rgb(140, 30, 40))
	for i = -3, 3 do
		wedge(m, P(i * 0.24, 6.8, -1.52) * CFrame.Angles(0, 0, math.pi), Vector3.new(0.2, 0.28, 0.1) * s, rgb(255, 255, 255))
	end
	Props.eyes(m, P(0, 7.6, -1.3), 1.7 * s, 0.7 * s)
	for _, side in { -1, 1 } do
		local fin = Props.joint(m, m, "Flosse", P(side * 1.6, 5.4, 0).Position, "hinge", "Z", 0.8 * side, 6, 0)
		wedge(fin, P(side * 2.4, 4.9, 0) * CFrame.Angles(0, side * math.pi / 2, side * 0.6), Vector3.new(0.25, 1.8, 1.6) * s, grey)
	end
	wedge(m, P(0, 3, 1.8) * CFrame.Angles(0.7, 0, 0), Vector3.new(0.3, 2, 1.8) * s, grey)
	Props.animate(m, "dance", { Speed = 3, Amp = 0.15, Phase = rng:NextNumber(0, 6) })
	return m
end

-- Bananito Bandito: Banane mit Banditenmaske und Hut
function Creatures.bananito(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("BananitoBandito", parent, cf)
	local yellow, brown = rgb(255, 225, 60), rgb(110, 70, 35)
	for _, side in { -1, 1 } do
		rod(m, P(side * 0.6, 2.2, 0).Position, P(side * 0.7, 0.4, 0).Position, 0.4 * s, rgb(60, 40, 30))
		box(m, P(side * 0.7, 0.25, -0.3), Vector3.new(0.8, 0.5, 1.3) * s, rgb(90, 50, 25))
	end
	for i = 0, 5 do
		local t = i / 5
		local bend = math.sin(t * math.pi) * 0.9
		egg(m, P(0, 2.4 + i * 1.15, bend) * CFrame.Angles(-0.3 + t * 0.6, 0, 0), Vector3.new(2.2, 1.8, 2) * s, yellow)
	end
	ball(m, P(0, 9.5, 0.2), 0.6 * s, brown)
	box(m, P(0, 6.6, -0.55), Vector3.new(2.3, 0.8, 1.4) * s, rgb(20, 20, 25))
	Props.eyes(m, P(0, 6.6, -1.2), 0.9 * s, 0.5 * s)
	cyl(m, P(0, 8.6, 0.5), 0.2 * s, 4 * s, brown)
	cyl(m, P(0, 9.3, 0.5), 1.4 * s, 2.2 * s, brown)
	cyl(m, P(0, 8.85, 0.5), 0.3 * s, 2.25 * s, rgb(230, 60, 40))
	box(m, P(0, 5.4, -0.9), Vector3.new(1, 0.15, 0.2) * s, rgb(60, 30, 20))
	for _, side in { -1, 1 } do
		local arm = Props.joint(m, m, "Arm", P(side * 1, 5, 0).Position, "hinge", "Z", 0.5 * side, 3, 0)
		rod(arm, P(side * 1, 5, 0).Position, P(side * 2.2, 3.8, -0.4).Position, 0.35 * s, rgb(60, 40, 30))
		ball(arm, P(side * 2.3, 3.7, -0.45), 0.6 * s, rgb(255, 255, 255))
	end
	Props.animate(m, "sway", { Speed = 2, Amp = 0.12, Phase = rng:NextNumber(0, 6) })
	return m
end

-- Cappuccino Coccodrillo: Krokodil in einer Kaffeetasse
function Creatures.cappuccino(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("CappuccinoCoccodrillo", parent, cf)
	local cup, coffee, croc = rgb(250, 250, 245), rgb(190, 140, 90), rgb(80, 170, 70)
	cyl(m, P(0, 0.2, 0), 0.4 * s, 7 * s, cup)
	cyl(m, P(0, 2.6, 0), 4.4 * s, 5 * s, cup)
	cyl(m, P(0, 4.75, 0), 0.2 * s, 4.6 * s, coffee)
	for i = 0, 2 do
		local a = -0.9 + i * 0.9
		ball(m, P(2.6 + math.cos(a) * 0.9, 2.6 + math.sin(a) * 1.1, 0), 0.6 * s, cup)
	end
	local head = Props.joint(m, m, "Kopf", P(0, 4.8, 0).Position, "hinge", "Y", 0.35, 1.1, 0)
	egg(head, P(0, 5.6, -0.4), Vector3.new(2.6, 2, 2.6) * s, croc)
	egg(head, P(0, 5.7, -2.4), Vector3.new(2, 0.9, 3.4) * s, croc)
	for _, side in { -1, 1 } do
		ball(head, P(side * 0.7, 6.6, -0.6), 0.9 * s, croc)
		ball(head, P(side * 0.7, 6.8, -0.9), 0.55 * s, rgb(255, 255, 255))
		ball(head, P(side * 0.7, 6.85, -1.1), 0.3 * s, rgb(20, 20, 20))
	end
	local jaw = Props.joint(m, head, "Kiefer", P(0, 5.3, -1).Position, "hinge", "X", 0.25, 3, 0)
	egg(jaw, P(0, 5, -2.3), Vector3.new(1.9, 0.6, 3) * s, rgb(120, 200, 100))
	for i = -2, 2 do
		wedge(jaw, P(i * 0.35, 5.4, -3.2), Vector3.new(0.18, 0.3, 0.2) * s, rgb(255, 255, 255))
	end
	local tail = Props.joint(m, m, "Schwanz", P(0, 4.5, 2).Position, "hinge", "Y", 0.4, 2, 0)
	for i = 1, 3 do
		egg(tail, P(0, 4.6 + i * 0.4, 2 + i * 1), Vector3.new(1.2 - i * 0.2, 1, 1.6) * s, croc)
	end
	Props.animate(m, "bob", { Speed = 1.5, Amp = 0.4, Phase = rng:NextNumber(0, 6) })
	return m
end

-- Toasterino Volante: fliegender Toaster mit Flügeln
function Creatures.toasterino(parent, cf, rng, s, radius)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("ToasterinoVolante", parent, cf)
	local chrome = rgb(200, 205, 215)
	box(m, P(0, 0, 0), Vector3.new(4, 2.6, 2.4) * s, chrome, M.Metal, { Reflectance = 0.35 })
	box(m, P(0, -1.4, 0), Vector3.new(4.2, 0.3, 2.6) * s, rgb(40, 40, 45))
	Props.eyes(m, P(0, 0.3, -1.3), 1.6 * s, 0.75 * s)
	box(m, P(0, -0.6, -1.25), Vector3.new(1.4, 0.2, 0.1) * s, rgb(40, 40, 45))
	box(m, P(2.15, 0.4, 0), Vector3.new(0.3, 0.3, 0.8) * s, rgb(40, 40, 45))
	local toast = Props.joint(m, m, "Toast", P(0, 1.3, 0).Position, "hinge", "X", 0.15, 5, 0)
	for _, z in { -0.5, 0.5 } do
		box(toast, P(0, 1.9, z), Vector3.new(2.8, 2, 0.4) * s, rgb(240, 200, 130))
		box(toast, P(0, 2.95, z), Vector3.new(2.6, 0.2, 0.42) * s, rgb(170, 110, 60))
	end
	for _, side in { -1, 1 } do
		local wing = Props.joint(m, m, "Flügel", P(side * 2, 0.6, 0.4).Position, "hinge", "Z", 0.6 * side, 7, 0)
		for i = 0, 2 do
			egg(wing, P(side * (3 + i * 0.6), 0.9 - i * 0.35, 0.4 + i * 0.2), Vector3.new(2.8, 0.25, 1.1) * s, rgb(255, 255, 255))
		end
	end
	Props.animate(m, "orbit", { Radius = radius or rng:NextNumber(12, 22), Speed = rng:NextNumber(0.3, 0.45), Amp = 2, Phase = rng:NextNumber(0, 6) })
	return m
end

-- Brokkoli Bombastico: muskulöser Brokkoli mit Sonnenbrille
function Creatures.brokkoli(parent, cf, rng, s)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("BrokkoliBombastico", parent, cf)
	local stem, crown = rgb(170, 220, 120), rgb(50, 140, 50)
	sneakers(m, P, s, rgb(255, 60, 60))
	for _, side in { -1, 1 } do
		rod(m, P(side * 0.9, 2.4, 0).Position, P(side * 0.9, 0.6, 0).Position, 0.7 * s, stem)
	end
	egg(m, P(0, 4.3, 0), Vector3.new(3.2, 4.2, 2.6) * s, stem)
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2
		local r = i % 2 == 0 and 1.6 or 1
		ball(m, P(math.cos(a) * r, 7.4 + (i % 3) * 0.4, math.sin(a) * r), rng:NextNumber(2.2, 2.8) * s, crown:Lerp(rgb(30, 100, 30), rng:NextNumber(0, 0.4)), M.Grass)
	end
	ball(m, P(0, 8.4, 0), 2.6 * s, crown, M.Grass)
	box(m, P(0, 5.6, -1.25), Vector3.new(2.4, 0.6, 0.2) * s, rgb(15, 15, 20), M.SmoothPlastic, { Reflectance = 0.5 })
	box(m, P(0, 4.6, -1.3), Vector3.new(1, 0.15, 0.15) * s, rgb(60, 30, 20))
	for _, side in { -1, 1 } do
		local arm = Props.joint(m, m, "Arm", P(side * 1.6, 5, 0).Position, "hinge", "Z", 0.45 * side, 2.4, 0)
		egg(arm, P(side * 2.4, 5.1, 0), Vector3.new(1.8, 1.3, 1.3) * s, stem)
		egg(arm, P(side * 3.1, 6.2, 0), Vector3.new(1.1, 1.9, 1.1) * s, stem)
		ball(arm, P(side * 3.1, 7.2, 0), 1 * s, stem)
	end
	Props.animate(m, "dance", { Speed = 2.6, Amp = 0.14, Phase = rng:NextNumber(0, 6) })
	return m
end

-- Pinguino Pizzaiolo: Pinguin-Koch mit sich drehender Pizza
function Creatures.pinguino(parent, cf, rng, s)
	s = s or 1.4
	local P = scaled(cf, s)
	local m = Props.model("PinguinoPizzaiolo", parent, cf)
	local flippers = penguinBody(m, cf, s, rng)
	cyl(m, P(0, 5.2, 0), 1 * s, 1.6 * s, rgb(255, 255, 255))
	ball(m, P(0, 5.9, 0), 2 * s, rgb(255, 255, 255))
	for _, side in { -1, 1 } do
		egg(m, P(side * 0.35, 3.7, -1.05) * CFrame.Angles(0, 0, side * 0.4), Vector3.new(0.7, 0.25, 0.2) * s, rgb(20, 20, 20))
	end
	local right = flippers[1]
	local pizzaCenter = P(2.2, 3.6, -0.6)
	local pizza = Props.joint(m, right, "Pizza", pizzaCenter.Position, "spin", "Y", 0, 4, 0)
	cyl(pizza, pizzaCenter, 0.25 * s, 3.4 * s, rgb(240, 190, 110))
	cyl(pizza, pizzaCenter * CFrame.new(0, 0.1 * s, 0), 0.1 * s, 3 * s, rgb(230, 70, 40))
	for i = 1, 5 do
		local a = i * 1.25
		cyl(pizza, pizzaCenter * CFrame.new(math.cos(a) * 0.9 * s, 0.17 * s, math.sin(a) * 0.9 * s), 0.08 * s, 0.6 * s, rgb(170, 40, 40))
	end
	Props.animate(m, "sway", { Speed = 2.2, Amp = 0.1, Phase = rng:NextNumber(0, 6) })
	return m
end

-- Gurkino Turbino: Gurke mit Düsenantrieb
function Creatures.gurkino(parent, cf, rng, s, radius)
	s = s or 1
	local P = scaled(cf, s)
	local m = Props.model("GurkinoTurbino", parent, cf)
	local green = rgb(60, 160, 60)
	egg(m, P(0, 0, 0), Vector3.new(2.4, 2.4, 8) * s, green)
	for i = 1, 10 do
		local a = rng:NextNumber(0, math.pi * 2)
		ball(m, P(math.cos(a) * 1.1, math.sin(a) * 1.1, rng:NextNumber(-3, 3)), 0.35 * s, rgb(120, 200, 90), M.SmoothPlastic, { CastShadow = false })
	end
	box(m, P(0, 0.6, -2.4), Vector3.new(2.5, 0.6, 1) * s, rgb(70, 60, 50))
	Props.eyes(m, P(0, 0.6, -3), 1 * s, 0.6 * s)
	box(m, P(0, -0.3, -3.6), Vector3.new(0.8, 0.12, 0.2) * s, rgb(30, 60, 30))
	local jet = cyl(m, P(0, 1.2, 3.4) * CFrame.Angles(math.pi / 2, 0, 0), 2.6 * s, 1.5 * s, rgb(180, 180, 190), M.Metal)
	local flame = box(m, P(0, 1.2, 5), Vector3.new(0.6, 0.6, 0.3) * s, rgb(255, 160, 40), M.Neon, { CastShadow = false })
	Props.particles(flame, {
		Texture = "rbxasset://textures/particles/fire_main.dds",
		Color = ColorSequence.new(rgb(255, 230, 120), rgb(255, 80, 20)),
		LightEmission = 1,
		Size = NumberSequence.new(1 * s, 0),
		Lifetime = NumberRange.new(0.3, 0.5),
		Rate = 50,
		Speed = NumberRange.new(10, 14),
		EmissionDirection = Enum.NormalId.Back,
		SpreadAngle = Vector2.new(10, 10),
	})
	Props.light(jet, rgb(255, 150, 60), 12, 1.2)
	Props.animate(m, "orbit", { Radius = radius or rng:NextNumber(18, 30), Speed = rng:NextNumber(0.35, 0.5), Amp = 3, Phase = rng:NextNumber(0, 6) })
	return m
end

Creatures.brainrotStanding = { "squalo", "bananito", "cappuccino", "brokkoli", "pinguino" }
Creatures.brainrotFlying = { "toasterino", "gurkino" }

return Creatures
