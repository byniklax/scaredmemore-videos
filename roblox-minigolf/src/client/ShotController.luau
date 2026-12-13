-- Zielen und Schlagen: irgendwo drücken, zurückziehen (wie eine Schleuder), loslassen.
-- Die Ziellinie zeigt die Richtung inklusive erster Bande. Maus, Touch und Controller.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local CameraController = require(script.Parent.CameraController)

local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shootRemote = remotes:WaitForChild("Shoot")
local aimRemote = remotes:WaitForChild("Aim")

local ShotController = {}

local DOTS = 14
local DEAD_ZONE = 14 -- Pixel

local ball: BasePart? = nil
local ready = false
local dragging = false
local dragInput: InputObject? = nil
local dragStart = Vector2.zero
local aimDir = Vector3.zero
local aimPower = 0
local gamepadPower = 0
local gamepadDir: Vector3? = nil
local readyConn: RBXScriptConnection? = nil
local lastAimSent = 0
local lastAimDir = Vector3.zero
local activeTouches = {}
local listeners = { power = {}, ready = {}, shot = {} }

local function emit(kind, ...)
	for _, fn in listeners[kind] do
		task.spawn(fn, ...)
	end
end

function ShotController.onPower(fn)
	table.insert(listeners.power, fn)
end
function ShotController.onReady(fn)
	table.insert(listeners.ready, fn)
end
function ShotController.onShot(fn)
	table.insert(listeners.shot, fn)
end

-- Ziellinie aus kleinen Kugeln und ein Ring um den eigenen Ball
local folder = Instance.new("Folder")
folder.Name = "Zielhilfe"
folder.Parent = camera
local dots = {}
for i = 1, DOTS do
	local dot = Instance.new("Part")
	dot.Name = "Punkt"
	dot.Shape = Enum.PartType.Ball
	dot.Size = Vector3.new(0.42, 0.42, 0.42)
	dot.Anchored = true
	dot.CanCollide = false
	dot.CanQuery = false
	dot.CanTouch = false
	dot.CastShadow = false
	dot.Material = Enum.Material.Neon
	dot.Transparency = 1
	dot.Parent = folder
	dots[i] = dot
end
local ring = Instance.new("Part")
ring.Name = "Ring"
ring.Shape = Enum.PartType.Cylinder
ring.Size = Vector3.new(0.06, 3, 3)
ring.Anchored = true
ring.CanCollide = false
ring.CanQuery = false
ring.CanTouch = false
ring.CastShadow = false
ring.Material = Enum.Material.Neon
ring.Color = Color3.fromRGB(255, 255, 255)
ring.Transparency = 1
ring.Parent = folder

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function hideDots()
	for _, dot in dots do
		dot.Transparency = 1
	end
end

local function screenPos(input: InputObject?)
	if input and input.UserInputType == Enum.UserInputType.Touch then
		return Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset()
	end
	return UserInputService:GetMouseLocation()
end

local function maxDrag()
	return math.max(140, camera.ViewportSize.Y * 0.3)
end

