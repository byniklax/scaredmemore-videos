-- Bewegt die Deko auf dem Client: Vögel kreisen, Dinos schwingen den Schwanz, Brainrot-Figuren
-- tanzen, Windmühlen drehen sich ... Der Server markiert Modelle mit dem Tag "Anim" und
-- Attributen (AnimType, Speed, Amp, Radius, Phase, Tilt, Bob). Gelenke sind Untermodelle mit
-- Joint/Axis/Amp/Speed/Phase/PivotPos. Nur Deko in der Nähe der Kamera wird bewegt.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local DecorAnimator = {}

local NEAR = 320 -- Studs: weiter weg wird nicht animiert
local camera = workspace.CurrentCamera

local entries = {} -- [Model] = entry
local nearList = {}
local rainbow = {} -- [BasePart] = phase

local AXES = {
	X = function(a)
		return CFrame.Angles(a, 0, 0)
	end,
	Y = function(a)
		return CFrame.Angles(0, a, 0)
	end,
	Z = function(a)
		return CFrame.Angles(0, 0, a)
	end,
}

local function num(model, name, default)
	local v = model:GetAttribute(name)
	return type(v) == "number" and v or default
end

local function register(model: Instance)
	if not model:IsA("Model") or entries[model] then
		return
	end
	local animType = model:GetAttribute("AnimType") or "none"
	local base = model.WorldPivot
	local joints = {}
	local parts, offsets, chain = {}, {}, {}

	local function walk(inst: Instance, joint: number)
		for _, child in inst:GetChildren() do
			if child:IsA("Model") and child:HasTag("Anim") then
				continue -- eigenes Animationsmodell, wird separat bewegt
			end
			if child:IsA("Model") and child:GetAttribute("Joint") then
				local pivot = child:GetAttribute("PivotPos")
				table.insert(joints, {
					kind = child:GetAttribute("Joint"),
					axis = AXES[child:GetAttribute("Axis") or "Y"] or AXES.Y,
					amp = num(child, "Amp", 0.4),
					speed = num(child, "Speed", 2),
					phase = num(child, "Phase", 0),
					pivot = typeof(pivot) == "Vector3" and pivot or Vector3.zero,
					parent = joint,
				})
				walk(child, #joints)
			else
				if child:IsA("BasePart") and (animType ~= "none" or joint > 0) then
					table.insert(parts, child)
					table.insert(offsets, base:ToObjectSpace(child.CFrame))
					table.insert(chain, joint)
				end
				walk(child, joint)
			end
		end
	end
	walk(model, 0)
	if #parts == 0 then
		return
	end
	entries[model] = {
		model = model,
		kind = animType,
		base = base,
		speed = num(model, "Speed", 1),
		amp = num(model, "Amp", 0.5),
		radius = num(model, "Radius", 10),
		phase = num(model, "Phase", 0),
		tilt = num(model, "Tilt", 0),
		bob = model:GetAttribute("Bob") == true,
		joints = joints,
		parts = parts,
		offsets = offsets,
		chain = chain,
		cframes = table.create(#parts),
		jointCf = table.create(#joints),
	}
end

local function unregister(model: Instance)
	entries[model] = nil
end

local function rootMotion(e, t)
	local s, a, ph, base = e.speed, e.amp, e.phase, e.base
	local k = e.kind
	if k == "spin" then
		local cf = base * CFrame.Angles(0, s * t + ph, 0)
		if e.bob then
			cf += Vector3.new(0, math.sin(t * 1.5 + ph) * a, 0)
		end
		return cf
	elseif k == "bob" then
		local w = s * t + ph
		return (base + Vector3.new(0, math.sin(w) * a, 0)) * CFrame.Angles(e.tilt * math.sin(w * 0.8), 0, e.tilt * math.cos(w * 0.7))
	elseif k == "sway" then
		return base * CFrame.Angles(0, 0, a * math.sin(s * t + ph))
	elseif k == "orbit" then
		local w = s * t + ph
		local r = e.radius
		local offset = Vector3.new(math.cos(w) * r, math.sin(w * 3) * a, math.sin(w) * r)
		local dir = Vector3.new(-math.sin(w), 0, math.cos(w)) * (s >= 0 and 1 or -1)
		return base * CFrame.lookAt(offset, offset + dir) * CFrame.Angles(0, 0, (s >= 0 and 1 or -1) * 0.22)
	elseif k == "hop" then
		local w = s * t + ph
		return (base + Vector3.new(0, math.abs(math.sin(w)) * a, 0)) * CFrame.Angles(0, 0.35 * math.sin(w * 0.25), 0)
	elseif k == "dance" then
		local w = s * t + ph
		return base * CFrame.new(0, math.abs(math.sin(w * 2)) * 0.5, 0) * CFrame.Angles(0, a * 2.5 * math.sin(w), a * math.sin(w * 2))
	elseif k == "float" then
		local w = s * t + ph
		return base * CFrame.new(0, a * math.sin(w), 0) * CFrame.Angles(0.15 * math.sin(w * 0.7), 0.5 * math.sin(w * 0.3), 0.15 * math.cos(w * 0.5))
	elseif k == "patrol" then
		return base * CFrame.new(math.sin(s * t + ph) * a, 0, 0)
	elseif k == "leap" then
		local u = (t * s + ph) % 1
		if u < 0.4 then
			local q = u / 0.4
			local r = e.radius
			local x = (q - 0.5) * 2 * r
			local y = a * 4 * q * (1 - q) - 2.5
			local slope = math.atan2(a * 4 * (1 - 2 * q), 2 * r)
			return base * CFrame.new(0, y, -x) * CFrame.Angles(slope, 0, 0)
		end
		return base * CFrame.new(0, -10, 0)
	end
	return base
end

local function step(e, t)
	local root = rootMotion(e, t)
	local jointCf = e.jointCf
	for i, j in e.joints do
		local angle
		if j.kind == "spin" then
			angle = j.speed * t + j.phase
		else
			angle = j.amp * math.sin(j.speed * t + j.phase)
		end
		local localCf = CFrame.new(j.pivot) * j.axis(angle) * CFrame.new(-j.pivot)
		jointCf[i] = j.parent > 0 and jointCf[j.parent] * localCf or localCf
	end
	local cframes = e.cframes
	for i, offset in e.offsets do
		local c = e.chain[i]
		cframes[i] = c > 0 and root * jointCf[c] * offset or root * offset
	end
	workspace:BulkMoveTo(e.parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

local function refreshNear()
	local camPos = camera.CFrame.Position
	local focus = camera.Focus.Position
	table.clear(nearList)
	for model, e in entries do
		if not model.Parent then
			entries[model] = nil
		else
			local p = e.base.Position
			local d = math.min((p - camPos).Magnitude, (p - focus).Magnitude)
			if d < NEAR + e.radius then
				table.insert(nearList, e)
			end
		end
	end
end

DecorAnimator.register = register

-- Alle registrierten Modelle auf Zeitpunkt t setzen (für Tests)
function DecorAnimator.stepAll(t: number)
	local n = 0
	for _, e in entries do
		step(e, t)
		n += 1
	end
	return n
end

function DecorAnimator.init()
	for _, m in CollectionService:GetTagged("Anim") do
		task.defer(register, m)
	end
	CollectionService:GetInstanceAddedSignal("Anim"):Connect(function(m)
		task.defer(register, m)
	end)
	CollectionService:GetInstanceRemovedSignal("Anim"):Connect(unregister)

	for _, p in CollectionService:GetTagged("RainbowBall") do
		rainbow[p] = math.random()
	end
	CollectionService:GetInstanceAddedSignal("RainbowBall"):Connect(function(p)
		rainbow[p] = math.random()
	end)
	CollectionService:GetInstanceRemovedSignal("RainbowBall"):Connect(function(p)
		rainbow[p] = nil
	end)

	local lastRefresh = 0
	RunService.RenderStepped:Connect(function()
		local clock = os.clock()
		if clock - lastRefresh > 0.5 then
			lastRefresh = clock
			refreshNear()
		end
		local t = workspace:GetServerTimeNow() % 100000
		for _, e in nearList do
			if e.model.Parent then
				step(e, t)
			end
		end
		for part, phase in rainbow do
			if part.Parent then
				part.Color = Color3.fromHSV((clock * 0.35 + phase) % 1, 0.85, 1)
			else
				rainbow[part] = nil
			end
		end
	end)
end

return DecorAnimator
