-- Baukasten für Deko: Grundformen und viele kleine Requisiten (Bäume, Steine, Lampen …).
-- Alle Deko-Teile sind verankert, nicht anfassbar und werden vom Ball-Raycast ignoriert.
-- Jede Requisite bekommt ein CFrame am Boden (Blickrichtung = LookVector) und einen Zufallsgenerator.
local Props = {}

local rgb = Color3.fromRGB
local M = Enum.Material
local UP = CFrame.Angles(0, 0, math.pi / 2) -- dreht die Zylinder-Achse (X) nach oben

function Props.part(props)
	local p = Instance.new(props.ClassName or "Part")
	props.ClassName = nil
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local parent = props.Parent
	props.Parent = nil
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

function Props.decor(props)
	local castShadow = props.CastShadow
	props.CastShadow = nil
	local p = Props.part(props)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = castShadow ~= false
	return p
end

function Props.model(name, parent, pivot)
	local m = Instance.new("Model")
	m.Name = name
	if pivot then
		m.WorldPivot = pivot
	end
	m.Parent = parent
	return m
end

function Props.box(parent, cf, size, color, material, extra)
	local props = { Size = size, CFrame = cf, Color = color, Material = material or M.SmoothPlastic, Parent = parent }
	for k, v in extra or {} do
		props[k] = v
	end
	return Props.decor(props)
end

function Props.ball(parent, position, diameter, color, material, extra)
	local cf = typeof(position) == "CFrame" and position or CFrame.new(position)
	local props = {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(diameter, diameter, diameter),
		CFrame = cf,
		Color = color,
		Material = material or M.SmoothPlastic,
		Parent = parent,
	}
	for k, v in extra or {} do
		props[k] = v
	end
	return Props.decor(props)
end

-- Ellipsoid (Kugel, die man in jede Richtung strecken kann)
function Props.egg(parent, cf, size, color, material, extra)
	local p = Props.box(parent, cf, size, color, material, extra)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Zylinder entlang der Y-Achse von cf, Mitte bei cf
function Props.cyl(parent, cf, length, diameter, color, material, extra)
	local props = {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(length, diameter, diameter),
		CFrame = cf * UP,
		Color = color,
		Material = material or M.SmoothPlastic,
		Parent = parent,
	}
	for k, v in extra or {} do
		props[k] = v
	end
	return Props.decor(props)
end

-- Zylinder von Punkt a nach Punkt b
function Props.rod(parent, a, b, diameter, color, material, extra)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(mid, b) * CFrame.Angles(math.pi / 2, 0, 0)
	return Props.cyl(parent, cf, len, diameter, color, material, extra)
end

function Props.wedge(parent, cf, size, color, material, extra)
	local props = { ClassName = "WedgePart", Size = size, CFrame = cf, Color = color, Material = material or M.SmoothPlastic, Parent = parent }
	for k, v in extra or {} do
		props[k] = v
	end
	return Props.decor(props)
end

-- Kegel aus gestapelten Zylindern (für Tannen, Hüte, Hörner …)
function Props.cone(parent, cf, height, baseDiameter, color, material, steps)
	steps = steps or 4
	for i = 1, steps do
		local t = (i - 1) / steps
		local d = baseDiameter * (1 - t) + 0.15
		local h = height / steps
		Props.cyl(parent, cf * CFrame.new(0, h * (i - 0.5), 0), h + 0.02, d, color, material)
	end
end

