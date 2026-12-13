-- Bildschirm-Oberfläche: Profil (Level, XP, Münzen), Lobby-Knöpfe, Bahn-Anzeige, Wind,
-- Kraftbalken, Meldungen, Portal-Status, Scorecard und Ergebnis.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local UIKit = require(script.Parent.UIKit)
local CameraController = require(script.Parent.CameraController)

local player = Players.LocalPlayer
local C = UIKit.Colors
local new, label, panel, button = UIKit.new, UIKit.label, UIKit.panel, UIKit.button
local rgb = Color3.fromRGB

local Hud = {}

local gui: ScreenGui
local callbacks = {}
local mode = "lobby"
local deadline = nil
local wind = Vector3.zero
local coinsShown = 0
local coinsTarget = 0

local profileCard, levelText, xpFill, xpText, coinsText
local sideButtons, badges = nil, {}
local giftTimerLabel
local roundBar, holeText, parText, strokesText, timerText, courseText
local windFrame, windArrow, windText
local roundButtons
local powerFrame, powerFill, powerText
local hintLabel, toastHolder, feedFrame
local padCard, padTitle, padText, padButton
local spectateLabel
local scorecardFrame, resultsFrame
local popupFrame

local function fire(name, ...)
	local fn = callbacks[name]
	if fn then
		task.spawn(fn, ...)
	end
end

function Hud.on(name: string, fn)
	callbacks[name] = fn
end

function Hud.gui()
	return gui
end

local function sideButton(parent, order, text, color, name)
	local b = button({
		Name = name,
		LayoutOrder = order,
		Size = UDim2.fromOffset(150, 52),
		Text = text,
		Color = color,
		Parent = parent,
	}, function()
		fire(name)
	end)
	badges[name] = UIKit.badge(b)
	return b
end

