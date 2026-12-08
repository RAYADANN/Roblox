--!strict
-- Edge (v3, GDD §4-bis): the snowboard itself — board edge angle θ and the body's inclination φ. Pure model.
-- Signs are in the BOARD frame: + = the board-right edge / leaning toward board-right (board-right = nose × up).
-- The controller converts the player's "right of travel" input with Dir (−1 = riding switch, tail first).
--   * θ (Theta): the edge the rider puts the board on. Follows the target at EdgeRateDeg (toe quicker than heel,
--     switch slower). Releasing never flattens the board faster than the inclined body allows (AngReleaseDeg).
--   * Carve: engaged edge (> EngageDeg) → radius ≈ SidecutRadius·cos θ (toe a bit tighter). The lateral grip the
--     edge can hold = LeanG·tan(θ + AngOutDeg) × grip (board Grip, Ice, Difficulty). Over it → the board skids.
--   * φ (Phi): the body leans toward atan(F/LeanG) (F = lateral snow force), limited by angulation around the edge
--     the rider asks for; follows with inertia (spring BodyStiffness/BodyDamping, max BodyRateDeg).
-- Ways to fall (meters fill over ~0.1–0.5 s, drain when fixed; no dice anywhere):
--   * WASH (crash "washout"): the body leans further in than the force holds it (too much edge at low speed —
--     you fall inside; or the force vanishes under a leaning body — ice, a bump).
--   * CATCH (crash "edge" → EdgeCatchHeel/Toe): (1) the new edge bites while the body still leans the old way
--     (hurried transition at speed), (2) sliding sideways on a too flat / downhill edge (skid chatter grows with
--     speed: hockey stop or a 180 at speed), (3) a bump while flat at speed (Controller adds it).
-- Pre: a predictive warning (0..0.7) that rises the moment the rider commits to a risky move — readable 0.3–0.5 s
-- before the meter can finish (Danger attribute, pose, sound).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local Edge = {}
Edge.__index = Edge

export type Edge = typeof(setmetatable(
	{} :: {
		Theta: number, -- board edge angle, ° (+ = board-right edge down)
		Phi: number, -- body inclination, ° (+ = toward board-right)
		PhiVel: number,
		Force: number, -- smoothed lateral snow force, studs/s² (+ = toward board-right)
		Need: number, -- ° inclination that force needs (atan(F/LeanG))
		Target: number, -- ° edge the rider asks for now
		Catch: number, -- 0..1
		Wash: number, -- 0..1
		CatchSide: number, -- board-right sign of the edge that would catch
		Pre: number, -- 0..0.7 predictive warning
		Grip: number, -- board Grip stat
	},
	Edge
))

local function ramp(x: number, a: number, b: number): number
	return math.clamp((x - a) / (b - a), 0, 1)
end

local function sgn(x: number): number
	return if x >= 0 then 1 else -1
end

function Edge.new(grip: number): Edge
	return setmetatable({
		Theta = 0, Phi = 0, PhiVel = 0, Force = 0, Need = 0, Target = 0,
		Catch = 0, Wash = 0, CatchSide = 1, Pre = 0, Grip = math.max(grip, 0.1),
	}, Edge)
end

-- 0..1 how much the edge bites (flat base below EngageDeg).
function Edge.Engage(theta: number): number
	local t = ramp(math.abs(theta), Config.EngageDeg, Config.EngageFullDeg)
	return t * t * (3 - 2 * t)
end

-- Lateral grip (studs/s²) the board holds at edge θ. mul: brake / spin / ice multipliers.
function Edge.Capacity(self: Edge, theta: number, mul: number): number
	local eng = Edge.Engage(theta)
	local incl = math.rad(math.min(math.abs(theta) + Config.AngOutDeg, Config.IncMaxDeg))
	local cap = Config.LeanG * math.tan(incl) * Config.EdgeGripMul * self.Grip * Config.Diff("EdgeGrip") * mul
	return eng * cap + (1 - eng) * Config.BaseLatGrip
end

-- Carve curvature (1/studs) of the edge θ; toe = tighter.
function Edge.Curvature(theta: number, toe: boolean): number
	local r = Config.SidecutRadius * math.cos(math.rad(math.min(math.abs(theta), 85)))
	if toe then
		r *= Config.ToeRadiusMul
	end
	return Edge.Engage(theta) / math.max(r, 1)
end

function Edge.Danger(self: Edge): number
	return math.max(self.Catch, self.Wash, self.Pre)
end

-- θ toward the target. rateMul: toe/heel/switch. hold = no release floor (spin, brake).
function Edge.MoveEdge(self: Edge, dt: number, target: number, rateMul: number, hold: boolean)
	self.Target = target
	local step = Config.EdgeRateDeg * rateMul * dt
	self.Theta += math.clamp(target - self.Theta, -step, step)
	-- releasing (target flat or on the same side): the inclined body still holds the board on its edge
	if not hold and target * self.Phi >= 0 and math.abs(self.Phi) > Config.AngReleaseDeg then
		local floor = math.abs(self.Phi) - Config.AngReleaseDeg
		if self.Phi > 0 and self.Theta < floor then
			self.Theta = floor
		elseif self.Phi < 0 and self.Theta > -floor then
			self.Theta = -floor
		end
	end
end

-- Kicks the board edge (bumps, landings). Sign chosen by the caller.
function Edge.Kick(self: Edge, deg: number)
	self.Theta += deg
end

