-- Die komplette Bildschirm-Oberfläche: Bahn-Anzeige, Kraftbalken, Meldungen,
-- Scorecard und Ergebnis.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local Hud = {}

local FONT = Enum.Font.FredokaOne
local DARK = Color3.fromRGB(20, 28, 42)
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 215, 60)

local function new(className: string, props, children)
	local inst = Instance.new(className)
	for k, v in props or {} do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

local function stroke(color, thickness)
	return new("UIStroke", { Color = color or WHITE, Thickness = thickness or 2, Transparency = 0.2 })
end

local function text(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or WHITE
	if props.TextScaled == nil then
		props.TextScaled = true
	end
	return new("TextLabel", props)
end

local gui, topBar, holeLabel, parLabel, strokesLabel, timerLabel
local powerFrame, powerFill, powerText, hintLabel, toastLabel, feedFrame
local lobbyFrame, scorecardFrame, resultsFrame, inviteButton
local deadline = nil
local isTouch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

local function scaleFor(frame: GuiObject, designHeight: number)
	local scale = new("UIScale", { Parent = frame })
	local function update()
		local camera = workspace.CurrentCamera
		local h = camera and camera.ViewportSize.Y or designHeight
		scale.Scale = math.clamp(h / designHeight, 0.55, 1)
	end
	update()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	end
end

function Hud.init()
	gui = new("ScreenGui", {
		Name = "PuttPartyHud",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})

	-- Obere Leiste während der Runde
	topBar = new("Frame", {
		Name = "TopBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(560, 52),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.15,
		Visible = false,
		Parent = gui,
	}, { corner(14), stroke(Color3.fromRGB(90, 200, 120), 2) })
	scaleFor(topBar, 700)
	holeLabel = text({ Position = UDim2.fromScale(0.02, 0.12), Size = UDim2.fromScale(0.42, 0.76), Text = "Bahn 1/9", TextXAlignment = Enum.TextXAlignment.Left, Parent = topBar })
	parLabel = text({ Position = UDim2.fromScale(0.45, 0.12), Size = UDim2.fromScale(0.15, 0.76), Text = "Par 2", TextColor3 = Color3.fromRGB(150, 220, 255), Parent = topBar })
	strokesLabel = text({ Position = UDim2.fromScale(0.61, 0.12), Size = UDim2.fromScale(0.22, 0.76), Text = "Schläge 0", TextColor3 = GOLD, Parent = topBar })
	timerLabel = text({ Position = UDim2.fromScale(0.84, 0.12), Size = UDim2.fromScale(0.14, 0.76), Text = "1:30", Parent = topBar })

	-- Kraftbalken
	powerFrame = new("Frame", {
		Name = "Power",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -70),
		Size = UDim2.fromOffset(320, 26),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.2,
		Visible = false,
		Parent = gui,
	}, { corner(13), stroke(WHITE, 2) })
	powerFill = new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(90, 230, 110),
		Parent = powerFrame,
	}, { corner(13) })
	powerText = text({ Size = UDim2.fromScale(1, 1), Text = "Kraft 0%", ZIndex = 2, Parent = powerFrame })

	hintLabel = text({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(560, 30),
		Text = "",
		TextStrokeTransparency = 0.4,
		Visible = false,
		Parent = gui,
	})

	-- Große Meldung in der Mitte
	toastLabel = text({
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(600, 70),
		Text = "",
		TextStrokeTransparency = 0,
		TextTransparency = 1,
		TextStrokeColor3 = Color3.fromRGB(30, 30, 30),
		Parent = gui,
	})

	-- Nachrichten rechts
	feedFrame = new("Frame", {
		Name = "Feed",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 70),
		Size = UDim2.fromOffset(300, 200),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 4),
		}),
	})

	-- Lobby-Hinweis
	lobbyFrame = new("Frame", {
		Name = "Lobby",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(520, 64),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.2,
		Parent = gui,
	}, { corner(14), stroke(GOLD, 2) })
	scaleFor(lobbyFrame, 700)
	text({ Position = UDim2.fromScale(0.03, 0.06), Size = UDim2.fromScale(0.94, 0.5), Text = "⛳ PUTT PARTY", TextColor3 = GOLD, Parent = lobbyFrame })
	text({ Position = UDim2.fromScale(0.03, 0.56), Size = UDim2.fromScale(0.94, 0.36), Text = "Stell dich auf ein leuchtendes Feld, um zu spielen!", TextColor3 = Color3.fromRGB(230, 230, 230), Parent = lobbyFrame })

	inviteButton = new("TextButton", {
		Name = "Einladen",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
		Size = UDim2.fromOffset(190, 44),
		BackgroundColor3 = Color3.fromRGB(70, 160, 255),
		Text = "👋 Freunde einladen",
		TextColor3 = WHITE,
		TextScaled = true,
		Font = FONT,
		Parent = gui,
	}, { corner(12), new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
	inviteButton.Activated:Connect(function()
		local ok, canInvite = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
		if ok and canInvite then
			pcall(SocialService.PromptGameInvite, SocialService, player)
		else
			Hud.toast("Einladen geht erst im veröffentlichten Spiel", Color3.fromRGB(220, 220, 220), false)
		end
	end)

	RunService.RenderStepped:Connect(function()
		if deadline and topBar.Visible then
			local left = math.max(0, deadline - workspace:GetServerTimeNow())
			timerLabel.Text = string.format("%d:%02d", left // 60, math.floor(left % 60))
			timerLabel.TextColor3 = left <= 10 and Color3.fromRGB(255, 90, 90) or WHITE
		end
	end)
end

function Hud.setMode(mode: string)
	local inRound = mode == "round"
	topBar.Visible = inRound
	lobbyFrame.Visible = not inRound
	inviteButton.Visible = not inRound
	if not inRound then
		Hud.setPower(nil)
		Hud.setHint(nil)
		deadline = nil
	end
end

function Hud.setHole(info)
	holeLabel.Text = `Bahn {info.hole}/{info.holeCount} · {info.name}`
	parLabel.Text = `Par {info.par}`
	deadline = info.deadline
	Hud.setStrokes(0)
end

function Hud.setStrokes(n: number)
	strokesLabel.Text = `Schläge {n}`
end

function Hud.setPower(power: number?)
	if not power then
		powerFrame.Visible = false
		return
	end
	powerFrame.Visible = true
	powerFill.Size = UDim2.fromScale(math.clamp(power, 0, 1), 1)
	powerFill.BackgroundColor3 = Color3.fromRGB(90, 230, 110):Lerp(Color3.fromRGB(255, 70, 60), power)
	powerText.Text = `Kraft {math.floor(power * 100 + 0.5)}%`
end

function Hud.setHint(message: string?)
	hintLabel.Visible = message ~= nil
	hintLabel.Text = message or ""
end

function Hud.aimHint()
	if isTouch then
		return "Tippe auf deinen Ball und ziehe zurück · Loslassen = Schlag"
	end
	return "Klicken & zurückziehen zum Zielen · Loslassen = Schlag · Rechte Maustaste = Kamera"
end

local toastToken = 0
function Hud.toast(message: string, color: Color3?, big: boolean?)
	toastToken += 1
	local token = toastToken
	toastLabel.Text = message
	toastLabel.TextColor3 = color or WHITE
	toastLabel.Size = big and UDim2.fromOffset(700, 96) or UDim2.fromOffset(600, 48)
	toastLabel.TextTransparency = 0
	toastLabel.TextStrokeTransparency = 0
	if big then
		local scale = toastLabel:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = toastLabel })
		scale.Scale = 0.4
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	task.delay(big and 2.2 or 1.8, function()
		if token == toastToken then
			TweenService:Create(toastLabel, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local feedOrder = 0
function Hud.feed(message: string, color: Color3?)
	feedOrder += 1
	local label = text({
		Size = UDim2.fromOffset(300, 26),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.3,
		Text = "  " .. message .. "  ",
		TextColor3 = color or WHITE,
		TextXAlignment = Enum.TextXAlignment.Right,
		LayoutOrder = -feedOrder,
		Parent = feedFrame,
	})
	corner(8).Parent = label
	local children = {}
	for _, c in feedFrame:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(children, c)
		end
	end
	if #children > 6 then
		-- die älteste Meldung (größte LayoutOrder) entfernen
		table.sort(children, function(a, b)
			return a.LayoutOrder > b.LayoutOrder
		end)
		children[1]:Destroy()
	end
	task.delay(6, function()
		if label.Parent then
			TweenService:Create(label, TweenInfo.new(0.6), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			task.wait(0.6)
			label:Destroy()
		end
	end)
end

local function cellColor(strokes, par)
	if not strokes then
		return Color3.fromRGB(150, 150, 150)
	elseif strokes == 1 then
		return GOLD
	elseif strokes < par then
		return Color3.fromRGB(90, 255, 140)
	elseif strokes == par then
		return WHITE
	end
	return Color3.fromRGB(255, 160, 90)
end

local function buildCard(parent: Frame, data, rowStartY: number)
	local holeCount = #data.pars
	local nameW, cellW, totalW, rowH = 170, 36, 70, 26
	local width = nameW + holeCount * cellW + totalW

	local list = new("Frame", {
		Position = UDim2.new(0.5, -width / 2, 0, rowStartY),
		Size = UDim2.fromOffset(width, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = parent,
	}, { new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) })

	local order = 0
	local function row(name: string, cells, total: string, nameColor: Color3?, bg: Color3?, cellColors)
		order += 1
		local r = new("Frame", {
			Size = UDim2.fromOffset(width, rowH),
			BackgroundColor3 = bg or Color3.fromRGB(40, 52, 72),
			BackgroundTransparency = bg and 0.1 or 0.35,
			LayoutOrder = order,
			Parent = list,
		}, { corner(6) })
		text({ Position = UDim2.fromOffset(8, 3), Size = UDim2.fromOffset(nameW - 12, rowH - 6), Text = name, TextColor3 = nameColor or WHITE, TextXAlignment = Enum.TextXAlignment.Left, Parent = r })
		for i = 1, holeCount do
			text({
				Position = UDim2.fromOffset(nameW + (i - 1) * cellW, 3),
				Size = UDim2.fromOffset(cellW, rowH - 6),
				Text = cells[i] ~= nil and tostring(cells[i]) or "–",
				TextColor3 = cellColors and cellColors[i] or WHITE,
				Parent = r,
			})
		end
		text({ Position = UDim2.fromOffset(nameW + holeCount * cellW, 3), Size = UDim2.fromOffset(totalW, rowH - 6), Text = total, TextColor3 = GOLD, Parent = r })
	end

	local holeNumbers = {}
	for i = 1, holeCount do
		holeNumbers[i] = i
	end
	local parSum = 0
	for _, p in data.pars do
		parSum += p
	end
	row("Bahn", holeNumbers, "Ges.", GOLD, Color3.fromRGB(30, 90, 60))
	row("Par", data.pars, tostring(parSum), Color3.fromRGB(150, 220, 255))

	for _, entry in data.rows do
		local colors = {}
		for i = 1, holeCount do
			colors[i] = cellColor(entry.strokes[i], data.pars[i])
		end
		local sign = entry.toPar > 0 and "+" or ""
		local isMe = entry.userId == player.UserId
		row(
			(isMe and "▶ " or "") .. entry.name,
			entry.strokes,
			`{entry.total} ({sign}{entry.toPar})`,
			entry.color,
			isMe and Color3.fromRGB(60, 80, 120) or nil,
			colors
		)
	end

	if data.teams then
		for _, team in data.teams do
			if team.members > 0 then
				row(team.name, team.strokes, tostring(team.total), team.color, Color3.fromRGB(70, 50, 30))
			end
		end
	end

	return width
end

function Hud.hideScorecard()
	if scorecardFrame then
		scorecardFrame:Destroy()
		scorecardFrame = nil
	end
end

function Hud.showScorecard(data)
	Hud.hideScorecard()
	local rowsCount = 2 + #data.rows + (data.teams and 2 or 0)
	scorecardFrame = new("Frame", {
		Name = "Scorecard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(#data.pars * 36 + 280, 90 + rowsCount * 28),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.08,
		Parent = gui,
	}, { corner(16), stroke(GOLD, 3) })
	scaleFor(scorecardFrame, 620)
	text({ Position = UDim2.new(0, 0, 0, 10), Size = UDim2.new(1, 0, 0, 34), Text = `Scorecard · nach Bahn {data.holeIndex}`, TextColor3 = GOLD, Parent = scorecardFrame })
	buildCard(scorecardFrame, data, 54)
	local frame = scorecardFrame
	task.delay(data.duration or 6, function()
		if scorecardFrame == frame then
			Hud.hideScorecard()
		end
	end)
end

function Hud.hideResults()
	if resultsFrame then
		resultsFrame:Destroy()
		resultsFrame = nil
	end
end

function Hud.showResults(data)
	Hud.hideScorecard()
	Hud.hideResults()
	local card = data.card
	local rowsCount = 2 + #card.rows + (card.teams and 2 or 0)
	resultsFrame = new("Frame", {
		Name = "Ergebnis",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(#card.pars * 36 + 280, 190 + rowsCount * 28),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.05,
		Parent = gui,
	}, { corner(18), stroke(data.isWinner and GOLD or WHITE, 3) })
	scaleFor(resultsFrame, 680)
	text({
		Position = UDim2.new(0, 0, 0, 12),
		Size = UDim2.new(1, 0, 0, 50),
		Text = (data.isWinner and "🏆 " or "⛳ ") .. data.winnerText,
		TextColor3 = data.isWinner and GOLD or WHITE,
		Parent = resultsFrame,
	})
	text({
		Position = UDim2.new(0, 0, 0, 64),
		Size = UDim2.new(1, 0, 0, 30),
		Text = `+{data.coins} Münzen 🪙`,
		TextColor3 = GOLD,
		Parent = resultsFrame,
	})
	buildCard(resultsFrame, card, 104)
	local countdown = text({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(0.8, 0, 0, 26),
		Text = "",
		TextColor3 = Color3.fromRGB(200, 200, 200),
		Parent = resultsFrame,
	})
	local frame = resultsFrame
	task.spawn(function()
		local left = data.duration or 10
		while left > 0 and resultsFrame == frame do
			countdown.Text = `Zurück zur Lobby in {left} s`
			task.wait(1)
			left -= 1
		end
	end)
	if data.isWinner then
		Hud.confetti()
	end
end

function Hud.confetti()
	local colors = { GOLD, Color3.fromRGB(255, 90, 90), Color3.fromRGB(80, 170, 255), Color3.fromRGB(90, 230, 110), Color3.fromRGB(255, 120, 220) }
	for i = 1, 60 do
		local piece = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(math.random(), -0.05),
			Size = UDim2.fromOffset(math.random(8, 14), math.random(12, 20)),
			Rotation = math.random(0, 360),
			BackgroundColor3 = colors[(i % #colors) + 1],
			BorderSizePixel = 0,
			ZIndex = 10,
			Parent = gui,
		})
		local duration = math.random(20, 40) / 10
		TweenService:Create(piece, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(piece.Position.X.Scale + (math.random() - 0.5) * 0.3, 1.1),
			Rotation = piece.Rotation + math.random(-360, 360),
		}):Play()
		task.delay(duration, function()
			piece:Destroy()
		end)
	end
end

return Hud
