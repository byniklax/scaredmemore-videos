-- Große Wahrzeichen: eins pro Welt, schon von der Lobby aus am Horizont zu sehen.
-- cf = Standpunkt am Boden. Wahrzeichen sind "Persistent", damit sie immer geladen sind.
local Props = require(script.Parent.Props)
local Creatures = require(script.Parent.Creatures)

local Landmarks = {}

local rgb = Color3.fromRGB
local M = Enum.Material
local box, ball, cyl, wedge, rod = Props.box, Props.ball, Props.cyl, Props.wedge, Props.rod

local function persistent(model)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	return model
end

-- Turm aus gestapelten Zylindern, oben schmaler
local function tower(parent, cf, height, bottom, top, colors, material, rings)
	rings = rings or 6
	for i = 1, rings do
		local t = (i - 0.5) / rings
		local d = bottom + (top - bottom) * t
		local color = colors[(i - 1) % #colors + 1]
		cyl(parent, cf * CFrame.new(0, height * t, 0), height / rings + 0.05, d, color, material)
	end
end

local function windowsRing(parent, cf, y, radius, count, color)
	for i = 1, count do
		local a = i / count * math.pi * 2
		box(parent, cf * CFrame.new(math.cos(a) * radius, y, math.sin(a) * radius) * CFrame.Angles(0, -a + math.pi / 2, 0), Vector3.new(1.8, 2.6, 0.3), color, M.Neon, { CastShadow = false })
	end
end

---------------------------------------------------------------------------

function Landmarks.classic(parent, cf, rng)
	local m = persistent(Props.model("Windmühle", parent, cf))
	tower(m, cf, 46, 22, 14, { rgb(250, 245, 235) }, M.SmoothPlastic, 6)
	for i = 0, 2 do
		cyl(m, cf * CFrame.new(0, 8 + i * 14, 0), 1.2, 22 - i * 3 + 0.4, rgb(200, 60, 60))
	end
	Props.cone(m, cf * CFrame.new(0, 46, 0), 14, 17, rgb(200, 60, 60), M.SmoothPlastic, 5)
	box(m, cf * CFrame.new(0, 3.5, -10.6), Vector3.new(5, 7, 0.6), rgb(120, 80, 50), M.WoodPlanks)
	windowsRing(m, cf, 22, 8.5, 6, rgb(255, 230, 150))
	local hub = (cf * CFrame.new(0, 42, -9)).Position
	local blades = Props.joint(m, m, "Flügel", hub, "spin", "Z", 0, 0.6, 0)
	ball(blades, CFrame.new(hub), 3.4, rgb(80, 60, 40), M.Wood)
	for i = 1, 4 do
		local a = i * math.pi / 2
		local dir = (cf * CFrame.Angles(0, 0, a)).UpVector
		local tip = hub + dir * 26
		rod(blades, hub, tip, 1, rgb(110, 80, 50), M.Wood)
		local mid = hub + dir * 16
		local bladeCf = CFrame.lookAt(mid, mid + cf.LookVector, dir) * CFrame.new(3, 0, 0)
		box(blades, bladeCf, Vector3.new(5.5, 18, 0.3), rgb(245, 240, 230), M.Fabric)
	end
	-- Riesiger Golfball auf einem Tee daneben
	local golf = cf * CFrame.new(30, 0, 8)
	cyl(m, golf * CFrame.new(0, 5, 0), 10, 2.4, rgb(255, 210, 60))
	cyl(m, golf * CFrame.new(0, 10.3, 0), 0.6, 6, rgb(255, 210, 60))
	local gb = ball(m, golf * CFrame.new(0, 19, 0), 17, rgb(255, 255, 255), M.SmoothPlastic)
	for i = 1, 18 do
		local a = rng:NextNumber(0, math.pi * 2)
		local b = rng:NextNumber(-1.2, 1.2)
		local dir = Vector3.new(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b))
		ball(m, CFrame.new(gb.CFrame.Position + dir * 8.3), 2, rgb(225, 225, 230), M.SmoothPlastic, { CastShadow = false })
	end
	Props.animate(m, "none")
	return m
end

