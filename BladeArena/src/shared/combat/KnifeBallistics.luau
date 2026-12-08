--!strict
-- Траектория ножа и геометрия попадания. Одна формула для клиента и сервера,
-- чтобы предсказанный нож летел ровно туда же, где его считает сервер.

local CombatConfig = require(script.Parent.Parent.config.CombatConfig)

local RunService = game:GetService("RunService")

local KnifeBallistics = {}

local DOWN = Vector3.new(0, -1, 0)

-- Скорость полёта (gameplay_v2): один параметр CombatConfig.KnifeSpeed. Только в Studio — множитель для быстрого
-- теста «почти хитскан»: workspace-атрибут CombatConfig.KnifeSpeedTest.Attribute (1..MaxMul), ставить на СЕРВЕРЕ
-- (реплицируется клиентам, сервер и клиент летят одинаково). В игре атрибут игнорируется.
local speed = CombatConfig.KnifeSpeed

local function readTestMul(): number
	local v = workspace:GetAttribute(CombatConfig.KnifeSpeedTest.Attribute)
	if type(v) ~= "number" or v ~= v then
		return 1
	end
	return math.clamp(v, 1, CombatConfig.KnifeSpeedTest.MaxMul)
end

if RunService:IsStudio() then
	speed = CombatConfig.KnifeSpeed * readTestMul()
	workspace:GetAttributeChangedSignal(CombatConfig.KnifeSpeedTest.Attribute):Connect(function()
		speed = CombatConfig.KnifeSpeed * readTestMul()
		print(`[Combat] knife speed {speed} studs/s (test ×{readTestMul()})`)
	end)
end

-- Текущая скорость ножа, studs/s. Все (полёт, сервер, боты) берут скорость только отсюда.
function KnifeBallistics.speed(): number
	return speed
end

-- Позиция острия через tau секунд полёта.
function KnifeBallistics.position(origin: Vector3, direction: Vector3, tau: number): Vector3
	local g = CombatConfig.KnifeGravity
	return origin + direction * (speed * tau) + DOWN * (0.5 * g * tau * tau)
end

-- Направление полёта (касательная) через tau секунд.
function KnifeBallistics.velocity(direction: Vector3, tau: number): Vector3
	return direction * speed + DOWN * (CombatConfig.KnifeGravity * tau)
end

function KnifeBallistics.lifetime(): number
	return CombatConfig.MaxRange / speed
end

-- Проверка входных векторов (NaN/inf/ноль) — данные от клиента.
function KnifeBallistics.isFiniteVector(v: Vector3): boolean
	local s = v.X + v.Y + v.Z
	return s == s and s ~= math.huge and s ~= -math.huge
end

-- Луч (origin + segment * t, t ∈ [0,1]) против ориентированного бокса.
-- Возвращает долю t входа или nil. pad расширяет бокс (прощаем игроку).
function KnifeBallistics.segmentVsBox(
	origin: Vector3,
	segment: Vector3,
	boxCFrame: CFrame,
	boxSize: Vector3,
	pad: number
): number?
	local o = boxCFrame:PointToObjectSpace(origin)
	local d = boxCFrame:VectorToObjectSpace(segment)
	local half = boxSize * 0.5 + Vector3.new(pad, pad, pad)
	local tMin, tMax = 0, 1
	for axis = 1, 3 do
		local oa = if axis == 1 then o.X elseif axis == 2 then o.Y else o.Z
		local da = if axis == 1 then d.X elseif axis == 2 then d.Y else d.Z
		local ha = if axis == 1 then half.X elseif axis == 2 then half.Y else half.Z
		if math.abs(da) < 1e-9 then
			if oa < -ha or oa > ha then
				return nil
			end
		else
			local t1 = (-ha - oa) / da
			local t2 = (ha - oa) / da
			if t1 > t2 then
				t1, t2 = t2, t1
			end
			tMin = math.max(tMin, t1)
			tMax = math.min(tMax, t2)
			if tMin > tMax then
				return nil
			end
		end
	end
	return tMin
end

-- Расстояние от точки до отрезка (грубая отсечка по персонажам).
function KnifeBallistics.distanceToSegment(point: Vector3, a: Vector3, b: Vector3): number
	local ab = b - a
	local lenSq = ab:Dot(ab)
	if lenSq < 1e-9 then
		return (point - a).Magnitude
	end
	local t = math.clamp((point - a):Dot(ab) / lenSq, 0, 1)
	return (point - (a + ab * t)).Magnitude
end

-- Случайное отклонение направления в конусе angleDeg (равномерно по диску).
function KnifeBallistics.applySpread(direction: Vector3, angleDeg: number, rng: Random): Vector3
	if angleDeg <= 0 then
		return direction
	end
	local up = if math.abs(direction.Y) > 0.999 then Vector3.xAxis else Vector3.yAxis
	local frame = CFrame.lookAt(Vector3.zero, direction, up)
	local r = math.rad(angleDeg) * math.sqrt(rng:NextNumber())
	local theta = rng:NextNumber() * math.pi * 2
	local rotated = frame * CFrame.Angles(r * math.sin(theta), r * math.cos(theta), 0)
	return rotated.LookVector
end

-- Поворачивает from к to не более чем на maxDeg (magnetism / aim assist).
function KnifeBallistics.rotateToward(from: Vector3, to: Vector3, maxDeg: number): Vector3
	local cos = math.clamp(from:Dot(to), -1, 1)
	local angle = math.acos(cos)
	local maxRad = math.rad(maxDeg)
	if angle <= maxRad or angle < 1e-6 then
		return to
	end
	local axis = from:Cross(to)
	if axis.Magnitude < 1e-6 then
		return from
	end
	return (CFrame.fromAxisAngle(axis.Unit, maxRad) * from).Unit
end

return KnifeBallistics
