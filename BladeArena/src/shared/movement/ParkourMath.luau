--!strict
-- Чистая математика паркура (без game API) — тестируется в Lune (tests/ParkourMath.test.luau).

local ParkourMath = {}

function ParkourMath.approach(current: number, target: number, maxDelta: number): number
	if current < target then
		return math.min(current + maxDelta, target)
	end
	return math.max(current - maxDelta, target)
end

-- Скорость отрыва для прыжка на высоту h при гравитации g.
function ParkourMath.jumpVelocity(height: number, gravity: number): number
	return math.sqrt(2 * math.max(gravity, 0) * math.max(height, 0))
end

-- Скорость слайда за шаг: трение + составляющая гравитации вдоль склона.
-- slopeSin > 0 — едем вниз по склону (разгон), < 0 — вверх (торможение).
function ParkourMath.slideSpeed(speed: number, dt: number, friction: number, slopeSin: number, slopeAccel: number, gravity: number, maxSpeed: number): number
	local accel = -friction + slopeSin * gravity * slopeAccel
	return math.clamp(speed + accel * dt, 0, maxSpeed)
end

-- Буст при входе в слайд: только если прошёл кулдаун буста.
function ParkourMath.slideEntrySpeed(speed: number, boost: number, boostReady: boolean, maxSpeed: number): number
	local s = if boostReady then speed + boost else speed
	return math.min(s, maxSpeed)
end

-- Угол (град) между горизонтальной скоростью и плоскостью стены.
-- intoWallDot = dot(направление скорости, -нормаль стены), 0 = вдоль стены, 1 = в лоб.
function ParkourMath.approachAngleDeg(intoWallDot: number): number
	return math.deg(math.asin(math.clamp(intoWallDot, -1, 1)))
end

export type ObstacleKind = "Vault" | "Climb" | "None"

export type ObstacleRules = {
	vaultMin: number,
	vaultMax: number,
	vaultMaxDepth: number,
	climbMax: number,
	climbMin: number?, -- ниже — не подъём (низкий уступ/цоколь берётся прыжком или ступенькой)
}

-- Что делать с препятствием высотой height (от ног) и толщиной depth (studs вдоль движения;
-- math.huge — уступ/платформа, за ним нет пола на уровне ног).
function ParkourMath.classifyObstacle(height: number, depth: number, rules: ObstacleRules): ObstacleKind
	if height < rules.vaultMin then
		return "None"
	end
	if height <= rules.vaultMax and depth <= rules.vaultMaxDepth then
		return "Vault"
	end
	if height <= rules.climbMax and height >= (rules.climbMin or 0) then
		return "Climb"
	end
	return "None"
end

-- Длительность перелаза/подъёма: короче на скорости / на низком уступе, но не меньше minDuration.
function ParkourMath.scaledDuration(base: number, minDuration: number, ratio: number): number
	return math.max(minDuration, base * math.clamp(ratio, 0, 1.5))
end

-- Квадратичная кривая Безье (по одной оси).
function ParkourMath.bezier(a: number, control: number, b: number, t: number): number
	local u = 1 - t
	return u * u * a + 2 * u * t * control + t * t * b
end

-- Контрольная точка, при которой вершина квадратичной кривой (t = 0,5) проходит через apex.
function ParkourMath.controlForApex(a: number, apex: number, b: number): number
	return 2 * apex - 0.5 * (a + b)
end

function ParkourMath.easeInOutSine(t: number): number
	return -(math.cos(math.pi * math.clamp(t, 0, 1)) - 1) / 2
end

function ParkourMath.easeOutCubic(t: number): number
	local u = 1 - math.clamp(t, 0, 1)
	return 1 - u * u * u
end

function ParkourMath.easeOutQuad(t: number): number
	local u = 1 - math.clamp(t, 0, 1)
	return 1 - u * u
end

-- Таймер окна (coyote / буфер): true, если событие было не раньше window секунд назад.
function ParkourMath.within(now: number, eventTime: number, window: number): boolean
	return now - eventTime <= window
end

-- Квантование для атрибута Speed (меньше репликаций / событий Changed).
function ParkourMath.quantize(value: number, step: number): number
	if step <= 0 then
		return value
	end
	return math.floor(value / step + 0.5) * step
end

return ParkourMath
