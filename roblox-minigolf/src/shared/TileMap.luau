-- Liest die ASCII-Karten der Bahnen und berechnet Böden und Banden.
-- Reine Logik ohne Roblox-Objekte, daher auch außerhalb von Roblox testbar.
--
-- Zeichen:
--   #  nichts (Sand neben der Bahn)     .  Rasen
--   T  Abschlag                         O  Loch
--   s  Sandbunker (bremst)              ~  Wasser (+1 Strafschlag)
--   _  Schlucht (+1 Strafschlag)        J  Sprungschanze
--   +  Bumper (Prellpfosten)            > < ^ v  Turbo-Feld in Pfeilrichtung

local TileMap = {}

local KINDS = {
	["#"] = "void",
	["."] = "grass",
	["T"] = "tee",
	["O"] = "cup",
	["s"] = "sand",
	["~"] = "water",
	["_"] = "chasm",
	["J"] = "jump",
	["+"] = "bumper",
	[">"] = "boost",
	["<"] = "boost",
	["^"] = "boost",
	["v"] = "boost",
}

local SOLID = {
	grass = true,
	tee = true,
	cup = true,
	sand = true,
	jump = true,
	bumper = true,
	boost = true,
}

local SURFACE = {
	grass = "Grass",
	tee = "Grass",
	cup = "Grass",
	bumper = "Grass",
	sand = "Sand",
	jump = "Jump",
	boost = "Boost",
}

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
	}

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
			end
		end
	end

	assert(map.tee, "Kein Abschlag (T) in der Karte")
	assert(map.cup, "Kein Loch (O) in der Karte")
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

function TileMap.surfaceOf(kind)
	return SURFACE[kind]
end

-- Bande dort, wo eine Spiel- oder Wasserfläche an "nichts" grenzt.
local function needsWall(kind)
	return SOLID[kind] == true or kind == "water"
end

local function wallBetween(a, b)
	return (needsWall(a) and b == "void") or (needsWall(b) and a == "void")
end

-- Fasst gleiche Bodenkacheln einer Zeile zu Streifen zusammen (weniger Teile = schneller).
-- Ergebnis: { {row, c1, c2, kind, char, surface} }
function TileMap.floorRuns(map)
	local runs = {}
	for r = 1, map.height do
		local c = 1
		while c <= map.width do
			local kind = TileMap.get(map, c, r)
			if SOLID[kind] then
				local surface = SURFACE[kind]
				local ch = TileMap.char(map, c, r)
				local key = surface == "Boost" and ch or surface
				local c2 = c
				while c2 + 1 <= map.width do
					local nk = TileMap.get(map, c2 + 1, r)
					if not SOLID[nk] then
						break
					end
					local ns = SURFACE[nk]
					local nkey = ns == "Boost" and TileMap.char(map, c2 + 1, r) or ns
					if nkey ~= key then
						break
					end
					c2 += 1
				end
				table.insert(runs, { row = r, c1 = c, c2 = c2, surface = surface, char = ch })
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

-- Prüft, ob man vom Abschlag zum Loch kommt (Wasser/Schlucht zählen als überquerbar).
function TileMap.isReachable(map)
	local seen = {}
	local queue = { map.tee }
	seen[map.tee[2] * 1000 + map.tee[1]] = true
	local head = 1
	while queue[head] do
		local cur = queue[head]
		head += 1
		if cur[1] == map.cup[1] and cur[2] == map.cup[2] then
			return true
		end
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nc, nr = cur[1] + d[1], cur[2] + d[2]
			local key = nr * 1000 + nc
			if not seen[key] and TileMap.get(map, nc, nr) ~= "void" then
				seen[key] = true
				table.insert(queue, { nc, nr })
			end
		end
	end
	return false
end

return TileMap
