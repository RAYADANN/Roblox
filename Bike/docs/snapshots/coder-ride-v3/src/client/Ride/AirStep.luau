--!strict
-- AirStep (v4, GDD §3-bis «В воздухе»): flight, ollie pop, spins, flips and grabs. Everything with inertia:
--   * Spin (A/D, stick X): the yaw rate builds toward SpinMaxDeg (SpinAccelDeg), a wind-up held at take-off gives
--     a head start (SpinPrewind). Let go → the assist brakes it (≤ SpinStopDeg) onto the next 180 ahead of the
--     rotation — honest 180/360/540…: land it short and the yaw error is judged at touch-down.
--   * Flip (W/S, stick Y): W = frontflip (leading end down), S = backflip; same build-up; let go → settles on the
--     next full 360 if past FlipCommitDeg, else rolls back to 0. The body rotates about its centre of mass.
--   * Grab (Grab/Tuck held): 8 named grabs by the stick when grabbing (TrickConfig.Grabs: neutral Indy, toe Mute,
--     heel Method, W Nose, S Tail, W+toe Japan, W+heel Rocket Air, S+heel Stalefish); time held counts.
--   * v5 SSX: soft hang near the apex (gravity × HangMul), Uber (full Hype + Jump in the air, stick picks it):
--     the bike leaves the feet for UberTime — touch down before UberSafeAt of it = crash.
--   * Fold / Open (pose): grouped while flipping, opens OpenTime before touch-down (ray probe 15 Hz).
-- v5 (GDD §3-ter): stick diagonal = off-axis (spin + flip together at OffAxisFlipRatio → Rodeo/Misty/Cork/McTwist/
--   Underflip, named in Tricks); wind-up (c.Wind: A/D held while charging / on the kicker) gives a stronger start;
--   W/S held into a real jump arms the flip after FlipArmDelay (v4 needed a re-press: nobody found the flips);
--   grabs: GRAB + stick (8 ways); while GRAB is held the stick steers the grab (a new direction = the next grab of
--   the chain) and rotation only keeps its inertia; re-press works too; holding = tweak 0..1; Uber also by BOOST.
--   Every half turn of the spin / flip fires "SpinRing"(axis) for vfx rings.
-- State c.Air = { Spin, SpinVel, Flip, FlipVel (rad, rad/s; Flip + = back), Grabs {name → s}, Grab, GrabHeld, GrabW,
-- Popped, Ramp, Switch, Unwind, LandIn, Open, Fold }. Landing judgement → Landing.luau. `c` = the Controller.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("RideConfig"))
local Trick = require(Shared:WaitForChild("TrickConfig"))
local Ground = require(script.Parent.Ground)
local Track = require(script.Parent.Track)
local Grind = require(script.Parent.Grind)
local Contacts = require(script.Parent.Contacts)
local Landing = require(script.Parent.Landing)
local Util = require(script.Parent.Util)
local MicroAir = require(script.Parent.MicroAir)

local flatten, safeUnit, yaw, angleAbout, sgn, approach, lerpRate =
	Util.flatten, Util.safeUnit, Util.yaw, Util.angleAbout, Util.sgn, Util.approach, Util.lerpRate
local UP = Util.UP
local TAU = 2 * math.pi
local PROBE_DT = 1 / 15
local GRAB_SWITCH = 0.1 -- s a new stick direction is held (GRAB down) before the grab changes to it
local FLIP_ARM_DELAY = 0.2 -- s: W/S held into a real jump starts flipping after this (not on a crest / roller)

local AirStep = {}

