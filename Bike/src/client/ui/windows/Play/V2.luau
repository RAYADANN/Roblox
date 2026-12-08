--!nonstrict
-- V2 (ui play-race 14.11): the bike map V2 «Веер-коса» (docs/level/bike_v1/V2_top.png, variants.md) as UI data for
-- the PLAY window scheme. Studs of the level scheme: x = across the slope (− left … + right), y = down the slope
-- (0 = lobby dome, ≈ 3 300 forest → canyon, ≈ 5 850 the river, then the finish arena).
-- 5 lines fan out of the dome, left → right: ROCK GARDEN (red) · NORTH SHORE (blue) · FLOW (green, main) ·
-- DIRT JUMPS (blue) · SLOPESTYLE (red). The first point of every path = its start pin on the DropIn arc (spread wider
-- than in the level scheme so every pin is a finger-sized target — it is a schematic, not a map).
-- V2.Resolve(map) pairs PlayConfig lines with this data: by Id (RockGarden / NorthShore / Flow / DirtJumps /
-- Slopestyle, case and spaces ignored), otherwise by position (PlayConfig is listed left → right). Matched by Id →
-- name / difficulty from PlayConfig; matched by position (old Snowboard names) → name / difficulty from here.
local V2 = {}

V2.Bounds = { x0 = -1800, x1 = 1800, y0 = -320, y1 = 6250 }
V2.ForestEnd = 3300
V2.River = 5850
V2.Lobby = { x = 0, y = -90 }

V2.Lines = {
	{
		key = "RockGarden",
		name = "ROCK GARDEN",
		diff = "red",
		char = "Roots, rock drops and gaps between the pines",
		tags = { "DROPS", "GAPS", "ROOTS" },
		secs = 76,
		path = {
			{ -1050, 330 }, { -760, 950 }, { -820, 1400 }, { -1300, 2000 }, { -1500, 2400 }, { -1250, 2800 },
			{ -1300, 3200 }, { -1550, 3600 }, { -1100, 4100 }, { -700, 4450 }, { -450, 4900 }, { -300, 5500 }, { -300, 6100 },
		},
	},
	{
		key = "NorthShore",
		name = "NORTH SHORE",
		diff = "blue",
		char = "Wooden boardwalks and ladder drops in the forest",
		tags = { "BOARDWALKS", "LADDERS", "DROPS" },
		secs = 79,
		path = {
			{ -520, 500 }, { -640, 1100 }, { -820, 1600 }, { -560, 2000 }, { -500, 2400 }, { -900, 2900 },
			{ -620, 3300 }, { -460, 3600 }, { -850, 4200 }, { -560, 4600 }, { -320, 5000 }, { -300, 5500 },
		},
	},
	{
		key = "Flow",
		name = "FLOW",
		diff = "green",
		char = "S-berms and dirt jumps - the main line",
		tags = { "BERMS", "JUMPS", "SPEED" },
		secs = 92,
		recommended = true,
		path = {
			{ 0, 560 }, { -200, 820 }, { 100, 1080 }, { -250, 1400 }, { 200, 1720 }, { -250, 2200 }, { 200, 2600 },
			{ -150, 3000 }, { 150, 3400 }, { -250, 3800 }, { 250, 4250 }, { -250, 4700 }, { 150, 5100 }, { 0, 5500 }, { 0, 6100 },
		},
	},
	{
		key = "DirtJumps",
		name = "DIRT JUMPS",
		diff = "blue",
		char = "A long row of kickers - pump, jump, repeat",
		tags = { "KICKERS", "RHYTHM", "AIR" },
		secs = 77,
		path = {
			{ 520, 500 }, { 560, 1050 }, { 320, 1500 }, { 800, 2000 }, { 900, 2400 }, { 500, 2900 },
			{ 800, 3300 }, { 900, 3600 }, { 450, 4100 }, { 550, 4600 }, { 320, 5000 }, { 300, 5500 },
		},
	},
	{
		key = "Slopestyle",
		name = "SLOPESTYLE",
		diff = "red",
		char = "Big ramps back to back - 3 s of air on each",
		tags = { "BIG AIR", "RAMPS", "TRICKS" },
		secs = 74,
		path = {
			{ 1050, 330 }, { 860, 1000 }, { 1250, 1600 }, { 1260, 2000 }, { 1500, 2800 }, { 1250, 3300 },
			{ 1200, 3700 }, { 1350, 4200 }, { 700, 4600 }, { 420, 5000 }, { 300, 5500 }, { 300, 6100 },
		},
	},
}

-- race course = the main line (GDD: «Трасса гонки — главная линия V2 (Center)»)
V2.RaceKey = "Flow"
V2.RaceGates = 8 -- fallback when RaceConfig has no Gates

local function norm(s: string?): string
	return string.lower(string.gsub(s or "", "[%s_%-]", ""))
end

function V2.ByKey(key: string)
	for i, v in V2.Lines do
		if norm(v.key) == norm(key) then
			return v, i
		end
	end
	return nil, nil
end

-- → { { id, name, diff, char, tags, secs, path, recommended, index, data } } left → right
function V2.Resolve(map)
	local out = {}
	local lines = map and map.Lines or {}
	if #lines == 0 then
		for i, v in V2.Lines do
			table.insert(out, { id = v.key, name = v.name, diff = v.diff, char = v.char, tags = v.tags, secs = v.secs, path = v.path, recommended = v.recommended, index = i, data = v })
		end
		return out
	end
	for i, l in lines do
		local v = V2.ByKey(l.Id)
		local byId = v ~= nil
		v = v or V2.Lines[math.clamp(i, 1, #V2.Lines)]
		table.insert(out, {
			id = l.Id,
			name = if byId then string.upper(l.Name) else v.name,
			diff = if byId then l.Diff else v.diff,
			char = l.Char or v.char,
			tags = v.tags,
			secs = v.secs,
			path = v.path,
			recommended = if byId then l.Recommended == true else v.recommended == true,
			index = i,
			data = v,
		})
	end
	return out
end

-- the line the race uses (for the RACE tab course preview)
function V2.RaceLine()
	local v, i = V2.ByKey(V2.RaceKey)
	return { id = v.key, name = v.name, diff = v.diff, path = v.path, index = i, data = v }
end

-- points of a path smoothed with Catmull-Rom (sub pieces per segment), in studs
function V2.Smooth(path, sub: number)
	local n = #path
	if sub <= 1 or n < 3 then
		local o = {}
		for _, p in path do
			table.insert(o, Vector2.new(p[1], p[2]))
		end
		return o
	end
	local P = {}
	for _, p in path do
		table.insert(P, Vector2.new(p[1], p[2]))
	end
	local out = {}
	for i = 1, n - 1 do
		local p0, p1, p2, p3 = P[math.max(1, i - 1)], P[i], P[i + 1], P[math.min(n, i + 2)]
		for s = 0, sub - 1 do
			local t = s / sub
			local t2, t3 = t * t, t * t * t
			table.insert(out, 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
		end
	end
	table.insert(out, P[n])
	return out
end

return V2
