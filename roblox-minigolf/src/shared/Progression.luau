-- Level-Kurve: von Level n auf n+1 braucht man 100 + (n-1) * 50 XP.
local Progression = {}

Progression.MaxLevel = 100

function Progression.xpToNext(level: number)
	return 100 + (level - 1) * 50
end

-- Gibt Level, XP im aktuellen Level und benötigte XP zurück
function Progression.fromXp(xp: number)
	local level = 1
	local rest = math.max(0, math.floor(xp))
	while level < Progression.MaxLevel do
		local need = Progression.xpToNext(level)
		if rest < need then
			return level, rest, need
		end
		rest -= need
		level += 1
	end
	return level, 0, 1
end

function Progression.totalXpFor(level: number)
	local total = 0
	for l = 1, level - 1 do
		total += Progression.xpToNext(l)
	end
	return total
end

return Progression
