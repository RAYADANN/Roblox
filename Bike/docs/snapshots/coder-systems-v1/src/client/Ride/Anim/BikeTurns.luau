--!strict
-- Anim.BikeTurns (coder-ride v2, GDD §4.5): the WHOLE turns of the bicycle that a key-pose cross-fade would play
-- backwards (360 → 0 passes through 180): the frame whipping round the steer axis (Tailwhip, Double Tailwhip), the
-- bars spinning (Barspin, Double Barspin), the bike looping round the rider (Bike Flip), plus the wheelie pitch of the
-- Manual. Each turn is a segment From → To (degrees, multiples of 360) eased over its time; a finished whole turn
-- folds back to 0 (the same angle). A trick let go mid-turn still finishes the turn (the catch), on the ground 4×
-- faster. Hands leave the bars while they spin, feet leave the pedals while the frame whips.
-- Writes channels BWhip / BarSpin / BFlip / BFlipR / BManual and raises LOff / ROff / LFree / RFree of the pose.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trick = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))
local Manual = require(script.Parent.Parent.Manual)

local BikeTurns = {}

type Seg = { X: number, From: number, To: number, T: number, Dur: number }
export type Turns = {
	Whip: Seg,
	Bar: Seg,
	Flip: Seg,
	FlipR: number,
	Hands: number,
	Feet: number,
	GrabKey: number, -- #air.List of the grab that started the last turn (one turn per grab)
	Doubled: boolean, -- the Barspin of this grab already went double
}

local GROUND_RATE = 4 -- × turn speed once on the ground (finish the catch)
local OFF_RATE = 22 -- 1/s hands / feet follow the turns

local function seg(): Seg
	return { X = 0, From = 0, To = 0, T = 0, Dur = 0 }
end

function BikeTurns.new(): Turns
	return { Whip = seg(), Bar = seg(), Flip = seg(), FlipR = 0, Hands = 0, Feet = 0, GrabKey = 0, Doubled = false }
end

local function smooth(u: number): number
	return u * u * (3 - 2 * u)
end

-- one more whole turn from where it is, `per` s per 360
local function add(s: Seg, deg: number, per: number)
	s.From, s.To, s.T = s.X, s.To + deg, 0
	s.Dur = per * math.abs(s.To - s.From) / 360
end

local function advance(s: Seg, dt: number)
	if s.X ~= s.To then
		s.T += dt
		local u = math.clamp(s.T / math.max(s.Dur, 1e-3), 0, 1)
		s.X = s.From + (s.To - s.From) * smooth(u)
		if u >= 1 then
			s.X = s.To
		end
	end
	if s.X == s.To and s.To ~= 0 then -- a whole turn = the same angle as none
		s.X, s.From, s.To = 0, 0, 0
	end
end

local function moving(s: Seg): boolean
	return s.X ~= s.To
end

-- an Uber drives a turn straight from its clip time (whole turns by UberTurnTo, then 0)
local function uberTurn(s: Seg, deg: number, ct: number): number
	local u = math.clamp((ct - Trick.UberTurnFrom) / (Trick.UberTurnTo - Trick.UberTurnFrom), 0, 1)
	s.X = if u >= 1 then 0 else deg * smooth(u)
	s.From, s.To, s.T = s.X, s.X, 0
	return u
end

-- c = controller, a = its Air (nil on the ground / micro-air), ct = Uber clip time (nil = no Uber). Writes into `out`.
function BikeTurns.Step(t: Turns, c: any, a: any, ct: number?, dt: number, out: { [string]: number })
	local uber = a and a.Uber and a.Uber.Name
	-- grab tricks: a new Barspin / Tailwhip grab starts one turn; a Barspin held to the full stretch goes double
	if a and a.GrabHeld and a.Grab then
		local key = #a.List
		if key ~= t.GrabKey then
			t.GrabKey, t.Doubled = key, false
			if a.Grab == "Barspin" then
				add(t.Bar, 360, Trick.BarspinTime)
			elseif a.Grab == "Tailwhip" then
				add(t.Whip, 360, Trick.TailwhipTime)
			end
		elseif a.Grab == "Barspin" and not t.Doubled and (a.Tweak or 0) >= 1 then
			t.Doubled = true
			add(t.Bar, 360, Trick.BarspinTime)
		end
	elseif not a then
		t.GrabKey = 0
	end
	local rate = if a then 1 else GROUND_RATE
	t.FlipR = 0
	if uber == "Double Tailwhip" and ct then
		uberTurn(t.Whip, 720, ct)
	else
		advance(t.Whip, dt * rate)
	end
	if uber == "Bike Flip" and ct then
		local u = uberTurn(t.Flip, 360, ct)
		t.FlipR = Trick.BikeFlipRadius * math.sin(math.pi * u)
	else
		t.Flip.X, t.Flip.From, t.Flip.To = 0, 0, 0
	end
	advance(t.Bar, dt * rate)
	local k = 1 - math.exp(-OFF_RATE * dt)
	t.Hands += ((if moving(t.Bar) then 1 else 0) - t.Hands) * k
	t.Feet += ((if moving(t.Whip) and uber == nil then 1 else 0) - t.Feet) * k
	out.BWhip = t.Whip.X
	out.BarSpin = t.Bar.X
	out.BFlip = t.Flip.X
	out.BFlipR = t.FlipR
	out.LOff = math.max(out.LOff or 0, t.Hands)
	out.ROff = math.max(out.ROff or 0, t.Hands)
	out.LFree = math.max(out.LFree or 0, t.Feet)
	out.RFree = math.max(out.RFree or 0, t.Feet)
	local _, pitch = Manual.Pose(c)
	out.BManual = pitch
end

return BikeTurns
