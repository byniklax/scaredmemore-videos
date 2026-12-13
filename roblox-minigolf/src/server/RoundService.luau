-- Rundenablauf: Warteschlangen an den Portalen, Bahnen nacheinander spielen, Schläge zählen,
-- Scorecard, Ergebnis, Münzen, XP und Freischaltungen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Themes = require(Shared.Themes)
local BallService = require(script.Parent.BallService)
local DataService = require(script.Parent.DataService)
local MonetizationService = require(script.Parent.MonetizationService)
local CosmeticsService = require(script.Parent.CosmeticsService)
local Analytics = require(script.Parent.Analytics)

local RoundService = {}

local courseDefs = {} -- Reihenfolge der Kurse
local courses = {} -- [id] = gebauter Kurs (erst wenn fertig)
local lobby, gameEvent
local playerRound = {} -- [Player] = Round
local rounds = {}
local roundCounter = 0
local friendCache = {}

local MODE_NAMES = {
	solo = "Solo",
	ffa = "Jeder gegen Jeden",
	teams = "Team-Duell",
}

local GOLD = Color3.fromRGB(255, 215, 0)
local GREEN = Color3.fromRGB(90, 255, 140)
local BLUE = Color3.fromRGB(120, 200, 255)
local ORANGE = Color3.fromRGB(255, 160, 90)
local GREY = Color3.fromRGB(210, 210, 210)

local function now()
	return workspace:GetServerTimeNow()
end

local function send(player: Player, payload)
	if player.Parent then
		gameEvent:FireClient(player, payload)
	end
end

local function flat(v: Vector3)
	return Vector3.new(v.X, 0, v.Z)
end

local function scoreName(strokes: number, par: number)
	if strokes == 1 then
		return "HOLE IN ONE!"
	end
	local diff = strokes - par
	if diff <= -3 then
		return "Albatros!"
	elseif diff == -2 then
		return "Eagle!"
	elseif diff == -1 then
		return "Birdie!"
	elseif diff == 0 then
		return "Par"
	elseif diff == 1 then
		return "Bogey"
	elseif diff == 2 then
		return "Doppel-Bogey"
	end
	return "+" .. diff
end

local function scoreColor(strokes: number, par: number)
	if strokes == 1 then
		return GOLD
	elseif strokes < par then
		return GREEN
	elseif strokes == par then
		return BLUE
	end
	return ORANGE
end

local function areFriends(a: Player, b: Player)
	local k = a.UserId < b.UserId and `{a.UserId}_{b.UserId}` or `{b.UserId}_{a.UserId}`
	if friendCache[k] == nil then
		local ok, result = pcall(function()
			return a:IsFriendsWith(b.UserId)
		end)
		friendCache[k] = ok and result == true
	end
	return friendCache[k]
end

local function courseDefById(id)
	for _, def in courseDefs do
		if def.id == id then
			return def
		end
	end
	return nil
end

function RoundService.isUnlockedFor(player: Player, def)
	return DataService.level(player) >= (def.unlockLevel or 1)
end

-------------------------------------------------------------------------------
-- Runde
-------------------------------------------------------------------------------
local Round = {}
Round.__index = Round

