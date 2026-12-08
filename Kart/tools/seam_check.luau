--!strict
-- tools/seam_check.luau — проверка ступеней на поверхности езды арены (builder).
-- Запуск: вставить целиком в Studio MCP execute_luau (Edit). Возвращает текстовый отчёт.
-- Сетка лучей сверху вниз, шаг STEP studs по x,z ∈ [MIN,MAX]. Ступень = |dh| в [LO,HI]
-- между соседними точками (+x и +z). Детали с тегами Wall/Cover/Hazard и CanCollide=false
-- игнорируются. Ступени считаются только между поверхностями езды: папки Ring, Bowl,
-- Bridge, Pits (кикеры). Остальное — в строке "other".
-- Классы: STEP — настоящая ступень (должно быть 0); walled — между точками стоит деталь
-- Wall/Cover на высоте обеих сторон (борт/перила, туда не заехать); kicker — Kicker<->Road:
-- боковые грани кикеров, оставлены намеренно (см. docs/reports/builder-arena.md «Стыки»).
local CS = game:GetService("CollectionService")
local A = workspace:FindFirstChild("Arena")
assert(A, "нет workspace.Arena")

local STEP, MIN, MAX, LO, HI = 2, -130, 130, 1.2, 6
local EXCL = { "Wall", "Cover", "Hazard" }
local DRIVE = { Ring = true, Bowl = true, Bridge = true, Pits = true }

local include = {}
for _, p in A:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide and p.Transparency < 1 then
		local skip = false
		for _, t in EXCL do
			if CS:HasTag(p, t) then skip = true end
		end
		if not skip then table.insert(include, p) end
	end
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = include

local blockers = {}
for _, p in A:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide and (CS:HasTag(p, "Wall") or CS:HasTag(p, "Cover")) then
		table.insert(blockers, p)
	end
end
local wparams = RaycastParams.new()
wparams.FilterType = Enum.RaycastFilterType.Include
wparams.FilterDescendantsInstances = blockers
local function walled(x1: number, z1: number, h1: number, x2: number, z2: number, h2: number): boolean
	local lo, hi = math.min(h1, h2) + 1, math.max(h1, h2) + 0.5
	-- луч продлён на 1 stud за обе точки: полоса уже 1 stud между ступенью и бортом
	-- (напр. 0.05 между краем рампы моста и перилами) недоступна для карта
	local u = (Vector3.new(x2, 0, z2) - Vector3.new(x1, 0, z1)).Unit
	local a = Vector3.new(x1, 0, z1) - u
	local d = Vector3.new(x2, 0, z2) + u - a
	return workspace:Raycast(a + Vector3.new(0, lo, 0), d, wparams) ~= nil
		and workspace:Raycast(a + Vector3.new(0, hi, 0), d, wparams) ~= nil
end

local function folderOf(p: Instance): string
	local cur = p
	while cur.Parent and cur.Parent ~= A do cur = cur.Parent :: Instance end
	return cur.Name
end

local n = math.floor((MAX - MIN) / STEP)
local H: { [number]: { [number]: number } } = {}
local P: { [number]: { [number]: BasePart } } = {}
for i = 0, n do
	H[i], P[i] = {}, {}
	for j = 0, n do
		local r = workspace:Raycast(Vector3.new(MIN + i * STEP, 80, MIN + j * STEP), Vector3.new(0, -200, 0), params)
		if r then
			H[i][j] = r.Position.Y
			P[i][j] = r.Instance :: BasePart
		end
	end
	if i % 16 == 0 then task.wait() end
end

local groups = {}
local total, other, nWalled, nKicker = 0, 0, 0, 0
local function check(i, j, i2, j2)
	local h1, h2 = H[i][j], H[i2] and H[i2][j2]
	if not h1 or not h2 then return end
	local d = math.abs(h1 - h2)
	if d < LO or d > HI then return end
	local p1, p2 = P[i][j], P[i2][j2]
	if not (DRIVE[folderOf(p1)] and DRIVE[folderOf(p2)]) then
		other += 1
		return
	end
	local x, z = MIN + i * STEP, MIN + j * STEP
	local x2, z2 = MIN + i2 * STEP, MIN + j2 * STEP
	local a, b = p1.Name, p2.Name
	if a > b then a, b = b, a end
	local cls = "STEP"
	if walled(x, z, h1, x2, z2, h2) then
		cls = "walled"; nWalled += 1
	elseif a == "Kicker" or b == "Kicker" then
		cls = "kicker"; nKicker += 1
	else
		total += 1
	end
	local key = cls .. " " .. a .. "<->" .. b
	local g = groups[key]
	if not g then
		g = { n = 0, dmin = 99, dmax = 0, x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9 }
		groups[key] = g
	end
	g.n += 1
	g.dmin = math.min(g.dmin, d); g.dmax = math.max(g.dmax, d)
	g.x0 = math.min(g.x0, x); g.x1 = math.max(g.x1, x); g.z0 = math.min(g.z0, z); g.z1 = math.max(g.z1, z)
end
for i = 0, n do
	for j = 0, n do
		if i < n then check(i, j, i + 1, j) end
		if j < n then check(i, j, i, j + 1) end
	end
end

local lines = { string.format("seam_check: STEP=%d (must be 0) walled=%d kicker=%d other=%d rayparts=%d", total, nWalled, nKicker, other, #include) }
for k, g in groups do
	table.insert(lines, string.format("%s  n=%d  dh=%.2f..%.2f  x[%d..%d] z[%d..%d]", k, g.n, g.dmin, g.dmax, g.x0, g.x1, g.z0, g.z1))
end
table.sort(lines)
return table.concat(lines, "\n")
