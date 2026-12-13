-- Prüft alle Kurse außerhalb von Roblox:  luau tests/courses.test.luau
local TileMap = require("../src/shared/TileMap")
local courses = {
	require("../src/shared/Courses/Tropical"),
	require("../src/shared/Courses/Brainrot"),
	require("../src/shared/Courses/Coast"),
	require("../src/shared/Courses/Dino"),
	require("../src/shared/Courses/Candy"),
	require("../src/shared/Courses/Winter"),
	require("../src/shared/Courses/Western"),
	require("../src/shared/Courses/Space"),
	require("../src/shared/Courses/Haunted"),
	require("../src/shared/Courses/Volcano"),
}

-- Gleiche Werte wie in Config.luau (Sprung-Flugweite)
local TILE = 4
local GRAVITY = 196.2
local JUMP_UP = 42
local JUMP_FORWARD = 42

local failures = 0
local function check(cond, msg)
	if not cond then
		failures += 1
		print("FEHLER: " .. msg)
	end
end

local function flightDistance(gravityScale)
	local g = GRAVITY * gravityScale
	local vy = JUMP_UP * math.sqrt(gravityScale)
	return 2 * vy / g * JUMP_FORWARD
end

local ids, orders = {}, {}
local totalHoles = 0
for _, course in courses do
	local cname = tostring(course.name)
	check(type(course.id) == "string", cname .. ": id fehlt")
	check(not ids[course.id], cname .. ": id doppelt")
	ids[course.id] = true
	check(type(course.order) == "number" and not orders[course.order], cname .. ": order fehlt/doppelt")
	orders[course.order] = true
	check(type(course.theme) == "string", cname .. ": theme fehlt")
	check(type(course.unlockLevel) == "number", cname .. ": unlockLevel fehlt")
	check(type(course.tagline) == "string", cname .. ": tagline fehlt")
	check(#course.holes == 9, `{cname}: {#course.holes} Bahnen statt 9`)

	local gravityScale = course.gravityScale or 1
	local flight = flightDistance(gravityScale)
	local parSum = 0
	for i, hole in course.holes do
		totalHoles += 1
		local label = `{cname} Bahn {i} ({hole.name})`
		local ok, map = pcall(TileMap.parse, hole.map)
		check(ok, label .. ": " .. tostring(map))
		if ok then
			for r, row in hole.map do
				check(#row == map.width, `{label}: Zeile {r} hat Länge {#row}, erwartet {map.width}`)
			end
			check(map.width <= 11, `{label}: zu breit ({map.width})`)
			check(map.height <= 16, `{label}: zu lang ({map.height})`)
			check(TileMap.isReachable(map), label .. ": Loch nicht erreichbar")
			check(type(hole.par) == "number" and hole.par >= 2 and hole.par <= 5, label .. ": ungültiges Par")
			parSum += hole.par
			local runs = TileMap.floorRuns(map)
			check(#runs > 0, label .. ": kein Boden")
			local walls = TileMap.wallSegments(map)
			check(#walls >= 4, label .. ": zu wenige Banden")

			-- Rund um den Abschlag muss Platz für die Figur sein
			local tc, tr = map.tee[1], map.tee[2]
			local room = 0
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				if TileMap.isSolid(TileMap.get(map, tc + d[1], tr + d[2])) then
					room += 1
				end
			end
			check(room >= 1, label .. ": Abschlag ist eingemauert")

			-- Sprungschanzen: Landung muss auf sicherem Boden sein (Anlauf von unten nach oben)
			for r = 1, map.height do
				for c = 1, map.width do
					if TileMap.get(map, c, r) == "jump" then
						local entryZ = r * TILE
						local landZ = entryZ - flight
						local landRow = math.floor(landZ / TILE) + 1
						local kind = TileMap.get(map, c, landRow)
						check(landRow >= 1 and TileMap.isSafe(kind) or kind == "cup",
							`{label}: Sprung bei ({c},{r}) landet auf Zeile {landRow} ({kind}), Flugweite {math.floor(flight)}`)
						check(TileMap.isSolid(TileMap.get(map, c, r + 1)), `{label}: Sprung bei ({c},{r}) ohne Anlauf`)
					end
				end
			end

			-- Turbo-Felder dürfen nicht direkt in eine Wand zeigen
			for r = 1, map.height do
				for c = 1, map.width do
					local dir = TileMap.BoostDirections[TileMap.char(map, c, r)]
					if dir then
						local free = 0
						local cc, rr = c + dir[1], r + dir[2]
						while TileMap.get(map, cc, rr) ~= "void" and free < 20 do
							free += 1
							cc += dir[1]
							rr += dir[2]
						end
						check(free >= 2, `{label}: Turbo bei ({c},{r}) zeigt fast direkt in eine Wand`)
					end
				end
			end

			local function inside(t)
				return t[1] >= 1 and t[1] <= map.width and t[2] >= 1 and t[2] <= map.height
			end
			local function onFloor(c, r)
				return TileMap.isSolid(TileMap.get(map, c, r)) or TileMap.get(map, c, r) == "water"
			end
			for _, ob in hole.obstacles or {} do
				if ob.kind == "spinner" then
					check(inside(ob.tile) and onFloor(ob.tile[1], ob.tile[2]), label .. ": Spinner außerhalb")
					check(type(ob.length) == "number" and ob.length <= map.width, label .. ": Spinner zu lang")
				elseif ob.kind == "slider" then
					check(inside(ob.from) and inside(ob.to), label .. ": Slider außerhalb")
					local far = { ob.to[1] + ob.size[1] - 1, ob.to[2] + ob.size[2] - 1 }
					local far2 = { ob.from[1] + ob.size[1] - 1, ob.from[2] + ob.size[2] - 1 }
					check(inside(far) and inside(far2), label .. ": Slider ragt hinaus")
					check(type(ob.period) == "number" and ob.period > 0.5, label .. ": Slider-Periode")
				elseif ob.kind == "gate" then
					local far = { ob.tile[1] + ob.size[1] - 1, ob.tile[2] + ob.size[2] - 1 }
					check(inside(ob.tile) and inside(far), label .. ": Tor ragt hinaus")
					for c = ob.tile[1], far[1] do
						for r = ob.tile[2], far[2] do
							check(onFloor(c, r), `{label}: Tor über ({c},{r}) ohne Boden`)
							check(TileMap.get(map, c, r) ~= "cup" and TileMap.get(map, c, r) ~= "tee",
								label .. ": Tor auf Loch/Abschlag")
						end
					end
				elseif ob.kind == "pendulum" then
					check(inside(ob.tile) and onFloor(ob.tile[1], ob.tile[2]), label .. ": Pendel außerhalb")
					check(ob.axis == "x" or ob.axis == "z", label .. ": Pendel-Achse")
					check(type(ob.span) == "number" and ob.span >= 1, label .. ": Pendel-Weite")
				else
					check(false, label .. ": unbekanntes Hindernis " .. tostring(ob.kind))
				end
			end

			if hole.wind then
				local wx, wz = hole.wind[1], hole.wind[2]
				check(type(wx) == "number" and type(wz) == "number", label .. ": Wind muss {x, z} sein")
				if type(wx) == "number" and type(wz) == "number" then
					check(math.sqrt(wx ^ 2 + wz ^ 2) <= 6, label .. ": Wind zu stark")
				end
			end
		end
	end
	print(`ok  {cname}: 9 Bahnen, Par {parSum}, Freischaltung Level {course.unlockLevel}`)
end
check(#courses == 10, "Es sollten 10 Kurse sein")
for i = 1, #courses do
	check(orders[i], `order {i} fehlt`)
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

-- Portale
local portal = TileMap.parse({ ".O.", ".2.", "###", ".1.", ".T." })
check(TileMap.isReachable(portal), "Portal-Verbindung wird nicht erkannt")
check(portal.portals["1"].exit[1] == 2 and portal.portals["1"].exit[2] == 2, "Portal-Ausgang falsch")
local noPortal = TileMap.parse({ ".O.", "...", "###", "...", ".T." })
check(not TileMap.isReachable(noPortal), "Unerreichbares Loch nicht erkannt")
check(not pcall(TileMap.parse, { ".O.", ".1.", ".T." }), "Portal ohne Ausgang nicht erkannt")

-- Sichere Kachel finden
local c, r = TileMap.nearestSafe(TileMap.parse({ "O..", "~~~", "~~.", ".T." }), 1, 3)
check(TileMap.isSafe(TileMap.get(TileMap.parse({ "O..", "~~~", "~~.", ".T." }), c, r)), "nearestSafe liefert keine sichere Kachel")

if failures > 0 then
	print(`{failures} Fehler`)
	error("Tests fehlgeschlagen")
else
	print(`Alle {#courses} Kurse mit {totalHoles} Bahnen ok`)
end
