-- Startpunkt beim Spieler: Oberfläche und Steuerung, Nachrichten vom Server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hud = require(script.Parent.Hud)
local ShotController = require(script.Parent.ShotController)

local gameEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GameEvent")
local ballFolder = workspace:WaitForChild("Balls")

Hud.init()
Hud.setMode("lobby")

local handlers = {}

function handlers.RoundStart(data)
	Hud.hideResults()
	Hud.setMode("round")
	Hud.toast(`{data.modeName} · {data.course}`, Color3.fromRGB(255, 215, 60), true)
end

function handlers.HoleStart(data)
	Hud.hideScorecard()
	Hud.setMode("round")
	Hud.setHole(data)
	Hud.toast(`Bahn {data.hole} · {data.name} · Par {data.par}`, Color3.new(1, 1, 1), true)
	local ball = ballFolder:WaitForChild(data.ballName, 5)
	ShotController.setBall(ball)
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

function handlers.Scorecard(data)
	Hud.showScorecard(data)
end

function handlers.RoundEnd(data)
	ShotController.setBall(nil)
	Hud.setHint(nil)
	Hud.showResults(data)
end

function handlers.Lobby()
	Hud.hideResults()
	Hud.hideScorecard()
	Hud.setMode("lobby")
	ShotController.reset()
end

gameEvent.OnClientEvent:Connect(function(data)
	local handler = type(data) == "table" and handlers[data.t]
	if handler then
		handler(data)
	end
end)