function Props.light(part, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 12
	l.Brightness = brightness or 1.5
	l.Shadows = false
	l.Parent = part
	return l
end

function Props.particles(part, props)
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = part
	return e
end

-- Animation für den Client (DecorAnimator). type: spin, bob, sway, orbit, hop, dance, float
function Props.animate(model, animType, attrs)
	model:SetAttribute("AnimType", animType)
	for k, v in attrs or {} do
		model:SetAttribute(k, v)
	end
	model:AddTag("Anim")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model
end

-- Gelenk: Untermodell, das sich um pivot (Weltpunkt) dreht.
-- jointType "hinge" (schwingt hin und her) oder "spin" (dreht sich).
-- axis "X", "Y" oder "Z" im Koordinatensystem des Hauptmodells.
function Props.joint(rootModel, parentModel, name, pivotWorld, jointType, axis, amp, speed, phase)
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Joint", jointType)
	m:SetAttribute("Axis", axis)
	m:SetAttribute("Amp", amp or 0.4)
	m:SetAttribute("Speed", speed or 2)
	m:SetAttribute("Phase", phase or 0)
	m:SetAttribute("PivotPos", rootModel.WorldPivot:PointToObjectSpace(pivotWorld))
	m.Parent = parentModel
	return m
end

-- Augen: zwei weiße Kugeln mit Pupillen, cf zeigt nach vorne, Mitte zwischen den Augen
function Props.eyes(parent, cf, spacing, size, pupilColor)
	for _, s in { -1, 1 } do
		local eyeCf = cf * CFrame.new(s * spacing / 2, 0, 0)
		Props.ball(parent, eyeCf, size, rgb(255, 255, 255), M.SmoothPlastic, { CastShadow = false })
		Props.ball(parent, eyeCf * CFrame.new(0, 0, -size * 0.32), size * 0.5, pupilColor or rgb(20, 20, 25), M.SmoothPlastic, { CastShadow = false })
	end
end

---------------------------------------------------------------------------
-- Pflanzen
---------------------------------------------------------------------------

function Props.palm(parent, cf, rng, scale)
	scale = scale or 1
	local m = Props.model("Palme", parent, cf)
	local height = rng:NextNumber(9, 15) * scale
	local lean = rng:NextNumber(-0.22, 0.22)
	local base = cf * CFrame.Angles(lean, rng:NextNumber(0, math.pi * 2), 0)
	local segs = 5
	for i = 1, segs do
		local h = height / segs
		local c = base * CFrame.new(0, h * (i - 0.5), 0) * CFrame.Angles(0, 0, (i - 1) * 0.03)
		Props.cyl(m, c, h + 0.1, (1.25 - i * 0.07) * scale, i % 2 == 0 and rgb(150, 110, 65) or rgb(132, 95, 55), M.Wood)
	end
	local top = base * CFrame.new(0, height, 0)
	local crown = Props.joint(m, m, "Krone", top.Position, "hinge", "Z", 0.04, 1.3, rng:NextNumber(0, 6))
	for i = 1, 7 do
		local leaf = top * CFrame.Angles(0, i * math.pi * 2 / 7, 0) * CFrame.Angles(-0.45, 0, 0)
		Props.box(crown, leaf * CFrame.new(0, 0, -2.4 * scale), Vector3.new(1.8, 0.2, 5) * scale, rgb(52, 165, 72), M.Grass)
		Props.box(crown, leaf * CFrame.new(0, -0.9 * scale, -6 * scale) * CFrame.Angles(-0.5, 0, 0), Vector3.new(1.4, 0.18, 3.6) * scale, rgb(44, 150, 62), M.Grass)
	end
	for i = 1, 3 do
		Props.ball(m, top * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0.6 * scale, -0.6 * scale, 0), 1.1 * scale, rgb(110, 72, 40))
	end
	Props.animate(m, "none")
	return m
end

function Props.pine(parent, cf, rng, snowy, scale)
	scale = (scale or 1) * rng:NextNumber(0.8, 1.3)
	local m = Props.model("Tanne", parent, cf)
	Props.cyl(m, cf * CFrame.new(0, 1.5 * scale, 0), 3 * scale, 1.2 * scale, rgb(100, 70, 45), M.Wood)
	local green = rgb(40, 110, 60):Lerp(rgb(30, 90, 70), rng:NextNumber())
	for i = 0, 3 do
		local y = (2.5 + i * 2.4) * scale
		local d = (9 - i * 2) * scale
		Props.cone(m, cf * CFrame.new(0, y, 0), 3.2 * scale, d, green, M.Grass, 3)
		if snowy then
			Props.cyl(m, cf * CFrame.new(0, y + 1.4 * scale, 0), 0.4 * scale, d * 0.55, rgb(245, 250, 255), M.Snow)
		end
	end
	return m
end

function Props.roundTree(parent, cf, rng, leafColor, scale)
	scale = (scale or 1) * rng:NextNumber(0.8, 1.25)
	local m = Props.model("Baum", parent, cf)
	local h = 6 * scale
	Props.cyl(m, cf * CFrame.new(0, h / 2, 0), h, 1.3 * scale, rgb(110, 75, 45), M.Wood)
	local color = leafColor or rgb(70, 160, 70)
	for i = 1, 4 do
		local off = Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(-0.5, 1.5), rng:NextNumber(-2, 2)) * scale
		Props.ball(m, cf * CFrame.new(Vector3.new(0, h + 1.5 * scale, 0) + off), rng:NextNumber(4.5, 6.5) * scale, color:Lerp(rgb(255, 255, 255), rng:NextNumber(0, 0.12)), M.Grass)
	end
	return m
end