function Landmarks.coast(parent, cf, rng)
	local m = persistent(Props.model("Leuchtturm", parent, cf))
	cyl(m, cf * CFrame.new(0, 2, 0), 4, 20, rgb(120, 120, 125), M.Rock)
	tower(m, cf * CFrame.new(0, 4, 0), 56, 14, 9, { rgb(235, 50, 50), rgb(250, 250, 250) }, M.SmoothPlastic, 8)
	cyl(m, cf * CFrame.new(0, 60.5, 0), 1, 14, rgb(40, 40, 45), M.Metal)
	local lampPos = (cf * CFrame.new(0, 64, 0)).Position
	cyl(m, CFrame.new(lampPos), 6, 7, rgb(255, 250, 200), M.Glass, { Transparency = 0.4 })
	local lamp = ball(m, CFrame.new(lampPos), 4, rgb(255, 245, 180), M.Neon)
	Props.light(lamp, rgb(255, 240, 180), 60, 3)
	Props.cone(m, cf * CFrame.new(0, 67, 0), 5, 9, rgb(235, 50, 50), M.SmoothPlastic, 3)
	local beam = Props.joint(m, m, "Lichtstrahl", lampPos, "spin", "Y", 0, 0.8, 0)
	for _, s in { -1, 1 } do
		box(beam, CFrame.new(lampPos) * CFrame.new(s * 40, 0, 0), Vector3.new(80, 3, 3), rgb(255, 250, 200), M.Neon, { Transparency = 0.75, CastShadow = false })
	end
	-- Steg mit Pfählen
	local pier = cf * CFrame.new(0, 2.5, -24)
	box(m, pier * CFrame.new(0, 0, -18), Vector3.new(7, 0.6, 40), rgb(160, 115, 70), M.WoodPlanks)
	for i = 0, 6 do
		for _, s in { -1, 1 } do
			cyl(m, pier * CFrame.new(s * 3.3, -3, -i * 6.5), 7, 0.9, rgb(110, 80, 50), M.Wood)
		end
	end
	Props.animate(m, "none")
	return m
end

function Landmarks.dino(parent, cf, rng)
	local m = persistent(Props.model("UrzeitBerg", parent, cf))
	local rock = rgb(115, 100, 85)
	for i = 1, 7 do
		local s = 40 - i * 4.5
		box(m, cf * CFrame.new(rng:NextNumber(-3, 3), i * 6 - 2, rng:NextNumber(-3, 3)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Vector3.new(s, 9, s * 0.9), rock:Lerp(rgb(70, 60, 50), i / 10), M.Rock)
	end
	for i = 1, 6 do
		local a = i * 1.05
		Props.palm(m, cf * CFrame.new(math.cos(a) * 15, 13 + (i % 3) * 6, math.sin(a) * 13), rng, 0.8)
	end
	-- Wasserfall
	local fallTop = cf * CFrame.new(0, 34, -12)
	local fall = box(m, fallTop * CFrame.new(0, -15, -2), Vector3.new(6, 32, 1), rgb(120, 200, 255), M.Glass, { Transparency = 0.25, CastShadow = false })
	Props.particles(fall, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(rgb(230, 245, 255)),
		Size = NumberSequence.new(3, 8),
		Transparency = NumberSequence.new(0.5, 1),
		Lifetime = NumberRange.new(1, 2),
		Rate = 12,
		Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Bottom,
	})
	cyl(m, cf * CFrame.new(0, 0.3, -20), 0.6, 18, rgb(80, 170, 230), M.Glass, { Transparency = 0.2 })
	Creatures.brachio(m, cf * CFrame.new(28, 0, 6) * CFrame.Angles(0, 2.4, 0), rng, 2.2)
	Creatures.dinoNest(m, cf * CFrame.new(0, 42, 0), rng, 1.5)
	Props.animate(m, "none")
	return m
end

function Landmarks.brainrot(parent, cf, rng)
	local m = persistent(Props.model("BrainrotDenkmal", parent, cf))
	cyl(m, cf * CFrame.new(0, 3, 0), 6, 26, rgb(255, 120, 200))
	cyl(m, cf * CFrame.new(0, 6.3, 0), 0.6, 27, rgb(255, 230, 60), M.Neon)
	Creatures.squalo(m, cf * CFrame.new(0, 6.6, 0), rng, 4.5)
	-- Regenbogen-Bogen
	local colors = { rgb(255, 60, 60), rgb(255, 160, 40), rgb(255, 230, 60), rgb(80, 220, 90), rgb(60, 160, 255), rgb(170, 90, 255) }
	for band, color in colors do
		local r = 46 - band * 2.2
		for i = 0, 16 do
			local a = i / 16 * math.pi
			box(m, cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 18) * CFrame.Angles(0, 0, a), Vector3.new(2.4, 9.4, 2.2), color, M.Neon, { CastShadow = false })
		end
	end
	Creatures.bananito(m, cf * CFrame.new(-20, 0, -6) * CFrame.Angles(0, 0.4, 0), rng, 2)
	Creatures.brokkoli(m, cf * CFrame.new(20, 0, -6) * CFrame.Angles(0, -0.4, 0), rng, 2)
	Creatures.toasterino(m, cf * CFrame.new(0, 40, 0), rng, 2, 26)
	Props.animate(m, "none")
	return m