export type Air = {
	Spin: number,
	SpinVel: number,
	Flip: number,
	FlipVel: number,
	Grabs: { [string]: number },
	Grab: string?,
	GrabHeld: boolean,
	GrabW: number,
	Popped: boolean,
	Ramp: boolean,
	Switch: boolean,
	Unwind: boolean,
	LandIn: number,
	ProbeT: number,
	Open: number,
	Fold: number,
	Uber: { Name: string, T: number }?,
	SpinTarget: number?, -- locked settle target (absolute Spin) after the stick is released
	FlipArmed: boolean, -- W/S held from the snow (speed / lean) never flips: let go once in the air first
	GrabArmed: boolean, -- same for Tuck held into a jump: let go, then Grab
	LandNormal: Vector3, -- normal of the snow under the rider (probe): the bike meets the landing slope
	SpinArmed: boolean, -- A/D held (carving) off a crest never spins: let go once first (ollie / kicker: armed)
	SpinLock: boolean, -- v5: set when a grab ends with the stick held (only a stick release re-arms)
	FlipLock: boolean,
	GrabPick: string?, -- v5: stick direction waiting to become the next grab while GRAB is held
	GrabPickT: number,
	Intended: boolean, -- v5: a real jump (ollie / kicker / rail pop)
	GrabT: number, -- v5: s the current grab is held
	Tweak: number, -- v5: 0..1 current tweak
	List: { { Name: string, T: number, Tweak: number, TweakT: number } }, -- v5: grabs of this air in order
	SpinHalf: number, -- v5: half turns passed (rings)
	FlipHalf: number,
	OffAxis: boolean, -- v5: spin and flip were driven together at some point
	FromWall: boolean, -- v6: launched off a wall (levels faster toward world up)
	Height: number, -- v6: studs above the snow below (probe; the camera looks down at the drop)
	UberDone: { string }, -- v8: Ubers finished in this air (in order) — the air goes on after one
	UberStickFree: boolean, -- v8: the stick was neutral during the current Uber (a new push = the next trick)
	Micro: boolean, -- v10: a micro-air (Ride/MicroAir): steering like on the snow, no tricks, the landing not judged
}

export type BeginOpts = { popped: boolean?, ramp: boolean?, unwind: number?, wall: boolean?, rail: boolean? }

-- Leaves the snow / a rail. The ground switch-180 in progress carries on as air spin.
function AirStep.Begin(c: any, opts: BeginOpts)
	local edgeIn = if c.LastInput then c.LastInput.edge else 0
	local weightIn = if c.LastInput then c.LastInput.weight else 0
	-- wind-up only into a real jump (ollie / kicker) — carving over a roller never starts a spin
	local intended = opts.popped == true or opts.ramp == true or opts.wall == true
	c.Wall = nil -- v6: an ollie / launch off a wall
	local wind = math.clamp(c.Wind or 0, 0, 1)
	local share = Trick.SpinPrewind + (Trick.SpinPrewindMax - Trick.SpinPrewind) * wind
	local spinVel = if intended and math.abs(edgeIn) > 0.3 then edgeIn * math.rad(Trick.SpinMaxDeg) * share else 0
	c.Wind = 0
	if c.Spin > 0 then
		spinVel = c.SpinSign * math.rad(Config.SpinRateDeg)
		c.Spin = 0
	end
	local unwind = opts.unwind ~= nil
	if opts.unwind then
		spinVel = sgn(opts.unwind) * math.rad(200)
	end
	c.Airborne, c.AirTime = true, 0
	c.Air = {
		Spin = 0, SpinVel = spinVel, Flip = 0, FlipVel = 0, Grabs = {}, Grab = nil, GrabHeld = false, GrabW = 0,
		Popped = opts.popped == true, Ramp = opts.ramp == true, Switch = c.Dir < 0, Unwind = unwind,
		LandIn = 99, ProbeT = PROBE_DT, Open = 0, Fold = 0, FlipArmed = math.abs(weightIn) < 0.3,
		GrabArmed = not (c.LastInput and (c.LastInput.tuck or c.LastInput.grab)),
		SpinArmed = intended or math.abs(edgeIn) < 0.2,
		LandNormal = UP, Intended = intended, GrabPick = nil, GrabPickT = 0, SpinLock = false, FlipLock = false, GrabT = 0, Tweak = 0, List = {}, SpinHalf = 0, FlipHalf = 0,
		OffAxis = false, FromWall = opts.wall == true, Height = 0, UberDone = {}, UberStickFree = false, Micro = false,
	} :: Air
	c.Braking = false
	-- v10: a lump / crest without a real jump that the forecast lands soon and low = a micro-air (no tricks)
	local air = c.Air :: Air
	if Config.MicroAirEnabled and not intended and opts.rail ~= true and spinVel == 0 then
		local micro, ft, fh = MicroAir.Predict(c)
		air.Micro = micro
		if micro then
			air.LandNormal = c.Up
		end
		MicroAir.Log("takeoff %s v=%.0f forecast t=%.2f h=%.2f", if micro then "MICRO" else "AIR", c.Vel.Magnitude, ft, fh)
	else
		MicroAir.Log("takeoff JUMP %s v=%.0f", if opts.popped then "pop" elseif opts.ramp then "ramp"
			elseif opts.wall then "wall" elseif opts.rail then "rail" else "spin", c.Vel.Magnitude)
	end
	if not air.Micro then
		c.OnEvent("Takeoff", opts.ramp == true)
	end
