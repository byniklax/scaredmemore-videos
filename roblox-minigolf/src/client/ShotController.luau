-- Zielen und Schlagen: klicken (oder auf den Ball tippen), zurückziehen, loslassen.
-- Funktioniert mit Maus, Touch (Handy/Tablet) und Controller.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local shootRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shoot")

local ShotController = {}

local DOTS = 9
local TOUCH_RADIUS = 150

local ball: BasePart? = nil
local ready = false
local dragging = false
local dragInput: InputObject? = nil
local dragStart = Vector2.zero
local aimDir = Vector3.zero
local aimPower = 0
local gamepadPower = 0
local readyConn: RBXScriptConnection? = nil

local dotsFolder = Instance.new("Folder")
dotsFolder.Name = "AimDots"
dotsFolder.Parent = camera
local dots = {}
for i = 1, DOTS do
	local dot = Instance.new("Part")
	dot.Shape = Enum.PartType.Ball
	dot.Size = Vector3.new(0.35, 0.35, 0.35)
	dot.Anchored = true
	dot.CanCollide = false
	dot.CanQuery = false
	dot.CanTouch = false
	dot.CastShadow = false
	dot.Material = Enum.Material.Neon
	dot.Transparency = 1
	dot.Parent = dotsFolder
	dots[i] = dot
end

local function hideDots()
	for _, dot in dots do
		dot.Transparency = 1
	end
end

local function flatCameraAxes()
	local look = camera.CFrame.LookVector
	local forward = Vector3.new(look.X, 0, look.Z)
	if forward.Magnitude < 1e-3 then
		forward = Vector3.new(0, 0, -1)
	end
	forward = forward.Unit
	local right = Vector3.new(-forward.Z, 0, forward.X)
	return forward, right
end

local function screenPos(input: InputObject?)
	if input and input.UserInputType == Enum.UserInputType.Touch then
		local inset = GuiService:GetGuiInset()
		return Vector2.new(input.Position.X, input.Position.Y) + inset
	end
	return UserInputService:GetMouseLocation()
end

local function maxDrag()
	return math.max(160, camera.ViewportSize.Y * 0.32)
end

local function updateAim(dir: Vector3, power: number)
	aimDir = dir
	aimPower = power
	Hud.setPower(power)
	if not ball or dir.Magnitude < 1e-3 or power <= 0.01 then
		hideDots()
		return
	end
	local color = Color3.fromRGB(90, 230, 110):Lerp(Color3.fromRGB(255, 70, 60), power)
	local spacing = 0.7 + power * 2.3
	local origin = ball.Position
	for i, dot in dots do
		dot.Position = origin + dir * (spacing * i)
		dot.Color = color
		dot.Transparency = 0.1 + (i / DOTS) * 0.6
	end
end

local function setCamera(scriptable: boolean)
	if scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	else
		camera.CameraType = Enum.CameraType.Custom
		if ball then
			camera.CameraSubject = ball
		end
	end
end

local function cancelAim()
	dragging = false
	dragInput = nil
	hideDots()
	Hud.setPower(nil)
	setCamera(false)
end

local function fire()
	if aimPower > 0.04 and aimDir.Magnitude > 1e-3 and ready then
		ready = false
		shootRemote:FireServer(aimDir, aimPower)
		Hud.setHint(nil)
	end
	cancelAim()
end

local function beginDrag(input: InputObject)
	dragging = true
	dragInput = input
	dragStart = screenPos(input)
	setCamera(true)
	updateAim(Vector3.zero, 0)
end

local function nearBall(position: Vector2)
	if not ball then
		return false
	end
	local p, onScreen = camera:WorldToViewportPoint(ball.Position)
	if not onScreen then
		return false
	end
	return (Vector2.new(p.X, p.Y) - position).Magnitude <= TOUCH_RADIUS
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not ready or dragging then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		beginDrag(input)
	elseif input.UserInputType == Enum.UserInputType.Touch then
		if nearBall(screenPos(input)) then
			beginDrag(input)
		end
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonA then
		-- Controller: Kraft aufladen, Richtung = Blickrichtung der Kamera
		dragging = true
		dragInput = input
		gamepadPower = 0
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local d = dragInput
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

RunService.RenderStepped:Connect(function(dt)
	if not dragging or not ball then
		return
	end
	if not ready then
		cancelAim()
		return
	end
	if dragInput and dragInput.UserInputType == Enum.UserInputType.Gamepad1 then
		gamepadPower = math.min(1, gamepadPower + dt * 0.8)
		local forward = flatCameraAxes()
		updateAim(forward, gamepadPower)
		return
	end
	local current = screenPos(dragInput)
	local delta = current - dragStart
	local forward, right = flatCameraAxes()
	-- Zurückziehen = nach vorne schießen (wie eine Schleuder)
	local world = forward * delta.Y - right * delta.X
	if world.Magnitude < 1e-3 then
		updateAim(Vector3.zero, 0)
		return
	end
	local power = math.clamp(delta.Magnitude / maxDrag(), 0, 1)
	updateAim(world.Unit, power)
end)

function ShotController.setBall(newBall: BasePart?)
	if readyConn then
		readyConn:Disconnect()
		readyConn = nil
	end
	cancelAim()
	ball = newBall
	if newBall then
		player.CameraMinZoomDistance = 6
		player.CameraMaxZoomDistance = 70
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = newBall
		local function onReady()
			ready = newBall:GetAttribute("Ready") == true
			if ready then
				Hud.setHint(Hud.aimHint())
			else
				Hud.setHint(nil)
			end
		end
		readyConn = newBall:GetAttributeChangedSignal("Ready"):Connect(onReady)
		onReady()
		newBall.Destroying:Connect(function()
			if ball == newBall then
				ShotController.setBall(nil)
			end
		end)
	else
		ready = false
		Hud.setHint(nil)
		local char = player.Character
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
end

function ShotController.reset()
	ShotController.setBall(nil)
	player.CameraMinZoomDistance = 0.5
	player.CameraMaxZoomDistance = 128
	camera.CameraType = Enum.CameraType.Custom
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

return ShotController
