-- Startpunkt beim Spieler: Oberfläche, Kamera, Steuerung, Animationen und Nachrichten vom Server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Themes = require(Shared.Themes)
local CourseList = require(Shared.CourseList)

local UIKit = require(script.Parent.UIKit)
local Hud = require(script.Parent.Hud)
local Menus = require(script.Parent.Menus)
local CameraController = require(script.Parent.CameraController)
local ShotController = require(script.Parent.ShotController)
local GolferAnimator = require(script.Parent.GolferAnimator)
local DecorAnimator = require(script.Parent.DecorAnimator)
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local gameEvent = remotes:WaitForChild("GameEvent")
local ballFolder = workspace:WaitForChild("Balls")
local C = UIKit.Colors

local profile = nil
local pendingReplay = nil
local currentRound = nil
local giftCache, giftFetched = {}, 0
local guideBeam = nil

Hud.init()
Menus.init({
	toast = Hud.toast,
	onChanged = function()
		task.spawn(function()
			local p = Menus.request("GetProfile")
			if p then
				profile = p
				Menus.setProfile(p)
				Hud.setProfile(p)
			end
			giftFetched = 0
		end)
	end,
})
DecorAnimator.init()
Ambience.init()

-- Musik (falls in der Config eingetragen)
local music = nil
local function playMusic(kind)
	local id = kind == "round" and Config.Sounds.RoundMusic or Config.Sounds.LobbyMusic
	if not id or id == "" then
		return
	end
	if not music then
		music = Instance.new("Sound")
		music.Name = "Musik"
		music.Looped = true
		music.Volume = 0.25
		music.Parent = SoundService
	end
	if music.SoundId ~= id then
		music.SoundId = id
		music:Play()
	end
end
playMusic("lobby")

-------------------------------------------------------------------------------
-- Wegweiser für neue Spieler: leuchtende Linie zum ersten Portal
-------------------------------------------------------------------------------
local function removeGuide()
	if guideBeam then
		guideBeam:Destroy()
		guideBeam = nil
	end
end

local function showGuide()
	removeGuide()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local firstId = CourseList.list[1].id
	local pad = nil
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("CourseId") == firstId then
			pad = d
			break
		end
	end
	if not pad then
		return false
	end
	local holder = Instance.new("Folder")
	holder.Name = "Wegweiser"
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -2.5, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 0.4, 0)
	a1.Parent = pad
	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Color = ColorSequence.new(C.Gold, C.Green)
	beam.Transparency = NumberSequence.new(0.2, 0.4)
	beam.LightEmission = 1
	beam.Width0 = 1.2
	beam.Width1 = 1.2
	beam.FaceCamera = true
	beam.Segments = 20
	beam.Parent = holder
	holder.Parent = workspace.CurrentCamera
	-- Attachments mit aufräumen
	holder.Destroying:Connect(function()
		a0:Destroy()
		a1:Destroy()
	end)
	guideBeam = holder
	return true
end

-------------------------------------------------------------------------------
-- Knöpfe
-------------------------------------------------------------------------------
local function play(kind, courseId)
	if kind == "solo" then
		local r = Menus.request("PlaySolo", courseId)
		if r and r.ok then
			Menus.close()
		else
			Hud.toast((r and r.reason) or "Geht gerade nicht", C.Orange)
		end
	else
		local r = Menus.request("GoToPortal", courseId)
		Menus.close()
		if r and r.ok then
			Hud.toast("Warte im Portal auf deine Freunde – lade sie ein! 👥", C.Gold)
		end
	end
end

Hud.on("play", function()
	Menus.openPlay(play)
end)
Hud.on("shop", function()
	Menus.openShop()
end)
Hud.on("daily", function()
	Menus.openDaily()
end)
Hud.on("gifts", function()
	Menus.openGifts()
end)
Hud.on("invite", function()
	Hud.invite()
end)
Hud.on("coinsPlus", function()
	Menus.openShop("robux")
end)
Hud.on("startNow", function()
	Menus.request("StartNow")
end)
Hud.on("overview", function()
	CameraController.toggleOverview()
end)
Hud.on("leave", function()
	Hud.popup("Runde verlassen?", "Du bekommst für diese Runde keine Belohnung.", "Ja, verlassen", C.Red, function()
		Menus.request("LeaveRound")
	end)
end)