end

-- Ollie (Jump released). On the snow: pop along the slope normal; just off a lip (coyote): an extra pop; on a
-- rail: jump off it. charge 0..1.
function AirStep.Pop(c: any, charge: number)
	local pop = Trick.OlliePopMin + (Trick.OlliePopMax - Trick.OlliePopMin) * math.clamp(charge, 0, 1)
	if c.Grind then
		Grind.Exit(c, "jump", pop)
		c.OnEvent("Pop", charge)
	elseif not c.Airborne then
		local ramp = c.OnRamp
		c.Vel += c.Up * pop
		AirStep.Begin(c, { popped = true, ramp = ramp })
		c.OnEvent("Pop", charge)
	elseif c.Air and not c.Air.Popped and c.AirTime <= Trick.OllieCoyote then
		c.Vel += c.Up * pop * (if c.Air.Ramp then Trick.RampPopMul else 1)
		c.Air.Popped = true
		if c.Air.Micro then -- v10: an ollie just off a lump = a real jump (tricks armed, as a pop)
			c.Air.Micro, c.Air.Intended, c.Air.SpinArmed = false, true, true
			MicroAir.Log("pop off micro t=%.2f", c.AirTime)
		end
		c.OnEvent("Pop", charge)
	end
end

-- Velocity that stops x exactly on target with at most `decel` (rad/s²): the settle assist.
local function settle(x: number, v: number, target: number, decel: number, dt: number): number
	local d = target - x
	local want = sgn(d) * math.sqrt(2 * decel * math.abs(d))
	return approach(v, want, decel * dt)
end

-- Stick → "None" / "Toe" / "Heel" / "Nose" / "Tail" / "NoseToe" / "NoseHeel" / "TailToe" / "TailHeel".
local function stickDir(c: any, inp: any): string
	local e, w = inp.edge, inp.weight
	local fb = if w > 0.4 then "Nose" elseif w < -0.4 then "Tail" else ""
	-- the toe edge is on the right of travel when stance × dir > 0
	-- bike v2: no stance — Toe = right (D / →), Heel = left (A / ←), as GDD §4.4 draws the 8 directions
	local sideSign = if Config.BikeMode then e else e * c.Stance * c.Dir
	local side = if math.abs(e) > 0.4 then (if sideSign > 0 then "Toe" else "Heel") else ""
	local d = fb .. side
	return if d == "" then "None" else d
end

local function grabType(c: any, inp: any): string
	local d = stickDir(c, inp)
	if d == "None" then
		return Trick.GrabNeutral
	end
	for name, g in Trick.Grabs do
		if g.Dir == d then
			return name
		end
	end
	return Trick.GrabNeutral
end
AirStep.GrabType = grabType

local function stickActive(inp: any): boolean
	return math.abs(inp.edge) > 0.3 or math.abs(inp.weight) > 0.3
end

