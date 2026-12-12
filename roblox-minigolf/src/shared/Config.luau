-- Alle Spielwerte an einem Ort. Hier kannst du das Spiel feintunen.
local Config = {
	GameName = "Putt Party",

	-- Bahnen
	TileSize = 4, -- Größe einer Kachel in Studs
	FloorTop = 5, -- Höhe der Spielfläche
	FloorThickness = 2.5,
	WallHeight = 1.6,
	WallThickness = 0.6,
	HazardDepth = 1.5, -- fällt der Ball so tief unter die Spielfläche: Strafschlag

	-- Ball
	BallDiameter = 1.1,
	MinShotSpeed = 4,
	MaxShotSpeed = 75,
	RestSpeed = 0.6, -- darunter gilt der Ball als liegend
	RestTime = 0.35,
	MaxRollTime = 25, -- Sicherheitsgrenze, falls ein Ball nie zur Ruhe kommt
	RollingDecel = 3, -- konstante Bremsung (Studs/s²)
	Friction = { -- exponentielle Bremsung je Untergrund (pro Sekunde)
		Grass = 0.9,
		Sand = 4.2,
		Boost = 0.2,
		Jump = 0.9,
	},
	BoostSpeed = 55,
	JumpVelocity = 42,
	JumpForwardMin = 40,

	-- Loch
	CupRadius = 1.15,
	CupSinkMaxSpeed = 28, -- schneller: Ball rollt über das Loch
	CupMagnetRadius = 2.6,
	CupMagnetStrength = 20,

	-- Runden
	MaxStrokes = 8,
	HoleTimeLimit = 90,
	ScorecardTime = 6,
	ResultsTime = 10,
	QueueCountdown = 12,
	MaxPlayersPerRound = 8,

	-- Belohnungen
	Coins = {
		Participation = 10,
		PerUnderPar = 5, -- pro Schlag unter Par
		HoleInOne = 25,
		Win = 20,
	},

	BallColors = {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(255, 90, 90),
		Color3.fromRGB(80, 170, 255),
		Color3.fromRGB(255, 210, 60),
		Color3.fromRGB(170, 100, 255),
		Color3.fromRGB(80, 230, 140),
		Color3.fromRGB(255, 140, 40),
		Color3.fromRGB(255, 120, 220),
	},

	Teams = {
		{ Name = "Team Kokos", Color = Color3.fromRGB(150, 95, 55) },
		{ Name = "Team Ananas", Color = Color3.fromRGB(255, 205, 40) },
	},
}

return Config
