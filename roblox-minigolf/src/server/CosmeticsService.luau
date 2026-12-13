-- Zeigt die ausgerüsteten Gegenstände: Ball-Skin, Schweif, Schläger in der Hand und Titel über dem Kopf.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared.Items)
local Progression = require(Shared.Progression)
local DataService = require(script.Parent.DataService)

local CosmeticsService = {}

local rgb = Color3.fromRGB
local M = Enum.Material

local function equipped(player: Player, category: string)
	local d = DataService.get(player)
	local id = d and d.equipped[category] or Items.Defaults[category]
	return Items.get(id) or Items.get(Items.Defaults[category])
end
CosmeticsService.equipped = equipped

local function weldTo(host: BasePart, p: BasePart)
	p.Anchored = false
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	local w = Instance.new("WeldConstraint")
	w.Part0 = host
	w.Part1 = p
	w.Parent = p
end

local function newPart(props)
	local p = Instance.new(props.ClassName or "Part")
	props.ClassName = nil
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	local parent = props.Parent
	props.Parent = nil
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function rainbowSequence()
	local keys = {}
	local colors = { rgb(255, 60, 60), rgb(255, 160, 40), rgb(255, 240, 60), rgb(60, 220, 90), rgb(60, 140, 255), rgb(170, 80, 255) }
	for i, c in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	return ColorSequence.new(keys)
end