-- v8 (Daniil 18:24 «после Uber пусть делает трюки дальше»): the Uber hands the air back — at its end, or earlier
-- (past UberSafeAt: the bike is under the feet again) on a fresh trick input. byInput = that input starts the next
-- trick at once (spin / flip armed, grab armed); a natural end with the stick still held from the Uber pick locks
-- rotation until the stick is released (no accidental flip).
local function finishUber(c: any, a: Air, inp: any, byInput: boolean)
	local u = a.Uber
	if not u then
		return
	end
	table.insert(a.UberDone, u.Name)
	a.Uber = nil
	a.SpinTarget = nil
	if byInput then
		a.SpinArmed, a.SpinLock, a.FlipArmed, a.FlipLock = true, false, true, false
	else
		if math.abs(inp.edge) > 0.2 then
			a.SpinArmed, a.SpinLock = false, true
		end
		if math.abs(inp.weight) > 0.3 then
			a.FlipArmed, a.FlipLock = false, true
		end
	end
	c.OnEvent("UberEnd", u.Name)
end

-- v8: is the current Uber past the point where the bike is back under the feet?
local function uberSafe(a: Air): boolean
	local u = a.Uber
	return u ~= nil and u.T >= Trick.UberTime * Trick.UberSafeAt
end

-- Uber (full Hype, Jump pressed in the air). Returns true when it started. v8: a second one in the same air works
-- (the meter allowing), also from the tail of the first (past UberSafeAt).
function AirStep.StartUber(c: any, inp: any): boolean
	local a = c.Air
	if not a or a.Micro or c.AirTime <= Trick.OllieCoyote or a.LandIn < Trick.UberMinLandIn then
		return false
	end
	if a.Uber then
		if not uberSafe(a) then
			return false
		end
		finishUber(c, a, inp, false)
	end
	local d = stickDir(c, inp)
	local fb = if string.find(d, "Nose") == 1 then "Nose" elseif string.find(d, "Tail") == 1 then "Tail" else ""
	local side = string.find(d, "Toe") ~= nil or string.find(d, "Heel") ~= nil
	local key = if d == "None" then "None" elseif fb == "" then "Side" elseif side then fb .. "Side" else fb
	for name, u in Trick.Ubers do
		if u.Dir == key then
			a.Uber = { Name = name, T = 0 }
			a.UberStickFree = false
			a.GrabHeld, a.GrabArmed = false, false -- the Uber owns the hands
			c.OnEvent("UberStart", name)
			return true
		end
	end
	return false
end

-- 0..1 how far the Uber is (nil = none).
function AirStep.UberProgress(c: any): number?
	local a = c.Air
	local u = a and a.Uber
	return if u then math.clamp(u.T / Trick.UberTime, 0, 1) else nil
end