ShotController.onPower(function(power)
	Hud.setPower(power)
	GolferAnimator.setCharge(power)
end)
ShotController.onReady(function(ready)
	Hud.setHint(ready and Hud.aimHint() or nil)
end)
ShotController.onShot(function(power)
	task.delay(Config.SwingImpactDelay * 0.85, function()
		Effects.play("Swing", 0.4 + power * 0.5, 0.9 + power * 0.3)
	end)
end)

-------------------------------------------------------------------------------
-- Nachrichten vom Server
-------------------------------------------------------------------------------
local handlers = {}

local function applyProfile(p)
	if not p then
		return
	end
	profile = p
	Menus.setProfile(p)
	Hud.setProfile(p)
end

function handlers.Welcome(data)
	applyProfile(data.profile)
	local isNew = false
	for _, g in data.granted or {} do
		if g.kind == "welcome" then
			isNew = true
		end
	end
	local function afterWelcome()
		if profile and profile.daily and profile.daily.available then
			task.delay(0.5, Menus.openDaily)
		end
	end
	if isNew then
		Hud.popup(
			"Willkommen bei " .. Config.GameName .. "! ⛳",
			`🎁 Du bekommst {Config.Coins.WelcomeGift} Münzen als Willkommensgeschenk!\n\nFolge der goldenen Linie zum ersten Portal oder tippe auf SPIELEN. Mit Freunden gibt's +25 % Münzen!`,
			"Los geht's!",
			C.Gold,
			afterWelcome
		)
		Effects.play("Coins", 0.8)
	else
		afterWelcome()
	end
	for _, g in data.granted or {} do
		if g.kind == "group" then
			Hud.toast(`👥 Gruppen-Bonus: +{g.amount} Münzen!`, C.Gold, true)
		end
	end
	if profile and not profile.tutorialDone then
		task.spawn(function()
			for _ = 1, 15 do
				task.wait(1)
				if currentRound or showGuide() then
					return
				end
			end
		end)
	end
end

function handlers.Profile(data)
	if profile then
		profile.coins = data.coins
		profile.level = data.level
		profile.xp = data.xp
		profile.xpNeed = data.xpNeed
		profile.equipped = data.equipped
	end
	Hud.setProfile(data)
end

function handlers.Passes(data)
	if profile then
		profile.passes = data.passes
	end
	Hud.toast("⭐ Danke für deinen Kauf!", C.Gold, true)
	Effects.screenConfetti()
end

function handlers.OpenMenu(data)
	if data.menu == "shop" then
		Menus.openShop()
	elseif data.menu == "daily" then
		Menus.openDaily()
	end
end

function handlers.PadStatus(data)
	Hud.setPadStatus(data.status)
end

function handlers.Courses(data)
	if profile then
		profile.courses = data.courses
	end
end

function handlers.RoundStart(data)
	currentRound = data
	Menus.close()
	Hud.hideResults()
	Hud.setPadStatus(nil)
	Hud.setMode("round")
	Hud.toast(`{data.icon or "⛳"} {data.course} · {data.modeName}`, C.Gold, true)
	Ambience.force(data.theme)
	playMusic("round")
	if guideBeam then
		removeGuide()
		Menus.request("TutorialDone")
		if profile then
			profile.tutorialDone = true
		end
	end
end

function handlers.HoleStart(data)
	Hud.hideScorecard()
	Hud.setMode("round")
	data.icon = Themes.get(data.theme).icon
	Hud.setHole(data)
	Hud.setSpectating(nil)
	local ball = ballFolder:WaitForChild(data.ballName, 5)
	ShotController.setBall(ball)
	CameraController.startHole(ball, data)
	Hud.toast(`Bahn {data.hole} · {data.name}`, Color3.new(1, 1, 1), true)
	Hud.toast(`Par {data.par}`, Color3.fromRGB(150, 220, 255), false)
	if data.hole == 1 and profile and (profile.rounds or 0) == 0 then
		task.delay(data.intro or 1.5, function()
			Hud.toast("Ziehen und loslassen zum Schlagen! 🏌️", C.Gold, true)
		end)
	end
end

function handlers.Strokes(data)
	Hud.setStrokes(data.strokes)
end

function handlers.Toast(data)
	Hud.toast(data.text, data.color, data.big)
end

function handlers.Feed(data)
	Hud.feed(data.text, data.color)
end