function Props.deadTree(parent, cf, rng, scale)
	scale = (scale or 1) * rng:NextNumber(0.9, 1.3)
	local m = Props.model("KahlerBaum", parent, cf)
	local color = rgb(55, 45, 45)
	local top = cf.Position + Vector3.new(0, 8 * scale, 0)
	Props.rod(m, cf.Position, top, 1.2 * scale, color, M.Wood)
	for i = 1, 5 do
		local a = i * 1.3 + rng:NextNumber(0, 0.6)
		local start = cf.Position + Vector3.new(0, (3 + i) * scale, 0)
		local tip = start + Vector3.new(math.cos(a) * 3.5, 2.5, math.sin(a) * 3.5) * scale
		Props.rod(m, start, tip, 0.45 * scale, color, M.Wood)
		Props.rod(m, tip, tip + Vector3.new(math.cos(a + 0.8) * 1.5, 1.2, math.sin(a + 0.8) * 1.5) * scale, 0.25 * scale, color, M.Wood)
	end
	return m
end

function Props.bush(parent, cf, rng, color, scale)
	scale = (scale or 1) * rng:NextNumber(0.7, 1.3)
	local m = Props.model("Busch", parent, cf)
	color = color or rgb(60, 150, 60)
	for _ = 1, 3 do
		local off = Vector3.new(rng:NextNumber(-1.2, 1.2), 0.9, rng:NextNumber(-1.2, 1.2)) * scale
		Props.ball(m, cf * CFrame.new(off), rng:NextNumber(2.2, 3.2) * scale, color:Lerp(rgb(30, 90, 30), rng:NextNumber(0, 0.3)), M.Grass, { CastShadow = false })
	end
	if rng:NextNumber() < 0.5 then
		for _ = 1, 4 do
			local off = Vector3.new(rng:NextNumber(-1.5, 1.5), rng:NextNumber(1.2, 2.2), rng:NextNumber(-1.5, 1.5)) * scale
			Props.ball(m, cf * CFrame.new(off), 0.5 * scale, ({ rgb(255, 90, 120), rgb(255, 230, 80), rgb(255, 255, 255) })[rng:NextInteger(1, 3)], M.SmoothPlastic, { CastShadow = false })
		end
	end
	return m
end