function Edge.AddCatch(self: Edge, amount: number, side: number)
	if amount > 0 then
		self.Catch = math.max(self.Catch, 0) + amount
		self.CatchSide = side
	end
end

-- Body inclination step. force = lateral snow force this frame (board-right +). toe = the target edge is the toe.
-- free = spin/brake: the body balances the force around the actual edge.
function Edge.BodyStep(self: Edge, dt: number, force: number, toe: boolean, free: boolean)
	self.Force += (force - self.Force) * (1 - math.exp(-Config.ForceFollow * dt))
	self.Need = math.deg(math.atan(self.Force / Config.LeanG))
	local ref = if free then self.Theta else self.Target
	local angIn = if toe then Config.AngInToe else Config.AngInHeel
	local lo, hi
	if ref >= 0 then
		lo, hi = ref - angIn, ref + Config.AngOutDeg
	else
		lo, hi = ref - Config.AngOutDeg, ref + angIn
	end
	local want = math.clamp(self.Need, lo, hi)
	local releasing = not free and self.Target * self.Theta >= 0 and math.abs(self.Target) < math.abs(self.Theta) - 1
	if releasing then
		want = self.Target -- the rider stands up; the board follows (MoveEdge floor)
	end
	local acc = Config.BodyStiffness * (want - self.Phi) - Config.BodyDamping * self.PhiVel
	self.PhiVel = math.clamp(self.PhiVel + acc * dt, -Config.BodyRateDeg, Config.BodyRateDeg)
	self.Phi += self.PhiVel * dt
end

export type MeterCtx = {
	speed: number,
	skid: number, -- |sin| of the slip angle (0 = clean, 1 = fully sideways)
	slideSide: number, -- board-right sign of the direction the board slides sideways
	switch: boolean,
	free: boolean, -- spin / brake (no transition logic)
}

-- Fills/drains the meters. Returns "edge" / "washout" / nil.
function Edge.Meters(self: Edge, dt: number, c: MeterCtx): string?
	local tolMul = if c.switch then Config.SwitchTolMul else 1
	local catchTol = Config.Diff("EdgeCatch") * tolMul
	local rec = Config.MeterRecover * dt
	local pre = 0
	-- WASH: leaning further in than the force supports (not while deliberately crossing to the other edge)
	local crossing = not c.free and self.Target * self.Phi < 0
	local ex = -1
	if math.abs(self.Phi) > 3 and not crossing then
		local slow = 1 - ramp(c.speed, Config.TolSlowLo, Config.TolSlowHi)
		local tol = (Config.TolInDeg + Config.TolInSlowDeg * slow) * tolMul
		ex = math.abs(self.Phi) - self.Need * sgn(self.Phi) - tol
	end
	if ex > 0 then
		self.Wash += dt * Config.WashRate * (ex / Config.CatchRefDeg + Config.MeterBias)
	else
		self.Wash = math.max(0, self.Wash - rec)
	end
	local fill, side = 0, self.CatchSide
	-- CATCH (2): sideways slide on a flat / downhill edge; chatter grows with speed
	if c.skid >= Config.SkidFrom * 0.7 then
		local trail = -c.slideSide
		local chatter = Config.ChatterDegPer10 * math.max(0, c.speed - Config.ChatterFrom) / 10 * math.min(1, c.skid / 0.7)
		local margin = self.Theta * trail - chatter / catchTol
		if c.skid >= Config.SkidFrom and margin < 0 then
			fill = Config.CatchRate * (-margin / Config.CatchRefDeg + Config.MeterBias)
			side = c.slideSide
		end
		if margin < 6 and chatter > 0 then
			pre = math.max(pre, Config.PreDangerMax * math.clamp((6 - margin) / 12, 0, 1))
		end
	end
	-- CATCH (1): the new edge bites while the body still leans the old way
	local sf = ramp(c.speed, Config.CrossSpeedLo, Config.CrossSpeedHi)
	if self.Theta * self.Phi < 0 and math.abs(self.Theta) > Config.EngageFullDeg / 2 and sf > 0 then
		local mis = math.abs(self.Theta) + math.abs(self.Phi) - Config.CrossTolDeg * catchTol
		if mis > 0 then
			local f = Config.CatchRate * (mis / Config.CatchRefDeg + Config.MeterBias) * sf
			if f > fill then
				fill, side = f, sgn(self.Theta)
			end
		end
	end
	if crossing and math.abs(self.Target) > Config.FlatDeg and sf > 0 then
		pre = math.max(pre, Config.PreDangerMax * sf * math.clamp((math.abs(self.Phi) - 5) / 25, 0, 1))
	end
	if fill > 0 then
		self.Catch += fill * dt
		self.CatchSide = side
	else
		self.Catch = math.max(0, self.Catch - rec)
	end
	self.Pre += (pre - self.Pre) * (1 - math.exp(-12 * dt))
	if self.Catch >= 1 then
		return "edge"
	elseif self.Wash >= 1 then
		return "washout"
	end
	return nil
end

-- Air: the edge follows the input weakly (a crooked landing is judged at touch-down); body balances over the board.
function Edge.AirStep(self: Edge, dt: number, target: number)
	self:MoveEdge(dt, target, 0.5, true) -- v4: the board levels in the air (A/D spin now)
	self:BodyStep(dt, 0, false, true)
	self.Catch = math.max(0, self.Catch - Config.MeterRecover * dt)
	self.Wash = math.max(0, self.Wash - Config.MeterRecover * dt)
	self.Pre += (0 - self.Pre) * (1 - math.exp(-12 * dt))
end

return Edge