local function rotate(c: any, a: Air, dt: number, inp: any)
	-- spin (yaw): off a crest / roller the carving stick does not spin — only a fresh press (or a real jump)
	if math.abs(inp.edge) < 0.2 then
		a.SpinLock = false
	end
	if math.abs(-inp.weight) < 0.3 then
		a.FlipLock = false
	end
	if (math.abs(inp.edge) < 0.2 or a.Popped) and not a.SpinLock then
		a.SpinArmed = true
	end
	-- the Uber owns the body; while GRAB is held the stick picks / changes the grab: rotation only keeps its
	-- inertia and settles (spin first, then grab — or grab and steer the grab)
	local uber = a.Uber ~= nil or a.GrabHeld
	local flipIn = -inp.weight
	local spinOn = a.SpinArmed and math.abs(inp.edge) > 0.2 and not uber
	if not a.FlipArmed and not a.FlipLock and (math.abs(flipIn) < 0.3 or (a.Intended and c.AirTime >= FLIP_ARM_DELAY)) then
		a.FlipArmed = true
	end
	local flipOn = a.FlipArmed and math.abs(flipIn) > 0.3 and not uber
	if spinOn and flipOn then
		a.OffAxis = true
	end
	if spinOn then
		a.SpinVel = approach(a.SpinVel, inp.edge * math.rad(Trick.SpinMaxDeg), math.rad(Trick.SpinAccelDeg) * dt)
		a.Unwind, a.SpinTarget = false, nil
	else
		-- released: pick the clean angle once (next 180 ahead of the rotation, or the nearest when barely turning)
		-- and lock it — re-picking every frame would chase the next 180 after a tiny overshoot
		if a.SpinTarget == nil then
			local vh = Vector3.new(c.Vel.X, 0, c.Vel.Z)
			local ref = if vh.Magnitude > 5 then vh.Unit else safeUnit(Vector3.new(c.Heading.X, 0, c.Heading.Z), c.Heading)
			local phi = angleAbout(ref, safeUnit(flatten(c.Nose, UP), ref), UP)
			local thr = math.rad(60)
			-- bike v1: a bicycle lands front first only → the clean angles are whole turns (360), not halves
			local st = if Config.BikeMode then math.rad(Config.BikeSpinSettleDeg) else math.pi
			local tgt = if a.SpinVel > thr then st * math.ceil(phi / st - 1e-3)
				elseif a.SpinVel < -thr then st * math.floor(phi / st + 1e-3)
				else st * math.floor(phi / st + 0.5)
			a.SpinTarget = a.Spin + (tgt - phi)
		end
		a.SpinVel = settle(a.Spin, a.SpinVel, a.SpinTarget :: number, math.rad(Trick.SpinStopDeg), dt)
	end
	-- flip (pitch about the right of the leading end; + = back). Diagonal = off-axis: the flip follows the spin at
	-- OffAxisFlipRatio, so one stick motion makes one readable corkscrew (540 + 1 inversion = Rodeo 540)
	if flipOn then
		local rate = if spinOn then Trick.SpinMaxDeg * Trick.OffAxisFlipRatio * sgn(flipIn) else flipIn * Trick.FlipMaxDeg
		a.FlipVel = approach(a.FlipVel, math.rad(rate), math.rad(Trick.FlipAccelDeg) * dt)
	else
		local lower = TAU * math.floor(a.Flip / TAU)
		local prog = a.Flip - lower
		local commit = math.rad(Trick.FlipCommitDeg)
		local tgt = if a.FlipVel >= 0 then (if prog >= commit then lower + TAU else lower)
			else (if TAU - prog >= commit then lower else lower + TAU)
		a.FlipVel = settle(a.Flip, a.FlipVel, tgt, math.rad(Trick.FlipStopDeg), dt)
	end
	a.Spin += a.SpinVel * dt
	a.Flip += a.FlipVel * dt
	-- vfx rings: one per half turn of either axis
	local sh, fh = math.floor(math.abs(a.Spin) / math.pi + 0.15), math.floor(math.abs(a.Flip) / math.pi + 0.15)
	if sh > a.SpinHalf or fh > a.FlipHalf then
		local kind = if fh > a.FlipHalf and sh > a.SpinHalf then "XY" elseif fh > a.FlipHalf then "X" else "Y"
		a.SpinHalf, a.FlipHalf = math.max(sh, a.SpinHalf), math.max(fh, a.FlipHalf)
		c.OnEvent("SpinRing", kind)
	end
	-- the body levels in the air; just before touch-down the bike tips to meet the landing slope (like a rider)
	local meet = a.LandIn < Trick.OpenTime * 2
	local upTarget = if meet then a.LandNormal else UP
	local follow = if meet then Trick.LandMeetRate elseif a.FromWall then Config.WallAirUpFollow else Config.AirUpFollow
	c.Up = safeUnit(c.Up:Lerp(upTarget, lerpRate(follow, dt)), UP)
	c.Nose = yaw(safeUnit(flatten(c.Nose, c.Up), c.Nose), c.Up, a.SpinVel * dt)
	c.Heading = c.Nose * c.Dir
	c.YawRate = a.SpinVel
end

