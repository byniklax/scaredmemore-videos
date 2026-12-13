-- Effekte und Geräusche: Einloch-Explosionen (je nach gekauftem Effekt), Platscher,
-- Sprünge, Portale, Münzen. Alles nur auf dem Client.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Items = require(Shared.Items)

local Effects = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local sounds = {}
local function sound(name, volume, speed)
	local id = Config.Sounds[name]
	if not id or id == "" then
		return nil
	end
	local s = sounds[name]
	if not s then
		s = Instance.new("Sound")
		s.Name = name
		s.SoundId = id
		s.Volume = volume or 0.6
		s.Parent = SoundService
		sounds[name] = s
	end
	s.PlaybackSpeed = speed or 1
	return s
end

function Effects.play(name: string, volume: number?, speed: number?)
	local s = sound(name, volume, speed)
	if s then
		pcall(function()
			SoundService:PlayLocalSound(s)
		end)
	end
end

-- Geräusch an einem Ort in der Welt (leiser, wenn weit weg)
function Effects.playAt(name: string, position: Vector3, volume: number?, speed: number?)
	local id = Config.Sounds[name]
	if not id or id == "" then
		return
	end
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.one * 0.2
	holder.CFrame = CFrame.new(position)
	holder.Parent = workspace.CurrentCamera
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 0.7
	s.PlaybackSpeed = speed or 1
	s.RollOffMinDistance = 20
	s.RollOffMaxDistance = 160
	s.Parent = holder
	s:Play()
	Debris:AddItem(holder, 4)
end

local function burstPart(position: Vector3)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.5
	p.CFrame = CFrame.new(position)
	p.Parent = workspace.CurrentCamera
	Debris:AddItem(p, 5)
	return p
end

local function emitter(parent, props, count)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	e:Emit(count)
	return e
end

local function colorSeq(colors)
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local kps = {}
	for i, c in colors do
		table.insert(kps, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	return ColorSequence.new(kps)
end

-- Einlochen: Stil kommt vom ausgerüsteten Effekt des Spielers
function Effects.sink(position: Vector3, effectId: string?, big: boolean?)
	local item = Items.get(effectId) or Items.get("fx_none")
	local fx = item and item.effect or { Style = "sparkle", Colors = { Color3.new(1, 1, 1) } }
	local p = burstPart(position + Vector3.new(0, 0.6, 0))
	local colors = fx.Colors
	local mult = big and 2 or 1
	if fx.Style == "confetti" then
		for _, c in colors do
			emitter(p, {
				Texture = SPARK, Color = ColorSequence.new(c), Size = NumberSequence.new(0.5, 0.2),
				Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(18, 30), SpreadAngle = Vector2.new(40, 40),
				Acceleration = Vector3.new(0, -30, 0), Drag = 2, RotSpeed = NumberRange.new(-200, 200),
				EmissionDirection = Enum.NormalId.Top, LightEmission = 0.3,
			}, 20 * mult)
		end
	elseif fx.Style == "fireworks" then
		for i = 1, 3 * mult do
			task.delay(i * 0.18, function()
				local q = burstPart(position + Vector3.new(math.random(-4, 4), 8 + math.random() * 6, math.random(-4, 4)))
				emitter(q, {
					Texture = SPARK, Color = ColorSequence.new(colors[(i - 1) % #colors + 1]), Size = NumberSequence.new(0.8, 0),
					Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(14, 22), SpreadAngle = Vector2.new(180, 180),
					Acceleration = Vector3.new(0, -12, 0), Drag = 3, LightEmission = 1,
				}, 45)
				Effects.playAt("Cup", q.Position, 0.5, 0.6 + math.random() * 0.3)
			end)
		end
	elseif fx.Style == "lightning" then
		local beamTop = burstPart(position + Vector3.new(0, 40, 0))
		local a0 = Instance.new("Attachment")
		a0.Parent = beamTop
		local a1 = Instance.new("Attachment")
		a1.Parent = p
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Color = colorSeq(colors)
		beam.LightEmission = 1
		beam.Width0 = 2
		beam.Width1 = 0.8
		beam.Segments = 12
		beam.CurveSize0 = 6
		beam.CurveSize1 = -6
		beam.FaceCamera = true
		beam.Parent = beamTop
		local light = Instance.new("PointLight")
		light.Color = colors[1]
		light.Brightness = 8
		light.Range = 30
		light.Parent = p
		Debris:AddItem(beam, 0.35)
		Debris:AddItem(light, 0.35)
		emitter(p, {
			Texture = SPARK, Color = colorSeq(colors), Size = NumberSequence.new(0.7, 0),
			Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(10, 20), SpreadAngle = Vector2.new(180, 180), LightEmission = 1,
		}, 40 * mult)
	else
		emitter(p, {
			Texture = SPARK, Color = colorSeq(colors), Size = NumberSequence.new(0.7, 0),
			Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(180, 30),
			EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -8, 0), LightEmission = 1,
		}, 30 * mult)
	end
	if big then
		-- Hole-in-One: goldene Fontäne
		emitter(p, {
			Texture = SPARK, Color = ColorSequence.new(Color3.fromRGB(255, 230, 90), Color3.fromRGB(255, 160, 30)),
			Size = NumberSequence.new(1, 0), Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(25, 40),
			SpreadAngle = Vector2.new(15, 15), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -25, 0), LightEmission = 1,
		}, 80)
	end
end

function Effects.splash(position: Vector3, kind: string?)
	local p = burstPart(position)
	local water = kind ~= "chasm"
	emitter(p, {
		Texture = water and SPARK or SMOKE,
		Color = ColorSequence.new(water and Color3.fromRGB(170, 220, 255) or Color3.fromRGB(120, 110, 100)),
		Size = NumberSequence.new(water and 0.6 or 1.5, 0), Lifetime = NumberRange.new(0.6, 1),
		Speed = NumberRange.new(8, 14), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -30, 0), Transparency = NumberSequence.new(0.2, 1),
	}, 30)
	if water then
		Effects.playAt("Splash", position, 0.8)
	end
end

function Effects.puff(position: Vector3, color: Color3?)
	local p = burstPart(position)
	emitter(p, {
		Texture = SPARK, Color = ColorSequence.new(color or Color3.fromRGB(200, 120, 255)),
		Size = NumberSequence.new(0.6, 0), Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(180, 180), LightEmission = 1,
	}, 25)
end

-- Konfetti vor der Kamera (Sieg, Level-Aufstieg)
function Effects.screenConfetti()
	local cam = workspace.CurrentCamera
	local p = burstPart(cam.CFrame.Position + cam.CFrame.LookVector * 14 + Vector3.new(0, 6, 0))
	for _, c in { Color3.fromRGB(255, 80, 80), Color3.fromRGB(80, 170, 255), Color3.fromRGB(255, 220, 60), Color3.fromRGB(100, 230, 120), Color3.fromRGB(255, 120, 220) } do
		emitter(p, {
			Texture = SPARK, Color = ColorSequence.new(c), Size = NumberSequence.new(0.35, 0.15),
			Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(70, 70),
			Acceleration = Vector3.new(0, -9, 0), Drag = 1.5, RotSpeed = NumberRange.new(-200, 200), EmissionDirection = Enum.NormalId.Top,
		}, 30)
	end
end

return Effects