function Hud.init()
	gui = new("ScreenGui", {
		Name = "PuttPartyHud",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = UIKit.playerGui(),
	})

	-- Profil oben links ---------------------------------------------------
	profileCard = new("Frame", {
		Name = "Profil",
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.fromOffset(270, 70),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	UIKit.autoScale(profileCard, 720, 0.65, 1.1)
	local levelBadge = new("Frame", {
		Size = UDim2.fromOffset(62, 62),
		BackgroundColor3 = C.Gold,
		ZIndex = 3,
		Parent = profileCard,
	})
	UIKit.corner(levelBadge, 31)
	UIKit.stroke(levelBadge, rgb(150, 100, 10), 3)
	UIKit.gradient(levelBadge, rgb(255, 240, 140), rgb(255, 170, 20))
	label({ Size = UDim2.fromScale(1, 0.32), Position = UDim2.fromScale(0, 0.12), Text = "LEVEL", TextColor3 = rgb(120, 70, 0), ZIndex = 4, Parent = levelBadge })
	levelText = label({ Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.4), Text = "1", ZIndex = 4, Stroke = 2, Parent = levelBadge })
	local xpBack = panel({ Position = UDim2.fromOffset(48, 8), Size = UDim2.fromOffset(210, 24), BackgroundColor3 = C.Darker, BackgroundTransparency = 0.2, ZIndex = 2, Parent = profileCard }, 12)
	UIKit.stroke(xpBack, C.White, 2, 0.5)
	xpFill = panel({ Position = UDim2.fromOffset(2, 2), Size = UDim2.new(0, 0, 1, -4), BackgroundColor3 = C.Blue, BackgroundTransparency = 0, ZIndex = 2, Parent = xpBack }, 10)
	UIKit.gradient(xpFill, rgb(130, 220, 255), rgb(40, 120, 255), 0)
	xpText = label({ Position = UDim2.fromOffset(20, 2), Size = UDim2.new(1, -24, 1, -4), Text = "0 / 100 XP", ZIndex = 3, Stroke = 1.5, Parent = xpBack })
	local coinBack = panel({ Position = UDim2.fromOffset(48, 38), Size = UDim2.fromOffset(170, 28), BackgroundColor3 = C.Darker, BackgroundTransparency = 0.2, ZIndex = 2, Parent = profileCard }, 14)
	UIKit.stroke(coinBack, C.Gold, 2, 0.3)
	coinsText = label({ Position = UDim2.fromOffset(20, 2), Size = UDim2.new(1, -54, 1, -4), Text = "🪙 0", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Gold, ZIndex = 3, Stroke = 1.5, Parent = coinBack })
	button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -3, 0.5, 0), Size = UDim2.fromOffset(26, 22), Text = "+", Color = C.Green, ZIndex = 3, Radius = 8, Parent = coinBack }, function()
		fire("coinsPlus")
	end)

	-- Lobby-Knöpfe links --------------------------------------------------
	sideButtons = new("Frame", {
		Name = "Seitenleiste",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 10),
		Size = UDim2.fromOffset(150, 330),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	UIKit.autoScale(sideButtons, 720, 0.6, 1.05)
	UIKit.list(sideButtons, Enum.FillDirection.Vertical, 8)
	local play = sideButton(sideButtons, 1, "▶ SPIELEN", C.Green, "play")
	play.Size = UDim2.fromOffset(150, 64)
	sideButton(sideButtons, 2, "🛒 Shop", C.Blue, "shop")
	sideButton(sideButtons, 3, "📅 Tagesbonus", C.Orange, "daily")
	local gifts = sideButton(sideButtons, 4, "🎁 Geschenke", C.Pink, "gifts")
	giftTimerLabel = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.fromOffset(120, 16), Text = "", Stroke = 1.5, ZIndex = 5, Parent = gifts })
	sideButton(sideButtons, 5, "👥 Einladen", C.Purple, "invite")

	-- Bahn-Anzeige oben ---------------------------------------------------
	roundBar = panel({
		Name = "Bahn",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(520, 70),
		BackgroundTransparency = 0.15,
		Visible = false,
		Parent = gui,
	}, 16)
	UIKit.stroke(roundBar, C.Green, 3, 0.2)
	UIKit.autoScale(roundBar, 720, 0.6, 1.05)
	courseText = label({ Position = UDim2.fromScale(0.03, 0.04), Size = UDim2.fromScale(0.94, 0.32), Text = "", TextColor3 = rgb(190, 230, 255), Parent = roundBar })
	holeText = label({ Position = UDim2.fromScale(0.02, 0.38), Size = UDim2.fromScale(0.34, 0.54), Text = "Bahn 1/9", Stroke = 1.5, Parent = roundBar })
	parText = label({ Position = UDim2.fromScale(0.36, 0.38), Size = UDim2.fromScale(0.18, 0.54), Text = "Par 2", TextColor3 = rgb(150, 220, 255), Stroke = 1.5, Parent = roundBar })
	strokesText = label({ Position = UDim2.fromScale(0.55, 0.38), Size = UDim2.fromScale(0.26, 0.54), Text = "Schläge 0", TextColor3 = C.Gold, Stroke = 1.5, Parent = roundBar })
	timerText = label({ Position = UDim2.fromScale(0.81, 0.38), Size = UDim2.fromScale(0.17, 0.54), Text = "1:30", Stroke = 1.5, Parent = roundBar })

	-- Wind ------------------------------------------------------------------
	windFrame = panel({
		Name = "Wind",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 90),
		Size = UDim2.fromOffset(92, 92),
		BackgroundTransparency = 0.25,
		Visible = false,
		Parent = gui,
	}, 46)
	UIKit.stroke(windFrame, rgb(150, 220, 255), 3, 0.2)
	UIKit.autoScale(windFrame, 720, 0.6, 1)
	windArrow = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.6, 0.6), Text = "⬆", TextColor3 = rgb(150, 220, 255), Parent = windFrame })
	windText = label({ Position = UDim2.fromScale(0.1, 0.72), Size = UDim2.fromScale(0.8, 0.22), Text = "Wind 0", Stroke = 1.5, Parent = windFrame })

	-- Knöpfe rechts in der Runde -------------------------------------------
	roundButtons = new("Frame", {
		Name = "RundenKnöpfe",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -10, 1, -110),
		Size = UDim2.fromOffset(64, 230),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	UIKit.autoScale(roundButtons, 720, 0.7, 1.1)
	UIKit.list(roundButtons, Enum.FillDirection.Vertical, 8)
	button({ LayoutOrder = 1, Size = UDim2.fromOffset(60, 50), Text = "🗺️", Color = C.Blue, Parent = roundButtons }, function()
		fire("overview")
	end)
	for i, spec in { { "⟲", 1 }, { "⟳", -1 } } do
		local b = button({ LayoutOrder = 1 + i, Size = UDim2.fromOffset(60, 50), Text = spec[1], Color = C.PanelLight, Parent = roundButtons })
		UIKit.onHold(b, function()
			CameraController.rotateHold(spec[2])
		end, function()
			CameraController.rotateHold(0)
		end)
	end
	button({ LayoutOrder = 4, Size = UDim2.fromOffset(60, 50), Text = "🏳️", Color = C.Red, Parent = roundButtons }, function()
		fire("leave")
	end)

	-- Kraftbalken ------------------------------------------------------------
	powerFrame = panel({
		Name = "Kraft",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -64),
		Size = UDim2.fromOffset(340, 30),
		BackgroundColor3 = C.Darker,
		BackgroundTransparency = 0.2,
		Visible = false,
		Parent = gui,
	}, 15)
	UIKit.stroke(powerFrame, C.White, 3, 0.1)
	UIKit.autoScale(powerFrame, 720, 0.7, 1.1)
	powerFill = panel({ Position = UDim2.fromOffset(3, 3), Size = UDim2.new(0, 0, 1, -6), BackgroundColor3 = C.Green, BackgroundTransparency = 0, Parent = powerFrame }, 12)
	powerText = label({ Size = UDim2.fromScale(1, 1), Text = "Kraft 0 %", ZIndex = 2, Stroke = 1.5, Parent = powerFrame })

	hintLabel = label({
		Name = "Hinweis",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.new(0.8, 0, 0, 32),
		Text = "",
		Stroke = 2,
		Visible = false,
		Parent = gui,
	})
	spectateLabel = label({
		Name = "Zuschauen",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -60),
		Size = UDim2.new(0.7, 0, 0, 30),
		Text = "",
		TextColor3 = rgb(190, 230, 255),
		Stroke = 2,
		Visible = false,
		Parent = gui,
	})

	toastHolder = new("Frame", {
		Name = "Meldungen",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.new(0.9, 0, 0.3, 0),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	UIKit.list(toastHolder, Enum.FillDirection.Vertical, 4).VerticalAlignment = Enum.VerticalAlignment.Top

	feedFrame = new("Frame", {
		Name = "Feed",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 200),
		Size = UDim2.fromOffset(300, 200),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	UIKit.autoScale(feedFrame, 720, 0.6, 1)
	local feedList = UIKit.list(feedFrame, Enum.FillDirection.Vertical, 4, Enum.HorizontalAlignment.Right)
	feedList.VerticalAlignment = Enum.VerticalAlignment.Top

	-- Portal-Status in der Lobby --------------------------------------------
	padCard = panel({
		Name = "Portal",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(420, 118),
		BackgroundTransparency = 0.1,
		Visible = false,
		Parent = gui,
	}, 18)
	UIKit.stroke(padCard, C.Gold, 3, 0.1)
	UIKit.autoScale(padCard, 720, 0.65, 1.1)
	padTitle = label({ Position = UDim2.fromScale(0.04, 0.06), Size = UDim2.fromScale(0.92, 0.3), Text = "", TextColor3 = C.Gold, Stroke = 1.5, Parent = padCard })
	padText = label({ Position = UDim2.fromScale(0.04, 0.36), Size = UDim2.fromScale(0.92, 0.24), Text = "", Stroke = 1.5, Parent = padCard })
	padButton = button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(0.6, 0, 0, 36), Text = "▶ JETZT STARTEN", Color = C.Green, Parent = padCard }, function()
		fire("startNow")
	end)

	-- Wind-Pfeil und Zeit jedes Bild aktualisieren
	RunService.RenderStepped:Connect(function(dt)
		if deadline and roundBar.Visible then
			local left = math.max(0, deadline - workspace:GetServerTimeNow())
			timerText.Text = UIKit.time(left)
			timerText.TextColor3 = left <= 10 and C.Red or C.White
		end
		if windFrame.Visible then
			local forward, right = CameraController.flatAxes()
			local x, y = wind:Dot(right), wind:Dot(forward)
			windArrow.Rotation = math.deg(math.atan2(x, y))
		end
		if coinsShown ~= coinsTarget then
			local diff = coinsTarget - coinsShown
			local stepSize = math.max(1, math.floor(math.abs(diff) * math.min(1, dt * 8)))
			coinsShown += math.sign(diff) * math.min(math.abs(diff), stepSize)
			coinsText.Text = "🪙 " .. UIKit.format(coinsShown)
		end
	end)
	Hud.setMode("lobby")
end

function Hud.setMode(newMode: string)
	mode = newMode
	local inRound = newMode == "round"
	sideButtons.Visible = newMode == "lobby"
	roundBar.Visible = inRound
	roundButtons.Visible = inRound
	windFrame.Visible = inRound and wind.Magnitude > 0.05
	if not inRound then
		powerFrame.Visible = false
		hintLabel.Visible = false
		spectateLabel.Visible = false
		deadline = nil
	else
		padCard.Visible = false
	end
end

function Hud.mode()
	return mode
end

-- Profil ---------------------------------------------------------------------
function Hud.setProfile(p)
	if not p then
		return
	end
	if p.level then
		if levelText.Text ~= tostring(p.level) and levelText.Text ~= "1" then
			UIKit.pop(levelText.Parent :: GuiObject, 1.4)
		end
		levelText.Text = tostring(p.level)
	end
	if p.xp and p.xpNeed then
		xpText.Text = `{UIKit.format(p.xp)} / {UIKit.format(p.xpNeed)} XP`
		local frac = math.clamp(p.xp / math.max(1, p.xpNeed), 0, 1)
		UIKit.tween(xpFill, 0.5, { Size = UDim2.new(frac, frac > 0 and -4 or 0, 1, -4) })
	end
	if p.coins then
		Hud.setCoins(p.coins)
	end
end

function Hud.setCoins(n: number, instant: boolean?)
	if n > coinsTarget and coinsTarget > 0 then
		UIKit.pop(coinsText, 1.25)
	end
	coinsTarget = n
	if instant or coinsShown == 0 then
		coinsShown = n
		coinsText.Text = "🪙 " .. UIKit.format(n)
	end
end

function Hud.setBadges(b)
	for name, on in b do
		if badges[name] then
			badges[name].Visible = on == true
		end
	end
end

function Hud.setGiftTimer(text: string)
	giftTimerLabel.Text = text
end

-- Runde ------------------------------------------------------------------------
function Hud.setHole(data)
	deadline = data.deadline
	courseText.Text = `{data.icon or "⛳"} {data.courseName or ""}`
	holeText.Text = `Bahn {data.hole}/{data.holeCount}`
	parText.Text = `Par {data.par}`
	strokesText.Text = "Schläge 0"
	wind = typeof(data.wind) == "Vector3" and data.wind or Vector3.zero
	windFrame.Visible = mode == "round" and wind.Magnitude > 0.05
	windText.Text = `Wind {math.floor(wind.Magnitude + 0.5)}`
	spectateLabel.Visible = false
end

function Hud.setStrokes(n: number)
	strokesText.Text = `Schläge {n}`
	UIKit.pop(strokesText, 1.3)
end

function Hud.setPower(power: number?)
	if not power then
		powerFrame.Visible = false
		return
	end
	powerFrame.Visible = true
	local color = C.Green:Lerp(C.Gold, math.min(1, power * 1.6))
	if power > 0.6 then
		color = C.Gold:Lerp(C.Red, (power - 0.6) / 0.4)
	end
	powerFill.BackgroundColor3 = color
	powerFill.Size = UDim2.new(power, power > 0 and -6 or 0, 1, -6)
	powerText.Text = `Kraft {math.floor(power * 100 + 0.5)} %`
end

function Hud.setHint(text: string?)
	hintLabel.Visible = text ~= nil and mode == "round"
	hintLabel.Text = text or ""
end

function Hud.aimHint()
	if UIKit.isTouch() then
		return "Finger aufs Feld, zurückziehen und loslassen · zwei Finger drehen"
	end
	return "Klicken, zurückziehen, loslassen · Q/E oder rechte Maustaste drehen · Tab: Übersicht"
end

function Hud.setSpectating(text: string?)
	spectateLabel.Visible = text ~= nil and mode == "round"
	spectateLabel.Text = text or ""
end

function Hud.toast(text: string, color: Color3?, big: boolean?)
	local l = label({
		Size = UDim2.new(1, 0, 0, big and 64 or 36),
		Text = text,
		TextColor3 = color or C.White,
		Stroke = big and 3 or 2,
		Parent = toastHolder,
	})
	UIKit.pop(l, big and 0.3 or 0.7)
	task.delay(big and 2.4 or 2, function()
		UIKit.tween(l, 0.4, { TextTransparency = 1 })
		local s = l:FindFirstChildOfClass("UIStroke")
		if s then
			UIKit.tween(s, 0.4, { Transparency = 1 })
		end
		task.wait(0.45)
		l:Destroy()
	end)
	local items = toastHolder:GetChildren()
	local count = 0
	for _, c in items do
		if c:IsA("TextLabel") then
			count += 1
		end
	end
	if count > 4 then
		for _, c in items do
			if c:IsA("TextLabel") then
				c:Destroy()
				break
			end
		end
	end
end

function Hud.feed(text: string, color: Color3?)
	local f = panel({ Size = UDim2.fromOffset(300, 30), BackgroundTransparency = 0.35, Parent = feedFrame }, 10)
	label({ Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -16, 1, -6), Text = text, TextColor3 = color or C.White, TextXAlignment = Enum.TextXAlignment.Right, Stroke = 1.2, Parent = f })
	local entries = {}
	for _, c in feedFrame:GetChildren() do
		if c:IsA("Frame") then
			table.insert(entries, c)
		end
	end
	if #entries > 5 then
		entries[1]:Destroy()
	end
	task.delay(6, function()
		if f.Parent then
			UIKit.tween(f, 0.5, { BackgroundTransparency = 1 })
			task.wait(0.5)
			f:Destroy()
		end
	end)