-- GRAB held: the stick at the press picks the grab; let go + press again = the next grab (a chain in one air).
-- Held past the reach the tweak builds up (0..1 in TweakTime): the pose stretches, the points grow.
local function grab(c: any, a: Air, dt: number, inp: any)
	if not inp.grab then
		a.GrabArmed = true
	end
	if inp.grab and a.GrabArmed and c.AirTime > 0.05 and not a.Uber then
		if not a.GrabHeld then
			a.GrabHeld = true
			a.Grab = grabType(c, inp)
			a.GrabT, a.Tweak = 0, 0
			table.insert(a.List, { Name = a.Grab :: string, T = 0, Tweak = 0, TweakT = 0 })
			c.OnEvent("Grab", a.Grab)
		end
		-- steering the grab: a new stick direction held GRAB_SWITCH s = the next grab in the chain
		local want = grabType(c, inp)
		if want ~= a.Grab and stickDir(c, inp) ~= "None" then
			if a.GrabPick == want then
				a.GrabPickT += dt
			else
				a.GrabPick, a.GrabPickT = want, 0
			end
			if a.GrabPickT >= GRAB_SWITCH then
				c.OnEvent("GrabEnd", a.Grab)
				a.Grab, a.GrabT, a.Tweak, a.GrabPick = want, Trick.GrabReachTime * 0.5, 0, nil
				table.insert(a.List, { Name = want, T = 0, Tweak = 0, TweakT = 0 })
				c.OnEvent("Grab", want)
			end
		else
			a.GrabPick = nil
		end
		local name = a.Grab :: string
		local cur = a.List[#a.List]
		a.GrabT += dt
		cur.T += dt
		a.Grabs[name] = (a.Grabs[name] or 0) + dt
		a.GrabW = math.min(1, a.GrabW + dt / Trick.GrabReachTime)
		local tw = math.clamp((a.GrabT - Trick.GrabReachTime) / Trick.TweakTime, 0, 1)
		a.Tweak = tw
		cur.Tweak = math.max(cur.Tweak, tw)
		if tw >= Trick.TweakNameAt then
			cur.TweakT += dt
		end
	else
		if a.GrabHeld then
			c.OnEvent("GrabEnd", a.Grab)
			-- the stick was steering the grab: letting GRAB go must not throw a spin / flip — release the stick first
			if math.abs(inp.edge) > 0.2 then
				a.SpinArmed, a.SpinLock = false, true
			end
			if math.abs(inp.weight) > 0.3 then
				a.FlipArmed, a.FlipLock = false, true
			end
		end
		a.GrabHeld = false
		a.GrabW = math.max(0, a.GrabW - dt / 0.12)
		a.Tweak = math.max(0, a.Tweak - dt / 0.15)
	end
end

-- Time to touch-down from a ray straight down (15 Hz): the body opens before the landing.
local function probe(c: any, a: Air, dt: number)
	a.ProbeT += dt
	if a.ProbeT >= PROBE_DT then
		a.ProbeT = 0
		local r = workspace:Raycast(c.Pos + UP, -UP * 120, Ground.Params())
		if r then
			local h = math.max(0, c.Pos.Y - r.Position.Y)
			a.Height = h
			local vy, g = c.Vel.Y, Config.AirGravity * (c.AirGravityMul or 1)
			a.LandIn = (vy + math.sqrt(vy * vy + 2 * g * h)) / g
			a.LandNormal = if r.Normal.Y >= Config.MinGroundUp then r.Normal else UP
		else
			a.LandIn = 99
			a.Height = 120
		end
	else
		a.LandIn = math.max(0, a.LandIn - dt)
	end
	local open = a.LandIn < Trick.OpenTime and c.AirTime > 0.15
	a.Open += ((if open then 1 else 0) - a.Open) * lerpRate(14, dt)
	local folding = math.abs(a.FlipVel) > math.rad(90) and not open
	a.Fold += ((if folding then 1 else 0) - a.Fold) * lerpRate(10, dt)
end

function AirStep.Step(c: any, dt: number, inp: any)
	local a: Air? = c.Air
	if not a then
		AirStep.Begin(c, {})
		a = c.Air
	end
	local air = a :: Air
	c.AirTime += dt
	-- SSX hang: gravity softens near the apex (|vertical speed| small) — the «зависание»
	local hang = Config.HangMul + (1 - Config.HangMul) * math.clamp(math.abs(c.Vel.Y) / Config.HangVy, 0, 1)
	-- v7: an Uber floats (SSX): softer gravity until the bike is back under the feet — longer, and fits M kickers
	if air.Uber and air.Uber.T < Trick.UberTime * Trick.UberSafeAt then
		hang *= Trick.UberGravityMul
	end
	c.Vel += Vector3.new(0, -Config.AirGravity * hang * (c.AirGravityMul or 1), 0) * dt -- tutorial v2: × assist
	-- v9: terminal speed — with crest lift-off a long flight down a steep face kept gaining speed (sim: 340 studs/s,
	-- above the ground ceiling and the server's run check). Above AbsoluteMaxSpeed the air drags it back.
	local sp = c.Vel.Magnitude
	if sp > Config.AbsoluteMaxSpeed then
		local capped = math.max(Config.AbsoluteMaxSpeed, sp - Config.AirOverSpeedDrag * dt)
		c.Vel *= math.min(capped, Config.AbsoluteMaxSpeed + Config.AirOverSpeedMax) / sp
	end
	if air.Uber then
		air.Uber.T += dt
		-- v8: the Uber gives the air back — at its end, or past UberSafeAt on a fresh trick input (GRAB / stick)
		if not stickActive(inp) then
			air.UberStickFree = true
		end
		local want = (inp.grab and air.GrabArmed) or (air.UberStickFree and stickActive(inp))
		if air.Uber.T >= Trick.UberTime or (uberSafe(air) and want) then
			finishUber(c, air, inp, want and uberSafe(air))
		end
	end
	if air.Micro and MicroAir.Outgrown(c, air) then
		MicroAir.Promote(c, air, inp) -- v10: the lump was a launcher: tricks from now on
	end
	if air.Micro then
		probe(c, air, dt)
		MicroAir.Step(c, air, dt)
	else
		c.Edge:AirStep(dt, 0)
		rotate(c, air, dt, inp)
		grab(c, air, dt, inp)
		probe(c, air, dt)
	end

	local wall = Ground.Wall(c.Pos, c.Up, c.Vel * dt, if Config.WallRideEnabled then Config.WallRideMaxUp else nil)
	if wall then
		Contacts.HandleWall(c, wall)
		if c.Crashed or c.Wall then
			return -- v6: flew into a wall = a ramp (Ride/Wall)
		end
	end
	local travel = c.Vel * dt
	local newPos = c.Pos + travel
	local hit = if c.AirTime > 0.05 then Ground.Landing(newPos, -travel.Y) else nil
	if hit then
		if Track.Has(hit.Part, "Obstacle") and not c.Forgive then
			c:Crash("obstacle")
			return
		end
		if Grind.IsRail(hit.Part) then
			if Landing.TouchRail(c, hit.Part) then
				return
			end
			-- crossing the rail, not sliding it: see through it (the snow under a low box still lands)
			hit = Ground.Landing(newPos, -travel.Y, hit.Part)
		end
		if hit and not c.Crashed then
			Landing.Land(c, hit)
			return
		end
		if c.Crashed then
			return
		end
	end
	c.Pos = newPos
	if c.AirTime > Config.MaxAirTime or newPos.Y < workspace.FallenPartsDestroyHeight + Config.FallKillMargin then
		c:Crash("fall")
	end
end

-- Bike up vector in the air after the flip (for the landing and the render).
function AirStep.FlipAxis(c: any): Vector3
	return safeUnit((c.Nose * c.Dir):Cross(c.Up), c:BikeRight())
end

return AirStep