end

function Landmarks.candy(parent, cf, rng)
	local m = persistent(Props.model("Zuckerschloss", parent, cf))
	local pink, white, roof = rgb(255, 170, 210), rgb(255, 250, 250), rgb(170, 110, 255)
	box(m, cf * CFrame.new(0, 10, 0), Vector3.new(40, 20, 26), pink, M.SmoothPlastic)
	for i = -4, 4 do
		box(m, cf * CFrame.new(i * 4.6, 21, -13), Vector3.new(2.6, 2.4, 1.6), white)
	end
	box(m, cf * CFrame.new(0, 6, -13.2), Vector3.new(8, 12, 0.6), rgb(120, 70, 40))
	for _, x in { -22, 22 } do
		for _, z in { -14, 14 } do
			local t = cf * CFrame.new(x, 0, z)
			cyl(m, t * CFrame.new(0, 15, 0), 30, 9, white)
			for i = 0, 5 do
				cyl(m, t * CFrame.new(0, 3 + i * 5, 0), 1.2, 9.3, i % 2 == 0 and rgb(255, 100, 160) or rgb(120, 220, 255))
			end
			Props.cone(m, t * CFrame.new(0, 30, 0), 12, 11, roof, M.SmoothPlastic, 5)
			ball(m, t * CFrame.new(0, 42.6, 0), 2, rgb(255, 230, 60), M.Neon)
		end
	end
	local mid = cf * CFrame.new(0, 20, 0)
	cyl(m, mid * CFrame.new(0, 10, 0), 20, 12, white)
	Props.cone(m, mid * CFrame.new(0, 20, 0), 16, 14, roof, M.SmoothPlastic, 5)
	-- Schokoladen-Fluss
	box(m, cf * CFrame.new(0, 0.3, -24), Vector3.new(60, 0.6, 8), rgb(110, 60, 30), M.SmoothPlastic, { CastShadow = false })
	for i = 1, 6 do
		Props.lollipop(m, cf * CFrame.new(-35 + i * 10, 0, -32), rng, 1.6)
	end
	Props.animate(m, "none")
	return m
end

function Landmarks.winter(parent, cf, rng)
	local m = persistent(Props.model("Eisberg", parent, cf))
	local rock, snow = rgb(150, 160, 175), rgb(250, 252, 255)
	Props.cone(m, cf * CFrame.new(-10, 0, 10), 70, 70, rock, M.Rock, 7)
	Props.cone(m, cf * CFrame.new(-10, 40, 10), 30, 30, snow, M.Snow, 5)
	Props.cone(m, cf * CFrame.new(22, 0, 18), 45, 46, rock, M.Rock, 6)
	Props.cone(m, cf * CFrame.new(22, 26, 18), 19, 20, snow, M.Snow, 4)
	-- Eisschloss
	local castle = cf * CFrame.new(10, 0, -22)
	for _, x in { -10, 0, 10 } do
		local h = x == 0 and 34 or 24
		cyl(m, castle * CFrame.new(x, h / 2, 0), h, 7, rgb(170, 225, 255), M.Glass, { Transparency = 0.2 })
		Props.cone(m, castle * CFrame.new(x, h, 0), 9, 8.5, rgb(120, 190, 255), M.Glass, 4)
	end
	box(m, castle * CFrame.new(0, 7, 0), Vector3.new(24, 14, 5), rgb(190, 235, 255), M.Ice, { Transparency = 0.15 })
	local glow = ball(m, castle * CFrame.new(0, 36, 0), 2.4, rgb(140, 255, 230), M.Neon)
	Props.light(glow, rgb(140, 255, 230), 40, 2)
	Creatures.snowman(m, cf * CFrame.new(-30, 0, -24) * CFrame.Angles(0, 0.6, 0), rng, 3)
	Props.animate(m, "none")
	return m
end

