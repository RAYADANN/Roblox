--!strict
-- RacePath (coder-systems race, 14.11): математика пути гонки (RaceTrack.Points) — общая для сервера (места, боты,
-- проверка ворот) и клиента (MISSED, прогресс). Расстояние S — по горизонтали (XZ) вдоль ломаной.
--   RacePath.new(points) → path; path:At(s) → (pos, dirXZ); path:Project(pos, sMin?, sMax?) → (s, lateral, y)
--   RacePath.Crossed(a, b, gateP, gateD) → (crossed, point) — отрезок a→b пересёк плоскость ворот вперёд.
local RacePath = {}
RacePath.__index = RacePath

export type Path = typeof(setmetatable(
	{} :: { P: { Vector3 }, S: { number }, D: { Vector3 }, Length: number },
	RacePath
))

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function RacePath.new(points: { Vector3 }): Path
	assert(#points >= 2, "[RacePath] need ≥ 2 points")
	local S, D = { 0 }, {}
	for i = 1, #points - 1 do
		local d = flat(points[i + 1] - points[i])
		local len = d.Magnitude
		S[i + 1] = S[i] + len
		D[i] = if len > 1e-6 then d / len else (if i > 1 then D[i - 1] else Vector3.new(0, 0, 1))
	end
	D[#points] = D[#points - 1]
	return setmetatable({ P = points, S = S, D = D, Length = S[#S] }, RacePath)
end

-- Индекс отрезка i: S[i] <= s < S[i+1] (бинарный поиск).
function RacePath.Index(self: Path, s: number): number
	local S = self.S
	if s <= 0 then
		return 1
	elseif s >= S[#S] then
		return #S - 1
	end
	local lo, hi = 1, #S - 1
	while lo < hi do
		local mid = (lo + hi + 1) // 2
		if S[mid] <= s then
			lo = mid
		else
			hi = mid - 1
		end
	end
	return lo
end

-- Точка и направление (XZ, единичное) на расстоянии s. За концами — продолжение по крайнему направлению.
-- Направление сглажено между соседними отрезками (без рывков поворота у ботов).
-- Пример: path:At(0) → старт линии, path:At(path.Length + 50) → 50 studs за финишем по последнему направлению.
function RacePath.At(self: Path, s: number): (Vector3, Vector3)
	local i = self:Index(s)
	local a, b = self.P[i], self.P[i + 1]
	local s0, s1 = self.S[i], self.S[i + 1]
	local t = (s - s0) / math.max(s1 - s0, 1e-6)
	local pos: Vector3
	if s < 0 or s > self.Length then
		pos = (if s < 0 then a else b) + self.D[i] * (if s < 0 then s else s - self.Length)
		return pos, self.D[i]
	end
	pos = a:Lerp(b, t)
	-- направление плавно переходит к следующему отрезку (непрерывно на стыках)
	local d = if i < #self.D - 1 then self.D[i]:Lerp(self.D[i + 1], t) else self.D[i]
	return pos, if d.Magnitude > 1e-6 then d.Unit else self.D[i]
end

-- Уклон (sin, + = вниз) по высотам точек пути вокруг s.
function RacePath.Slope(self: Path, s: number, span: number?): number
	local h = span or 12
	local a = self:At(s - h)
	local b = self:At(s + h)
	local dy = a.Y - b.Y
	local len = math.sqrt(dy * dy + (2 * h) ^ 2)
	return dy / len
end

-- Проекция точки на путь в окне [sMin, sMax] (nil = весь путь). → s, боковое отклонение (XZ), высота пути там.
function RacePath.Project(self: Path, pos: Vector3, sMin: number?, sMax: number?): (number, number, number)
	local i0 = if sMin then self:Index(sMin) else 1
	local i1 = if sMax then self:Index(sMax) else #self.P - 1
	local bestS, bestD, bestY = 0, math.huge, pos.Y
	local q = flat(pos)
	for i = i0, i1 do
		local a, b = self.P[i], self.P[i + 1]
		local fa, fb = flat(a), flat(b)
		local ab = fb - fa
		local t = math.clamp((q - fa):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
		local d = (fa + ab * t - q).Magnitude
		if d < bestD then
			bestD = d
			bestS = self.S[i] + (self.S[i + 1] - self.S[i]) * t
			bestY = a.Y + (b.Y - a.Y) * t
		end
	end
	return bestS, bestD, bestY
end

-- Отрезок a→b пересёк плоскость ворот (точка gateP, нормаль gateD по ходу гонки) в прямом направлении?
-- → (true, точка пересечения) / (false, nil). Назад (телепорт к прошлым воротам) не считается.
function RacePath.Crossed(a: Vector3, b: Vector3, gateP: Vector3, gateD: Vector3): (boolean, Vector3?)
	local da = (a - gateP):Dot(gateD)
	local db = (b - gateP):Dot(gateD)
	if da < 0 and db >= 0 then
		local t = -da / math.max(db - da, 1e-6)
		return true, a:Lerp(b, t)
	end
	return false, nil
end

-- Боковое отклонение точки от центра ворот (по горизонтали, поперёк направления).
function RacePath.Lateral(p: Vector3, gateP: Vector3, gateD: Vector3): number
	local right = Vector3.new(-gateD.Z, 0, gateD.X)
	return math.abs((p - gateP):Dot(right))
end

return RacePath