function Round.new(mode: string, players: { Player }, course)
	roundCounter += 1
	local self = setmetatable({
		id = roundCounter,
		mode = mode,
		course = course,
		def = course.def,
		players = table.clone(players),
		scores = {}, -- [userId] = { [hole] = strokes }
		names = {},
		teams = {},
		colors = {},
		balls = {}, -- [Player] = Ball
		strokes = {},
		done = {},
		holeInOnes = {},
		aim = {}, -- [Player] = Richtung beim Zielen
		holeIndex = 0,
		hole = nil,
		deadline = 0,
		shootAfter = 0,
		warned = false,
	}, Round)

	local order = table.clone(players)
	for i = #order, 2, -1 do
		local j = math.random(1, i)
		order[i], order[j] = order[j], order[i]
	end
	for i, player in order do
		local uid = player.UserId
		self.scores[uid] = {}
		self.names[uid] = player.DisplayName
		self.holeInOnes[uid] = 0
		if mode == "teams" then
			local team = (i % 2 == 1) and 1 or 2
			self.teams[uid] = team
			self.colors[uid] = Config.Teams[team].Color
			player:SetAttribute("Team", team)
		else
			self.colors[uid] = Config.BallColors[(i - 1) % #Config.BallColors + 1]
		end
		playerRound[player] = self
		player:SetAttribute("InRound", true)
	end
	rounds[self] = true
	return self
end

function Round:broadcast(payload)
	for _, player in self.players do
		send(player, payload)
	end
end

function Round:toast(player: Player, text: string, color: Color3?, big: boolean?)
	send(player, { t = "Toast", text = text, color = color, big = big })
end

function Round:feed(except: Player?, text: string, color: Color3?)
	for _, player in self.players do
		if player ~= except then
			send(player, { t = "Feed", text = text, color = color })
		end
	end
end

function Round:playerInfo()
	local list = {}
	for _, player in self.players do
		local uid = player.UserId
		table.insert(list, { userId = uid, name = self.names[uid], team = self.teams[uid], color = self.colors[uid] })
	end
	return list
end

function Round:setupCharacter(player: Player, inRound: boolean)
	local char = player.Character
	if not char then
		return
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if humanoid then
		humanoid.UseJumpPower = false
		humanoid.WalkSpeed = inRound and 0 or 16
		humanoid.JumpHeight = inRound and 0 or 7.2
		humanoid.AutoRotate = not inRound
	end
	if root then
		root.Anchored = inRound
	end
	char:SetAttribute("Golfing", inRound)
	if inRound then
		CosmeticsService.giveClub(char, player)
	else
		CosmeticsService.removeClub(char)
		char:SetAttribute("SwingAt", nil)
	end
end

-- Seitliche Putt-Haltung: Rechtshänder steht so, dass das Ziel links von ihm liegt
function Round:placeCharacter(player: Player)
	local char = player.Character
	local ball = self.balls[player]
	local hole = self.hole
	if not char or not ball or not hole or not ball.part.Parent then
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	local pos = ball.part.Position
	local t = self.aim[player] or flat(hole.cupPos - pos)
	t = t.Magnitude > 0.1 and t.Unit or Vector3.new(0, 0, -1)
	local look = t:Cross(Vector3.yAxis) -- Blick zum Ball, Ziel liegt links
	local lefty = false
	local stance = pos - look * Config.StanceDistance
	if not hole.isSolidAt(stance) and hole.isSolidAt(pos + look * Config.StanceDistance) then
		lefty = true
		look = -look
		stance = pos - look * Config.StanceDistance
	end
	-- R6-Figuren haben HipHeight 0, ihre Beine sind 2 Studs lang
	local hip = humanoid.RigType == Enum.HumanoidRigType.R6 and 2 or humanoid.HipHeight
	local height = hole.floorTop + hip + root.Size.Y / 2
	local target = Vector3.new(stance.X, height, stance.Z)
	root.Anchored = true
	char:PivotTo(CFrame.lookAt(target, target + look))
	char:SetAttribute("Lefty", lefty)
	char:SetAttribute("Golfing", true)
end

function Round:onCharacterAdded(player: Player)
	task.wait(0.2)
	self:setupCharacter(player, true)
	self:placeCharacter(player)
end

function Round:allDone()
	for _, player in self.players do
		if not self.done[player.UserId] then
			return false
		end
	end
	return true
end

function Round:finishPlayer(player: Player, strokes: number, sunk: boolean)
	local uid = player.UserId
	if self.done[uid] then
		return
	end
	strokes = math.min(strokes, Config.MaxStrokes)
	self.done[uid] = true
	self.strokes[uid] = strokes
	send(player, { t = "Strokes", strokes = strokes })

	local par = self.hole.par
	if sunk then
		local name = scoreName(strokes, par)
		local color = scoreColor(strokes, par)
		self:toast(player, name, color, true)
		self:feed(player, `{player.DisplayName}: {name} ({strokes})`, color)
		local ball = self.balls[player]
		local effect = CosmeticsService.equipped(player, "effect")
		self:broadcast({
			t = "Sunk",
			userId = uid,
			strokes = strokes,
			par = par,
			name = name,
			effect = effect and effect.id,
			position = ball and self.hole.cupPos or nil,
		})
		if strokes == 1 then
			self.holeInOnes[uid] += 1
			DataService.increment(player, "holeInOnes", 1)
			Analytics.custom(player, "HoleInOne")
		end
	else
		self:toast(player, `Maximale Schläge erreicht ({Config.MaxStrokes})`, ORANGE, false)
		self:feed(player, `{player.DisplayName}: {strokes} Schläge`, GREY)
	end
	Analytics.funnel(player, Analytics.Steps.FirstHole)

	if not self:allDone() then
		task.delay(2.2, function()
			if self.done[uid] and not self:allDone() and self.balls[player] then
				send(player, { t = "Spectate" })
			end
		end)
	end
end

function Round:shoot(player: Player, direction: Vector3, power: number)
	local uid = player.UserId
	local ball = self.balls[player]
	if not ball or self.done[uid] or not ball:isReady() or now() < self.shootAfter then
		return
	end
	self.aim[player] = flat(direction)
	self:placeCharacter(player)
	if ball:shoot(direction, power) then
		self.strokes[uid] += 1
		send(player, { t = "Strokes", strokes = self.strokes[uid] })
		local char = player.Character
		if char then
			char:SetAttribute("SwingPower", math.clamp(power, 0, 1))
			char:SetAttribute("SwingAt", now())
		end
	end
end

function Round:setAim(player: Player, direction: Vector3)
	local ball = self.balls[player]
	if not ball or not ball:isReady() or self.done[player.UserId] then
		return
	end
	local d = flat(direction)
	if d.Magnitude < 0.05 then
		return
	end
	local old = self.aim[player]
	self.aim[player] = d.Unit
	-- Nur neu hinstellen, wenn sich die Richtung deutlich geändert hat
	if not old or old.Unit:Dot(d.Unit) < 0.985 then
		self:placeCharacter(player)
	end
end

function Round:penalty(player: Player, b, text: string)
	local uid = player.UserId
	self.strokes[uid] += 1
	send(player, { t = "Strokes", strokes = self.strokes[uid] })
	self:toast(player, text, BLUE, false)
	if self.strokes[uid] >= Config.MaxStrokes then
		b:freeze()
		self:finishPlayer(player, Config.MaxStrokes, false)
	else
		self:placeCharacter(player)
	end
end

function Round:spawnBall(player: Player)
	local uid = player.UserId
	local hole = self.hole
	local ball = self.balls[player]
	if ball then
		ball:moveToHole(hole)
	else
		ball = BallService.create(player, hole, self.colors[uid], {
			onRest = function(b)
				if self.done[uid] then
					return
				end
				if self.strokes[uid] >= Config.MaxStrokes then
					b:freeze()
					self:finishPlayer(player, Config.MaxStrokes, false)
				else
					self:placeCharacter(player)
				end
			end,
			onSunk = function()
				self:finishPlayer(player, self.strokes[uid], true)
			end,
			onHazard = function(b, kind)
				if self.done[uid] then
					return
				end
				local text = kind == "chasm" and self.hole.chasmText or self.hole.hazardText
				self:broadcast({ t = "Hazard", userId = uid, kind = kind, position = b.part.Position })
				self:penalty(player, b, text)
			end,
			onPortal = function(_, from, to)
				self:broadcast({ t = "Portal", userId = uid, from = from, to = to })
			end,
			onJump = function(b)
				self:broadcast({ t = "Jump", userId = uid, position = b.part.Position })
			end,
		})
		ball.part:SetAttribute("RoundId", self.id)
		if self.mode == "teams" then
			ball.part:SetAttribute("Team", self.teams[uid])
		end
		CosmeticsService.applyBall(ball.part, player)
		if self.mode == "teams" then
			-- Team-Farbe als Leuchtring, damit man die Teams erkennt
			local h = Instance.new("Highlight")
			h.FillTransparency = 1
			h.OutlineColor = self.colors[uid]
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h:SetAttribute("Cosmetic", true)
			h.Parent = ball.part
		end
		self.balls[player] = ball
	end
	self.strokes[uid] = 0
	self.aim[player] = nil
	self:placeCharacter(player)
end

function Round:scorecard(final: boolean)
	local holes = self.course.holes
	local pars, holeNames = {}, {}
	for i, h in holes do
		pars[i] = h.par
		holeNames[i] = h.name
	end
	local rows = {}
	for _, player in self.players do
		local uid = player.UserId
		local strokes = self.scores[uid]
		local total, parSum = 0, 0
		for i = 1, #holes do
			if strokes[i] then
				total += strokes[i]
				parSum += pars[i]
			end
		end
		table.insert(rows, {
			userId = uid,
			name = self.names[uid],
			team = self.teams[uid],
			color = self.colors[uid],
			strokes = table.clone(strokes),
			total = total,
			toPar = total - parSum,
		})
	end
	table.sort(rows, function(a, b)
		return a.total < b.total
	end)

	local teams = nil
	if self.mode == "teams" then
		teams = {}
		for t = 1, 2 do
			local best = {}
			local members = 0
			for _, row in rows do
				if row.team == t then
					members += 1
					for i, s in row.strokes do
						best[i] = best[i] and math.min(best[i], s) or s
					end
				end
			end
			local total = 0
			for i = 1, #holes do
				total += best[i] or 0
			end
			teams[t] = { name = Config.Teams[t].Name, color = Config.Teams[t].Color, strokes = best, total = total, members = members }
		end
	end
	return {
		t = "Scorecard",
		final = final,
		mode = self.mode,
		courseName = self.def.name,
		holeIndex = self.holeIndex,
		pars = pars,
		holeNames = holeNames,
		rows = rows,
		teams = teams,
		duration = Config.ScorecardTime,
	}
end

local function streamTo(players, position)
	local pending = 0
	for _, player in players do
		pending += 1
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(position, 3)
			end)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 3.5 do
		task.wait(0.1)
	end