---------------------------------------------------------------------------
-- Ball
---------------------------------------------------------------------------
function CosmeticsService.applyBall(part: BasePart, player: Player)
	for _, child in part:GetChildren() do
		if child:GetAttribute("Cosmetic") then
			child:Destroy()
		end
	end
	part:RemoveTag("RainbowBall")

	local item = equipped(player, "ball")
	local spec = item.ball
	part.Color = spec.Color
	part.Material = spec.Material or M.SmoothPlastic
	part.Reflectance = spec.Reflectance or 0
	part.Transparency = spec.Transparency or 0

	local function mark(inst)
		inst:SetAttribute("Cosmetic", true)
		return inst
	end

	local special = spec.Special
	if special == "fin" then
		local fin = mark(newPart({ ClassName = "WedgePart", Name = "Flosse", Size = Vector3.new(0.12, 0.6, 0.7), CFrame = part.CFrame * CFrame.new(0, 0.75, 0), Color = rgb(90, 115, 145), Parent = part }))
		weldTo(part, fin)
	elseif special == "eye" then
		local iris = mark(newPart({ Name = "Iris", Shape = Enum.PartType.Ball, Size = Vector3.new(0.55, 0.55, 0.55), CFrame = part.CFrame * CFrame.new(0, 0, -0.33), Color = rgb(60, 140, 255), Parent = part }))
		weldTo(part, iris)
		local pupil = mark(newPart({ Name = "Pupille", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = part.CFrame * CFrame.new(0, 0, -0.5), Color = rgb(15, 15, 20), Parent = part }))
		weldTo(part, pupil)
	elseif special == "sparkle" then
		local s = mark(Instance.new("Sparkles"))
		s.SparkleColor = spec.Color
		s.Parent = part
	elseif special == "fire" then
		local f = mark(Instance.new("Fire"))
		f.Size = 1.5
		f.Heat = 2
		f.Color = rgb(255, 140, 30)
		f.SecondaryColor = rgb(255, 230, 90)
		f.Parent = part
	elseif special == "rainbow" then
		part:AddTag("RainbowBall")
	elseif special == "galaxy" then
		local e = mark(Instance.new("ParticleEmitter"))
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(rgb(200, 150, 255), rgb(120, 200, 255))
		e.LightEmission = 1
		e.Size = NumberSequence.new(0.35, 0)
		e.Lifetime = NumberRange.new(0.5, 1)
		e.Rate = 20
		e.Speed = NumberRange.new(0.5, 1.5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Parent = part
		local l = mark(Instance.new("PointLight"))
		l.Color = rgb(170, 100, 255)
		l.Range = 8
		l.Brightness = 1.5
		l.Parent = part
	end

	-- Schweif
	local trailItem = equipped(player, "trail")
	local t = trailItem.trail
	if not t.Off then
		local width = t.Width or 1
		local a0 = mark(Instance.new("Attachment"))
		a0.Position = Vector3.new(0, 0.3 * width, 0)
		a0.Parent = part
		local a1 = mark(Instance.new("Attachment"))
		a1.Position = Vector3.new(0, -0.3 * width, 0)
		a1.Parent = part
		local trail = mark(Instance.new("Trail"))
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = t.Rainbow and rainbowSequence() or ColorSequence.new(t.Colors[1], t.Colors[2])
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.Lifetime = 0.45
		trail.MinLength = 0.05
		trail.LightEmission = t.Light or 0.2
		trail.WidthScale = NumberSequence.new(1, 0.2)
		trail.FaceCamera = true
		trail.Parent = part
		if t.Sparkle then
			local e = mark(Instance.new("ParticleEmitter"))
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new(t.Colors[1], t.Colors[2])
			e.LightEmission = 1
			e.Size = NumberSequence.new(0.4, 0)
			e.Lifetime = NumberRange.new(0.4, 0.8)
			e.Rate = 25
			e.Speed = NumberRange.new(0.2, 1)
			e.Parent = part
		end
	end
end

---------------------------------------------------------------------------
-- Schläger
---------------------------------------------------------------------------
local CLUB_LENGTH = 2.9
local CLUB_TILT = math.rad(35) -- Schaft zeigt schräg nach vorne zum Ball

-- Alles wird im Koordinatensystem der Hand gebaut und mit festem Versatz verschweißt,
-- damit der Schläger unabhängig von der aktuellen Animation immer gleich in der Hand liegt.
local function buildClub(model: Model, hand: BasePart, spec, isR6: boolean)
	local grip = CFrame.new(0, isR6 and -0.85 or -0.1, isR6 and 0 or -0.05) * CFrame.Angles(CLUB_TILT, 0, 0)
	local L = CLUB_LENGTH
	local function add(props)
		local localCf = props.CFrame
		props.CFrame = hand.CFrame * localCf
		props.Parent = model
		local p = newPart(props)
		p.Anchored = false
		p.Massless = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		local w = Instance.new("Weld")
		w.Part0 = hand
		w.Part1 = p
		w.C0 = localCf
		w.Parent = p
		return p
	end
	local style = spec.Style
	local shaftCf = grip * CFrame.new(0, -L / 2, 0)
	-- Schlägerkopf liegt waagerecht auf dem Boden, die Spitze zeigt vom Spieler weg
	local head = grip * CFrame.new(0, -L, 0) * CFrame.Angles(-CLUB_TILT, 0, 0)
	if style == "banana" then
		for i = 0, 4 do
			local t = i / 4
			add({ Name = "Banane", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), CFrame = grip * CFrame.new(0, -t * L, -math.sin(t * math.pi) * 0.5), Color = spec.Shaft, Material = spec.ShaftMaterial })
		end
		add({ Name = "Spitze", Size = Vector3.new(0.3, 0.3, 0.3), CFrame = grip * CFrame.new(0, -L - 0.3, 0), Color = spec.Head, Material = spec.HeadMaterial })
		return
	end
	-- Schaft
	add({
		Name = "Schaft",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(L, style == "bone" and 0.45 or 0.22, style == "bone" and 0.45 or 0.22),
		CFrame = shaftCf * CFrame.Angles(0, 0, math.pi / 2),
		Color = spec.Shaft,
		Material = spec.ShaftMaterial,
	})
	add({ Name = "Griff", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 0.3, 0.3), CFrame = grip * CFrame.new(0, -0.3, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(30, 30, 35), Material = M.SmoothPlastic })
	if style == "putter" then
		add({ Name = "Kopf", Size = Vector3.new(0.5, 0.4, 1.3), CFrame = head * CFrame.new(0, 0, -0.35), Color = spec.Head, Material = spec.HeadMaterial })
	elseif style == "bone" then
		for _, z in { -0.3, 0.3 } do
			add({ Name = "Knubbel", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = head * CFrame.new(0, 0, z), Color = spec.Head, Material = spec.HeadMaterial })
		end
	elseif style == "cactus" then
		for i = 1, 3 do
			add({ Name = "Stachel", Size = Vector3.new(0.05, 0.05, 0.4), CFrame = grip * CFrame.new(0, -i * 0.7, 0) * CFrame.Angles(0, i, 0), Color = rgb(240, 240, 200) })
		end
		add({ Name = "Kopf", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), CFrame = head, Color = spec.Head, Material = spec.HeadMaterial })
		add({ Name = "Blüte", Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), CFrame = grip * CFrame.new(0, 0.3, 0), Color = rgb(255, 90, 160) })
	elseif style == "fish" then
		local fish = add({ Name = "Fisch", Size = Vector3.new(0.5, 0.6, 1.6), CFrame = head * CFrame.new(0, 0.05, -0.35), Color = spec.Head, Material = spec.HeadMaterial })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = fish
		add({ ClassName = "WedgePart", Name = "Schwanz", Size = Vector3.new(0.1, 0.6, 0.5), CFrame = head * CFrame.new(0, 0.05, 0.6), Color = spec.Head })
	elseif style == "candycane" then
		for i = 1, 4 do
			add({ Name = "Streifen", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 0.25, 0.25), CFrame = grip * CFrame.new(0, -i * 0.6, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(230, 40, 60) })
		end
		add({ Name = "Kopf", Size = Vector3.new(0.45, 0.4, 1.1), CFrame = head * CFrame.new(0, 0, -0.3), Color = spec.Head, Material = spec.HeadMaterial })
	elseif style == "laser" then
		local blade = add({ Name = "Klinge", Shape = Enum.PartType.Cylinder, Size = Vector3.new(L - 0.8, 0.3, 0.3), CFrame = grip * CFrame.new(0, -L / 2 - 0.4, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = spec.Shaft, Material = M.Neon })
		local light = Instance.new("PointLight")
		light.Color = spec.Shaft
		light.Range = 8
		light.Brightness = 1.5
		light.Parent = blade
		add({ Name = "Kopf", Size = Vector3.new(0.5, 0.4, 1.2), CFrame = head * CFrame.new(0, 0, -0.35), Color = spec.Head, Material = spec.HeadMaterial })
	else
		add({ Name = "Kopf", Size = Vector3.new(0.5, 0.4, 1.3), CFrame = head * CFrame.new(0, 0, -0.35), Color = spec.Head, Material = spec.HeadMaterial })
	end
end

function CosmeticsService.removeClub(character: Model?)
	if not character then
		return
	end
	local old = character:FindFirstChild("Schläger")
	if old then
		old:Destroy()
	end
end

function CosmeticsService.giveClub(character: Model?, player: Player)
	if not character then
		return
	end
	CosmeticsService.removeClub(character)
	local hand = character:FindFirstChild("RightHand")
	local isR6 = false
	if not hand then
		hand = character:FindFirstChild("Right Arm")
		isR6 = true
	end
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Schläger"
	buildClub(model, hand, equipped(player, "club").club, isR6)
	model.Parent = character
end

---------------------------------------------------------------------------
-- Titel über dem Kopf
---------------------------------------------------------------------------
function CosmeticsService.applyTitle(character: Model?, player: Player)
	if not character then
		return
	end
	local head = character:FindFirstChild("Head")
	if not head then
		return
	end
	local gui = head:FindFirstChild("Titel")
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = "Titel"
		gui.Size = UDim2.fromOffset(200, 44)
		gui.StudsOffset = Vector3.new(0, 2.6, 0)
		gui.MaxDistance = 70
		gui.LightInfluence = 0
		local title = Instance.new("TextLabel")
		title.Name = "Titel"
		title.Size = UDim2.fromScale(1, 0.55)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.FredokaOne
		title.TextScaled = true
		title.TextStrokeTransparency = 0.4
		title.Parent = gui
		local level = Instance.new("TextLabel")
		level.Name = "Level"
		level.Size = UDim2.fromScale(1, 0.42)
		level.Position = UDim2.fromScale(0, 0.58)
		level.BackgroundTransparency = 1
		level.Font = Enum.Font.FredokaOne
		level.TextScaled = true
		level.TextColor3 = rgb(255, 255, 255)
		level.TextStrokeTransparency = 0.4
		level.Parent = gui
		gui.Parent = head
	end
	local item = equipped(player, "title")
	local d = DataService.get(player)
	local lvl = d and Progression.fromXp(d.xp) or 1
	gui.Titel.Text = item.title.Text
	gui.Titel.TextColor3 = item.title.Color
	gui.Level.Text = `Lv. {lvl}`
end

function CosmeticsService.refresh(player: Player, ballPart: BasePart?)
	local character = player.Character
	CosmeticsService.applyTitle(character, player)
	if character and character:FindFirstChild("Schläger") then
		CosmeticsService.giveClub(character, player)
	end
	if ballPart then
		CosmeticsService.applyBall(ballPart, player)
	end
end

return CosmeticsService
