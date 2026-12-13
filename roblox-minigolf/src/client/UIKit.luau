-- Kleine Bausteine für die Oberfläche: einheitliche Farben, Schrift, Knöpfe und Animationen.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local UIKit = {}

local rgb = Color3.fromRGB
UIKit.Font = Enum.Font.FredokaOne
UIKit.FontBody = Enum.Font.GothamBold
UIKit.Colors = {
	Dark = rgb(22, 28, 48),
	Darker = rgb(14, 18, 32),
	Panel = rgb(34, 42, 70),
	PanelLight = rgb(52, 64, 104),
	White = rgb(255, 255, 255),
	Gold = rgb(255, 205, 50),
	Green = rgb(80, 220, 110),
	GreenDark = rgb(40, 160, 70),
	Blue = rgb(70, 170, 255),
	Red = rgb(255, 80, 90),
	Pink = rgb(255, 90, 180),
	Purple = rgb(160, 90, 255),
	Orange = rgb(255, 150, 50),
	Grey = rgb(150, 155, 170),
}
local C = UIKit.Colors

function UIKit.new(className: string, props, children)
	local inst = Instance.new(className)
	local parent = nil
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			(inst :: any)[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local new = UIKit.new

function UIKit.corner(parent, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 12), Parent = parent })
end

function UIKit.stroke(parent, color, thickness, transparency)
	return new("UIStroke", {
		Color = color or C.White,
		Thickness = thickness or 2,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function UIKit.textStroke(parent, thickness)
	return new("UIStroke", { Color = rgb(0, 0, 0), Thickness = thickness or 2, Transparency = 0.25, Parent = parent })
end

function UIKit.gradient(parent, c1, c2, rotation)
	return new("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rotation or 90, Parent = parent })
end

function UIKit.padding(parent, px)
	local u = UDim.new(0, px)
	return new("UIPadding", { PaddingLeft = u, PaddingRight = u, PaddingTop = u, PaddingBottom = u, Parent = parent })
end

function UIKit.list(parent, dir, spacing, align)
	return new("UIListLayout", {
		FillDirection = dir or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, spacing or 6),
		HorizontalAlignment = align or Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
end

function UIKit.label(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or UIKit.Font
	props.TextColor3 = props.TextColor3 or C.White
	if props.TextScaled == nil then
		props.TextScaled = true
	end
	local stroke = props.Stroke
	props.Stroke = nil
	local l = new("TextLabel", props)
	if stroke then
		UIKit.textStroke(l, type(stroke) == "number" and stroke or 2)
	end
	return l
end

function UIKit.panel(props, radius)
	props.BackgroundColor3 = props.BackgroundColor3 or C.Dark
	props.BackgroundTransparency = props.BackgroundTransparency or 0.08
	props.BorderSizePixel = 0
	local f = new("Frame", props)
	UIKit.corner(f, radius or 16)
	return f
end

-- Klick-Geräusch
local clickSound = Instance.new("Sound")
clickSound.SoundId = Config.Sounds.Click
clickSound.Volume = 0.4
clickSound.Parent = SoundService

function UIKit.playClick()
	pcall(function()
		SoundService:PlayLocalSound(clickSound)
	end)
end

-- Ereignisse an einer Stelle, damit der Test (Lune kennt keine Events) sie ersetzen kann
function UIKit.onClick(inst: GuiButton, fn)
	return inst.Activated:Connect(fn)
end

function UIKit.onHold(inst: GuiButton, down, up)
	inst.MouseButton1Down:Connect(down)
	inst.MouseButton1Up:Connect(up)
	inst.MouseLeave:Connect(up)
end

function UIKit.hoverEffects(b: GuiButton, scale: UIScale)
	b.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1.05 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.94 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.1), { Scale = 1 }):Play()
	end)
end

-- Knopf mit Farbverlauf, Rand und Drück-Animation
function UIKit.button(props, onClick)
	local color = props.Color or C.Green
	props.Color = nil
	local textColor = props.TextColor3 or C.White
	local text = props.Text or ""
	local textSize = props.TextSize
	props.Text = ""
	props.TextSize = nil
	props.TextColor3 = nil
	local radius = props.Radius or 12
	props.Radius = nil
	props.AutoButtonColor = false
	props.BackgroundColor3 = color
	props.BorderSizePixel = 0
	local b = new("TextButton", props)
	UIKit.corner(b, radius)
	new("UIGradient", {
		Color = ColorSequence.new(rgb(255, 255, 255), rgb(200, 200, 200)),
		Rotation = 90,
		Parent = b,
	})
	UIKit.stroke(b, color:Lerp(rgb(0, 0, 0), 0.45), 3)
	local scale = new("UIScale", { Parent = b })
	local label = UIKit.label({
		Name = "Text",
		Size = UDim2.new(1, -12, 1, -8),
		Position = UDim2.fromOffset(6, 4),
		Text = text,
		TextColor3 = textColor,
		TextSize = textSize,
		TextScaled = textSize == nil,
		Stroke = 1.5,
		ZIndex = (props.ZIndex or 1) + 1,
		Parent = b,
	})
	UIKit.hoverEffects(b, scale)
	if onClick then
		UIKit.onClick(b, function()
			UIKit.playClick()
			onClick(b)
		end)
	end
	return b, label
end

function UIKit.setButtonText(button, text)
	local l = button:FindFirstChild("Text")
	if l then
		l.Text = text
	end
end

-- Kleiner roter Punkt mit Zahl/Ausrufezeichen
function UIKit.badge(parent)
	local b = new("Frame", {
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.92, 0.12),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = C.Red,
		Visible = false,
		ZIndex = 20,
		Parent = parent,
	})
	UIKit.corner(b, 11)
	UIKit.stroke(b, C.White, 2)
	UIKit.label({ Name = "Text", Size = UDim2.fromScale(1, 1), Text = "!", ZIndex = 21, Parent = b })
	return b
end

-- Aufploppen
function UIKit.pop(gui: GuiObject, from: number?)
	local scale = gui:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = gui })
	local base = scale:GetAttribute("Base") or 1
	scale.Scale = base * (from or 0.6)
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
end

function UIKit.tween(inst, time, props, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

-- 12345 -> "12.345"
function UIKit.format(n: number)
	local s = tostring(math.floor(n))
	local negative = s:sub(1, 1) == "-"
	if negative then
		s = s:sub(2)
	end
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if out:sub(1, 1) == "." then
		out = out:sub(2)
	end
	return (negative and "-" or "") .. out
end

function UIKit.time(seconds: number)
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor(seconds % 3600 / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

function UIKit.isTouch()
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- Skaliert ein Element passend zur Bildschirmhöhe (Handy bis Monitor)
function UIKit.autoScale(frame: GuiObject, designHeight: number, minScale: number?, maxScale: number?)
	local scale = frame:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = frame })
	local camera = workspace.CurrentCamera
	local function update()
		local h = camera and camera.ViewportSize.Y or designHeight
		local value = math.clamp(h / designHeight, minScale or 0.5, maxScale or 1.15)
		scale:SetAttribute("Base", value)
		scale.Scale = value
	end
	update()
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	end
	return scale
end

function UIKit.playerGui()
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

return UIKit