end

function Round:playHole(index: number, hole)
	self.holeIndex = index
	self.hole = hole
	self.done = {}
	self.warned = false

	streamTo(self.players, hole.teeSpawn)
	for _, player in table.clone(self.players) do
		self:spawnBall(player)
	end
	local intro = index == 1 and Config.Camera.IntroTime + 0.6 or Config.Camera.IntroTime
	self.shootAfter = now() + intro
	self.deadline = now() + Config.HoleTimeLimit + intro
	for _, player in self.players do
		local ball = self.balls[player]
		send(player, {
			t = "HoleStart",
			hole = index,
			holeCount = #self.course.holes,
			name = hole.name,
			par = hole.par,
			deadline = self.deadline,
			ballName = ball and ball.part.Name,
			tee = hole.teeSpawn,
			cup = hole.cupPos,
			center = hole.center,
			size = hole.size,
			startYaw = hole.startYaw,
			wind = hole.wind,
			theme = self.def.theme,
			courseId = self.def.id,
			courseName = self.def.name,
			intro = intro,
			roundId = self.id,
		})
	end

	while #self.players > 0 and not self:allDone() do
		local left = self.deadline - now()
		if left <= 0 then
			break
		end
		if left <= 10 and not self.warned then
			self.warned = true
			for _, player in self.players do
				if not self.done[player.UserId] then
					self:toast(player, "Noch 10 Sekunden!", Color3.fromRGB(255, 200, 60), false)
				end
			end
		end
		task.wait(0.2)
	end

	for _, player in self.players do
		local uid = player.UserId
		if not self.done[uid] then
			self:toast(player, "Zeit abgelaufen!", ORANGE, true)
			self.done[uid] = true
			self.strokes[uid] = Config.MaxStrokes
		end
		self.scores[uid][index] = self.strokes[uid]
	end

	task.wait(1.6)
	if index < #self.course.holes and #self.players > 0 then
		self:broadcast(self:scorecard(false))
		task.wait(Config.ScorecardTime)
	end
