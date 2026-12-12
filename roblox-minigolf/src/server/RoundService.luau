-- Rundenablauf: Warteschlangen an den Spielfeldern, Bahnen nacheinander spielen,
-- Punkte zählen, Scorecard, Ergebnis und Münzen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local BallService = require(script.Parent.BallService)
local DataService = require(script.Parent.DataService)

local RoundService = {}

local course, lobby, gameEvent
local playerRound = {} -- [Player] = Round
local rounds = {} -- aktive Runden

local MODE_NAMES = {
	solo = "Solo",
	ffa = "Jeder gegen Jeden",
	teams = "Teams",
}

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
		return Color3.fromRGB(255, 215, 0)
	elseif strokes < par then
		return Color3.fromRGB(90, 255, 140)
	elseif strokes == par then
		return Color3.fromRGB(120, 200, 255)
	end
	return Color3.fromRGB(255, 160, 90)
end

-------------------------------------------------------------------------------
-- Runde
-------------------------------------------------------------------------------
local Round = {}
Round.__index = Round

function Round.new(mode: string, players: { Player })
	local self = setmetatable({
		mode = mode,
		players = table.clone(players),
		scores = {}, -- [userId] = { [hole] = strokes }
		names = {},
		teams = {}, -- [userId] = 1 | 2
		colors = {},
		balls = {}, -- [Player] = Ball
		strokes = {}, -- [userId] = Schläge auf der aktuellen Bahn
		done = {}, -- [userId] = true, wenn fertig auf der aktuellen Bahn
		holeInOnes = {},
		holeIndex = 0,
		hole = nil,
		deadline = 0,
		warned = false,
	}, Round)

	local order = table.clone(players)
	if mode == "teams" then
		-- zufällig mischen und abwechselnd verteilen
		for i = #order, 2, -1 do
			local j = math.random(1, i)
			order[i], order[j] = order[j], order[i]
		end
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
		else
			self.colors[uid] = Config.BallColors[(i - 1) % #Config.BallColors + 1]
		end
		playerRound[player] = self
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
		table.insert(list, {
			userId = uid,
			name = self.names[uid],
			team = self.teams[uid],
			color = self.colors[uid],
		})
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
	end
	if root then
		root.Anchored = inRound
	end
end

-- Stellt die Spielfigur neben den Ball
function Round:placeCharacter(player: Player)
	local char = player.Character
	local ball = self.balls[player]
	local hole = self.hole
	if not char or not ball or not hole or not ball.part.Parent then
		return
	end
	local pos = ball.part.Position
	local toCup = flat(hole.cupPos - pos)
	toCup = toCup.Magnitude > 0.1 and toCup.Unit or Vector3.new(0, 0, -1)
	local side = Vector3.new(-toCup.Z, 0, toCup.X)
	local spot = pos - toCup * 2.5
	for _, offset in { side * 3, -side * 3, -toCup * 3 } do
		if hole.isSolidAt(pos + offset) then
			spot = pos + offset
			break
		end
	end
	local target = Vector3.new(spot.X, hole.floorTop + 3, spot.Z)
	char:PivotTo(CFrame.lookAt(target, Vector3.new(pos.X, target.Y, pos.Z)))
end

function Round:onCharacterAdded(player: Player)
	task.wait(0.1)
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
		if strokes == 1 then
			self.holeInOnes[uid] += 1
			DataService.add(player, "holeInOnes", 1)
		end
	else
		self:toast(player, `Maximale Schläge erreicht ({Config.MaxStrokes})`, Color3.fromRGB(255, 120, 90), false)
		self:feed(player, `{player.DisplayName}: {strokes} Schläge`, Color3.fromRGB(200, 200, 200))
	end

	if not self:allDone() then
		task.delay(1.8, function()
			if self.done[uid] and not self:allDone() and self.balls[player] then
				self:toast(player, "Warte auf die anderen …", Color3.fromRGB(220, 220, 220), false)
			end
		end)
	end
end

function Round:shoot(player: Player, direction: Vector3, power: number)
	local uid = player.UserId
	local ball = self.balls[player]
	if not ball or self.done[uid] or not ball:isReady() then
		return
	end
	if ball:shoot(direction, power) then
		self.strokes[uid] += 1
		send(player, { t = "Strokes", strokes = self.strokes[uid] })
	end
end

function Round:spawnBall(player: Player)
	local uid = player.UserId
	local hole = self.hole
	local ball = BallService.create(player, hole, self.colors[uid], {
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
			self.strokes[uid] += 1
			send(player, { t = "Strokes", strokes = self.strokes[uid] })
			local text = kind == "water" and "Platsch! Wasser: +1 Schlag" or "Abgestürzt! +1 Schlag"
			self:toast(player, text, Color3.fromRGB(90, 180, 255), false)
			if self.strokes[uid] >= Config.MaxStrokes then
				b:freeze()
				self:finishPlayer(player, Config.MaxStrokes, false)
			else
				self:placeCharacter(player)
			end
		end,
	})
	self.balls[player] = ball
	self.strokes[uid] = 0
	self:placeCharacter(player)
end

function Round:scorecard(final: boolean)
	local pars, holeNames = {}, {}
	for i, h in course.holes do
		pars[i] = h.par
		holeNames[i] = h.name
	end

	local rows = {}
	for _, player in self.players do
		local uid = player.UserId
		local strokes = self.scores[uid]
		local total, parSum = 0, 0
		for i = 1, #course.holes do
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
			for i = 1, #course.holes do
				total += best[i] or 0
			end
			teams[t] = {
				name = Config.Teams[t].Name,
				color = Config.Teams[t].Color,
				strokes = best,
				total = total,
				members = members,
			}
		end
	end

	return {
		t = "Scorecard",
		final = final,
		mode = self.mode,
		holeIndex = self.holeIndex,
		pars = pars,
		holeNames = holeNames,
		rows = rows,
		teams = teams,
		duration = Config.ScorecardTime,
	}
end

function Round:playHole(index: number, hole)
	self.holeIndex = index
	self.hole = hole
	self.done = {}
	self.strokes = {}
	self.warned = false
	self.deadline = now() + Config.HoleTimeLimit

	for _, player in table.clone(self.players) do
		self:spawnBall(player)
	end
	for _, player in self.players do
		send(player, {
			t = "HoleStart",
			hole = index,
			holeCount = #course.holes,
			name = hole.name,
			par = hole.par,
			deadline = self.deadline,
			ballName = self.balls[player].part.Name,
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

	-- Wer nicht fertig ist, bekommt die Maximalzahl
	for _, player in self.players do
		local uid = player.UserId
		if not self.done[uid] then
			self:toast(player, "Zeit abgelaufen!", Color3.fromRGB(255, 120, 90), true)
			self.done[uid] = true
			self.strokes[uid] = Config.MaxStrokes
		end
		self.scores[uid][index] = self.strokes[uid]
	end

	task.wait(1.5)
	for player, ball in self.balls do
		ball:destroy()
		self.balls[player] = nil
	end

	if index < #course.holes and #self.players > 0 then
		self:broadcast(self:scorecard(false))
		task.wait(Config.ScorecardTime)
	end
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
		local uid = player.UserId
		local underPar = 0
		for i, s in self.scores[uid] do
			underPar += math.max(0, card.pars[i] - s)
		end
		local coins = Config.Coins.Participation
			+ underPar * Config.Coins.PerUnderPar
			+ self.holeInOnes[uid] * Config.Coins.HoleInOne
			+ (winners[uid] and Config.Coins.Win or 0)
		DataService.add(player, "coins", coins)
		DataService.add(player, "roundsPlayed", 1)
		if winners[uid] then
			DataService.add(player, "wins", 1)
		end
		send(player, {
			t = "RoundEnd",
			card = card,
			winnerText = winnerText or "",
			isWinner = winners[uid] == true,
			coins = coins,
			duration = Config.ResultsTime,
		})
	end
	task.wait(Config.ResultsTime)
end

function Round:returnToLobby(player: Player)
	playerRound[player] = nil
	self:setupCharacter(player, false)
	local char = player.Character
	if char then
		local offset = Vector3.new(math.random(-3, 3), 0, math.random(-3, 3))
		char:PivotTo(lobby.spawnCFrame + offset)
	end
	send(player, { t = "Lobby" })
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
	self:feed(nil, `{player.DisplayName} hat die Runde verlassen`, Color3.fromRGB(200, 200, 200))
end

function Round:run()
	self:broadcast({
		t = "RoundStart",
		mode = self.mode,
		modeName = MODE_NAMES[self.mode],
		course = course.name,
		holeCount = #course.holes,
		players = self:playerInfo(),
	})
	for _, player in self.players do
		self:setupCharacter(player, true)
	end
	task.wait(1)
	for i, hole in course.holes do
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
function RoundService.startRound(mode: string, players: { Player })
	local round = Round.new(mode, players)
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
	local round = playerRound[player]
	if round then
		round:shoot(player, direction, power)
	end
end

local function playersOnPad(pad: BasePart)
	local list = {}
	for _, player in Players:GetPlayers() do
		if not playerRound[player] and player.Character then
			local root = player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local rel = pad.CFrame:PointToObjectSpace(root.Position)
				if math.abs(rel.X) <= pad.Size.X / 2 + 0.5 and math.abs(rel.Z) <= pad.Size.Z / 2 + 0.5 and rel.Y > -1 and rel.Y < 10 then
					table.insert(list, player)
				end
			end
		end
	end
	return list
end

local function runQueues()
	local queue = { ffa = { endsAt = nil }, teams = { endsAt = nil } }
	local minPlayers = { ffa = 1, teams = 2 }
	while true do
		local solo = lobby.pads.solo
		for _, player in playersOnPad(solo.part) do
			RoundService.startRound("solo", { player })
		end
		solo.status.Text = "Sofort starten!"

		for key, state in queue do
			local pad = lobby.pads[key]
			local list = playersOnPad(pad.part)
			local min = minPlayers[key]
			if #list >= min then
				state.endsAt = state.endsAt or (now() + Config.QueueCountdown)
				local remaining = math.max(0, math.ceil(state.endsAt - now()))
				pad.status.Text = `Start in {remaining}s · {#list} Spieler`
				if now() >= state.endsAt then
					local chosen = {}
					for i = 1, math.min(#list, Config.MaxPlayersPerRound) do
						chosen[i] = list[i]
					end
					RoundService.startRound(key, chosen)
					state.endsAt = nil
				end
			else
				state.endsAt = nil
				pad.status.Text = #list == 0 and "Stell dich hierher!" or `Warte auf Spieler ({#list}/{min})`
			end
		end
		task.wait(0.25)
	end
end

function RoundService.init(theCourse, theLobby, theGameEvent: RemoteEvent)
	course = theCourse
	lobby = theLobby
	gameEvent = theGameEvent
	task.spawn(runQueues)
end

return RoundService