function Landmarks.western(parent, cf, rng)
	local m = persistent(Props.model("Tafelberg", parent, cf))
	local red, light = rgb(190, 110, 65), rgb(215, 150, 95)
	for i = 0, 3 do
		box(m, cf * CFrame.new(-12, 6 + i * 11, 10), Vector3.new(54 - i * 6, 11, 40 - i * 5), i % 2 == 0 and red or light, M.Sandstone)
	end
	box(m, cf * CFrame.new(30, 14, 22), Vector3.new(12, 28, 12), red, M.Sandstone)
	-- Wasserturm
	local wt = cf * CFrame.new(28, 0, -18)
	for _, x in { -3, 3 } do
		for _, z in { -3, 3 } do
			rod(m, (wt * CFrame.new(x, 0, z)).Position, (wt * CFrame.new(x * 0.7, 16, z * 0.7)).Position, 0.6, rgb(110, 75, 45), M.Wood)
		end
	end
	cyl(m, wt * CFrame.new(0, 21, 0), 10, 10, rgb(140, 95, 55), M.WoodPlanks)
	Props.cone(m, wt * CFrame.new(0, 26, 0), 4, 11, rgb(90, 60, 40), M.WoodPlanks, 3)
	-- Saloon-Fassade
	local saloon = cf * CFrame.new(-10, 0, -26)
	box(m, saloon * CFrame.new(0, 7, 0), Vector3.new(26, 14, 10), rgb(160, 105, 60), M.WoodPlanks)
	box(m, saloon * CFrame.new(0, 16, -4.6), Vector3.new(20, 5, 0.8), rgb(140, 90, 50), M.WoodPlanks)
	box(m, saloon * CFrame.new(0, 16, -5.1), Vector3.new(14, 2.4, 0.2), rgb(255, 220, 120), M.Neon)
	box(m, saloon * CFrame.new(0, 8, -5.3), Vector3.new(28, 0.6, 3), rgb(120, 80, 45), M.WoodPlanks)
	Creatures.bird(m, cf * CFrame.new(0, 60, 0), rng, "vulture", 30)
	Creatures.bird(m, cf * CFrame.new(0, 66, 0), rng, "vulture", 38)
	Props.animate(m, "none")
	return m
end

function Landmarks.space(parent, cf, rng)
	local m = persistent(Props.model("Raketenbasis", parent, cf))
	cyl(m, cf * CFrame.new(0, 1, 0), 2, 26, rgb(80, 80, 90), M.DiamondPlate)
	local rocket = cf * CFrame.new(0, 2, 0)
	cyl(m, rocket * CFrame.new(0, 20, 0), 36, 9, rgb(245, 245, 250), M.SmoothPlastic)
	for i = 0, 2 do
		cyl(m, rocket * CFrame.new(0, 8 + i * 12, 0), 1.2, 9.2, rgb(230, 50, 60))
	end
	Props.cone(m, rocket * CFrame.new(0, 38, 0), 12, 9, rgb(230, 50, 60), M.SmoothPlastic, 5)
	for i = 1, 4 do
		local a = i * math.pi / 2
		wedge(m, rocket * CFrame.Angles(0, a, 0) * CFrame.new(0, 4, 6), Vector3.new(0.8, 8, 4), rgb(230, 50, 60))
	end
	local window = ball(m, rocket * CFrame.new(0, 28, -4.3), 3, rgb(120, 220, 255), M.Glass, { Reflectance = 0.3 })
	local flame = box(m, rocket * CFrame.new(0, 1, 0), Vector3.new(4, 1, 4), rgb(255, 150, 50), M.Neon)
	Props.particles(flame, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(rgb(240, 240, 255)),
		Size = NumberSequence.new(4, 10),
		Transparency = NumberSequence.new(0.4, 1),
		Lifetime = NumberRange.new(2, 3),
		Rate = 8,
		Speed = NumberRange.new(4, 6),
		EmissionDirection = Enum.NormalId.Bottom,
	})
	Props.light(window, rgb(120, 220, 255), 16, 1)
	-- Kuppel
	local dome = cf * CFrame.new(-30, 0, 14)
	ball(m, dome, 30, rgb(160, 230, 255), M.Glass, { Transparency = 0.45 })
	cyl(m, dome * CFrame.new(0, 0.6, 0), 1.2, 31, rgb(200, 200, 210), M.Metal)
	-- Planet mit Ring am Himmel
	local planet = cf * CFrame.new(40, 110, 60)
	local pm = Props.model("Planet", m, planet)
	ball(pm, planet, 50, rgb(255, 150, 90), M.SmoothPlastic)
	ball(pm, planet * CFrame.new(-6, 8, -10), 30, rgb(255, 190, 120), M.SmoothPlastic, { CastShadow = false })
	cyl(pm, planet * CFrame.Angles(0.35, 0, 0.2), 0.6, 90, rgb(255, 230, 180), M.Neon, { Transparency = 0.55, CastShadow = false })
	Props.animate(pm, "spin", { Speed = 0.05 })
	Creatures.ufo(m, cf * CFrame.new(0, 55, 0), rng, 50)
	Props.animate(m, "none")
	return m