function Props.flowers(parent, cf, rng, colors)
	local m = Props.model("Blumen", parent, cf)
	colors = colors or { rgb(255, 80, 110), rgb(255, 220, 60), rgb(160, 110, 255), rgb(255, 255, 255) }
	for _ = 1, rng:NextInteger(4, 8) do
		local off = Vector3.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2.5, 2.5))
		local h = rng:NextNumber(0.8, 1.6)
		Props.cyl(m, cf * CFrame.new(off + Vector3.new(0, h / 2, 0)), h, 0.15, rgb(60, 140, 50), M.Grass, { CastShadow = false })
		Props.ball(m, cf * CFrame.new(off + Vector3.new(0, h, 0)), 0.65, colors[rng:NextInteger(1, #colors)], M.SmoothPlastic, { CastShadow = false })
	end
	return m
end

function Props.cactus(parent, cf, rng, scale)
	scale = (scale or 1) * rng:NextNumber(0.8, 1.4)
	local m = Props.model("Kaktus", parent, cf)
	local green = rgb(70, 140, 70)
	local h = 7 * scale
	Props.cyl(m, cf * CFrame.new(0, h / 2, 0), h, 1.6 * scale, green, M.Grass)
	Props.ball(m, cf * CFrame.new(0, h, 0), 1.6 * scale, green, M.Grass)
	for _, s in { -1, 1 } do
		if rng:NextNumber() < 0.8 then
			local y = rng:NextNumber(2.5, 4.5) * scale
			Props.cyl(m, cf * CFrame.new(s * 1.3 * scale, y, 0) * CFrame.Angles(0, 0, math.pi / 2), 1.6 * scale, 1.1 * scale, green, M.Grass)
			Props.cyl(m, cf * CFrame.new(s * 2 * scale, y + 1.3 * scale, 0), 2.6 * scale, 1.1 * scale, green, M.Grass)
			Props.ball(m, cf * CFrame.new(s * 2 * scale, y + 2.6 * scale, 0), 1.1 * scale, green, M.Grass)
		end
	end
	if rng:NextNumber() < 0.4 then
		Props.ball(m, cf * CFrame.new(0, h + 0.8 * scale, 0), 0.8 * scale, rgb(255, 100, 160), M.SmoothPlastic)
	end
	return m
end

function Props.mushroom(parent, cf, rng, capColor, scale)
	scale = (scale or 1) * rng:NextNumber(0.7, 1.5)
	local m = Props.model("Pilz", parent, cf)
	Props.cyl(m, cf * CFrame.new(0, 1.2 * scale, 0), 2.4 * scale, 0.9 * scale, rgb(245, 235, 215))
	local cap = Props.egg(m, cf * CFrame.new(0, 2.5 * scale, 0), Vector3.new(3.4, 1.8, 3.4) * scale, capColor or rgb(230, 50, 50))
	cap.CastShadow = true
	for i = 1, 5 do
		local a = i * 1.25
		Props.ball(m, cf * CFrame.new(math.cos(a) * 1 * scale, 3.15 * scale, math.sin(a) * 1 * scale), 0.5 * scale, rgb(255, 255, 255), M.SmoothPlastic, { CastShadow = false })
	end
	return m
end

---------------------------------------------------------------------------
-- Steine und Gelände
---------------------------------------------------------------------------

function Props.rock(parent, cf, rng, color, material, scale)
	scale = (scale or 1) * rng:NextNumber(0.6, 1.5)
	local m = Props.model("Fels", parent, cf)
	color = color or rgb(130, 130, 135)
	for i = 1, rng:NextInteger(2, 3) do
		local size = Vector3.new(rng:NextNumber(2, 4), rng:NextNumber(1.5, 3), rng:NextNumber(2, 4)) * scale
		local off = Vector3.new(rng:NextNumber(-1, 1), size.Y / 2 - 0.3, rng:NextNumber(-1, 1)) * (i == 1 and 0 or 1)
		Props.box(m, cf * CFrame.new(off) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)), size, color:Lerp(rgb(0, 0, 0), rng:NextNumber(0, 0.15)), material or M.Rock)
	end
	return m
end

function Props.crystal(parent, cf, rng, color, scale)
	scale = (scale or 1) * rng:NextNumber(0.7, 1.4)
	local m = Props.model("Kristall", parent, cf)
	for i = 1, rng:NextInteger(3, 5) do
		local h = rng:NextNumber(2.5, 5) * scale
		local tilt = CFrame.Angles(rng:NextNumber(-0.45, 0.45), rng:NextNumber(0, 6), rng:NextNumber(-0.45, 0.45))
		local base = cf * tilt
		Props.box(m, base * CFrame.new(0, h / 2, 0), Vector3.new(0.9, h, 0.9) * Vector3.new(scale, 1, scale), color, M.Neon, { Transparency = 0.15, CastShadow = false })
		Props.wedge(m, base * CFrame.new(0, h + 0.4 * scale, 0), Vector3.new(0.9 * scale, 0.8 * scale, 0.9 * scale), color, M.Neon, { CastShadow = false })
		if i == 1 then
			Props.light(m:FindFirstChildWhichIsA("BasePart"), color, 10, 1)
		end
	end
	return m
end

---------------------------------------------------------------------------
-- Gebautes
---------------------------------------------------------------------------

function Props.lamp(parent, cf, color, style)
	local m = Props.model("Laterne", parent, cf)
	local pole = style == "wood" and rgb(110, 75, 45) or rgb(45, 45, 55)
	Props.cyl(m, cf * CFrame.new(0, 0.3, 0), 0.6, 1.4, pole, M.Metal)
	Props.cyl(m, cf * CFrame.new(0, 3.5, 0), 7, 0.35, pole, M.Metal)
	local bulb = Props.ball(m, cf * CFrame.new(0, 7.4, 0), 1.3, color or rgb(255, 230, 160), M.Neon, { CastShadow = false })
	Props.cyl(m, cf * CFrame.new(0, 8.15, 0), 0.25, 1.6, pole, M.Metal)
	Props.light(bulb, color or rgb(255, 220, 150), 18, 1.2)
	return m
end

function Props.torch(parent, cf, color)
	if typeof(color) ~= "Color3" then
		color = nil -- als Streu-Deko wird ein Zufallsgenerator übergeben
	end
	local m = Props.model("Fackel", parent, cf)
	Props.cyl(m, cf * CFrame.new(0, 1.8, 0), 3.6, 0.4, rgb(90, 60, 40), M.Wood)
	local head = Props.cyl(m, cf * CFrame.new(0, 3.8, 0), 0.6, 0.8, rgb(60, 50, 45), M.Metal)
	local fire = Instance.new("Fire")
	fire.Size = 2.5
	fire.Heat = 6
	fire.Color = color or rgb(255, 140, 40)
	fire.SecondaryColor = rgb(255, 230, 120)
	fire.Parent = head
	Props.light(head, color or rgb(255, 160, 80), 16, 1.4)
	return m
end

function Props.bench(parent, cf, color)
	local m = Props.model("Bank", parent, cf)
	color = color or rgb(160, 110, 70)
	Props.box(m, cf * CFrame.new(0, 1.4, 0), Vector3.new(5, 0.3, 1.6), color, M.WoodPlanks)
	Props.box(m, cf * CFrame.new(0, 2.4, 0.75), Vector3.new(5, 1.4, 0.25), color, M.WoodPlanks)
	for _, s in { -2, 2 } do
		Props.box(m, cf * CFrame.new(s, 0.65, 0), Vector3.new(0.3, 1.3, 1.4), rgb(50, 50, 55), M.Metal)
	end
	return m
end

function Props.fence(parent, a, b, color, height)
	local m = Props.model("Zaun", parent, CFrame.new(a))
	height = height or 2.4
	color = color or rgb(240, 235, 225)
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / 3))
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		Props.box(m, CFrame.new(p + Vector3.new(0, height / 2, 0)), Vector3.new(0.4, height, 0.4), color, M.Wood)
	end
	for _, y in { height * 0.4, height * 0.8 } do
		local mid = (a + b) / 2 + Vector3.new(0, y, 0)
		Props.box(m, CFrame.lookAt(mid, b + Vector3.new(0, y, 0)), Vector3.new(0.2, 0.3, len), color, M.Wood)
	end
	return m
