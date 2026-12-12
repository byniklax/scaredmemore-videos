-- Baut die Lobby (Clubhaus-Insel) mit Spawn und den Spielfeldern für die Modi.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local CourseBuilder = require(script.Parent.CourseBuilder)

local LobbyBuilder = {}

LobbyBuilder.Modes = {
	{
		key = "solo",
		title = "SOLO",
		subtitle = "Alleine spielen",
		color = Color3.fromRGB(70, 220, 120),
		x = -30,
	},
	{
		key = "ffa",
		title = "JEDER GEGEN JEDEN",
		subtitle = "Mit Freunden & allen hier",
		color = Color3.fromRGB(70, 160, 255),
		x = 0,
	},
	{
		key = "teams",
		title = "TEAMS",
		subtitle = "Kokos gegen Ananas",
		color = Color3.fromRGB(255, 90, 90),
		x = 30,
	},
}

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

function LobbyBuilder.build()
	local top = Config.FloorTop
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder.Parent = workspace

	-- Insel
	part({
		Name = "Strand",
		Size = Vector3.new(140, 8, 110),
		CFrame = CFrame.new(0, top - 5.5, 0),
		Color = Color3.fromRGB(246, 226, 170),
		Material = Enum.Material.Sand,
		Parent = folder,
	})
	part({
		Name = "Wiese",
		Size = Vector3.new(120, 3, 90),
		CFrame = CFrame.new(0, top - 1.5, 0),
		Color = Color3.fromRGB(100, 190, 85),
		Material = Enum.Material.Grass,
		Parent = folder,
	})

	-- Steg zur Golfanlage
	part({
		Name = "Steg",
		Size = Vector3.new(10, 1, 30),
		CFrame = CFrame.new(0, top - 0.5, 58),
		Color = Color3.fromRGB(170, 120, 75),
		Material = Enum.Material.WoodPlanks,
		Parent = folder,
	})

	-- Spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(0, top + 0.5, -25)
	spawn.Color = Color3.fromRGB(255, 255, 255)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = folder

	-- Clubhaus (einfache Hütte)
	local hutCenter = Vector3.new(0, top, -40)
	for _, offset in { Vector3.new(-14, 0, -5), Vector3.new(14, 0, -5), Vector3.new(-14, 0, 5), Vector3.new(14, 0, 5) } do
		part({
			Name = "Pfosten",
			Size = Vector3.new(1.5, 12, 1.5),
			CFrame = CFrame.new(hutCenter + offset + Vector3.new(0, 6, 0)),
			Color = Color3.fromRGB(140, 95, 55),
			Material = Enum.Material.Wood,
			Parent = folder,
		})
	end
	part({
		Name = "Dach",
		Size = Vector3.new(34, 1.5, 16),
		CFrame = CFrame.new(hutCenter + Vector3.new(0, 12.5, 0)),
		Color = Color3.fromRGB(215, 175, 95),
		Material = Enum.Material.Fabric,
		Parent = folder,
	})

	-- Titel
	local titleAnchor = part({
		Name = "Titel",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		CFrame = CFrame.new(hutCenter + Vector3.new(0, 17, 0)),
		Parent = folder,
	})
	local titleGui = Instance.new("BillboardGui")
	titleGui.Size = UDim2.fromOffset(520, 110)
	titleGui.LightInfluence = 0
	titleGui.MaxDistance = 300
	titleGui.Parent = titleAnchor
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundTransparency = 1
	title.Text = "⛳ " .. string.upper(Config.GameName)
	title.TextColor3 = Color3.fromRGB(255, 230, 80)
	title.TextStrokeTransparency = 0
	title.TextStrokeColor3 = Color3.fromRGB(120, 60, 0)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Parent = titleGui

	-- Spielfelder
	local pads = {}
	for _, mode in LobbyBuilder.Modes do
		local pad = part({
			Name = "Feld_" .. mode.key,
			Size = Vector3.new(14, 0.4, 14),
			CFrame = CFrame.new(mode.x, top + 0.2, 15),
			Color = mode.color,
			Material = Enum.Material.Neon,
			Transparency = 0.15,
			Parent = folder,
		})
		part({
			Name = "Rand",
			Size = Vector3.new(15.5, 0.3, 15.5),
			CFrame = CFrame.new(mode.x, top + 0.1, 15),
			Color = Color3.new(1, 1, 1),
			Material = Enum.Material.SmoothPlastic,
			Parent = folder,
		})

		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(240, 110)
		gui.StudsOffset = Vector3.new(0, 7, 0)
		gui.LightInfluence = 0
		gui.MaxDistance = 120
		gui.Parent = pad

		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.fromRGB(20, 30, 45)
		frame.BackgroundTransparency = 0.2
		frame.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 14)
		corner.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = mode.color
		stroke.Thickness = 3
		stroke.Parent = frame

		local function label(name, y, h, text, color)
			local l = Instance.new("TextLabel")
			l.Name = name
			l.Position = UDim2.fromScale(0.05, y)
			l.Size = UDim2.fromScale(0.9, h)
			l.BackgroundTransparency = 1
			l.Text = text
			l.TextColor3 = color
			l.TextScaled = true
			l.Font = Enum.Font.FredokaOne
			l.Parent = frame
			return l
		end
		label("Titel", 0.06, 0.36, mode.title, mode.color)
		label("Untertitel", 0.42, 0.22, mode.subtitle, Color3.fromRGB(220, 220, 220))
		local status = label("Status", 0.68, 0.24, "Stell dich hierher!", Color3.new(1, 1, 1))

		pads[mode.key] = { part = pad, status = status, mode = mode }
	end

	-- Palmen rund um die Lobby
	local rng = Random.new(42)
	for i = 1, 14 do
		local angle = (i / 14) * math.pi * 2
		local pos = Vector3.new(math.cos(angle) * 62, top - 1.5, math.sin(angle) * 48)
		if math.abs(pos.X) > 8 or pos.Z < 30 then
			CourseBuilder.palm(folder, pos, rng:NextInteger(1, 1e6))
		end
	end

	return {
		folder = folder,
		spawn = spawn,
		spawnCFrame = spawn.CFrame + Vector3.new(0, 3.5, 0),
		pads = pads,
	}
end

return LobbyBuilder
