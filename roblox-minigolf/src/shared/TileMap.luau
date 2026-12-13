-- Liest die ASCII-Karten der Bahnen und berechnet Böden und Banden.
-- Reine Logik ohne Roblox-Objekte, daher auch außerhalb von Roblox testbar.
--
-- Zeichen:
--   #  nichts (Deko-Fläche neben der Bahn)   .  Rasen / Spielfläche
--   T  Abschlag                              O  Loch
--   s  Bunker (Sand, Schnee, Zuckerwatte)    m  Schlamm (bremst)
--   i  Eis / Glasur (rutschig)               ~  Gefahr (Wasser, Lava, Schleim …)
--   _  Schlucht                              J  Sprungschanze
--   +  Bumper (Prellpfosten)                 > < ^ v  Turbo-Feld in Pfeilrichtung
--   1  Portal A (Eingang)  2  Portal A (Ausgang)
--   3  Portal B (Eingang)  4  Portal B (Ausgang)

local TileMap = {}

local KINDS = {
	["#"] = "void",
	["."] = "grass",
	["T"] = "tee",
	["O"] = "cup",
	["s"] = "sand",
	["m"] = "mud",
	["i"] = "ice",
	["~"] = "water",
	["_"] = "chasm",
	["J"] = "jump",
	["+"] = "bumper",
	[">"] = "boost",
	["<"] = "boost",
	["^"] = "boost",
	["v"] = "boost",
	["1"] = "portal",
	["3"] = "portal",
	["2"] = "exit",
	["4"] = "exit",
}

local SOLID = {
	grass = true,
	tee = true,
	cup = true,
	sand = true,
	mud = true,
	ice = true,
	jump = true,
	bumper = true,
	boost = true,
	portal = true,
	exit = true,
}

-- Hier darf ein Ball nach einem Notfall sicher abgelegt werden
local SAFE = {
	grass = true,
	tee = true,
	sand = true,
	mud = true,
	ice = true,
	exit = true,
}

local SURFACE = {
	grass = "Grass",
	tee = "Grass",
	cup = "Grass",
	bumper = "Grass",
	exit = "Grass",
	sand = "Sand",
	mud = "Mud",
	ice = "Ice",
	jump = "Jump",
	boost = "Boost",
	portal = "Portal",
}

TileMap.PortalPairs = { ["1"] = "2", ["3"] = "4" }

-- Richtung der Turbo-Felder als {x, z}. "^" zeigt zur ersten Zeile (kleineres z).
TileMap.BoostDirections = {
	[">"] = { 1, 0 },
	["<"] = { -1, 0 },
	["^"] = { 0, -1 },
	["v"] = { 0, 1 },
}