end

function Props.barrel(parent, cf, rng, color)
	local m = Props.model("Fass", parent, cf)
	Props.cyl(m, cf * CFrame.new(0, 1.3, 0), 2.6, 2, color or rgb(130, 85, 50), M.WoodPlanks)
	for _, y in { 0.5, 2.1 } do
		Props.cyl(m, cf * CFrame.new(0, y, 0), 0.25, 2.1, rgb(70, 70, 75), M.Metal)
	end
	return m
end

function Props.crate(parent, cf, rng, size)
	size = size or rng:NextNumber(1.8, 2.8)
	local m = Props.model("Kiste", parent, cf)
	Props.box(m, cf * CFrame.new(0, size / 2, 0) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), Vector3.new(size, size, size), rgb(170, 125, 75), M.WoodPlanks)
	return m
end

function Props.umbrella(parent, cf, rng)
	local m = Props.model("Sonnenschirm", parent, cf)
	local colors = { rgb(255, 80, 80), rgb(255, 210, 60), rgb(80, 170, 255), rgb(255, 120, 200) }
	local c1, c2 = colors[rng:NextInteger(1, #colors)], rgb(255, 255, 255)
	local tilt = cf * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15))
	Props.cyl(m, tilt * CFrame.new(0, 3.5, 0), 7, 0.25, rgb(240, 240, 240))
	for i = 1, 8 do
		local seg = tilt * CFrame.new(0, 6.8, 0) * CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.Angles(0.32, 0, 0)
		Props.box(m, seg * CFrame.new(0, 0, -1.9), Vector3.new(1.55, 0.12, 3.9), i % 2 == 0 and c1 or c2, M.Fabric)
	end
	-- Handtuch
	Props.box(m, cf * CFrame.new(2.5, 0.06, 1) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), Vector3.new(2.2, 0.1, 4.5), colors[rng:NextInteger(1, #colors)], M.Fabric, { CastShadow = false })
	return m
end

function Props.balloon(parent, cf, color, rng)
	local m = Props.model("Ballon", parent, cf)
	local top = cf * CFrame.new(0, 10, 0)
	Props.egg(m, top, Vector3.new(3, 3.6, 3), color, M.SmoothPlastic, { Reflectance = 0.1 })
	Props.rod(m, top.Position - Vector3.new(0, 1.8, 0), cf.Position + Vector3.new(0, 2, 0), 0.06, rgb(240, 240, 240))
	Props.animate(m, "bob", { Speed = rng:NextNumber(0.8, 1.4), Amp = 0.8, Phase = rng:NextNumber(0, 6) })
	return m
end

function Props.cloud(parent, cf, rng, color)
	local m = Props.model("Wolke", parent, cf)
	color = color or rgb(255, 255, 255)
	for i = 1, rng:NextInteger(4, 7) do
		local off = Vector3.new((i - 3) * 5 + rng:NextNumber(-2, 2), rng:NextNumber(-1, 2), rng:NextNumber(-3, 3))
		Props.ball(m, cf * CFrame.new(off), rng:NextNumber(7, 12), color, M.SmoothPlastic, { CastShadow = false, Transparency = 0.05 })
	end
	Props.animate(m, "bob", { Speed = 0.3, Amp = 2, Phase = rng:NextNumber(0, 6) })
	return m
end

function Props.flag(parent, cf, color, rng)
	local m = Props.model("Fahne", parent, cf)
	Props.cyl(m, cf * CFrame.new(0, 5, 0), 10, 0.3, rgb(230, 230, 230), M.Metal)
	Props.ball(m, cf * CFrame.new(0, 10.1, 0), 0.6, rgb(255, 215, 0), M.Metal)
	local cloth = Props.joint(m, m, "Tuch", (cf * CFrame.new(0, 9, 0)).Position, "hinge", "Y", 0.35, 2.4, rng and rng:NextNumber(0, 6) or 0)
	Props.box(cloth, cf * CFrame.new(1.6, 8.9, 0), Vector3.new(3.2, 2, 0.1), color, M.Fabric)
	Props.animate(m, "none")
	return m
end

---------------------------------------------------------------------------
-- Süßigkeiten
---------------------------------------------------------------------------

function Props.lollipop(parent, cf, rng, scale)
	scale = (scale or 1) * rng:NextNumber(0.8, 1.6)
	local m = Props.model("Lolli", parent, cf)
	local h = 7 * scale
	Props.cyl(m, cf * CFrame.new(0, h / 2, 0), h, 0.45 * scale, rgb(250, 250, 250))
	local colors = { rgb(255, 80, 150), rgb(120, 200, 255), rgb(255, 220, 70), rgb(140, 240, 120), rgb(200, 120, 255) }
	local c = colors[rng:NextInteger(1, #colors)]
	local head = cf * CFrame.new(0, h + 2 * scale, 0)
	local disc = Props.joint(m, m, "Scheibe", head.Position, "spin", "Z", 0, rng:NextNumber(0.4, 1), 0)
	Props.cyl(disc, head * CFrame.Angles(math.pi / 2, 0, 0), 0.8 * scale, 4.4 * scale, rgb(255, 255, 255))
	for i = 1, 3 do
		Props.cyl(disc, head * CFrame.Angles(math.pi / 2, 0, 0), 0.85 * scale, (4.4 - i * 1.2) * scale, i % 2 == 1 and c or rgb(255, 255, 255))
	end
	Props.animate(m, "none")
	return m
end

function Props.candyCane(parent, cf, rng, scale)
	scale = (scale or 1) * rng:NextNumber(0.8, 1.4)
	local m = Props.model("Zuckerstange", parent, cf)
	local red, white = rgb(230, 40, 60), rgb(255, 255, 255)
	local segs = 7
	for i = 1, segs do
		Props.cyl(m, cf * CFrame.new(0, (i - 0.5) * scale, 0), 1.02 * scale, 0.9 * scale, i % 2 == 0 and red or white)
	end
	local top = cf * CFrame.new(0, segs * scale, 0)
	for i = 1, 6 do
		local a = i / 6 * math.pi
		local p = top * CFrame.new(0.9 * scale - math.cos(a) * 0.9 * scale, math.sin(a) * 0.9 * scale, 0)
		Props.ball(m, p, 0.95 * scale, i % 2 == 0 and red or white)
	end
	return m
end

function Props.gumdrop(parent, cf, rng, scale)
	scale = (scale or 1) * rng:NextNumber(0.7, 1.5)
	local m = Props.model("Gummitropfen", parent, cf)
	local colors = { rgb(255, 80, 120), rgb(255, 200, 40), rgb(110, 230, 110), rgb(120, 160, 255), rgb(220, 110, 255) }
	Props.egg(m, cf * CFrame.new(0, 1.2 * scale, 0), Vector3.new(3, 3.4, 3) * scale, colors[rng:NextInteger(1, #colors)], M.Glass, { Transparency = 0.15 })
	return m
end

function Props.donut(parent, cf, rng, scale)
	scale = (scale or 1) * rng:NextNumber(0.8, 1.3)
	local m = Props.model("Donut", parent, cf)
	local center = cf * CFrame.new(0, 3 * scale, 0)
	local ring = Props.joint(m, m, "Ring", center.Position, "spin", "Y", 0, 0.5, 0)
	local icing = ({ rgb(255, 120, 190), rgb(120, 70, 40), rgb(255, 240, 200) })[rng:NextInteger(1, 3)]
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local p = center * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(math.cos(a) * 2 * scale, 0, math.sin(a) * 2 * scale)
		Props.ball(ring, p, 1.9 * scale, rgb(220, 170, 100))
		Props.ball(ring, p * CFrame.new(0, -0.5 * scale, 0), 1.5 * scale, icing)
	end
	Props.animate(m, "bob", { Speed = 1, Amp = 0.5 })
	return m
end

---------------------------------------------------------------------------
-- Grusel
---------------------------------------------------------------------------

function Props.gravestone(parent, cf, rng)
	local m = Props.model("Grabstein", parent, cf)
	local tilt = cf * CFrame.Angles(rng:NextNumber(-0.12, 0.12), rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.1, 0.1))
	local grey = rgb(120, 120, 130):Lerp(rgb(80, 80, 90), rng:NextNumber())
	if rng:NextNumber() < 0.6 then
		Props.box(m, tilt * CFrame.new(0, 1.5, 0), Vector3.new(2.4, 3, 0.7), grey, M.Slate)
		Props.cyl(m, tilt * CFrame.new(0, 3, 0) * CFrame.Angles(math.pi / 2, 0, 0), 0.7, 2.4, grey, M.Slate)
	else
		Props.box(m, tilt * CFrame.new(0, 2, 0), Vector3.new(0.6, 4, 0.6), grey, M.Slate)
		Props.box(m, tilt * CFrame.new(0, 2.8, 0), Vector3.new(2.4, 0.6, 0.6), grey, M.Slate)
	end
	Props.box(m, cf * CFrame.new(0, 0.1, 2), Vector3.new(2.6, 0.3, 3.5), rgb(70, 55, 45), M.Ground, { CastShadow = false })
	return m
end

function Props.pumpkin(parent, cf, rng, scale)
	scale = (scale or 1) * rng:NextNumber(0.7, 1.4)
	local m = Props.model("Kürbis", parent, cf)
	local orange = rgb(255, 130, 20)
	local body = cf * CFrame.new(0, 1.3 * scale, 0)
	for i = 1, 5 do
		Props.egg(m, body * CFrame.Angles(0, i * math.pi / 5, 0), Vector3.new(1.6, 2.6, 3) * scale, orange, M.SmoothPlastic)
	end
	Props.cyl(m, body * CFrame.new(0, 1.4 * scale, 0), 0.8 * scale, 0.4 * scale, rgb(80, 120, 40))
	-- Gesicht leuchtet
	local face = body * CFrame.new(0, 0.1 * scale, -1.45 * scale)
	for _, s in { -1, 1 } do
		Props.wedge(m, face * CFrame.new(s * 0.55 * scale, 0.45 * scale, 0) * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(0.5, 0.15, 0.5) * scale, rgb(255, 230, 90), M.Neon, { CastShadow = false })
	end
	local mouth = Props.box(m, face * CFrame.new(0, -0.45 * scale, 0), Vector3.new(1.4, 0.35, 0.15) * scale, rgb(255, 230, 90), M.Neon, { CastShadow = false })
	Props.light(mouth, rgb(255, 170, 60), 10, 1.2)
	return m
end

function Props.spiderWeb(parent, cf, size)
	local m = Props.model("Spinnennetz", parent, cf)
	local white = rgb(230, 230, 240)
	for i = 0, 5 do
		local a = i / 6 * math.pi
		Props.box(m, cf * CFrame.Angles(0, 0, a), Vector3.new(size, 0.06, 0.06), white, M.SmoothPlastic, { Transparency = 0.3, CastShadow = false })
	end
	return m
end

---------------------------------------------------------------------------
-- Wilder Westen
---------------------------------------------------------------------------

function Props.haybale(parent, cf, rng)
	local m = Props.model("Heuballen", parent, cf)
	Props.cyl(m, cf * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.pi / 2), 3.2, 2.6, rgb(225, 190, 90), M.Fabric)
	return m
end

function Props.skull(parent, cf, rng, scale)
	scale = scale or 1
	local m = Props.model("Schädel", parent, cf)
	local bone = rgb(240, 235, 215)
	Props.egg(m, cf * CFrame.new(0, 0.7 * scale, 0), Vector3.new(1.8, 1.4, 2.4) * scale, bone)
	for _, s in { -1, 1 } do
		Props.rod(m, (cf * CFrame.new(s * 0.7 * scale, 1 * scale, -0.6 * scale)).Position, (cf * CFrame.new(s * 2.2 * scale, 1.8 * scale, -0.4 * scale)).Position, 0.35 * scale, bone)
	end
	return m
end

---------------------------------------------------------------------------
-- Weltraum / Vulkan / Winter
---------------------------------------------------------------------------

function Props.moonRock(parent, cf, rng, scale)
	return Props.rock(parent, cf, rng, rgb(150, 150, 160), M.Slate, scale)
end

function Props.antenna(parent, cf, rng)
	local m = Props.model("Antenne", parent, cf)
	Props.cyl(m, cf * CFrame.new(0, 3, 0), 6, 0.4, rgb(200, 200, 210), M.Metal)
	local dishPos = (cf * CFrame.new(0, 6, 0)).Position
	local dish = Props.joint(m, m, "Schüssel", dishPos, "spin", "Y", 0, 0.6, rng:NextNumber(0, 6))
	Props.cyl(dish, CFrame.new(dishPos) * CFrame.Angles(0.6, 0, 0), 0.4, 4, rgb(230, 230, 240), M.Metal)
	local tip = Props.ball(dish, CFrame.new(dishPos) * CFrame.Angles(0.6, 0, 0) * CFrame.new(0, 1.2, 0), 0.5, rgb(255, 60, 60), M.Neon)
	Props.light(tip, rgb(255, 60, 60), 8, 1)
	Props.animate(m, "none")
	return m
end

function Props.lavaVent(parent, cf, rng)
	local m = Props.model("Lavaquelle", parent, cf)
	Props.rock(m, cf, rng, rgb(40, 35, 35), M.Basalt, 1.2)
	local glow = Props.cyl(m, cf * CFrame.new(0, 1.6, 0), 0.3, 2, rgb(255, 110, 20), M.Neon, { CastShadow = false })
	Props.light(glow, rgb(255, 100, 30), 14, 2)
	Props.particles(glow, {
		Texture = "rbxasset://textures/particles/fire_main.dds",
		Color = ColorSequence.new(rgb(255, 200, 60), rgb(255, 60, 10)),
		LightEmission = 1,
		Size = NumberSequence.new(1.2, 0),
		Lifetime = NumberRange.new(0.6, 1.2),
		Rate = 14,
		Speed = NumberRange.new(6, 10),
		SpreadAngle = Vector2.new(15, 15),
		Acceleration = Vector3.new(0, -8, 0),
	})
	return m
end

function Props.snowPile(parent, cf, rng)
	local m = Props.model("Schneehaufen", parent, cf)
	for _ = 1, 3 do
		Props.egg(m, cf * CFrame.new(rng:NextNumber(-1.5, 1.5), 0.4, rng:NextNumber(-1.5, 1.5)), Vector3.new(rng:NextNumber(3, 5), 1.8, rng:NextNumber(3, 5)), rgb(250, 252, 255), M.Snow, { CastShadow = false })
	end
	return m
end

function Props.iceSpike(parent, cf, rng)
	local m = Props.model("Eiszapfen", parent, cf)
	for _ = 1, rng:NextInteger(2, 4) do
		local h = rng:NextNumber(3, 7)
		local base = cf * CFrame.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3))
		Props.cone(m, base, h, rng:NextNumber(1.2, 2), rgb(170, 225, 255), M.Glass, 4)
	end
	return m
end

function Props.present(parent, cf, rng)
	local m = Props.model("Geschenk", parent, cf)
	local colors = { rgb(230, 50, 60), rgb(60, 160, 80), rgb(60, 120, 230), rgb(250, 200, 50) }
	local s = rng:NextNumber(1.5, 2.6)
	local rot = cf * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0)
	Props.box(m, rot * CFrame.new(0, s / 2, 0), Vector3.new(s, s, s), colors[rng:NextInteger(1, #colors)])
	Props.box(m, rot * CFrame.new(0, s / 2, 0), Vector3.new(s + 0.05, s + 0.05, 0.3), rgb(255, 255, 255))
	Props.box(m, rot * CFrame.new(0, s / 2, 0), Vector3.new(0.3, s + 0.05, s + 0.05), rgb(255, 255, 255))
	return m
end

---------------------------------------------------------------------------
-- Wasser
---------------------------------------------------------------------------

function Props.buoy(parent, cf, rng)
	local m = Props.model("Boje", parent, cf)
	Props.cyl(m, cf * CFrame.new(0, 0.8, 0), 1.6, 2.2, rgb(240, 60, 50))
	Props.cyl(m, cf * CFrame.new(0, 1.8, 0), 0.6, 2.25, rgb(255, 255, 255))
	local lamp = Props.ball(m, cf * CFrame.new(0, 2.6, 0), 0.6, rgb(255, 230, 120), M.Neon)
	Props.light(lamp, rgb(255, 220, 120), 10, 1)
	Props.animate(m, "bob", { Speed = rng:NextNumber(1, 1.6), Amp = 0.4, Phase = rng:NextNumber(0, 6), Tilt = 0.12 })
	return m
end

function Props.sailboat(parent, cf, rng, sailColor)
	local m = Props.model("Segelboot", parent, cf)
	local hull = rgb(250, 250, 250)
	Props.box(m, cf * CFrame.new(0, 0.6, 0), Vector3.new(5, 1.6, 12), hull, M.WoodPlanks)
	Props.wedge(m, cf * CFrame.new(0, 0.6, -8) * CFrame.Angles(0, math.pi, 0), Vector3.new(5, 1.6, 4), hull, M.WoodPlanks)
	Props.box(m, cf * CFrame.new(0, 1.45, 0), Vector3.new(5.1, 0.25, 12.1), rgb(30, 80, 160))
	Props.cyl(m, cf * CFrame.new(0, 7, -1), 12, 0.4, rgb(130, 90, 55), M.Wood)
	Props.wedge(m, cf * CFrame.new(0.15, 7.5, 1.5) * CFrame.Angles(0, -math.pi / 2, 0), Vector3.new(0.12, 10, 5), sailColor or rgb(255, 255, 255), M.Fabric)
	Props.animate(m, "bob", { Speed = rng:NextNumber(0.6, 1), Amp = 0.5, Phase = rng:NextNumber(0, 6), Tilt = 0.08 })
	return m
end

return Props
