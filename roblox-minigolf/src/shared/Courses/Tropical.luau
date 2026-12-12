-- Welt 1: Tropeninsel. 9 Bahnen als ASCII-Karten.
-- Die Zeichen sind oben in TileMap.luau erklärt. Die erste Zeile liegt am weitesten
-- vom Betrachter entfernt; meistens steht der Abschlag (T) unten.
--
-- Hindernisse (obstacles), Kachel-Koordinaten als {Spalte, Zeile}:
--   spinner: drehender Balken.   { kind = "spinner", tile = {c, r}, length = Kacheln, speed = rad/s }
--   slider:  hin- und herfahrender Block.
--            { kind = "slider", from = {c, r}, to = {c, r}, size = {Breite, Tiefe}, period = Sekunden }

return {
	name = "Tropeninsel",
	theme = "tropical",
	holes = {
		{
			name = "Aufwärmen",
			par = 2,
			map = {
				".O.",
				"...",
				"...",
				"...",
				"...",
				"...",
				"...",
				".T.",
			},
		},
		{
			name = "Die Kurve",
			par = 2,
			map = {
				"....O..",
				".......",
				"...####",
				"...####",
				"...####",
				"...####",
				".T.####",
			},
		},
		{
			name = "Sandbank",
			par = 3,
			map = {
				"..O..",
				".....",
				".....",
				"ss.ss",
				"ss.ss",
				".....",
				".....",
				".s.s.",
				".....",
				".....",
				"..T..",
			},
		},
		{
			name = "Windmühle",
			par = 3,
			map = {
				"..O..",
				".....",
				".....",
				".....",
				"#...#",
				"#...#",
				"#...#",
				".....",
				".....",
				"..T..",
			},
			obstacles = {
				{ kind = "spinner", tile = { 3, 6 }, length = 2.8, speed = 1.4 },
			},
		},
		{
			name = "Lagune",
			par = 3,
			map = {
				"...O...",
				".......",
				"~~~.~~~",
				"~~~.~~~",
				"~~~.~~~",
				".......",
				".......",
				"...T...",
			},
		},
		{
			name = "Sprungschanze",
			par = 3,
			map = {
				"..O..",
				".....",
				".....",
				"_____",
				"_____",
				"JJJJJ",
				".....",
				".....",
				".....",
				"..T..",
			},
		},
		{
			name = "Turbo-Kehre",
			par = 3,
			map = {
				"..<<<..",
				".......",
				"..###..",
				"..###..",
				"..###^^",
				"..###..",
				"O.###.T",
				"..###..",
			},
		},
		{
			name = "Flipper",
			par = 3,
			map = {
				"...O...",
				".......",
				".+...+.",
				"...+...",
				".+...+.",
				".......",
				"...+...",
				".......",
				"...T...",
			},
		},
		{
			name = "Großes Finale",
			par = 4,
			map = {
				"##.O.##",
				"#.....#",
				".......",
				".s...s.",
				".......",
				"~~...~~",
				"~~.+.~~",
				".......",
				".......",
				".......",
				"...^...",
				"...T...",
			},
			obstacles = {
				{ kind = "slider", from = { 1, 9 }, to = { 6, 9 }, size = { 2, 1 }, period = 3.5 },
			},
		},
	},
}