end

function Round:rewards(player: Player, card, winners)
	local uid = player.UserId
	local d = DataService.get(player)
	local holesPlayed, underPar = 0, 0
	for i, s in self.scores[uid] do
		holesPlayed += 1
		underPar += math.max(0, card.pars[i] - s)
	end
	local isWinner = winners[uid] == true
	local hio = self.holeInOnes[uid]
	local breakdown = {}
	local function add(label, amount)
		if amount > 0 then
			table.insert(breakdown, { label = label, amount = amount })
		end
		return amount
	end
	local coins = 0
	coins += add("Mitgespielt", Config.Coins.Participation)
	coins += add(`{holesPlayed} Bahnen`, holesPlayed * Config.Coins.PerHole)
	coins += add("Unter Par", underPar * Config.Coins.PerUnderPar)
	coins += add("Hole-in-One", hio * Config.Coins.HoleInOne)
	if isWinner then
		coins += add("Sieg", Config.Coins.Win)
	end
	local firstTime = d and holesPlayed >= #self.course.holes and not d.completed[self.def.id]
	if firstTime then
		coins += add("Kurs zum ersten Mal geschafft", Config.Coins.FirstCompletion)
	end
	local friendBonus = false
	for _, other in self.players do
		if other ~= player and areFriends(player, other) then
			friendBonus = true
			break
		end
	end
	if friendBonus then
		coins += add("Freunde-Bonus +25 %", math.floor(coins * Config.Coins.FriendBonus))
	end
	local mult = MonetizationService.coinMultiplier(player)
	if mult > 1 then
		coins += add("Doppelte Münzen", coins * (mult - 1))
	end

	local xp = holesPlayed * Config.XP.PerHole + underPar * Config.XP.PerUnderPar + hio * Config.XP.HoleInOne + (isWinner and Config.XP.Win or 0)
	xp = math.floor(xp * MonetizationService.xpMultiplier(player))

	local levelBefore = DataService.level(player)
	DataService.addCoins(player, coins)
	local newLevel, leveledUp = DataService.addXp(player, xp)
	if d then
		d.rounds += 1
		d.holes += holesPlayed
		if isWinner then
			d.wins += 1
		end
		if holesPlayed >= #self.course.holes then
			d.completed[self.def.id] = true
			local total = 0
			for _, s in self.scores[uid] do
				total += s
			end
			if not d.best[self.def.id] or total < d.best[self.def.id] then
				d.best[self.def.id] = total
			end
		end
		DataService.markDirty(player, "round")
		Analytics.coinsIn(player, coins, d.coins, "Runde")
	end

	local unlocked = {}
	if leveledUp then
		for _, def in courseDefs do
			if def.unlockLevel > levelBefore and def.unlockLevel <= newLevel then
				table.insert(unlocked, def.name)
			end
		end
	end
	return {
		coins = coins,
		breakdown = breakdown,
		xp = xp,
		levelUp = leveledUp,
		newLevel = newLevel,
		unlockedCourses = unlocked,
		isWinner = isWinner,
		firstTime = firstTime,
	}
