-- Prüft alle Bahnen außerhalb von Roblox:  luau tests/courses.test.luau
local TileMap = require("../src/shared/TileMap")
local courses = {
	require("../src/shared/Courses/Tropical"),
}

local failures = 0
local function check(cond, msg)
	if not cond then
		failures += 1
		print("FEHLER: " .. msg)
	end
end

for _, course in courses do
	check(#course.holes > 0, course.name .. ": keine Bahnen")
	for i, hole in course.holes do
		local label = `{course.name} Bahn {i} ({hole.name})`
		local ok, map = pcall(TileMap.parse, hole.map)
		check(ok, label .. ": " .. tostring(map))
		if ok then
			for r, row in hole.map do
				check(#row == map.width, `{label}: Zeile {r} hat Länge {#row}, erwartet {map.width}`)
			end
			check(TileMap.isReachable(map), label .. ": Loch nicht erreichbar")
			check(type(hole.par) == "number" and hole.par >= 1 and hole.par <= 6, label .. ": ungültiges Par")
			local runs = TileMap.floorRuns(map)
			check(#runs > 0, label .. ": kein Boden")
			local walls = TileMap.wallSegments(map)
			check(#walls >= 4, label .. ": zu wenige Banden")
			for _, ob in hole.obstacles or {} do
				local function inside(t)
					return t[1] >= 1 and t[1] <= map.width and t[2] >= 1 and t[2] <= map.height
				end
				if ob.kind == "spinner" then
					check(inside(ob.tile), label .. ": Spinner außerhalb")
				elseif ob.kind == "slider" then
					check(inside(ob.from) and inside(ob.to), label .. ": Slider außerhalb")
					local far = { ob.to[1] + ob.size[1] - 1, ob.to[2] + ob.size[2] - 1 }
					check(inside(far), label .. ": Slider ragt hinaus")
				else
					check(false, label .. ": unbekanntes Hindernis " .. tostring(ob.kind))
				end
			end
			print(`ok  {label}: {map.width}x{map.height}, {#runs} Bodenstreifen, {#walls} Banden`)
		end
	end
end

-- Kleiner Test der Bandenlogik: 1x1 Rasen braucht genau 4 Banden
local single = TileMap.parse({ "T", "O" })
local segs = TileMap.wallSegments(single)
check(#segs == 4, `2x1-Karte: erwartet 4 Banden, bekommen {#segs}`)

-- Wasser neben Rasen: keine Bande dazwischen
local water = TileMap.parse({ "T~O" })
for _, s in TileMap.wallSegments(water) do
	check(s.dir == "h" or s.line == 0 or s.line == 3, "Bande zwischen Rasen und Wasser gefunden")
end

if failures > 0 then
	print(`{failures} Fehler`)
	error("Tests fehlgeschlagen")
else
	print("Alle Bahnen ok")
end