end

function Landmarks.haunted(parent, cf, rng)
	local m = persistent(Props.model("Spukschloss", parent, cf))
	local stone, roof, win = rgb(80, 80, 92), rgb(60, 30, 80), rgb(255, 220, 90)
	box(m, cf * CFrame.new(0, 12, 0), Vector3.new(36, 24, 22), stone, M.Cobblestone)
	for i = -3, 3 do
		box(m, cf * CFrame.new(i * 5, 25, -11), Vector3.new(3, 3, 1.6), stone, M.Cobblestone)
	end
	for _, x in { -18, 18 } do
		local t = cf * CFrame.new(x, 0, -6)
		cyl(m, t * CFrame.new(0, 19, 0), 38, 10, stone, M.Cobblestone)
		Props.cone(m, t * CFrame.new(0, 38, 0), 16, 12, roof, M.Slate, 5)
		for y = 1, 3 do
			box(m, t * CFrame.new(0, y * 9, -5.1), Vector3.new(1.8, 3, 0.3), win, M.Neon, { CastShadow = false })
		end
	end
	local keep = cf * CFrame.new(0, 24, 4)
	cyl(m, keep * CFrame.new(0, 12, 0), 24, 12, stone, M.Cobblestone)
	Props.cone(m, keep * CFrame.new(0, 24, 0), 20, 14, roof, M.Slate, 6)
	for i = -2, 2 do
		box(m, cf * CFrame.new(i * 6, 12, -11.1), Vector3.new(2, 4, 0.3), win, M.Neon, { CastShadow = false })
	end
	box(m, cf * CFrame.new(0, 5, -11.2), Vector3.new(7, 10, 0.4), rgb(50, 30, 25), M.Wood)
	local moon = ball(m, cf * CFrame.new(-60, 120, 80), 40, rgb(245, 245, 220), M.Neon, { CastShadow = false })
	Props.light(moon, rgb(200, 210, 255), 60, 1)
	for i = 1, 6 do
		Creatures.bird(m, cf * CFrame.new(0, 44 + i * 2, 0), rng, "bat", 12 + i * 4)
	end
	Creatures.ghost(m, cf * CFrame.new(0, 28, -14), rng, 1.8)
	Props.animate(m, "none")
	return m
end

function Landmarks.volcano(parent, cf, rng)
	local m = persistent(Props.model("Vulkan", parent, cf))
	local rock = rgb(55, 45, 45)
	for i = 0, 8 do
		local d = 100 - i * 9
		cyl(m, cf * CFrame.new(0, 5 + i * 9, 0), 10, d, rock:Lerp(rgb(30, 25, 25), i / 9), M.Basalt)
	end
	local crater = cf * CFrame.new(0, 85, 0)
	local lava = cyl(m, crater, 1, 24, rgb(255, 100, 20), M.Neon)
	Props.light(lava, rgb(255, 110, 30), 60, 4)
	Props.particles(lava, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(rgb(80, 70, 70), rgb(30, 25, 25)),
		Size = NumberSequence.new(10, 30),
		Transparency = NumberSequence.new(0.3, 1),
		Lifetime = NumberRange.new(5, 8),
		Rate = 6,
		Speed = NumberRange.new(8, 14),
		SpreadAngle = Vector2.new(20, 20),
	})
	Props.particles(lava, {
		Texture = "rbxasset://textures/particles/fire_main.dds",
		Color = ColorSequence.new(rgb(255, 220, 80), rgb(255, 60, 10)),
		LightEmission = 1,
		Size = NumberSequence.new(3, 0),
		Lifetime = NumberRange.new(1.5, 2.5),
		Rate = 25,
		Speed = NumberRange.new(20, 35),
		SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0, -25, 0),
	})
	-- Lavaströme
	for i = 1, 3 do
		local a = i * 2.1
		local top = crater.Position + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10)
		local bottom = cf.Position + Vector3.new(math.cos(a) * 48, 2, math.sin(a) * 48)
		rod(m, top, bottom, 4, rgb(255, 90, 20), M.Neon, { CastShadow = false })
	end
	Creatures.dragon(m, cf * CFrame.new(0, 100, 0), rng, 80, 1.6)
	Props.animate(m, "none")
	return m
end

return Landmarks