end

function Round:finish()
	local card = self:scorecard(true)
	local winners = {}
	local winnerText

	if self.mode == "teams" and card.teams then
		local a, b = card.teams[1], card.teams[2]
		if a.members > 0 and b.members > 0 then
			if a.total == b.total then
				winnerText = "Unentschieden!"
			else
				local win = a.total < b.total and 1 or 2
				winnerText = `{card.teams[win].name} gewinnt!`
				for _, row in card.rows do
					if row.team == win then
						winners[row.userId] = true
					end
				end
			end
		else
			winnerText = "Runde beendet"
		end
	elseif #card.rows >= 2 then
		local best = card.rows[1].total
		local names = {}
		for _, row in card.rows do
			if row.total == best then
				winners[row.userId] = true
				table.insert(names, row.name)
			end
		end
		winnerText = table.concat(names, " & ") .. " gewinnt!"
	else
		local row = card.rows[1]
		if row then
			local sign = row.toPar > 0 and "+" or ""
			winnerText = `Geschafft! {row.total} Schläge ({sign}{row.toPar})`
		end
	end

	for _, player in self.players do
		local reward = self:rewards(player, card, winners)
		Analytics.courseCompleted(player, self.def.id, self.mode)
		Analytics.funnel(player, Analytics.Steps.FirstFinish)
		send(player, {
			t = "RoundEnd",
			card = card,
			winnerText = winnerText or "",
			isWinner = reward.isWinner,
			coins = reward.coins,
			breakdown = reward.breakdown,
			xp = reward.xp,
			levelUp = reward.levelUp,
			newLevel = reward.newLevel,
			unlockedCourses = reward.unlockedCourses,
			firstTime = reward.firstTime,
			courseId = self.def.id,
			mode = self.mode,
			duration = Config.ResultsTime,
		})
		if reward.levelUp then
			CosmeticsService.applyTitle(player.Character, player)
		end
	end
	task.wait(Config.ResultsTime)
