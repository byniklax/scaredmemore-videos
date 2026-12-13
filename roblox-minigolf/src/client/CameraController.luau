-- Kamera aus der Vogelperspektive: folgt dem Ball schräg von oben, schaut etwas voraus
-- (Richtung Loch oder Zielrichtung), fliegt zu Beginn jeder Bahn über die Bahn.
-- Drehen: Q/E, A/D, Pfeiltasten, rechte Maustaste, zwei Finger, rechter Stick.
-- Zoomen: Mausrad, I/O, zwei Finger auseinander, rechter Stick hoch/runter.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Cam = Config.Camera

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local CameraController = {}

local mode = "lobby" -- lobby | follow | intro | overview | orbit
local target: BasePart? = nil
local hole = nil
local yaw, targetYaw = 0, 0
local pitch = Cam.Pitch
local distance, targetDistance = Cam.Distance, Cam.Distance
local focus = Vector3.zero
local aimDir: Vector3? = nil
local aimPower = 0
local introStart, introTime = 0, 1
local holdRotate = 0 -- von Bildschirm-Knöpfen
local rightDragging = false
local manualRotation = false
local gamepadStick = Vector2.zero
local readyConn: RBXScriptConnection? = nil
local blockedUntil = 0

local function flat(v: Vector3)
	return Vector3.new(v.X, 0, v.Z)
end

local function yawFor(dir: Vector3)
	return math.atan2(-dir.X, -dir.Z)
end

local function angleDiff(a, b)
	return (b - a + math.pi) % (math.pi * 2) - math.pi
end

local function smooth(rate, dt)
	return 1 - math.exp(-rate * dt)
end

local function easeInOut(a)
	return a * a * (3 - 2 * a)
end

local function overviewDistance()
	if not hole or not hole.size then
		return 60
	end
	local extent = math.max(hole.size.X, hole.size.Z)
	return math.clamp(extent * 0.95 + 12, 40, 110)
end

function CameraController.isIntro()
	return mode == "intro"
end

function CameraController.isRound()
	return mode ~= "lobby"
end

-- Waagerechte Achsen der Kamera (fürs Zielen relativ zur Ansicht)
function CameraController.flatAxes()
	local rot = CFrame.fromEulerAnglesYXZ(0, yaw, 0)
	local forward = rot.LookVector
	local right = rot.RightVector
	if mode == "lobby" then
		local look = flat(camera.CFrame.LookVector)
		if look.Magnitude > 1e-3 then
			forward = look.Unit
			right = Vector3.new(-forward.Z, 0, forward.X)
		end
	end
	return forward, right
end

function CameraController.yaw()
	return yaw
end

function CameraController.setAim(dir: Vector3?, power: number?)
	aimDir = dir
	aimPower = power or 0
end

-- Kamera ein paar Augenblicke nicht automatisch drehen (z. B. beim Zielen)
function CameraController.blockAutoAlign(seconds)
	blockedUntil = os.clock() + seconds
end

local function alignToCup()
	if not hole or not target or manualRotation or os.clock() < blockedUntil then
		return
	end
	local toCup = flat(hole.cup - target.Position)
	if toCup.Magnitude < 3 then
		return
	end
	local want = yawFor(toCup)
	if math.abs(angleDiff(targetYaw, want)) > math.rad(25) then
		targetYaw = yaw + angleDiff(yaw, want)
	end
end

local function watchBall(ball: BasePart?)
	if readyConn then
		readyConn:Disconnect()
		readyConn = nil
	end
	if not ball then
		return
	end
	local wasMoving = false
	readyConn = ball:GetAttributeChangedSignal("State"):Connect(function()
		local state = ball:GetAttribute("State")
		if state == "moving" then
			wasMoving = true
			manualRotation = false
		elseif state == "ready" and wasMoving then
			wasMoving = false
			task.delay(0.25, alignToCup)
		end
	end)
end

-- Beginn einer Bahn: erst Überflug, dann zum Ball
function CameraController.startHole(ball: BasePart?, info)
	hole = {
		cup = info.cup,
		tee = info.tee,
		center = info.center or info.cup,
		size = info.size,
	}
	target = ball
	watchBall(ball)
	yaw = info.startYaw or 0
	targetYaw = yaw
	manualRotation = false
	aimDir = nil
	introTime = math.max(0.2, info.intro or Cam.IntroTime)
	introStart = os.clock()
	mode = "intro"
	focus = hole.center
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = Cam.FieldOfView
end

function CameraController.follow(ball: BasePart?)
	target = ball
	watchBall(ball)
	if mode ~= "intro" then
		mode = "follow"
	end
	camera.CameraType = Enum.CameraType.Scriptable
end

function CameraController.setOverview(on: boolean)
	if mode == "lobby" then
		return
	end
	if on then
		mode = "overview"
	elseif mode == "overview" then
		mode = "follow"
	end
end

function CameraController.toggleOverview()
	CameraController.setOverview(mode ~= "overview")
	return mode == "overview"
end

function CameraController.celebrate()
	if mode ~= "lobby" then
		mode = "orbit"
	end
end

function CameraController.lobby()
	mode = "lobby"
	target = nil
	hole = nil
	aimDir = nil
	watchBall(nil)
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

function CameraController.rotateHold(direction: number)
	holdRotate = direction
end

function CameraController.rotateBy(angle: number)
	targetYaw += angle
	manualRotation = true
end

function CameraController.zoomBy(amount: number)
	targetDistance = math.clamp(targetDistance + amount, Cam.MinDistance, Cam.MaxDistance)