end

-- Portal-Status --------------------------------------------------------------------
function Hud.setPadStatus(status)
	if not status or mode ~= "lobby" then
		padCard.Visible = false
		return
	end
	local wasVisible = padCard.Visible
	padCard.Visible = true
	padTitle.Text = status.name or ""
	padText.Text = status.text or ""
	padButton.Visible = status.canStart == true
	if not wasVisible then
		UIKit.pop(padTitle, 0.6)
	end
end

-- Scorecard ---------------------------------------------------------------------
local function strokeColor(s, par)
	if not s then
		return C.Grey
	elseif s == 1 then
		return C.Gold
	elseif s < par then
		return C.Green
	elseif s == par then
		return C.White
	end
	return C.Orange
end

local function buildTable(parent, data, top)
	local holes = #data.pars
	local colW = 0.62 / holes
	local rowH = 30
	local y = top
	local function cell(text, x, w, color, bold)
		label({
			Position = UDim2.new(x, 0, 0, y),
			Size = UDim2.new(w, -2, 0, rowH - 4),
			Text = text,
			TextColor3 = color or C.White,
			Font = bold and UIKit.Font or UIKit.FontBody,
			Stroke = 1,
			Parent = parent,
		})
	end
	-- Kopfzeile
	cell("Bahn", 0.02, 0.2, rgb(170, 190, 230), true)
	for i = 1, holes do
		cell(tostring(i), 0.22 + (i - 1) * colW, colW, rgb(170, 190, 230), true)
	end
	cell("Σ", 0.85, 0.07, rgb(170, 190, 230), true)
	cell("±", 0.92, 0.07, rgb(170, 190, 230), true)
	y += rowH
	cell("Par", 0.02, 0.2, rgb(150, 220, 255), true)
	local parSum = 0
	for i, par in data.pars do
		parSum += par
		cell(tostring(par), 0.22 + (i - 1) * colW, colW, rgb(150, 220, 255))
	end
	cell(tostring(parSum), 0.85, 0.07, rgb(150, 220, 255))
	y += rowH + 4

	local function row(name, color, strokes, total, toPar, highlight)
		if highlight then
			local bg = panel({ Position = UDim2.new(0.01, 0, 0, y - 2), Size = UDim2.new(0.98, 0, 0, rowH), BackgroundColor3 = C.PanelLight, BackgroundTransparency = 0.4, Parent = parent }, 8)
			bg.ZIndex = 0
		end
		cell(name, 0.02, 0.2, color, true)
		for i = 1, holes do
			local s = strokes[i]
			cell(s and tostring(s) or "–", 0.22 + (i - 1) * colW, colW, strokeColor(s, data.pars[i]))
		end
		cell(tostring(total), 0.85, 0.07, C.Gold, true)
		local sign = toPar > 0 and "+" or ""
		cell(toPar == 0 and "E" or sign .. toPar, 0.92, 0.07, toPar < 0 and C.Green or (toPar > 0 and C.Orange or C.White), true)
		y += rowH
	end
	if data.teams then
		for _, team in data.teams do
			if team.members > 0 then
				local parUsed = 0
				for i in team.strokes do
					parUsed += data.pars[i]
				end
				row(team.name, team.color, team.strokes, team.total, team.total - parUsed, true)
			end
		end
		y += 6
	end
	for _, r in data.rows do
		row(r.name, r.color or C.White, r.strokes, r.total, r.toPar, r.userId == player.UserId)
	end
	return y
