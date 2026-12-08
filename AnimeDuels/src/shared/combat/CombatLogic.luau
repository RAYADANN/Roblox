--!strict
-- Чистая логика боя (GDD §4.1, §4.3-bis). Без Instance и сервисов: одна и та же
-- математика у клиента (предсказание), у сервера (решение) и в Lune-тестах.
-- Векторы — Vector3; в Lune берётся из @lune/roblox.

local V3: any = (Vector3 :: any) or (require :: any)("@lune/roblox").Vector3

local CombatLogic = {}

local UP = V3.new(0, 1, 0)

local function clamp(x: number, lo: number, hi: number): number
	if x < lo then
		return lo
	elseif x > hi then
		return hi
	end
	return x
end

-- Угол между векторами в градусах (0..180). Нулевой вектор → 180 (никогда не «в конусе»).
function CombatLogic.angleDeg(a: Vector3, b: Vector3): number
	local la, lb = a.Magnitude, b.Magnitude
	if la < 1e-6 or lb < 1e-6 then
		return 180
	end
	return math.deg(math.acos(clamp(a:Dot(b) / (la * lb), -1, 1)))
end

-- Окно отбивания. incomingDir — направление ПОЛЁТА пули (стрелок → жертва).
-- Пуля отбивается, если пришла спереди (±angleDeg от взгляда) в первые window с взмаха.
function CombatLogic.isDeflect(
	victimLook: Vector3,
	incomingDir: Vector3,
	sinceSlash: number,
	window: number?,
	angleDeg: number?
): boolean
	local w = window or 0.22
	local maxAngle = angleDeg or 75
	if sinceSlash < 0 or sinceSlash > w then
		return false
	end
	return CombatLogic.angleDeg(victimLook, -incomingDir) <= maxAngle
end

-- Кратчайшее расстояние между отрезками [p1,q1] и [p2,q2].
-- Возвращает (расстояние, s — доля по первому отрезку 0..1).
function CombatLogic.segmentDistance(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3): (number, number)
	local d1 = q1 - p1
	local d2 = q2 - p2
	local r = p1 - p2
	local a = d1:Dot(d1)
	local e = d2:Dot(d2)
	local f = d2:Dot(r)
	local s, t
	if a <= 1e-9 and e <= 1e-9 then
		return (p1 - p2).Magnitude, 0
	end
	if a <= 1e-9 then
		s = 0
		t = clamp(f / e, 0, 1)
	else
		local c = d1:Dot(r)
		if e <= 1e-9 then
			t = 0
			s = clamp(-c / a, 0, 1)
		else
			local b = d1:Dot(d2)
			local denom = a * e - b * b
			s = if denom > 1e-9 then clamp((b * f - c * e) / denom, 0, 1) else 0
			t = (b * s + f) / e
			if t < 0 then
				t = 0
				s = clamp(-c / a, 0, 1)
			elseif t > 1 then
				t = 1
				s = clamp((b - c) / a, 0, 1)
			end
		end
	end
	local c1 = p1 + d1 * s
	local c2 = p2 + d2 * t
	return (c1 - c2).Magnitude, s
end

-- Прощающий хитбокс луча (GDD §4.1): луч засчитан, если проходит в пределах
-- bodyRadius + forgive от оси капсулы тела [bodyA, bodyB].
-- Возвращает (попал, дистанция вдоль луча до ближайшей точки).
function CombatLogic.rayHit(
	origin: Vector3,
	dir: Vector3,
	maxDist: number,
	bodyA: Vector3,
	bodyB: Vector3,
	bodyRadius: number,
	forgive: number?
): (boolean, number)
	if dir.Magnitude < 1e-6 then
		return false, 0
	end
	local unit = dir.Unit
	local finish = origin + unit * maxDist
	local dist, s = CombatLogic.segmentDistance(origin, finish, bodyA, bodyB)
	local hit = dist <= bodyRadius + (forgive or 0.6)
	return hit, s * maxDist
end

