--!strict
-- Util: small vector/maths helpers shared by the ride modules (Controller, GroundStep, AirStep, Landing, Grind…).

local Util = {}

Util.UP = Vector3.yAxis

function Util.flatten(v: Vector3, n: Vector3): Vector3
	return v - n * v:Dot(n)
end

function Util.safeUnit(v: Vector3, fallback: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else fallback
end

-- Exponential follow factor for a rate (1/s) over dt.
function Util.lerpRate(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

function Util.ramp(x: number, a: number, b: number): number
	return math.clamp((x - a) / (b - a), 0, 1)
end

function Util.sgn(x: number): number
	return if x >= 0 then 1 else -1
end

-- Rotates v (tangent) about n by a radians toward v × n (its right side).
function Util.yaw(v: Vector3, n: Vector3, a: number): Vector3
	return Util.safeUnit(v * math.cos(a) + v:Cross(n) * math.sin(a), v)
end

-- Signed angle (rad) from a to b about n (+ = toward a × n, the right side). a, b tangent to n.
function Util.angleAbout(a: Vector3, b: Vector3, n: Vector3): number
	return math.atan2(b:Dot(a:Cross(n)), b:Dot(a))
end

-- Moves x toward target by at most step.
function Util.approach(x: number, target: number, step: number): number
	return x + math.clamp(target - x, -step, step)
end

return Util