end

function Round:returnToLobby(player: Player)
	playerRound[player] = nil
	player:SetAttribute("InRound", nil)
	player:SetAttribute("Team", nil)
	self:setupCharacter(player, false)
	local char = player.Character
	if char then
		local portal = lobby.pads[self.def.id]
		local base = portal and portal.position or lobby.spawn.Position
		local away = flat(base).Magnitude > 1 and flat(base).Unit or Vector3.new(0, 0, 1)
		local spot = base - away * 9 + Vector3.new(math.random(-3, 3), 3, math.random(-3, 3))
		pcall(function()
			player:RequestStreamAroundAsync(spot, 2)
		end)
		char:PivotTo(CFrame.lookAt(spot, spot + away))
	end
	send(player, { t = "Lobby", courseId = self.def.id })
end

function Round:removePlayer(player: Player)
	local index = table.find(self.players, player)
	if index then
		table.remove(self.players, index)
	end
	local ball = self.balls[player]
	if ball then
		ball:destroy()
		self.balls[player] = nil
	end
	playerRound[player] = nil
	if player.Parent then
		player:SetAttribute("InRound", nil)
	end
	self:feed(nil, `{player.DisplayName} hat die Runde verlassen`, GREY)
end

function Round:run()
	for _, player in self.players do
		Analytics.courseStarted(player, self.def.id, self.mode)
		Analytics.funnel(player, Analytics.Steps.FirstRound)
	end
	self:broadcast({
		t = "RoundStart",
		mode = self.mode,
		modeName = MODE_NAMES[self.mode],
		course = self.def.name,
		courseId = self.def.id,
		theme = self.def.theme,
		icon = Themes.get(self.def.theme).icon,
		holeCount = #self.course.holes,
		players = self:playerInfo(),
	})
	for _, player in self.players do
		self:setupCharacter(player, true)
	end
	task.wait(0.8)
	for i, hole in self.course.holes do
		if #self.players == 0 then
			break
		end
		self:playHole(i, hole)
	end
	if #self.players > 0 then
		self:finish()
	end
end

function Round:cleanup()
	for player, ball in self.balls do
		ball:destroy()
		self.balls[player] = nil
	end
	for _, player in table.clone(self.players) do
		self:returnToLobby(player)
	end
	rounds[self] = nil
end

-------------------------------------------------------------------------------
-- Öffentliche Funktionen
-------------------------------------------------------------------------------
function RoundService.startRound(mode: string, players: { Player }, courseId: string)
	local course = courses[courseId]
	if not course then
		return nil
	end
	for _, player in players do
		if playerRound[player] then
			return nil
		end
	end
	local round = Round.new(mode, players, course)
	task.spawn(function()
		local ok, err = pcall(round.run, round)
		if not ok then
			warn("Fehler in der Runde:", err)
		end
		round:cleanup()
	end)
	return round
