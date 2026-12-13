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

	-- Welt
	IslandRingRadius = 820, -- Abstand der Kurs-Inseln von der Lobby
	IslandRadius = 185,
	HoleCellSize = Vector2.new(62, 82), -- Raster für die 3x3 Bahnen eines Kurses

	-- Ball
	BallDiameter = 1.1,
	MinShotSpeed = 4,
	MaxShotSpeed = 75,
	RestSpeed = 0.6, -- darunter gilt der Ball als liegend
	RestTime = 0.35,
	MaxRollTime = 15, -- danach wird der Ball sicher abgelegt
	StuckCheckTime = 3, -- Ball bewegt sich, kommt aber nicht vom Fleck
	StuckDistance = 4,
	RollingDecel = 3, -- konstante Bremsung (Studs/s²)
	Friction = { -- exponentielle Bremsung je Untergrund (pro Sekunde)
		Grass = 0.9,
		Sand = 4.2,
		Mud = 3.2,
		Ice = 0.12,
		Boost = 0.2,
		Jump = 0.9,
		Portal = 0.9,
	},
	BoostSpeed = 55,
	BoostBudget = 2.5, -- so viele Sekunden darf ein Schlag insgesamt beschleunigt werden (gegen Endlosschleifen)
	JumpVelocity = 42, -- nach oben
	JumpForward = 42, -- nach vorne (feste Flugweite, damit Sprünge berechenbar sind)
	JumpMinSpeed = 10, -- langsamer rollt der Ball nur über die Schanze
	JumpLandDamping = 0.35, -- so viel Tempo bleibt nach der Landung
	Gravity = 196.2,
	WindScale = 1, -- Wind in Studs/s² pro Einheit aus der Kursdatei
	PortalCooldown = 0.6,

	-- Loch
	CupRadius = 1.15,
	CupSinkMaxSpeed = 28, -- schneller: Ball rollt über das Loch
	CupMagnetRadius = 2.6,
	CupMagnetStrength = 20,

	-- Schlag-Animation
	SwingImpactDelay = 0.42, -- so lange nach dem Loslassen trifft der Schläger den Ball
	StanceDistance = 2.5, -- Abstand der Figur zum Ball

	-- Kamera (Vogelperspektive)
	Camera = {
		Pitch = 56, -- Grad nach unten
		Distance = 30,
		MinDistance = 14,
		MaxDistance = 62,
		Lead = 5, -- so weit schaut die Kamera vor den Ball
		AimLead = 11, -- zusätzlich beim Zielen mit voller Kraft
		RotateSpeed = 2.2, -- rad/s mit Tasten
		IntroTime = 1.6, -- Überflug zu Beginn jeder Bahn
		FieldOfView = 60,
	},

	-- Runden
	MaxStrokes = 8,
	HoleTimeLimit = 90,
	ScorecardTime = 6,
	ResultsTime = 10,
	PortalWaitAlone = 15, -- so lange wartet ein Portal auf Mitspieler
	PortalWaitGroup = 10,
	MaxPlayersPerRound = 8,

	-- Belohnungen
	Coins = {
		Participation = 15,
		PerHole = 2,
		PerUnderPar = 5, -- pro Schlag unter Par
		HoleInOne = 25,
		Win = 25,
		FirstCompletion = 75, -- erstes Mal einen Kurs geschafft
		FriendBonus = 0.25, -- +25 %, wenn ein Freund mitspielt
		WelcomeGift = 100,
	},
	XP = {
		PerHole = 10,
		PerUnderPar = 5,
		HoleInOne = 20,
		Win = 40,
	},
	DailyRewards = { 50, 75, 100, 150, 200, 300, 600 }, -- Tag 1 bis 7, danach von vorn
	PlaytimeGifts = { -- Geschenke pro Sitzung
		{ minutes = 3, coins = 25 },
		{ minutes = 10, coins = 50 },
		{ minutes = 20, coins = 100 },
		{ minutes = 35, coins = 175 },
		{ minutes = 60, coins = 300 },
	},
	ShopFeaturedCount = 4,
	ShopFeaturedDiscount = 0.25,

	-- Roblox-Einnahmen: IDs im Creator Dashboard anlegen und hier eintragen.
	-- 0 = ausgeblendet. Siehe README.
	Monetization = {
		GamePasses = {
			VIP = 0, -- VIP: goldener Ball & Schläger, VIP-Titel, +50 % XP
			DoubleCoins = 0, -- doppelte Münzen
		},
		Products = {
			Coins500 = { id = 0, coins = 500 },
			Coins2000 = { id = 0, coins = 2000 },
			Coins6000 = { id = 0, coins = 6000 },
			Coins15000 = { id = 0, coins = 15000 },
		},
	},
	GroupId = 0, -- Roblox-Gruppe für die Gruppen-Belohnung (0 = aus)
	GroupRewardCoins = 500,

	-- Geräusche (eingebaute Roblox-Sounds; Musik-ID aus dem Creator Store eintragen)
	Sounds = {
		Swing = "rbxasset://sounds/swoosh.wav",
		Cup = "rbxasset://sounds/electronicpingshort.wav",
		Splash = "rbxasset://sounds/impact_water.mp3",
		Jump = "rbxasset://sounds/action_jump.mp3",
		Click = "rbxasset://sounds/clickfast.wav",
		Coins = "rbxasset://sounds/electronicpingshort.wav",
		LobbyMusic = "", -- z. B. "rbxassetid://1234567890"
		RoundMusic = "",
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
		{ Name = "Team Kokos", Color = Color3.fromRGB(190, 120, 70) },
		{ Name = "Team Ananas", Color = Color3.fromRGB(255, 205, 40) },
	},
}

return Config