function handlers.Sunk(data)
	if data.position then
		Effects.sink(data.position, data.effect, data.strokes == 1)
		Effects.playAt("Cup", data.position, 0.9, data.strokes == 1 and 1.3 or 1)
	end
	if data.userId == player.UserId then
		Hud.setHint(nil)
		if data.strokes == 1 then
			Effects.screenConfetti()
		end
	end
end

function handlers.Hazard(data)
	if data.position then
		Effects.splash(data.position, data.kind)
	end
end

function handlers.Portal(data)
	if data.from then
		Effects.puff(data.from)
	end
	if data.to then
		Effects.puff(data.to)
	end
end

function handlers.Jump(data)
	if data.position then
		Effects.playAt("Jump", data.position, 0.6)
	end
end

-- Eigener Ball ist drin: anderen zuschauen
local function spectateNext()
	if not currentRound then
		return
	end
	local myBall = ShotController.ball()
	local roundId = myBall and myBall:GetAttribute("RoundId")
	for _, b in ballFolder:GetChildren() do
		if b ~= myBall and b:IsA("BasePart") and b:GetAttribute("RoundId") == roundId then
			local state = b:GetAttribute("State")
			if state ~= "sunk" and state ~= "frozen" then
				local owner = Players:GetPlayerByUserId(b:GetAttribute("Owner") or 0)
				CameraController.follow(b)
				Hud.setSpectating(`👀 Du schaust {owner and owner.DisplayName or "deinem Mitspieler"} zu`)
				return
			end
		end
	end
	Hud.setSpectating("Warte auf die anderen …")
end

function handlers.Spectate()
	spectateNext()
end

function handlers.Scorecard(data)
	Hud.setSpectating(nil)
	Hud.showScorecard(data)
end

function handlers.RoundEnd(data)
	ShotController.setBall(nil)
	Hud.setHint(nil)
	Hud.setSpectating(nil)
	CameraController.celebrate()
	Hud.showResults(data, function(courseId)
		pendingReplay = courseId
		if Hud.mode() == "lobby" then
			local id = pendingReplay
			pendingReplay = nil
			play("solo", id)
		end
	end)
	if data.isWinner or data.mode == "solo" then
		Effects.screenConfetti()
	end
	Effects.play("Coins", 0.8)
	if data.levelUp then
		Hud.toast(`🎉 Level {data.newLevel}!`, C.Gold, true)
	end
end

function handlers.Lobby()
	currentRound = nil
	Hud.hideScorecard()
	Hud.setMode("lobby")
	ShotController.setBall(nil)
	CameraController.lobby()
	Ambience.force(nil)
	playMusic("lobby")
	if pendingReplay then
		local id = pendingReplay
		pendingReplay = nil
		task.delay(0.5, play, "solo", id)
	end
end

gameEvent.OnClientEvent:Connect(function(data)
	local handler = type(data) == "table" and handlers[data.t]
	if handler then
		local ok, err = pcall(handler, data)
		if not ok then
			warn("GameEvent", data.t, err)
		end
	end
end)

-- Kamera nach dem Respawn in der Lobby wieder an die Figur hängen
player.CharacterAdded:Connect(function()
	task.wait(0.2)
	if Hud.mode() == "lobby" then
		CameraController.lobby()
	end
	if guideBeam then
		task.delay(0.5, showGuide)
	end
end)

-- Abzeichen an den Lobby-Knöpfen (Tagesbonus/Geschenke bereit)
task.spawn(function()
	while true do
		if os.clock() - giftFetched > 30 then
			local g = Menus.request("GiftStatus")
			if type(g) == "table" then
				giftCache = g
				giftFetched = os.clock()
			end
		end
		local giftReady, nextLeft = false, nil
		local since = os.clock() - giftFetched
		for _, g in giftCache do
			if not g.claimed then
				local left = g.remaining - since
				if left <= 0 then
					giftReady = true
				elseif not nextLeft or left < nextLeft then
					nextLeft = left
				end
			end
		end
		local dailyReady = profile and profile.daily and profile.daily.available == true
		Hud.setBadges({ daily = dailyReady, gifts = giftReady })
		Hud.setGiftTimer(giftReady and "Bereit!" or (nextLeft and UIKit.time(nextLeft) or ""))
		task.wait(1)
	end
end)

-- Profil beim Start holen (falls die Willkommensnachricht zu früh kam)
task.spawn(function()
	for _ = 1, 20 do
		if profile then
			return
		end
		local p = Menus.request("GetProfile")
		if p then
			applyProfile(p)
			return
		end
		task.wait(1)
	end
end)
