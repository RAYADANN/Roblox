--!strict
-- Balance (GDD §4.1): one axis Lean −1..+1 (+ = toward the nose). Pure model — no instances, no input reading.
-- acc = input push − self-return spring + speed-scaled noise/turn load; kicks add lean velocity.
-- Green |Lean| ≤ green half (× board Stability), yellow ≤ YellowHalf, red beyond → crash after RedHoldTime,
-- or at once past LeanHardLimit. In the air the balance "freezes": no noise, no spring, input only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

export type Zone = "Green" | "Yellow" | "Red"

export type StepCtx = {
	input: number, -- −1..1 player lean input
	speed: number,
	steer: number, -- −1..1 effective steer (carving loads the tail)
	tuck: number, -- 0..1 blend
	airborne: boolean,
	ice: boolean,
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
		_seed: number,
		_rng: Random,
	},
	Balance
))

function Balance.new(stability: number): Balance
	local rng = Random.new()
	return setmetatable({
		Lean = 0,
		LeanVel = 0,
		RedTime = 0,
		Stability = math.max(stability, 0.1),
		Zone = "Green" :: Zone,
		_t = 0,
		_seed = rng:NextNumber(0, 1000),
		_rng = rng,
	}, Balance)
end

-- Half-width of the green zone for this board. Kept below the yellow edge so yellow never vanishes.
function Balance.GreenHalf(self: Balance): number
	return math.min(Config.GreenHalf * self.Stability, Config.YellowHalf - 0.05)
end

-- (speed / 40)^1.2, capped: slow = you almost stand by yourself, fast = you must catch it.
function Balance.Disturb(speed: number, tuck: number): number
	local d = math.min((math.max(speed, 0) / Config.DisturbRefSpeed) ^ Config.DisturbExp, Config.DisturbMax)
	return d * (1 + (Config.TuckDisturbMul - 1) * tuck)
end

local function selfReturn(speed: number): number
	local u = math.clamp(
		(speed - Config.SelfReturnLowSpeed) / (Config.SelfReturnHighSpeed - Config.SelfReturnLowSpeed),
		0,
		1
	)
	return Config.SelfReturnLow + (Config.SelfReturnHigh - Config.SelfReturnLow) * u
end

-- Impulse on the lean velocity (bumps, boosters, landings). Scaled by speed by the caller via Disturb().
function Balance.Kick(self: Balance, amount: number)
	self.LeanVel += amount
end

-- Random-sign bump kick: mostly backward (the board is stopped, the body flies on… or the nose dips).
function Balance.BumpKick(self: Balance, disturb: number)
	local sign = self._rng:NextNumber() < Config.BumpBackChance and -1 or 1
	self.LeanVel += sign * Config.BumpKick * disturb * self._rng:NextNumber(0.6, 1.4)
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

-- Returns true when the rider loses it (crash "balance").
function Balance.Step(self: Balance, dt: number, ctx: StepCtx): boolean
	self._t += dt
	local lean = self.Lean
	-- input push softens as the lean already goes its way (holding W ≠ instant crash, but it does drift)
	local push = ctx.input * Config.InputAccel
	if ctx.input * lean > 0 then
		push *= 1 - 0.7 * math.clamp(math.abs(lean) / Config.InputSoftLimit, 0, 1)
	end
	local acc
	if ctx.airborne then
		acc = push * Config.AirInputMul
	else
		local d = Balance.Disturb(ctx.speed, ctx.tuck)
		local wobble = Config.BaseWobble + (ctx.ice and Config.IceWobble or 0)
		local noise = math.noise(self._t * Config.WobbleFreq, self._seed) * 2 -- smooth −1..1
		acc = push
			- selfReturn(ctx.speed) * self.Stability * lean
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

-- Landing judgement: true = the lean alone is enough to crash.
function Balance.LandCrash(self: Balance): boolean
	return math.abs(self.Lean) > Config.LeanHardLimit
end

return Balance
