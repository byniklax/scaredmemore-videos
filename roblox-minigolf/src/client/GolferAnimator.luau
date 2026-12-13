-- Golfer-Pose und Putt-Schwung für alle Spieler auf der Bahn.
-- Während der Runde laufen keine Lauf-Animationen (kein "Rennen auf der Stelle"):
-- das Animate-Skript der eigenen Figur wird pausiert, die Steuerung ausgeschaltet und
-- die Gelenke werden direkt gesetzt. Jeder Client posiert jede Figur selbst aus den
-- Attributen Golfing, Lefty, SwingAt und SwingPower, dadurch sieht es überall gleich aus.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local player = Players.LocalPlayer
local GolferAnimator = {}

local rad = math.rad
local IMPACT = Config.SwingImpactDelay
local BACK = 0.3

local rigs = {} -- [Model] = { joints, active, ... }
local charge = 0 -- eigene Ausholbewegung beim Zielen (0..1)
local localControls = nil

local function easeOut(a)
	return 1 - (1 - a) * (1 - a)
end

local function easeInOut(a)
	return a * a * (3 - 2 * a)
end

local function amplitude(power)
	return rad(8 + 28 * math.clamp(power or 0.5, 0, 1))
end

-- Drehung R im Koordinatensystem von Part0 in den Transform des Gelenks umrechnen
local function apply(joint: Motor6D?, R: CFrame)
	if not joint then
		return
	end
	local q = joint.C0.Rotation
	joint.Transform = q:Inverse() * R * q
end

local function find(char: Model, partName: string, jointName: string): Motor6D?
	local part = char:FindFirstChild(partName)
	local j = part and part:FindFirstChild(jointName)
	if j and j:IsA("Motor6D") then
		return j
	end
	return nil
end

local function buildRig(char: Model)
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local j
	if r15 then
		j = {
			lean = find(char, "UpperTorso", "Waist"),
			pelvis = find(char, "LowerTorso", "Root"),
			neck = find(char, "Head", "Neck"),
			rs = find(char, "RightUpperArm", "RightShoulder"),
			ls = find(char, "LeftUpperArm", "LeftShoulder"),
			re = find(char, "RightLowerArm", "RightElbow"),
			le = find(char, "LeftLowerArm", "LeftElbow"),
			rh = find(char, "RightUpperLeg", "RightHip"),
			lh = find(char, "LeftUpperLeg", "LeftHip"),
			rk = find(char, "RightLowerLeg", "RightKnee"),
			lk = find(char, "LeftLowerLeg", "LeftKnee"),
		}
	else
		j = {
			lean = find(char, "HumanoidRootPart", "RootJoint"),
			neck = find(char, "Torso", "Neck"),
			rs = find(char, "Torso", "Right Shoulder"),
			ls = find(char, "Torso", "Left Shoulder"),
			rh = find(char, "Torso", "Right Hip"),
			lh = find(char, "Torso", "Left Hip"),
		}
	end
	if not j.lean or not j.rs or not j.ls then
		return nil
	end
	return { joints = j, r15 = r15, humanoid = humanoid, swingAt = nil, releaseAngle = 0, active = false }
end

local function controls()
	if localControls == nil then
		local ok, result = pcall(function()
			local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)
			return module and require(module):GetControls()
		end)
		localControls = ok and result or false
	end
	return localControls or nil
end

local function stopAnimations(char: Model, rig)
	local animate = char:FindFirstChild("Animate")
	if animate and animate:IsA("LocalScript") then
		animate.Enabled = false
	end
	local animator = rig.humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in animator:GetPlayingAnimationTracks() do
			track:Stop(0.1)
		end
	end
end

local function resetJoints(rig)
	for _, joint in rig.joints do
		joint.Transform = CFrame.identity
	end
end

local function setActive(char: Model, rig, on: boolean)
	if rig.active == on then
		return
	end
	rig.active = on
	local isMine = char == player.Character
	if on then
		if isMine then
			stopAnimations(char, rig)
			local c = controls()
			if c then
				c:Disable()
			end
		end
	else
		resetJoints(rig)
		if isMine then
			local animate = char:FindFirstChild("Animate")
			if animate and animate:IsA("LocalScript") then
				animate.Enabled = true
			end
			local c = controls()
			if c then
				c:Enable()
			end
		end
	end
end

-- Schwung-Winkel: positiv = Schläger nach hinten (weg vom Ziel)
local function swingAngle(rig, t, power)
	local amp = amplitude(power)
	if t < 0 then
		return rig.releaseAngle
	elseif t < BACK then
		local a = t / BACK
		return rig.releaseAngle + (amp - rig.releaseAngle) * easeOut(a)
	elseif t < IMPACT then
		local a = (t - BACK) / (IMPACT - BACK)
		return amp * (1 - a * a)
	elseif t < IMPACT + 0.22 then
		local a = (t - IMPACT) / 0.22
		return -amp * 0.8 * easeOut(a)
	elseif t < IMPACT + 0.9 then
		return -amp * 0.8
	elseif t < IMPACT + 1.4 then
		local a = (t - IMPACT - 0.9) / 0.5
		return -amp * 0.8 * (1 - easeInOut(a))
	end
	return nil -- fertig