end

function RoundService.isInRound(player: Player)
	return playerRound[player] ~= nil
end

function RoundService.roundOf(player: Player)
	return playerRound[player]
end

function RoundService.ballOf(player: Player)
	local round = playerRound[player]
	return round and round.balls[player]
end

function RoundService.onCharacterAdded(player: Player)
	local round = playerRound[player]
	if round then
		round:onCharacterAdded(player)
	end
end

function RoundService.onPlayerRemoving(player: Player)
	local round = playerRound[player]
	if round then
		round:removePlayer(player)
	end
end

function RoundService.onShoot(player: Player, direction, power)
	if typeof(direction) ~= "Vector3" or type(power) ~= "number" or power ~= power then
		return
	end
	if direction.Magnitude ~= direction.Magnitude then
		return
	end
	local round = playerRound[player]
	if round then
		round:shoot(player, direction, power)
	end
end

local lastAim = {}
function RoundService.onAim(player: Player, direction)
	if typeof(direction) ~= "Vector3" or direction.Magnitude ~= direction.Magnitude then
		return
	end
	local t = os.clock()
	if lastAim[player] and t - lastAim[player] < 0.12 then
		return
	end
	lastAim[player] = t
	local round = playerRound[player]
	if round then
		round:setAim(player, direction)
	end
end

function RoundService.leave(player: Player)
	local round = playerRound[player]
	if not round then
		return false
	end
	round:removePlayer(player)
	round:returnToLobby(player)
	return true
end

-- Solo sofort starten (aus dem Menü)
function RoundService.playSolo(player: Player, courseId: string)
	local def = courseDefById(courseId)
	if not def then
		return { ok = false, reason = "Unbekannter Kurs" }
	end
	if playerRound[player] then
		return { ok = false, reason = "Du spielst schon" }
	end
	if not RoundService.isUnlockedFor(player, def) then
		return { ok = false, reason = `Ab Level {def.unlockLevel}` }
	end
	if not courses[courseId] then
		return { ok = false, reason = "Der Kurs wird noch gebaut …" }
	end
	RoundService.startRound("solo", { player }, courseId)
	return { ok = true }
end

-- Liste der Kurse für das Menü
function RoundService.courseList(player: Player)
	local d = DataService.get(player)
	local list = {}
	for _, def in courseDefs do
		local parSum = 0
		for _, h in def.holes do
			parSum += h.par
		end
		table.insert(list, {
			id = def.id,
			name = def.name,
			theme = def.theme,
			icon = Themes.get(def.theme).icon,
			tagline = def.tagline,
			difficulty = def.difficulty,
			unlockLevel = def.unlockLevel,
			unlocked = RoundService.isUnlockedFor(player, def),
			ready = courses[def.id] ~= nil,
			completed = d and d.completed[def.id] == true,
			best = d and d.best[def.id],
			par = parSum,
		})
	end
	return list
end

-- Teleportiert zum Portal eines Kurses (für "Mit Freunden spielen")
function RoundService.goToPortal(player: Player, courseId: string)
	local pad = lobby.pads[courseId]
	local char = player.Character
	if not pad or not char or playerRound[player] then
		return false
	end
	local p = pad.position + Vector3.new(math.random(-2, 2), 3, math.random(-2, 2))
	char:PivotTo(CFrame.new(p))
	return true
end

-------------------------------------------------------------------------------
-- Warteschlangen an den Portalen
-------------------------------------------------------------------------------
local queues = {} -- [padKey] = { endsAt, startNow }

local function playersOnPad(pad)
	local list = {}
	for _, player in Players:GetPlayers() do
		if not playerRound[player] and player.Character then
			local root = player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local rel = root.Position - pad.position
				if Vector3.new(rel.X, 0, rel.Z).Magnitude <= pad.radius and rel.Y > -2 and rel.Y < 10 then
					table.insert(list, player)
				end
			end
		end
	end
	return list
