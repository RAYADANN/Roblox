--!strict
-- CrashCamShots (coder-crashcam): точки съёмки трёх стилей камеры падения — куда встать, куда смотреть, FOV, скорость
-- доводки, высота над снегом. Только расчёт, без состояния; коллизию и сглаживание делает CrashCamera.
local CrashConfig = require(script.Parent:WaitForChild("CrashConfig"))
local C = CrashConfig.Cam
local UP = Vector3.yAxis

local Shots = {}

-- то, что нужно от состояния камеры
type S = { T: number, Fwd: Vector3, Vel: Vector3, Side: number, Style: number }

local function easeInOut(x: number): number
	local t = math.clamp(x, 0, 1)
	return if t < 0.5 then 4 * t * t * t else 1 - (-2 * t + 2) ^ 3 / 2
end

local function easeOut(x: number): number
	local t = math.clamp(x, 0, 1)
	return 1 - (1 - t) ^ 3
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

export type Shot = { Pos: Vector3, Look: Vector3, Fov: number, Follow: number, MinAbove: number }

-- огибающая «удара» камерой: быстрый вход, мягкий выход (0..1)
local function punch(t: number): number
	if t < C.ChasePunchIn then
		return easeOut(t / C.ChasePunchIn)
	end
	return 1 - easeInOut((t - C.ChasePunchIn) / C.ChasePunchOut)
end

local function chaseShot(s: S, focus: Vector3): Shot
	local k = punch(s.T)
	local right = s.Fwd:Cross(UP).Unit
	local dist = C.ChaseDistance * (1 - C.ChasePunchDist * k)
	return {
		Pos = focus - s.Fwd * dist + UP * (C.ChaseHeight * (1 - 0.35 * k)) + right * (s.Side * C.ChaseSideOffset),
		Look = focus + UP * C.ChaseLookUp,
		Fov = C.ChaseFov - C.ChasePunchFov * k,
		Follow = C.ChaseFollow,
		MinAbove = C.ChaseMinAbove,
	}
end

local function orbitPoint(s: S, focus: Vector3, deg: number): Vector3
	local right = s.Fwd:Cross(UP).Unit * s.Side
	local a = math.rad(deg)
	local h = -s.Fwd * math.cos(a) + right * math.sin(a)
	return focus + h * C.ImpactCloseDist + UP * C.ImpactCloseHeight
end

local function impactShot(s: S, focus: Vector3): Shot
	local hold = C.ImpactHold
	if s.T <= hold then
		local u = easeInOut(s.T / hold)
		return {
			Pos = orbitPoint(s, focus, C.ImpactOrbitFrom + (C.ImpactOrbitTo - C.ImpactOrbitFrom) * u),
			Look = focus,
			Fov = C.ImpactCloseFov,
			Follow = C.ImpactCloseFollow,
			MinAbove = C.MinAboveGround,
		}
	end
	local u = easeInOut((s.T - hold) / C.ImpactPullTime)
	local right = s.Fwd:Cross(UP).Unit * s.Side
	local close = orbitPoint(s, focus, C.ImpactOrbitTo)
	local far = focus - s.Fwd * C.ImpactFarDistance + UP * C.ImpactFarHeight + right * C.ImpactFarSide
	return {
		Pos = close:Lerp(far, u),
		Look = focus,
		Fov = C.ImpactCloseFov + (C.ImpactFarFov - C.ImpactCloseFov) * u,
		Follow = C.ImpactCloseFollow + (C.ImpactFollow - C.ImpactCloseFollow) * u,
		MinAbove = C.MinAboveGround + (C.ChaseMinAbove - C.MinAboveGround) * u,
	}
end

local function droneShot(s: S, focus: Vector3, board: BasePart?): Shot
	local center = focus
	local extra = 0
	local b = board
	if b and b.Parent then
		local d = b.Position - focus
		if d.Magnitude < C.DroneBoardMax then
			center = focus + d * C.DroneBoardShare -- доска и тело вместе в кадре
			extra = d.Magnitude * C.DroneBoardZoom
		end
	end
	local speed = flat(s.Vel).Magnitude
	local lead = s.Fwd * math.clamp(speed * C.DroneLeadTime, 0, C.DroneLeadMax)
	local pitch = math.rad(C.DronePitch)
	local dist = C.DroneDistance + extra
	return {
		Pos = center + lead - s.Fwd * (math.cos(pitch) * dist) + UP * (math.sin(pitch) * dist),
		Look = center + lead,
		Fov = C.DroneFov,
		Follow = C.DroneFollow,
		MinAbove = C.ChaseMinAbove,
	}
end

function Shots.For(s: S, focus: Vector3, board: BasePart?): Shot
	return if s.Style == 1 then chaseShot(s, focus) elseif s.Style == 2 then impactShot(s, focus) else droneShot(s, focus)
end

return Shots
