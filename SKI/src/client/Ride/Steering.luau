--!strict
-- Steering (v3 logic, moved out of Controller in v4): what the rider asks of the board on the snow — edge target
-- (carve / hockey stop / switch 180), yaw rate (carve + pivot + brake + spin + stop alignment), smoothed edge input
-- and the edge name. `c` = the Controller (state table; see Controller.luau for the fields).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Util = require(script.Parent.Util)

local yaw, safeUnit, flatten, ramp, sgn, lerpRate = Util.yaw, Util.safeUnit, Util.flatten, Util.ramp, Util.sgn, Util.lerpRate
local UP = Util.UP

local Steering = {}

-- Trailing edge (board-right sign) for a board slid along v: the edge that faces away from the motion.
local function trailingOf(boardRight: Vector3, v: Vector3, fallback: number): number
	local w = v:Dot(boardRight)
	if math.abs(w) < 3 then
		return fallback
	end
	return if w > 0 then -1 else 1
end

-- SKI v1: which way the skis swing across for a hockey stop / switch 180 when the stick is centred (yaw toward the
-- right = +): the way they already turn, else the side the rider leans to, else right. Symmetric (no heel side).
function Steering.StopTurn(c: any): number
	if math.abs(c.YawRate) > 0.3 then
		return sgn(c.YawRate)
	elseif math.abs(c.Edge.Theta) > 3 then
		return sgn(c.Edge.Theta * c.Dir)
	end
	return 1
end

-- Switch 180 on the snow (F / Y / SWITCH).
function Steering.StartSpin(c: any)
	if c.Spin > 0 or c.Braking then
		return
	end
	c.Spin = math.pi
	c.SpinSign = if math.abs(c.EdgeIn) > 0.3 then sgn(c.EdgeIn) else Steering.StopTurn(c)
	c.OnEvent("SpinStart", c.SpinSign)
end

-- Edge θ the rider asks for (board frame) and whether it is held (no release floor: spin / brake).
function Steering.EdgeTarget(c: any, boardRight: Vector3): (number, boolean)
	if c.Spin > 0 then
		return trailingOf(boardRight, c.Vel, -c.SpinSign) * Config.SpinEdgeDeg, true
	elseif c.Braking then
		-- the uphill edges after the quarter turn (the way the skis swing: steered or Steering.StopTurn)
		local bs = if c.BrakeSign ~= 0 then c.BrakeSign else Steering.StopTurn(c)
		local after = yaw(c.Nose, c.Up, bs * math.pi / 2):Cross(c.Up)
		local fallback = if after:Dot(c.Vel) < 0 then 1 else -1
		local trail = trailingOf(boardRight, c.Vel, fallback)
		return trail * (Config.BrakeEdgeDeg + Config.BrakeEdgeSteerDeg * math.abs(c.EdgeIn)), true
	end
	-- v4 «езда проще»: at a crawl full input asks for less edge (the low-speed washout was the drop-in killer)
	local slow = Config.LowSpeedEdgeMin + (1 - Config.LowSpeedEdgeMin) * ramp(c.Vel.Magnitude, Config.LowEdgeLo, Config.LowEdgeHi)
	local maxDeg = Config.EdgeMaxDeg * (1 + (Config.TuckTurnMul - 1) * c.Tuck) * slow
	return c.EdgeIn * maxDeg * c.Dir, false
end

-- Yaw rate (rad/s, + = right) from carve / pivot / brake / spin / stop alignment.
function Steering.YawRate(c: any, dt: number, carve: number, fw: number): number
	if c.Spin > 0 then
		local a = math.min(math.rad(Config.SpinRateDeg) * dt, c.Spin)
		c.Spin -= a
		if c.Spin <= 1e-4 then
			c.Spin = 0
			c.Dir = -c.Dir
			c.OnEvent("Switch", c.Dir < 0)
		end
		return c.SpinSign * a / dt
	end
	local speed = c.Vel.Magnitude
	if c.Braking then
		if speed < 2 then
			return 0
		end
		local s = c.BrakeSign
		if s == 0 then
			s = Steering.StopTurn(c)
			c.BrakeSign = s
		end
		-- the nose goes a quarter turn off the motion (board across the slope)
		local want = yaw(safeUnit(c.Vel, c.Heading) * c.Dir, c.Up, s * math.pi / 2)
		local ang = math.atan2(want:Dot(c.Nose:Cross(c.Up)), want:Dot(c.Nose))
		local mx = math.rad(Config.BrakePivotDeg) * dt
		return carve + math.clamp(ang, -mx, mx) / dt
	end
	local back = math.max(0, -c.Balance.Lean)
	local pivot = c.EdgeIn * (math.rad(Config.PivotLowDeg) * (1 - ramp(fw, Config.PivotFadeLo, Config.PivotFadeHi))
		+ math.rad(Config.PivotBackDeg) * back)
	-- stopped across the slope (after a hockey stop): the board swings back into the fall line, nearer end first
	if speed < Config.AlignSpeed and c.BrakeOff > Config.BrakeReleaseHold * 0.5 and not c.Finished then
		local fall = safeUnit(flatten(-UP, c.Up), c.Heading)
		local lead = if fall:Dot(c.Nose) >= 0 then c.Nose else -c.Nose
		local ang = math.atan2(fall:Dot(lead:Cross(c.Up)), fall:Dot(lead))
		local mx = math.rad(Config.AlignRateDeg) * dt
		pivot += math.clamp(ang, -mx, mx) / dt * (1 - math.abs(c.EdgeIn))
	end
	return carve + pivot
end

export type EdgeInput = { edge: number, digital: boolean, sens: number? }

function Steering.SmoothEdgeInput(c: any, inp: EdgeInput, dt: number)
	local x, t = c.EdgeIn, math.clamp(inp.edge, -1, 1)
	if inp.digital then
		-- keys: the edge builds up while held (not a snap), lets go faster
		local rate = (if math.abs(t) > math.abs(x) and t * x >= 0 then Config.KeyEdgeRise else Config.KeyEdgeFall)
			* (inp.sens or 1)
		x += math.clamp(t - x, -rate * dt, rate * dt)
	else
		x += (t - x) * lerpRate(Config.AnalogEdgeFollow, dt)
	end
	c.EdgeIn, c.Steer = x, x
end

function Steering.EdgeName(c: any): string
	local th = c.Edge.Theta
	if math.abs(th) < Config.FlatDeg then
		return "Flat"
	end
	return if th * c.Dir > 0 then "Right" else "Left" -- SKI v1: the side the skis are edged to (of the travel)
end

return Steering