end

function RoundService.startNow(player: Player)
	for key, pad in lobby.pads do
		if table.find(playersOnPad(pad), player) then
			queues[key] = queues[key] or {}
			queues[key].startNow = true
			return true
		end
	end
	return false
end

local function pickTeamCourse(list)
	local options = {}
	for _, def in courseDefs do
		if courses[def.id] then
			for _, player in list do
				if RoundService.isUnlockedFor(player, def) then
					table.insert(options, def.id)
					break
				end
			end
		end
	end
	if #options == 0 then
		return nil
	end
	return options[math.random(1, #options)]
end

local lastStatus = {}
local function sendPadStatus(player, status)
	local key = status and `{status.pad}|{status.count}|{status.seconds}|{status.text}` or "none"
	if lastStatus[player] == key then
		return
	end
	lastStatus[player] = key
	send(player, { t = "PadStatus", status = status })
end

local function runQueues()
	while true do
		local onAnyPad = {}
		for key, pad in lobby.pads do
			local state = queues[key] or {}
			queues[key] = state
			local list = playersOnPad(pad)
			local isTeam = key == "team"
			local def = not isTeam and courseDefById(key) or nil
			local ready = isTeam or courses[key] ~= nil
			local unlocked = isTeam
			if def then
				for _, player in list do
					if RoundService.isUnlockedFor(player, def) then
						unlocked = true
						break
					end
				end
			end
			local minPlayers = isTeam and 2 or 1
			local text
			local seconds = nil

			if #list == 0 then
				state.endsAt = nil
				state.startNow = nil
				pad.infoLabel.Text = isTeam and "⚔️ TEAM-DUELL\nZufälliger Kurs · ab 2 Spielern" or `{pad.baseText}\n{def and def.tagline or ""}`
			elseif not ready then
				text = "Wird gebaut …"
			elseif not unlocked then
				text = `🔒 Ab Level {def.unlockLevel} – oder mit einem Freund, der ihn freigeschaltet hat!`
				state.endsAt = nil
			elseif #list < minPlayers then
				text = `Warte auf Mitspieler ({#list}/{minPlayers})`
				state.endsAt = nil
			else
				local wait = #list == 1 and Config.PortalWaitAlone or Config.PortalWaitGroup
				state.endsAt = state.endsAt or (now() + wait)
				seconds = math.max(0, math.ceil(state.endsAt - now()))
				text = `Start in {seconds}s · {#list} Spieler`
				if state.startNow or now() >= state.endsAt then
					local chosen = {}
					for i = 1, math.min(#list, Config.MaxPlayersPerRound) do
						chosen[i] = list[i]
					end
					local courseId = isTeam and pickTeamCourse(chosen) or key
					local mode = isTeam and "teams" or (#chosen == 1 and "solo" or "ffa")
					if courseId then
						RoundService.startRound(mode, chosen, courseId)
					end
					state.endsAt = nil
					state.startNow = nil
					text = nil
				end
			end
			if #list > 0 and text then
				pad.infoLabel.Text = text
			end
			for _, player in list do
				onAnyPad[player] = true
				sendPadStatus(player, text and {
					pad = key,
					name = isTeam and "Team-Duell" or def.name,
					count = #list,
					seconds = seconds,
					text = text,
					canStart = seconds ~= nil,
				} or nil)
			end
		end
		for _, player in Players:GetPlayers() do
			if not onAnyPad[player] then
				sendPadStatus(player, nil)
			end
		end
		task.wait(0.25)
	end
end

function RoundService.init(theCourseDefs, theLobby, theGameEvent: RemoteEvent)
	courseDefs = theCourseDefs
	lobby = theLobby
	gameEvent = theGameEvent
	task.spawn(runQueues)
end

function RoundService.addCourse(course)
	courses[course.id] = course
end

Players.PlayerRemoving:Connect(function(player)
	lastAim[player] = nil
	lastStatus[player] = nil
end)

return RoundService