end

function Hud.showScorecard(data)
	Hud.hideScorecard()
	local rows = #data.rows + (data.teams and 3 or 0)
	local height = 110 + rows * 30
	scorecardFrame = panel({
		Name = "Scorecard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(720, height),
		BackgroundTransparency = 0.05,
		ZIndex = 10,
		Parent = gui,
	}, 20)
	UIKit.stroke(scorecardFrame, C.Gold, 3)
	UIKit.autoScale(scorecardFrame, 820, 0.45, 1)
	label({ Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 34), Text = `📋 {data.courseName} · nach Bahn {data.holeIndex}`, TextColor3 = C.Gold, Stroke = 2, Parent = scorecardFrame })
	buildTable(scorecardFrame, data, 50)
	local bar = panel({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -8), Size = UDim2.new(1, -20, 0, 6), BackgroundColor3 = C.Gold, BackgroundTransparency = 0, Parent = scorecardFrame }, 3)
	UIKit.tween(bar, data.duration or 6, { Size = UDim2.new(0, 0, 0, 6) }, Enum.EasingStyle.Linear)
	UIKit.pop(scorecardFrame, 0.8)
end

function Hud.hideScorecard()
	if scorecardFrame then
		scorecardFrame:Destroy()
		scorecardFrame = nil
	end
