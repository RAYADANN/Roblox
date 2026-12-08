--!strict
-- Edge (v2, Daniil 23:32): the second balance axis — sideways lean onto the board edge (кант).
-- Real carving needs the body inclined by Need = atan(v·ω / g) (v = speed, ω = yaw rate, g = workspace gravity).
-- The player only asks for a turn (steer); the body follows that need on its own, with inertia: a first-order
-- follow (EdgeFollow) capped at EdgeRateDeg °/s. Two ways to lose it, both deterministic (same input → same fall):
--   * CATCH an edge: the body still leans one way while the turn already demands the other (steer flipped faster
--     than the body can roll over). Mismatch past EdgeCatchDeg fills the Catch meter → 1 = crash "edge", thrown
--     hard to the side it was leaning (tumbles over the board).
--   * WASHOUT: the turn asks for more sideways grip than the edge holds (EdgeGripAccel × board Grip, × IceGripMul
--     on Ice, less when the body isn't leaned in yet). Fills the Wash meter → 1 = crash "washout", the board slides
--     out and the rider drops on the inside hip.
-- Meters fill over ~0.3–0.7 s and drain when the player eases off: that window is the readable warning (body,
-- shake, creak, HUD zone). Sign convention: Phi > 0 = leaning to the right (toe side for the regular stance).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local Edge = {}
Edge.__index = Edge

export type Edge = typeof(setmetatable(
	{} :: {
		Phi: number, -- actual body/board inclination, degrees (+ = right)
		Need: number, -- inclination the current turn needs, degrees
		Catch: number, -- 0..1 meter
		Wash: number, -- 0..1 meter
		Grip: number, -- board Grip stat
	},
	Edge
))

function Edge.new(grip: number): Edge
	return setmetatable({ Phi = 0, Need = 0, Catch = 0, Wash = 0, Grip = math.max(grip, 0.1) }, Edge)
end

local function gravity(): number
	return math.max(workspace.Gravity, 1)
end

-- Lateral grip the edge can hold now (studs/s²). frac = how far the body is already leaned into the turn.
function Edge.Capacity(self: Edge, ice: boolean, frac: number): number
	local cap = Config.EdgeGripAccel * self.Grip * Config.Diff("EdgeGrip")
	if ice then
		cap *= Config.IceGripMul
	end
	return cap * (Config.EdgeUnleanedGrip + (1 - Config.EdgeUnleanedGrip) * frac)
end

-- 0..1: how close to losing the edge (drives warnings; max of both meters).
function Edge.Danger(self: Edge): number
	return math.max(self.Catch, self.Wash)
end

-- Pushes the body off its line by `deg` (bumps, boosters, landings). Sign chosen by the caller.
function Edge.Kick(self: Edge, deg: number)
	self.Phi += deg
end

-- Adds to the catch meter directly (crooked landing).
function Edge.AddCatch(self: Edge, amount: number)
	self.Catch = math.max(self.Catch, 0) + amount
end

-- One ground step. yawRate rad/s (signed, + = right), speed studs/s. Returns "edge" / "washout" / nil.
function Edge.Step(self: Edge, dt: number, speed: number, yawRate: number, ice: boolean): string?
	local accel = speed * yawRate -- centripetal demand, studs/s²
	self.Need = math.deg(math.atan(accel / gravity()))
	-- body rolls toward the need with inertia: smooth follow, but never faster than EdgeRateDeg
	local step = (self.Need - self.Phi) * (1 - math.exp(-Config.EdgeFollow * dt))
	local maxStep = Config.EdgeRateDeg * dt
	self.Phi += math.clamp(step, -maxStep, maxStep)

	local recover = Config.EdgeRecover * dt
	-- catch: leaning against the demanded turn (wrong edge)
	local wrong = self.Phi * self.Need < 0 and math.abs(self.Phi) > Config.EdgeWrongMinDeg
	local mismatch = if wrong then math.abs(self.Phi) + math.abs(self.Need) else 0
	local thr = Config.EdgeCatchDeg * Config.Diff("EdgeCatch")
	if mismatch > thr then
		self.Catch += dt * Config.EdgeCatchRate * (mismatch / thr - 1 + Config.EdgeMeterBias)
	else
		self.Catch = math.max(0, self.Catch - recover)
	end
	-- washout: more sideways demand than the edge holds
	local frac = if self.Phi * self.Need >= 0 then math.clamp(math.abs(self.Phi) / math.max(math.abs(self.Need), 1), 0, 1) else 0
	local over = math.abs(accel) / self:Capacity(ice, frac) - 1
	if over > 0 then
		self.Wash += dt * Config.EdgeWashRate * (over + Config.EdgeMeterBias)
	else
		self.Wash = math.max(0, self.Wash - recover)
	end
	if self.Catch >= 1 then
		return "edge"
	elseif self.Wash >= 1 then
		return "washout"
	end
	return nil
end

-- In the air the turn needs nothing; steer still tips the body (AirEdgeDeg) — a crooked landing is judged later.
function Edge.AirStep(self: Edge, dt: number, steer: number)
	self.Need = 0
	local target = steer * Config.AirEdgeDeg
	local step = (target - self.Phi) * (1 - math.exp(-Config.EdgeFollow * 0.5 * dt))
	self.Phi += math.clamp(step, -Config.EdgeRateDeg * dt, Config.EdgeRateDeg * dt)
	self.Catch = math.max(0, self.Catch - Config.EdgeRecover * dt)
	self.Wash = math.max(0, self.Wash - Config.EdgeRecover * dt)
end

return Edge
