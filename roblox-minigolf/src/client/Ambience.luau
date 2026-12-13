-- Stimmung je Welt: Licht, Atmosphäre, Farben und Wetter-Partikel blenden weich über,
-- je nachdem, welcher Insel die Kamera am nächsten ist (Lobby = Tropen-Stimmung).
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Themes = require(Shared.Themes)
local CourseList = require(Shared.CourseList)

local Ambience = {}

local camera = workspace.CurrentCamera
local current = nil
local forced = nil -- Thema der aktuellen Runde

-- Inselmitten wie im WorldBuilder: Ring um die Lobby, Lücke im Süden
local centers = {}
do
	local count = #CourseList.list
	local spread = math.rad(300)
	for i, def in CourseList.list do
		local a = -spread / 2 + (i - 1) * spread / math.max(1, count - 1)
		local r = Config.IslandRingRadius
		centers[i] = { theme = def.theme, pos = Vector3.new(math.sin(a) * r, 0, -math.cos(a) * r) }
	end
end

local function get(className)
	local inst = Lighting:FindFirstChildOfClass(className)
	if not inst then
		inst = Instance.new(className)
		inst.Parent = Lighting
	end
	return inst
end

local atmosphere = get("Atmosphere")
local color = get("ColorCorrectionEffect")
local sunRays = get("SunRaysEffect")
sunRays.Intensity = 0.04
sunRays.Spread = 0.6

-- Wetter: ein unsichtbarer Kasten über der Kamera mit Partikeln
local weatherPart = Instance.new("Part")
weatherPart.Name = "Wetter"
weatherPart.Anchored = true
weatherPart.CanCollide = false
weatherPart.CanQuery = false
weatherPart.CanTouch = false
weatherPart.Transparency = 1
weatherPart.Size = Vector3.new(90, 1, 90)
weatherPart.Parent = camera
local emitter = Instance.new("ParticleEmitter")
emitter.Enabled = false
emitter.EmissionDirection = Enum.NormalId.Bottom
emitter.Parent = weatherPart

local WEATHER = {
	leaves = {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(140, 210, 90), Color3.fromRGB(240, 220, 90)),
		Size = NumberSequence.new(0.35),
		Rate = 6, Speed = NumberRange.new(2, 4), Lifetime = NumberRange.new(6, 9),
		Acceleration = Vector3.new(1.5, -1, 0.5), RotSpeed = NumberRange.new(-90, 90), LightEmission = 0.2,
	},
	wind = {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		Size = NumberSequence.new(1.5, 3), Transparency = NumberSequence.new(0.85, 1),
		Rate = 8, Speed = NumberRange.new(10, 16), Lifetime = NumberRange.new(3, 4),
		Acceleration = Vector3.new(6, 0, 2), LightEmission = 0,
	},
	sparkles = {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 150, 230), Color3.fromRGB(150, 230, 255)),
		Size = NumberSequence.new(0.5, 0), Rate = 14, Speed = NumberRange.new(1, 2), Lifetime = NumberRange.new(4, 6),
		Acceleration = Vector3.new(0, -0.5, 0), LightEmission = 1,
	},
	snow = {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		Size = NumberSequence.new(0.45), Rate = 45, Speed = NumberRange.new(4, 7), Lifetime = NumberRange.new(5, 7),
		Acceleration = Vector3.new(1, -1, 0), RotSpeed = NumberRange.new(-60, 60), LightEmission = 0.4,
	},
	dust = {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(230, 190, 140)),
		Size = NumberSequence.new(2, 4), Transparency = NumberSequence.new(0.8, 1),
		Rate = 5, Speed = NumberRange.new(6, 10), Lifetime = NumberRange.new(4, 6),
		Acceleration = Vector3.new(5, 0, 0), LightEmission = 0,
	},
	stars = {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(200, 220, 255), Color3.fromRGB(255, 255, 255)),
		Size = NumberSequence.new(0.3, 0), Rate = 10, Speed = NumberRange.new(0.5, 1), Lifetime = NumberRange.new(4, 8),
		Acceleration = Vector3.new(0, 0.3, 0), LightEmission = 1,
	},
	fireflies = {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(180, 255, 120), Color3.fromRGB(255, 240, 120)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 0) }),
		Rate = 8, Speed = NumberRange.new(0.5, 1.5), Lifetime = NumberRange.new(5, 8),
		Acceleration = Vector3.new(0, -0.2, 0), LightEmission = 1,
	},
	embers = {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 60, 20)),
		Size = NumberSequence.new(0.35, 0), Rate = 18, Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(3, 5),
		Acceleration = Vector3.new(0.5, 2.5, 0), LightEmission = 1, EmissionDirection = Enum.NormalId.Top,
	},
}

local function setWeather(kind)
	local w = WEATHER[kind]
	if not w then
		emitter.Enabled = false
		return
	end
	emitter.Transparency = NumberSequence.new(0)
	emitter.RotSpeed = NumberRange.new(0)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	for k, v in w do
		(emitter :: any)[k] = v
	end
	emitter.SpreadAngle = Vector2.new(30, 30)
	emitter.Enabled = true
end

local function apply(themeKey)
	if themeKey == current then
		return
	end
	current = themeKey
	local L = Themes.get(themeKey).lighting
	local info = TweenInfo.new(2.5, Enum.EasingStyle.Sine)
	TweenService:Create(Lighting, info, {
		ClockTime = L.ClockTime,
		Brightness = L.Brightness,
		Ambient = L.Ambient,
		OutdoorAmbient = L.OutdoorAmbient,
		FogColor = L.FogColor or Lighting.FogColor,
		FogEnd = L.FogEnd or 100000,
	}):Play()
	local A = L.Atmosphere
	if A then
		TweenService:Create(atmosphere, info, {
			Density = A.Density,
			Haze = A.Haze,
			Color = A.Color,
			Decay = A.Decay,
			Glare = A.Glare or 0,
		}):Play()
	end
	TweenService:Create(color, info, {
		TintColor = L.Tint or Color3.new(1, 1, 1),
		Saturation = L.Saturation or 0.1,
		Contrast = L.Contrast or 0.05,
	}):Play()
	setWeather(Themes.get(themeKey).weather)
end

-- Während einer Runde gilt das Thema des Kurses
function Ambience.force(themeKey: string?)
	forced = themeKey
	if themeKey then
		apply(themeKey)
	end
end

function Ambience.init()
	apply("lobby")
	local last = 0
	RunService.RenderStepped:Connect(function()
		local cf = camera.CFrame
		weatherPart.CFrame = CFrame.new(cf.Position + Vector3.new(0, 25, 0) + cf.LookVector * 20)
		local t = os.clock()
		if t - last < 0.6 or forced then
			return
		end
		last = t
		local pos = camera.Focus.Position
		local best, bestD = "lobby", Config.IslandRingRadius * 0.55
		for _, c in centers do
			local d = (Vector3.new(pos.X, 0, pos.Z) - c.pos).Magnitude
			if d < bestD then
				best, bestD = c.theme, d
			end
		end
		apply(best)
	end)
end

return Ambience