end

-- Eingaben ---------------------------------------------------------------
local keysDown = {}
local ROTATE_KEYS = {
	[Enum.KeyCode.Q] = 1,
	[Enum.KeyCode.A] = 1,
	[Enum.KeyCode.Left] = 1,
	[Enum.KeyCode.E] = -1,
	[Enum.KeyCode.D] = -1,
	[Enum.KeyCode.Right] = -1,
}
local ZOOM_KEYS = {
	[Enum.KeyCode.I] = -1,
	[Enum.KeyCode.Up] = -1,
	[Enum.KeyCode.O] = 1,
	[Enum.KeyCode.Down] = 1,
}

UserInputService.InputBegan:Connect(function(input, processed)
	if mode == "lobby" then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		rightDragging = true
		return
	end
	if processed then
		return
	end
	if ROTATE_KEYS[input.KeyCode] or ZOOM_KEYS[input.KeyCode] then
		keysDown[input.KeyCode] = true
	elseif input.KeyCode == Enum.KeyCode.Tab or input.KeyCode == Enum.KeyCode.ButtonY then
		CameraController.toggleOverview()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		rightDragging = false
	end
	keysDown[input.KeyCode] = nil
end)

UserInputService.InputChanged:Connect(function(input, processed)
	if mode == "lobby" then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement and rightDragging then
		CameraController.rotateBy(-input.Delta.X * 0.008)
	elseif input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
		CameraController.zoomBy(-input.Position.Z * 4)
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
		gamepadStick = Vector2.new(input.Position.X, input.Position.Y)
	end
end)

UserInputService.TouchRotate:Connect(function(_, rotation, _, state, processed)
	if mode == "lobby" or processed then
		return
	end
	if state == Enum.UserInputState.Change then
		CameraController.rotateBy(math.rad(rotation) * 0.03)
	end
end)

local pinchStart = nil
UserInputService.TouchPinch:Connect(function(_, scale, _, state, processed)
	if mode == "lobby" or processed then
		return
	end
	if state == Enum.UserInputState.Begin then
		pinchStart = targetDistance
	elseif state == Enum.UserInputState.Change and pinchStart then
		targetDistance = math.clamp(pinchStart / math.max(scale, 0.2), Cam.MinDistance, Cam.MaxDistance)
	elseif state == Enum.UserInputState.End then
		pinchStart = nil
	end
end)

-- Jedes Bild ------------------------------------------------------------
local function step(dt: number)
	if mode == "lobby" then
		return
	end
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end

	local rotate = holdRotate
	local zoom = 0
	for key in keysDown do
		rotate += ROTATE_KEYS[key] or 0
		zoom += ZOOM_KEYS[key] or 0
	end
	if math.abs(gamepadStick.X) > 0.2 then
		rotate -= gamepadStick.X
	end
	if math.abs(gamepadStick.Y) > 0.3 then
		zoom -= gamepadStick.Y
	end
	if rotate ~= 0 then
		targetYaw += math.clamp(rotate, -1.5, 1.5) * Cam.RotateSpeed * dt
		manualRotation = true
	end
	if zoom ~= 0 then
		CameraController.zoomBy(zoom * 40 * dt)
	end
	if mode == "orbit" then
		targetYaw += dt * 0.25
	end

	yaw += angleDiff(yaw, targetYaw) * smooth(9, dt)
	distance += (targetDistance - distance) * smooth(8, dt)

	-- Wohin schaut die Kamera?
	local ball = target
	local ballPos = (ball and ball.Parent) and ball.Position or focus
	local lead = Vector3.zero
	local velocity = (ball and ball.Parent) and flat(ball.AssemblyLinearVelocity) or Vector3.zero
	local followRate = 6
	if aimDir and aimPower > 0 then
		lead = aimDir * (Cam.Lead + Cam.AimLead * aimPower)
	elseif velocity.Magnitude > 2 then
		lead = velocity.Unit * math.min(velocity.Magnitude * 0.18, Cam.Lead + 5)
		followRate = 9
	elseif hole then
		local toCup = flat(hole.cup - ballPos)
		if toCup.Magnitude > 1 then
			lead = toCup.Unit * math.min(Cam.Lead + toCup.Magnitude * 0.2, Cam.Lead + 7)
		end
	end
	local wantFocus = ballPos + lead
	local wantDistance = distance
	local wantPitch = pitch
	local wantYaw = yaw

	if mode == "overview" and hole then
		wantFocus = hole.center
		wantDistance = overviewDistance()
		wantPitch = 72
		followRate = 5
	end

	focus = focus:Lerp(wantFocus, smooth(followRate, dt))
	local f, d, p, y = focus, wantDistance, wantPitch, wantYaw

	if mode == "intro" and hole then
		local a = math.clamp((os.clock() - introStart) / introTime, 0, 1)
		local e = easeInOut(a)
		f = hole.center:Lerp(wantFocus, e)
		d = overviewDistance() + (wantDistance - overviewDistance()) * e
		p = 74 + (wantPitch - 74) * e
		focus = f
		if a >= 1 then
			mode = "follow"
		end
	end

	local rot = CFrame.fromEulerAnglesYXZ(-math.rad(p), y, 0)
	camera.CFrame = CFrame.new(f - rot.LookVector * d) * rot
	camera.Focus = CFrame.new(f)
end

RunService:BindToRenderStep("PuttPartyCamera", Enum.RenderPriority.Camera.Value + 1, step)

return CameraController