function TileMap.parse(rows)
	assert(type(rows) == "table" and #rows > 0, "Karte ist leer")
	local width = 0
	for _, row in rows do
		width = math.max(width, #row)
	end

	local map = {
		width = width,
		height = #rows,
		kinds = {},
		chars = {},
		tee = nil,
		cup = nil,
		portals = {},
	}

	local exits = {}
	for r, row in rows do
		map.kinds[r] = {}
		map.chars[r] = {}
		for c = 1, width do
			local ch = string.sub(row, c, c)
			if ch == "" or ch == " " then
				ch = "#"
			end
			local kind = KINDS[ch]
			assert(kind, `Unbekanntes Zeichen '{ch}' in Zeile {r}, Spalte {c}`)
			map.kinds[r][c] = kind
			map.chars[r][c] = ch
			if kind == "tee" then
				assert(map.tee == nil, "Mehr als ein Abschlag (T)")
				map.tee = { c, r }
			elseif kind == "cup" then
				assert(map.cup == nil, "Mehr als ein Loch (O)")
				map.cup = { c, r }
			elseif kind == "portal" then
				map.portals[ch] = map.portals[ch] or { entries = {}, exit = nil }
				table.insert(map.portals[ch].entries, { c, r })
			elseif kind == "exit" then
				assert(exits[ch] == nil, `Portal-Ausgang '{ch}' gibt es mehrmals`)
				exits[ch] = { c, r }
			end
		end
	end

	assert(map.tee, "Kein Abschlag (T) in der Karte")
	assert(map.cup, "Kein Loch (O) in der Karte")
	for entry, info in map.portals do
		local exitChar = TileMap.PortalPairs[entry]
		info.exit = exits[exitChar]
		assert(info.exit, `Portal '{entry}' hat keinen Ausgang '{exitChar}'`)
	end
	return map
end

function TileMap.get(map, c, r)
	local row = map.kinds[r]
	if not row then
		return "void"
	end
	return row[c] or "void"
end

function TileMap.char(map, c, r)
	local row = map.chars[r]
	if not row then
		return "#"
	end
	return row[c] or "#"
end

function TileMap.isSolid(kind)
	return SOLID[kind] == true
end

function TileMap.isSafe(kind)
	return SAFE[kind] == true
end

function TileMap.surfaceOf(kind)
	return SURFACE[kind]
end

-- Bande dort, wo eine Spiel- oder Gefahrenfläche an "nichts" grenzt.
local function needsWall(kind)
	return SOLID[kind] == true or kind == "water"
end

local function wallBetween(a, b)
	return (needsWall(a) and b == "void") or (needsWall(b) and a == "void")
end

-- Fasst gleiche Bodenkacheln einer Zeile zu Streifen zusammen (weniger Teile = schneller).
-- Ergebnis: { {row, c1, c2, surface, char} }
function TileMap.floorRuns(map)
	local runs = {}
	local function keyOf(c, r)
		local kind = TileMap.get(map, c, r)
		if not SOLID[kind] then
			return nil
		end
		local surface = SURFACE[kind]
		if surface == "Boost" or surface == "Portal" then
			return surface .. TileMap.char(map, c, r)
		end
		return surface
	end
	for r = 1, map.height do
		local c = 1
		while c <= map.width do
			local key = keyOf(c, r)
			if key then
				local c2 = c
				while c2 + 1 <= map.width and keyOf(c2 + 1, r) == key do
					c2 += 1
				end
				local kind = TileMap.get(map, c, r)
				table.insert(runs, { row = r, c1 = c, c2 = c2, surface = SURFACE[kind], char = TileMap.char(map, c, r) })
				c = c2 + 1
			else
				c += 1
			end
		end
	end
	return runs
end

-- Streifen einer bestimmten Kachelart (z. B. Wasser, Schlucht)
function TileMap.kindRuns(map, wanted)
	local runs = {}
	for r = 1, map.height do
		local c = 1
		while c <= map.width do
			if TileMap.get(map, c, r) == wanted then
				local c2 = c
				while TileMap.get(map, c2 + 1, r) == wanted do
					c2 += 1
				end
				table.insert(runs, { row = r, c1 = c, c2 = c2 })
				c = c2 + 1
			else
				c += 1
			end
		end
	end
	return runs
end

-- Banden-Segmente auf den Gitterlinien.
--   dir "h": Linie z = line * TileSize, von Spalte from bis to
--   dir "v": Linie x = line * TileSize, von Zeile from bis to
function TileMap.wallSegments(map)
	local segments = {}

	for line = 0, map.height do
		local start = nil
		for c = 1, map.width + 1 do
			local has = c <= map.width and wallBetween(TileMap.get(map, c, line), TileMap.get(map, c, line + 1))
			if has and not start then
				start = c
			elseif not has and start then
				table.insert(segments, { dir = "h", line = line, from = start, to = c - 1 })
				start = nil
			end
		end
	end

	for line = 0, map.width do
		local start = nil
		for r = 1, map.height + 1 do
			local has = r <= map.height and wallBetween(TileMap.get(map, line, r), TileMap.get(map, line + 1, r))
			if has and not start then
				start = r
			elseif not has and start then
				table.insert(segments, { dir = "v", line = line, from = start, to = r - 1 })
				start = nil
			end
		end
	end

	return segments
end

local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

-- Prüft, ob man vom Abschlag zum Loch kommt (Gefahren zählen als überquerbar, Portale als Verbindung).
function TileMap.isReachable(map)
	local seen = {}
	local queue = { map.tee }
	seen[map.tee[2] * 1000 + map.tee[1]] = true
	local head = 1
	local function push(c, r)
		local key = r * 1000 + c
		if not seen[key] and TileMap.get(map, c, r) ~= "void" then
			seen[key] = true
			table.insert(queue, { c, r })
		end
	end
	while queue[head] do
		local cur = queue[head]
		head += 1
		if cur[1] == map.cup[1] and cur[2] == map.cup[2] then
			return true
		end
		for _, d in DIRS do
			push(cur[1] + d[1], cur[2] + d[2])
		end
		local ch = TileMap.char(map, cur[1], cur[2])
		local portal = map.portals[ch]
		if portal then
			push(portal.exit[1], portal.exit[2])
		end
	end
	return false
end

-- Nächste sichere Kachel (Breitensuche über Spielflächen)
function TileMap.nearestSafe(map, c, r)
	if TileMap.isSafe(TileMap.get(map, c, r)) then
		return c, r
	end
	local seen = { [r * 1000 + c] = true }
	local queue = { { c, r } }
	local head = 1
	while queue[head] and head < 2000 do
		local cur = queue[head]
		head += 1
		for _, d in DIRS do
			local nc, nr = cur[1] + d[1], cur[2] + d[2]
			local key = nr * 1000 + nc
			if not seen[key] and nc >= 0 and nr >= 0 and nc <= map.width + 1 and nr <= map.height + 1 then
				seen[key] = true
				local kind = TileMap.get(map, nc, nr)
				if TileMap.isSafe(kind) then
					return nc, nr
				end
				table.insert(queue, { nc, nr })
			end
		end
	end
	return map.tee[1], map.tee[2]
end

return TileMap