-- Weg des Balls mit einer Bande vorhersagen
local function predictPath(origin: Vector3, dir: Vector3, length: number)
	local filter = { folder }
	local balls = workspace:FindFirstChild("Balls")
	if balls then
		table.insert(filter, balls)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(filter, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = filter
	local points = { origin }
	local pos, d, left = origin, dir, length
	for _ = 1, 2 do
		local hit = workspace:Raycast(pos, d * left, rayParams)
		if not hit or math.abs(hit.Normal.Y) > 0.5 then
			table.insert(points, pos + d * left)
			break
		end
		local hitPos = hit.Position - d * 0.6
		table.insert(points, hitPos)
		left -= (hitPos - pos).Magnitude
		local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
		if n.Magnitude < 1e-3 or left <= 0.5 then
			break
		end
		n = n.Unit
		d = (d - 2 * d:Dot(n) * n).Unit
		pos = hitPos
	end
	return points
end

local function updateAim(dir: Vector3, power: number)
	aimDir = dir
	aimPower = power
	emit("power", power > 0.01 and power or nil)
	if not ball or dir.Magnitude < 1e-3 or power <= 0.01 then
		hideDots()
		CameraController.setAim(nil)
		return
	end
	CameraController.setAim(dir, power)
	local color = Color3.fromRGB(90, 235, 120):Lerp(Color3.fromRGB(255, 210, 60), math.min(1, power * 1.6))
	if power > 0.6 then
		color = Color3.fromRGB(255, 210, 60):Lerp(Color3.fromRGB(255, 60, 60), (power - 0.6) / 0.4)
	end
	local length = 3 + power * 16
	local points = predictPath(ball.Position, dir, length)
	-- Punkte gleichmäßig auf dem Weg verteilen
	local segs, total = {}, 0
	for i = 1, #points - 1 do
		local l = (points[i + 1] - points[i]).Magnitude
		table.insert(segs, { a = points[i], b = points[i + 1], l = l })
		total += l
	end
	for i, dot in dots do
		local s = (i / DOTS) * total
		local placed = false
		for _, seg in segs do
			if s <= seg.l + 1e-3 then
				dot.Position = seg.a:Lerp(seg.b, seg.l > 0 and s / seg.l or 0)
				placed = true
				break
			end
			s -= seg.l
		end
		if placed then
			local k = i / DOTS
			dot.Color = color
			dot.Size = Vector3.one * (0.5 - k * 0.22)
			dot.Transparency = 0.05 + k * 0.55
		else
			dot.Transparency = 1
		end
	end
	-- Server: Figur zur Schlagrichtung drehen
	local now = os.clock()
	if now - lastAimSent > 0.15 and (lastAimDir.Magnitude == 0 or lastAimDir:Dot(dir) < 0.99) then
		lastAimSent = now
		lastAimDir = dir
		aimRemote:FireServer(dir)
	end
end

local function cancelAim()
	dragging = false
	dragInput = nil
	gamepadDir = nil
	hideDots()
	CameraController.setAim(nil)
	emit("power", nil)
end

local fireLock = 0
local function fire()
	if aimPower >= 0.05 and aimDir.Magnitude > 1e-3 and ready and ball and os.clock() > fireLock then
		-- "Ready" setzt der Server zurück; bis dahin kurz sperren, damit nicht doppelt geschossen wird
		fireLock = os.clock() + 0.6
		shootRemote:FireServer(aimDir, aimPower)
		emit("shot", aimPower)
	end
	cancelAim()
end

local function beginDrag(input: InputObject)
	dragging = true
	dragInput = input
	dragStart = screenPos(input)
	CameraController.blockAutoAlign(3)
	updateAim(Vector3.zero, 0)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.Touch then
		activeTouches[input] = true
		local count = 0
		for _ in activeTouches do
			count += 1
		end
		if count >= 2 and dragging then
			cancelAim() -- zwei Finger: Kamera drehen/zoomen
			return
		end
	end
	if processed or not ready or dragging or CameraController.isIntro() or os.clock() < fireLock then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		beginDrag(input)
	elseif input.UserInputType == Enum.UserInputType.Touch then
		beginDrag(input)
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonA then
		dragging = true
		dragInput = input
		gamepadPower = 0
	elseif input.KeyCode == Enum.KeyCode.Escape then
		cancelAim()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then
		activeTouches[input] = nil
	end
	local d = dragInput
	if input.UserInputType == Enum.UserInputType.MouseButton2 and dragging and d and d.UserInputType == Enum.UserInputType.MouseButton1 then
		cancelAim() -- Rechtsklick bricht ab
		return
	end
	if not dragging or not d then
		return
	end
	local same = input == d
		or (input.UserInputType == Enum.UserInputType.MouseButton1 and d.UserInputType == Enum.UserInputType.MouseButton1)
		or (d.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode == d.KeyCode)
	if same then
		fire()
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Thumbstick1 then
		local v = Vector2.new(input.Position.X, input.Position.Y)
		if v.Magnitude > 0.35 then
			local forward, right = CameraController.flatAxes()
			gamepadDir = (forward * v.Y + right * v.X).Unit
		end
	end
end)

RunService.RenderStepped:Connect(function(dt)
	-- Ring um den eigenen Ball, solange man schlagen darf
	if ball and ball.Parent and ready then
		local t = os.clock()
		ring.Transparency = dragging and 0.7 or (0.35 + math.sin(t * 4) * 0.15)
		local s = 2.4 + math.sin(t * 4) * 0.25
		ring.Size = Vector3.new(0.06, s, s)
		ring.CFrame = CFrame.new(ball.Position - Vector3.new(0, ball.Size.Y / 2 - 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	else
		ring.Transparency = 1
	end

	if not dragging or not ball then
		return
	end
	if not ready then
		cancelAim()
		return
	end
	local d = dragInput
	if d and d.UserInputType == Enum.UserInputType.Gamepad1 then
		gamepadPower = math.min(1, gamepadPower + dt * 0.75)
		local forward = CameraController.flatAxes()
		updateAim(gamepadDir or forward, gamepadPower)
		return
	end
	local delta = screenPos(d) - dragStart
	if delta.Magnitude < DEAD_ZONE then
		updateAim(Vector3.zero, 0)
		return
	end
	local forward, right = CameraController.flatAxes()
	local world = forward * delta.Y - right * delta.X -- zurückziehen = nach vorne schießen
	if world.Magnitude < 1e-3 then
		updateAim(Vector3.zero, 0)
		return
	end
	local power = math.clamp((delta.Magnitude - DEAD_ZONE) / maxDrag(), 0, 1)
	updateAim(world.Unit, power)
end)

function ShotController.setBall(newBall: BasePart?)
	if readyConn then
		readyConn:Disconnect()
		readyConn = nil
	end
	cancelAim()
	ball = newBall
	lastAimDir = Vector3.zero
	if newBall then
		local function onReady()
			local now = newBall:GetAttribute("Ready") == true
			if now ~= ready then
				ready = now
				emit("ready", ready)
			end
		end
		ready = false
		readyConn = newBall:GetAttributeChangedSignal("Ready"):Connect(onReady)
		onReady()
		newBall.Destroying:Connect(function()
			if ball == newBall then
				ShotController.setBall(nil)
			end
		end)
	else
		if ready then
			ready = false
			emit("ready", false)
		end
	end
end

function ShotController.isReady()
	return ready
end

function ShotController.ball()
	return ball
end

return ShotController