-- Ось капсулы тела по позиции корня (HumanoidRootPart).
function CombatLogic.bodyCapsule(rootPos: Vector3, down: number, up: number): (Vector3, Vector3)
	return rootPos - UP * down, rootPos + UP * up
end

-- Шаг полёта брошенного клинка (полунеявный Эйлер, гравитация вниз по Y).
function CombatLogic.throwStep(pos: Vector3, vel: Vector3, dt: number, gravity: number): (Vector3, Vector3)
	local newVel = vel - UP * (gravity * dt)
	local newPos = pos + (vel + newVel) * (0.5 * dt)
	return newPos, newVel
end

function CombatLogic.throwVelocity(dir: Vector3, speed: number): Vector3
	if dir.Magnitude < 1e-6 then
		return V3.new(0, 0, -speed)
	end
	return dir.Unit * speed
end

-- Тап или зажатие: держал дольше tapMaxHold — это заряд броска.
function CombatLogic.isThrowHold(heldTime: number, tapMaxHold: number): boolean
	return heldTime >= tapMaxHold
end

-- Готов ли бросок: заряд набран полностью.
function CombatLogic.chargeReady(heldTime: number, chargeTime: number): boolean
	return heldTime >= chargeTime
end

-- Удар клинком: цель в радиусе range и в конусе coneDeg (полный угол) перед атакующим.
-- Цель вплотную (< 1.5 stud) — засчитываем при любом угле (игра на стороне игрока).
function CombatLogic.slashHits(attackerPos: Vector3, look: Vector3, targetPos: Vector3, range: number, coneDeg: number): boolean
	local delta = targetPos - attackerPos
	local flat = V3.new(delta.X, 0, delta.Z)
	local dist = delta.Magnitude
	if dist > range then
		return false
	end
	if dist < 1.5 then
		return true
	end
	local flatLook = V3.new(look.X, 0, look.Z)
	return CombatLogic.angleDeg(flatLook, flat) <= coneDeg * 0.5
end

-- Отклонение направления на случайный угол в пределах spreadDeg.
-- u, v — случайные числа 0..1 (снаружи Random.new, чтобы функция была чистой).
function CombatLogic.spread(dir: Vector3, spreadDeg: number, u: number, v: number): Vector3
	local unit = dir.Unit
	local helper = if math.abs(unit.Y) > 0.99 then V3.new(1, 0, 0) else UP
	local right = unit:Cross(helper).Unit
	local up2 = right:Cross(unit)
	local a = math.rad(spreadDeg) * math.sqrt(clamp(u, 0, 1))
	local phi = 2 * math.pi * v
	return (unit * math.cos(a) + (right * math.cos(phi) + up2 * math.sin(phi)) * math.sin(a)).Unit
end

-- Рикошет отбитой пули (GDD §4.3-bis): луч от отбившего к стрелку с разбросом.
-- Возвращает (origin, unitDir, distance). Проверку «путь чист» делает сервер рейкастом.
function CombatLogic.ricochet(
	deflectorPos: Vector3,
	shooterPos: Vector3,
	spreadDeg: number,
	u: number,
	v: number
): (Vector3, Vector3, number)
	local delta = shooterPos - deflectorPos
	local dist = delta.Magnitude
	if dist < 1e-6 then
		return deflectorPos, UP, 0
	end
	return deflectorPos, CombatLogic.spread(delta, spreadDeg, u, v), dist
end

-- Готова ли перезарядка: now - last >= cooldown.
function CombatLogic.ready(now: number, lastUse: number?, cooldown: number): boolean
	return lastUse == nil or now - lastUse >= cooldown
end

-- Оставшаяся доля перезарядки 0..1 (1 = только что использовано) — для колец UI.
function CombatLogic.cooldownFraction(now: number, lastUse: number?, cooldown: number): number
	if lastUse == nil or cooldown <= 0 then
		return 0
	end
	return clamp(1 - (now - lastUse) / cooldown, 0, 1)
end

-- Высота прыжка → начальная скорость: v = sqrt(2 g h).
function CombatLogic.jumpVelocity(height: number, gravity: number): number
	return math.sqrt(math.max(0, 2 * gravity * height))
end

return CombatLogic