end

-- Ergebnis --------------------------------------------------------------------------
function Hud.showResults(data, onReplay)
	Hud.hideResults()
	Hud.hideScorecard()
	local card = data.card
	resultsFrame = panel({
		Name = "Ergebnis",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(760, 560),
		BackgroundTransparency = 0.04,
		ZIndex = 20,
		Parent = gui,
	}, 22)
	UIKit.stroke(resultsFrame, data.isWinner and C.Gold or C.Blue, 4)
	UIKit.autoScale(resultsFrame, 720, 0.45, 1)
	label({ Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 52), Text = (data.isWinner and "🏆 " or "⛳ ") .. data.winnerText, TextColor3 = data.isWinner and C.Gold or C.White, Stroke = 3, Parent = resultsFrame })
	label({ Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 24), Text = card.courseName, TextColor3 = rgb(180, 200, 240), Parent = resultsFrame })

	-- Platzierungen
	local medals = { "🥇", "🥈", "🥉" }
	local list = new("Frame", { Position = UDim2.fromOffset(20, 96), Size = UDim2.fromOffset(340, 300), BackgroundTransparency = 1, Parent = resultsFrame })
	for i, r in card.rows do
		if i > 8 then
			break
		end
		local rowFrame = panel({ Position = UDim2.fromOffset(0, (i - 1) * 36), Size = UDim2.fromOffset(340, 32), BackgroundColor3 = r.userId == player.UserId and C.PanelLight or C.Panel, BackgroundTransparency = 0.2, Parent = list }, 10)
		label({ Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(36, 26), Text = medals[i] or `{i}.`, Parent = rowFrame })
		label({ Position = UDim2.fromOffset(44, 3), Size = UDim2.fromOffset(190, 26), Text = r.name, TextColor3 = r.color or C.White, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 1, Parent = rowFrame })
		local sign = r.toPar > 0 and "+" or ""
		label({ Position = UDim2.fromOffset(236, 3), Size = UDim2.fromOffset(98, 26), Text = `{r.total} ({r.toPar == 0 and "E" or sign .. r.toPar})`, TextColor3 = C.Gold, Parent = rowFrame })
	end

	-- Belohnungen
	local rewards = panel({ Position = UDim2.fromOffset(380, 96), Size = UDim2.fromOffset(360, 300), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.15, Parent = resultsFrame }, 16)
	UIKit.stroke(rewards, C.Gold, 2, 0.4)
	local coinsLabel = label({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 50), Text = "🪙 +0", TextColor3 = C.Gold, Stroke = 2.5, Parent = rewards })
	local y = 62
	for _, line in data.breakdown or {} do
		label({ Position = UDim2.fromOffset(16, y), Size = UDim2.new(0.66, -16, 0, 22), Text = line.label, TextXAlignment = Enum.TextXAlignment.Left, Font = UIKit.FontBody, Parent = rewards })
		label({ Position = UDim2.new(0.66, 0, 0, y), Size = UDim2.new(0.34, -16, 0, 22), Text = "+" .. UIKit.format(line.amount), TextColor3 = C.Gold, TextXAlignment = Enum.TextXAlignment.Right, Parent = rewards })
		y += 24
		if y > 210 then
			break
		end
	end
	label({ Position = UDim2.fromOffset(16, 238), Size = UDim2.new(1, -32, 0, 26), Text = `⭐ +{data.xp} XP`, TextColor3 = rgb(140, 210, 255), Stroke = 1.5, Parent = rewards })
	if data.levelUp then
		local lv = label({ Position = UDim2.fromOffset(16, 266), Size = UDim2.new(1, -32, 0, 28), Text = `🎉 LEVEL {data.newLevel}!`, TextColor3 = C.Gold, Stroke = 2, Parent = rewards })
		UIKit.pop(lv, 0.3)
	end
	-- Münzen hochzählen
	task.spawn(function()
		local total = data.coins or 0
		local steps = 30
		for i = 1, steps do
			if not coinsLabel.Parent then
				return
			end
			coinsLabel.Text = "🪙 +" .. UIKit.format(math.floor(total * i / steps))
			task.wait(0.03)
		end
		UIKit.pop(coinsLabel, 1.3)
	end)

	-- Neue Welten
	local infoY = 404
	if data.unlockedCourses and #data.unlockedCourses > 0 then
		local unlocked = label({ Position = UDim2.fromOffset(20, infoY), Size = UDim2.new(1, -40, 0, 30), Text = "🔓 Neu freigeschaltet: " .. table.concat(data.unlockedCourses, ", "), TextColor3 = C.Green, Stroke = 2, Parent = resultsFrame })
		UIKit.pop(unlocked, 0.4)
		infoY += 34
	end
	if data.firstTime then
		label({ Position = UDim2.fromOffset(20, infoY), Size = UDim2.new(1, -40, 0, 26), Text = "✅ Kurs zum ersten Mal geschafft!", TextColor3 = rgb(180, 255, 200), Stroke = 1.5, Parent = resultsFrame })
	end

	-- Knöpfe
	local buttons = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(720, 54), BackgroundTransparency = 1, Parent = resultsFrame })
	UIKit.list(buttons, Enum.FillDirection.Horizontal, 12)
	button({ LayoutOrder = 1, Size = UDim2.fromOffset(220, 50), Text = "🔁 Nochmal (Solo)", Color = C.Green, Parent = buttons }, function()
		if onReplay then
			onReplay(data.courseId)
		end
		Hud.hideResults()
	end)
	button({ LayoutOrder = 2, Size = UDim2.fromOffset(220, 50), Text = "👥 Freunde einladen", Color = C.Purple, Parent = buttons }, function()
		fire("invite")
	end)
	button({ LayoutOrder = 3, Size = UDim2.fromOffset(180, 50), Text = "Weiter", Color = C.Blue, Parent = buttons }, function()
		Hud.hideResults()
	end)
	UIKit.pop(resultsFrame, 0.5)
