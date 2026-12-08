--!strict
-- Balance (GDD §4.1, v2 Daniil 23:32): the fore/aft axis Lean −1..+1 (+ = toward the nose). Pure model.
-- v2 = "heavy but honest": an inverted pendulum. acc = input push − self-return spring + TOPPLE·lean (gravity
-- pulls a leaning body further over; grows with speed, stronger toward the tail) + speed-scaled smooth noise
-- (bigger in yellow and when the nose is down) − turn load. At a crawl the spring wins (you stand by yourself);
-- at speed the topple wins (nothing holds you but your hands). Kicks (bumps, boosters, landings) are
-- deterministic: same lean + same speed → same kick, no dice. The noise is a fixed smooth curve (fixed seed).
-- Zones: green |Lean| ≤ green half (× board Stability × difficulty), yellow ≤ YellowHalf, red beyond → crash
-- after RedHoldTime, or at once past LeanHardLimit. Air: input only (balance is judged at the landing).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

export type Zone = "Green" | "Yellow" | "Red"

export type StepCtx = {
	input: number, -- player lean input (keys/pad scaled by tilt sensitivity, up to ±1.5)
	speed: number,
	steer: number, -- −1..1 effective steer (carving loads the tail)
	tuck: number, -- 0..1 blend
	airborne: boolean,
	ice: boolean,
	time: number, -- run time (start grace)
}

local Balance = {}
Balance.__index = Balance

export type Balance = typeof(setmetatable(
	{} :: {
		Lean: number,
		LeanVel: number,
		RedTime: number,
		Stability: number,
		Zone: Zone,
		_t: number,
	},
	Balance
))

function Balance.new(stability: number): Balance
	return setmetatable({
		Lean = 0,
		LeanVel = 0,
		RedTime = 0,
		Stability = math.max(stability, 0.1),
		Zone = "Green" :: Zone,
		_t = 0,
	}, Balance)
end

-- Half-width of the green zone for this board. Kept below the yellow edge so yellow never vanishes.
function Balance.GreenHalf(self: Balance): number
	return math.min(Config.GreenHalf * self.Stability * Config.Diff("Green"), Config.YellowHalf - 0.05)
end

-- (speed / ref)^exp, capped, × difficulty: slow = you almost stand by yourself, fast = you must catch it.
function Balance.Disturb(speed: number, tuck: number): number
	local d = math.min((math.max(speed, 0) / Config.DisturbRefSpeed) ^ Config.DisturbExp, Config.DisturbMax)
	return d * (1 + (Config.TuckDisturbMul - 1) * tuck) * Config.Diff("Disturb")
end

local function ramp(speed: number, lo: number, hi: number): number
	return math.clamp((speed - lo) / (hi - lo), 0, 1)
end

local function selfReturn(speed: number): number
	local u = ramp(speed, Config.SelfReturnLowSpeed, Config.SelfReturnHighSpeed)
	return (Config.SelfReturnLow + (Config.SelfReturnHigh - Config.SelfReturnLow) * u) * Config.Diff("SelfReturn")
end

-- Pendulum pull away from centre (1/s²). Tail side is heavier: on speed the tail overloads easily.
local function topple(speed: number, lean: number): number
	local t = Config.Topple * ramp(speed, Config.ToppleSpeedLow, Config.ToppleSpeedHigh) * Config.Diff("Topple")
	return t * (if lean < 0 then Config.ToppleBackMul else 1)
end

-- Impulse on the lean velocity (boosters, landings). Callers scale it by Disturb().
function Balance.Kick(self: Balance, amount: number)
	self.LeanVel += amount
end

-- Bump: the board stops for an instant and the body flies on → a push back… unless the nose is already down,
-- then the bump digs it in and throws you further forward. Deterministic.
function Balance.BumpKick(self: Balance, disturb: number)
	self.LeanVel += (-Config.BumpKick + Config.BumpLeanGain * self.Lean) * disturb
end

function Balance.ZoneOf(self: Balance, lean: number): Zone
	local a = math.abs(lean)
	if a <= self:GreenHalf() then
		return "Green"
	elseif a <= Config.YellowHalf then
		return "Yellow"
	end
	return "Red"
end

-- 0 at the green edge … 1 at the red edge (drives shake, creak, arm flailing).
function Balance.YellowLevel(self: Balance): number
	local g = self:GreenHalf()
	return math.clamp((math.abs(self.Lean) - g) / (Config.YellowHalf - g), 0, 1)
end

-- 0..1 "about to go": yellow level² up to 0.7, then red time to 1.
function Balance.Danger(self: Balance): number
	if self.Zone == "Red" then
		return 0.7 + 0.3 * math.clamp(self.RedTime / Config.RedHoldTime, 0, 1)
	end
	local y = self:YellowLevel()
	return 0.7 * y * y
end

-- Returns true when the rider loses it (crash "balance").
function Balance.Step(self: Balance, dt: number, ctx: StepCtx): boolean
	self._t += dt
	local lean = self.Lean
	-- the input push fades past InputSoftLimit in its own direction: holding W parks the body near the green
	-- edge at a crawl, but at speed the topple outgrows it → holding W too long = over the nose
	local push = ctx.input * Config.InputAccel
	if ctx.input * lean > 0 then
		push *= 1 - Config.InputSoftCut * math.clamp(math.abs(lean) / Config.InputSoftLimit, 0, 1)
	end
	local acc
	if ctx.airborne then
		-- v4: in the air / on a rail W/S flip, they don't lean: the lean drifts back to the centre for the landing
		acc = push * Config.AirInputMul - Config.AirLeanReturn * lean
	else
		local grace = Config.StartGraceMul + (1 - Config.StartGraceMul) * math.clamp(ctx.time / Config.StartGraceTime, 0, 1)
		local d = Balance.Disturb(ctx.speed, ctx.tuck) * grace
		local wobble = (Config.BaseWobble + (ctx.ice and Config.IceWobble or 0))
			* (1 + Config.YellowWobble * self:YellowLevel())
			* (1 + Config.NoseDownWobble * math.max(lean, 0))
		local noise = math.noise(self._t * Config.WobbleFreq, Config.WobbleSeed) * 2 -- smooth −1..1, fixed curve
		acc = push
			- selfReturn(ctx.speed) * self.Stability * lean
			+ topple(ctx.speed, lean) * lean * grace
			+ noise * wobble * d
			- Config.TurnLeanPush * ctx.steer * ctx.steer * d
	end
	self.LeanVel += acc * dt
	self.LeanVel *= math.exp(-Config.Damping * dt)
	self.Lean = math.clamp(lean + self.LeanVel * dt, -Config.LeanClamp, Config.LeanClamp)
	if math.abs(self.Lean) >= Config.LeanClamp then
		self.LeanVel = 0
	end

	self.Zone = self:ZoneOf(self.Lean)
	if ctx.airborne then
		self.RedTime = 0 -- judged at the landing
		return false
	end
	if self.Zone == "Red" then
		self.RedTime += dt
	else
		self.RedTime = 0
	end
	return self.RedTime > Config.RedHoldTime or math.abs(self.Lean) > Config.LeanHardLimit
end

-- Landing judgement: true = the lean alone is enough to crash (nose or tail first into the snow).
function Balance.LandCrash(self: Balance): boolean
	return math.abs(self.Lean) > Config.LandLeanCrash
end

return Balance