end

local function pose(char: Model, rig, now: number, clock: number)
	local j = rig.joints
	local lefty = char:GetAttribute("Lefty") == true
	local side = lefty and -1 or 1
	local swingAt = char:GetAttribute("SwingAt")
	local power = char:GetAttribute("SwingPower") or 0.5
	local theta
	local look = 0

	if swingAt ~= rig.swingAt then
		-- Neuer Schlag: von der aktuellen Ausholposition aus weiterschwingen
		rig.releaseAngle = rig.lastAngle or 0
		rig.swingAt = swingAt
	end
	if swingAt then
		local t = now - swingAt
		theta = swingAngle(rig, t, power)
		if theta then
			if t > IMPACT then
				look = math.min(1, (t - IMPACT) / 0.35) * rad(38)
				if t > IMPACT + 0.9 then
					look *= math.max(0, 1 - (t - IMPACT - 0.9) / 0.5)
				end
			end
		end
	end
	if not theta then
		-- Ruhe: leichtes Wippen, beim eigenen Zielen ausholen
		theta = math.sin(clock * 1.6) * rad(1.5)
		if char == player.Character and charge > 0 then
			theta += amplitude(charge) * math.min(1, charge * 1.15)
		end
		rig.releaseAngle = 0
	end
	rig.lastAngle = theta

	local swing = theta * side
	local lean = rad(-30)
	if rig.r15 then
		apply(j.pelvis, CFrame.Angles(rad(-6), 0, 0))
		apply(j.lean, CFrame.Angles(lean, 0, 0) * CFrame.Angles(0, 0, swing))
		apply(j.neck, CFrame.Angles(rad(-24), 0, 0) * CFrame.Angles(0, look * side, -swing * 0.6))
		apply(j.rs, CFrame.Angles(rad(30), 0, rad(-15)))
		apply(j.ls, CFrame.Angles(rad(30), 0, rad(15)))
		apply(j.re, CFrame.Angles(rad(10), 0, 0))
		apply(j.le, CFrame.Angles(rad(10), 0, 0))
		apply(j.rh, CFrame.Angles(rad(12), 0, 0))
		apply(j.lh, CFrame.Angles(rad(12), 0, 0))
		apply(j.rk, CFrame.Angles(rad(-14), 0, 0))
		apply(j.lk, CFrame.Angles(rad(-14), 0, 0))
	else
		-- R6: der ganze Oberkörper kippt am Wurzelgelenk, die Beine werden zurückgedreht
		apply(j.lean, CFrame.Angles(lean, 0, 0) * CFrame.Angles(0, 0, swing))
		apply(j.neck, CFrame.Angles(rad(-20), 0, 0) * CFrame.Angles(0, look * side, -swing * 0.6))
		apply(j.rs, CFrame.Angles(rad(38), 0, rad(-18)))
		apply(j.ls, CFrame.Angles(rad(38), 0, rad(18)))
		local undo = (CFrame.Angles(lean, 0, 0) * CFrame.Angles(0, 0, swing)):Inverse()
		apply(j.rh, undo)
		apply(j.lh, undo)
	end
end

-- Ausholen während man zieht (nur die eigene Figur)
function GolferAnimator.setCharge(power: number?)
	charge = power or 0
end

local stepSignal = RunService.PreSimulation or RunService.Stepped
stepSignal:Connect(function()
	local now = workspace:GetServerTimeNow()
	local clock = os.clock()
	local seen = {}
	for _, p in Players:GetPlayers() do
		local char = p.Character
		if char and char.Parent then
			seen[char] = true
			local rig = rigs[char]
			if rig == nil then
				rig = buildRig(char) or false
				rigs[char] = rig
			end
			if rig then
				local golfing = char:GetAttribute("Golfing") == true
				setActive(char, rig, golfing)
				if golfing then
					-- Falls eine Animation neu startet (z. B. nach Respawn), sofort wieder stoppen
					if char == p.Character and p == player then
						local animate = char:FindFirstChild("Animate")
						if animate and animate:IsA("LocalScript") and animate.Enabled then
							stopAnimations(char, rig)
						end
					end
					pose(char, rig, now, clock)
				end
			end
		end
	end
	for char, rig in rigs do
		if not seen[char] then
			if rig and char == player.Character then
				setActive(char, rig, false)
			end
			rigs[char] = nil
		end
	end
end)

return GolferAnimator