end

function Hud.hideResults()
	if resultsFrame then
		resultsFrame:Destroy()
		resultsFrame = nil
	end
end

-- Einfache Meldung mit Knopf ------------------------------------------------------
function Hud.popup(title: string, body: string, buttonText: string?, color: Color3?, onClose)
	if popupFrame then
		popupFrame:Destroy()
	end
	popupFrame = panel({
		Name = "Popup",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(480, 260),
		BackgroundTransparency = 0.04,
		ZIndex = 30,
		Parent = gui,
	}, 22)
	UIKit.stroke(popupFrame, color or C.Gold, 4)
	UIKit.autoScale(popupFrame, 600, 0.55, 1)
	label({ Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 50), Text = title, TextColor3 = color or C.Gold, Stroke = 2.5, ZIndex = 31, Parent = popupFrame })
	label({ Position = UDim2.fromOffset(24, 70), Size = UDim2.new(1, -48, 0, 110), Text = body, TextWrapped = true, Font = UIKit.FontBody, ZIndex = 31, Parent = popupFrame })
	local frame = popupFrame
	button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(220, 50), Text = buttonText or "Los geht's!", Color = C.Green, ZIndex = 31, Parent = popupFrame }, function()
		frame:Destroy()
		if popupFrame == frame then
			popupFrame = nil
		end
		if onClose then
			onClose()
		end
	end)
	UIKit.pop(popupFrame, 0.5)
	return popupFrame
end

function Hud.invite()
	pcall(function()
		local options = Instance.new("ExperienceInviteOptions")
		options.PromptMessage = "Spiel eine Runde Minigolf mit mir!"
		SocialService:PromptGameInvite(player, options)
	end)
end

return Hud
