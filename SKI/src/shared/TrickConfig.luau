--!strict
-- TrickConfig (GDD §3-bis «Трюки и комбо», contracts v4): every number of tricks, landings, rails, bonuses and the
-- combo. Owner: coder-ride. Tune by Daniil's rides (F8 panel in Studio writes here live), never in code.
-- Units: studs, seconds, studs/s; *Deg = degrees. Points are «очки трюка»; Cash comes only from a banked combo.
-- Cash of a bank = EconomyConfig.ComboCash (coder-systems owns the price per point; the server re-checks it).
-- SKI v1: + YardSalePoints (crash bonus). v2 (coder-ride 15.11): the 9 ski grabs and 6 ski Ubers (GDD §4.2, §4.4).
-- v5 (GDD §0-bis, SSX): giant airs with a soft hang, fast spins, Hype meter → Boost and Uber tricks, 8 named grabs.

local TrickConfig: any = {
	-- ── Ollie (Jump: hold = crouch/charge, release = pop) ───────────────────────────────────────────────
	OllieChargeTime = 0.45, -- s of holding for a full charge
	OlliePopMin = 12, -- studs/s along the slope normal on a tap (≈ 1.2 studs high on the flat with AirGravity 60)
	OlliePopMax = 20, -- … at full charge (≈ 3.3 studs high, ≈ 0.67 s of air on the flat)
	OllieCoyote = 0.15, -- s after leaving the ground (ramp lip) a release still pops — «играет на стороне игрока»
	RampPopMul = 0.8, -- an ollie off a ramp lip adds this share of the pop (on top of the ramp's own launch)
	OllieCrouch = 0.55, -- extra knee bend at full charge (pose)

	-- ── Air rotation (A/D spin, W/S flip) — with inertia: rate builds up, keeps going, assist stops on a clean angle ─
	SpinMaxDeg = 560, -- v5 SSX refs (1 turn 0.6–0.9 s, 720 ≈ 1.5 s, 1080 ≈ 2.2 s): °/s full spin rate
	SpinAccelDeg = 2500, -- °/s² toward the input rate
	SpinPrewind = 0.5, -- share of SpinMaxDeg given at the pop when A/D is already held (wind-up) …
	SpinPrewindMax = 0.85, -- v5: … up to this share after winding up (A/D held while charging the ollie / on the kicker)
	PrewindTime = 0.35, -- v5: s of A/D + charge for the full wind-up (the shoulders turn against the spin — pose)
	OffAxisFlipRatio = 0.68, -- v5: stick diagonal → the flip turns at SpinMaxDeg × this (540 spin ≈ 1 inversion = Rodeo 540)
	SpinStopDeg = 3600, -- °/s² (Studio sim: 2400 overshot a 360 into a 540) max braking of the assist that settles the spin on the next 180 after release
	FlipMaxDeg = 480, -- °/s full flip rate (backflip ≈ 0.9 s)
	FlipAccelDeg = 2000, -- °/s²
	FlipStopDeg = 3000, -- °/s² assist settling the flip on the next full 360 (or back to 0 if it barely started)
	-- W/S held from the snow (lean for speed) does not flip: it must be let go once in the air (FlipArmed).
	FlipCommitDeg = 120, -- ° past which the assist finishes the flip instead of rolling it back
	ComHeight = 1.9, -- studs above the board the body rotates around in the air (centre of mass)
	LandMeetRate = 8, -- 1/s the board tips to the landing slope in the last 2 × OpenTime (a steep landing reads as flat)
	OpenTime = 0.28, -- s before touch-down the body «opens» (legs out, arms out) — pose + landing readiness
	FoldCrouch = 1.15, -- knee bend while flipping (grouping)

	-- ── Grabs v5 (GDD §3-ter): hold GRAB + stick direction (8 ways). The stick at the moment GRAB goes down picks the
	-- grab; let go and press again (with another direction) = a new grab in the same air (a grab chain). Holding past
	-- the reach = the TWEAK (the pose stretches out: more points, «… Tweak» in the name). Poses → Ride/Anim/Library.
	-- Dir = stick side in the rider's terms: Nose = W/up, Tail = S/down, Toe/Heel = the side of the toes/heels.
	GrabMinTime = 0.2, -- s held to count
	GrabReachTime = 0.18, -- s for the hand to reach the board (pose; anticipation → contact)
	GrabPointsPerSec = 150, -- «дольше держишь — больше очков»
	GrabMaxTime = 2.5, -- s counted at most (per grab)
	GrabLandSloppy = true, -- still grabbing at touch-down → at best SLOPPY (the risk of holding too long)
	-- v2 (coder-ride 15.11, GDD §4.2): the 9 ski grabs. Dir = the RAW stick in screen terms (not mirrored in switch):
	-- Nose = W/up, Tail = S/down, Left = A, Right = D. Points = the board-grab levels (Safety = Indy, Japan / Iron Cross =
	-- Method / Japan). Poses → Ride/Anim/Library.
	GrabNeutral = "Safety", -- GRAB with the stick centred
	Grabs = {
		Safety = { Points = 100, Dir = "None" }, -- hand on the outer edge under the boot, knees to the chest
		["Truck Driver"] = { Points = 150, Dir = "Nose" }, -- both hands on both ski tips, skis out in front
		Tail = { Points = 150, Dir = "Tail" }, -- hand on the tail, ski pulled behind the back
		Mute = { Points = 120, Dir = "Left" }, -- skis crossed, the opposite hand in front of the binding
		Critical = { Points = 140, Dir = "Right" }, -- hand across to the inner edge of the other ski
		Japan = { Points = 200, Dir = "NoseLeft" }, -- one leg tucked, hand from under the knee, ski behind and up
		["Iron Cross"] = { Points = 200, Dir = "NoseRight" }, -- tips crossed, tails apart, arms out (no grab)
		Blunt = { Points = 160, Dir = "TailLeft" }, -- the very end of the tail, ski almost vertical
		Daffy = { Points = 160, Dir = "TailRight" }, -- the splits: one ski forward, the other back (no grab)
	},
	TweakTime = 0.55, -- s after the reach to a full tweak (F8)
	TweakNameAt = 0.8, -- tweak ≥ this … 
	TweakNameHold = 0.25, -- … held this long → «Tweak» in the name
	TweakPointsMul = 1.0, -- + grab base × this × max tweak reached

	-- ── Points of air tricks ────────────────────────────────────────────────────────────────────────────
	OlliePoints = 25, -- a plain hop (≥ OllieMinAir); repeats in one combo decay fast (RepeatDecay)
	OllieMinAir = 0.35,
	SpinPoints = { [180] = 100, [360] = 250, [540] = 450, [720] = 700, [900] = 1000, [1080] = 1400, [1260] = 1800, [1440] = 2300 },
	SpinPointsPer180Beyond = 500, -- above the table
	FlipPoints = { 500, 1200, 2000 }, -- single, double, triple (+800 per more)
	FlipCountTolDeg = 90, -- a flip counts once its rotation is within this of a full 360 (the landing judges the rest)
	OffAxisBonus = 0.25, -- v5: spin + flip in one air (Rodeo / Misty / Cork / McTwist / Underflip): (spin + flip) × (1 + this)
	CorkSpinPerInvert = 720, -- spin ≥ this per inversion → «Cork» (spin-led), else Rodeo / Misty / McTwist / Underflip
	UnderflipMaxSpin = 360, -- a back inversion with a backside spin up to this = «Underflip», more = «Rodeo»
	MixBonus = 0.2, -- +20 % when two or more parts are combined (spin + flip, spin + grab…)
	SwitchBonus = 0.15, -- +15 % taking off switch
	BigAirTime = 1.5, -- s: BIG AIR bonus … (GDD §3-bis; SSX airs of 3–6 s pay a lot here)
	BigAirPoints = 200, -- … + BigAirPerSec per s above it
	BigAirPerSec = 120,
	-- SKI v1 (GDD §5, Daniil 15.11 18:02 «YARD SALE — очки»): a crash where both skis AND both poles fly off pays this
	-- (Crash → Stunt «YardSale», cash = points × EconomyConfig.Combo.CashPerPoint; 1500 → 75 Cash). Daniil tunes it.
	YardSalePoints = 1500,

	-- ── Landing (CLEAN / SLOPPY / crash), measured board vs. the landing surface and the motion ─────────────
	CleanYawDeg = 25, -- board axis vs travel on the snow (either end) — GDD ±25°
	SloppyYawDeg = 50, -- 25–50 = SLOPPY; beyond = crash (the downhill edge bites)
	CleanTiltDeg = 30, -- board up vs surface normal (unfinished flip, edge, body) — «корпус ровно»
	SloppyTiltDeg = 55,
	CleanSpinRateDeg = 360, -- still spinning faster than this at touch-down → no better than SLOPPY
	ImpactSoft = 70, -- studs/s into the surface (normal): below = no effect (a landing slope is soft)
	ImpactSloppy = 115, -- above = never CLEAN (flat from high up)
	ImpactCrash = 170, -- above = crash "Impact" (≈ 120 studs of drop onto the flat)
	ImpactTolShrink = 0.5, -- tolerances × (1 − this × hardness) between Soft and Sloppy
	SloppySpeedMul = 0.75, -- SLOPPY: speed ×
	CleanSpeedAdd = 4, -- CLEAN: + studs/s …
	CleanSpeedMul = 1.1, -- … and × this (SSX refs: a good landing = +10–15 % speed) — only after CleanBoostMinAir
	CleanBoostMinAir = 0.8, -- s of air for the clean-landing push (Studio sim: ollie spam stacked +10 % up to 340)
	CleanBoostCap = 200, -- v6 160 → 200 (speeds +25 %); -- studs/s: the push never takes you above this
	CrestTolMul = 1.5, -- an unintended short air (crest, no ollie / kicker, < 0.6 s): landing tolerances × this
	SloppyBankMul = 0.5, -- SLOPPY banks the combo at × this

	-- ── Rails and boxes (tags Rail / Box: axis = LookVector, length = Size.Z, top = slide surface) ────────────
	GrindSnapDeg = 30, -- travel vs rail axis to lock on (±)
	GrindSnapSide = 1.3, -- studs beyond the rail's half-width the board may be and still lock on
	GrindSnapBelow = 0.9, -- studs the feet may be under the top (fell a bit through between frames)
	GrindSnapAbove = 1.6, -- studs above the top (from the air)
	BoardslideFromDeg = 45, -- board yaw vs rail ≥ this = Boardslide, below = 50-50
	GrindFriction = 6, -- studs/s² on a rail
	BoxFrictionMul = 1.6, -- boxes are slower
	GrindSlopeAccel = 60, -- like the snow (RideConfig.SlopeAccel)
	GrindMinSpeed = 10, -- never stalls on a flat rail
	GrindExitPop = 5, -- studs/s up when sliding off the end
	GrindIgnoreTime = 0.4, -- s the rail is ignored after leaving it (no instant re-lock)
	-- balance mini-game: Bal −1..1 (+ = falling to the right of travel). acc = Topple·Bal + noise − input·InputAccel
	GrindTopple = 3.2, -- 1/s² the lean grows by itself (inverted pendulum)
	GrindWobble = 2.4, -- noise accel at the start …
	GrindWobbleGrow = 0.5, -- … × (1 + this × seconds on the rail): long grinds get harder
	GrindWobbleFreq = 0.9, -- Hz
	GrindInputAccel = 9, -- what the stick does (left/right)
	GrindDamping = 2.2, -- 1/s
	GrindBoxMul = 0.7, -- boxes wobble less
	GrindRollDeg = 10, -- board roll shown per unit Bal
	GrindLeanDeg = 28, -- body lean shown per unit Bal (pose)
	GrindSlipSide = 8, -- studs/s sideways when slipping off
	GrindCrashRate = 3.2, -- |Bal speed| beyond this when |Bal| hits 1 = a hard loss → crash; slower = slip off
	GrindPoints = { ["50-50"] = 100, Boardslide = 150, Lipslide = 180, ["Nose Press"] = 170, ["Tail Press"] = 170 }, -- per second
	-- v5: Lipslide = a boardslide entered with the tail over the rail (board turned the other way than the approach);
	-- GRAB on a 50-50 = press (stick W / centre → Nose Press, S → Tail Press). A slide with several parts pays each.
	GrindEnterPoints = 50,
	GrindBoxMulPoints = 0.8,
	GrindMinTime = 0.3, -- shorter slides don't count as a trick

	-- ── Bonuses on the go ─────────────────────────────────────────────────────────────────────────────
	NearMissDist = 4, -- studs from an Obstacle part (body centre to the part surface)
	NearMissSpeed = 100, -- v6 80 → 100
	NearMissPoints = 150,
	WallRideMinTime = 0.2, -- v6: s on a wall for the WALL RIDE bonus …
	WallRidePoints = 150, -- … + per s on it
	WallRidePerSec = 200,
	SpeedBonusAt = 190, -- v6 150 → 190; -- (Boost makes it reachable on purpose) -- studs/s …
	SpeedBonusTime = 2, -- … held this long
	SpeedBonusReset = 170, -- v6 135 → 170; -- drop below this to earn it again
	SpeedBonusPoints = 100,
	LongCarveTime = 2.0, -- s on one edge, edge ≥ LongCarveDeg, speed ≥ LongCarveSpeed
	LongCarveDeg = 18,
	LongCarveSpeed = 40,
	LongCarvePoints = 80,

	-- ── Combo ──────────────────────────────────────────────────────────────────────────────────────────
	ComboWindow = 2.5, -- s after a trick/landing to start the next one
	ComboCarveDrain = 0.35, -- the window drains at × this while carving (edge ≥ LongCarveDeg) — «карвинг продлевает»
	MaxMultiplier = 10, -- (SSX goes to ×20; GDD ×10 — tune here) multiplier = tricks in the chain (each trick/bonus +1), up to this
	RepeatDecay = 0.5, -- the same trick again in one combo: points × this^repeats …
	RepeatMultMax = 2, -- … and it stops adding to the multiplier after this many repeats
	-- Bank: cash = EconomyConfig.ComboCash(points, multiplier, factor) — price per point lives in EconomyConfig.

	-- ── Hype (GDD §0-bis «очки крутости»): tricks fill it, Boost spends it, full = Uber ready ─────────────────────
	HypeMax = 100,
	HypePerPoint = 0.06, -- v7 0.03 → 0.06 (Daniil 16:35 «Uber слишком редкие»): a 540 Indy ≈ 600 points = +36, + CLEAN 12 ≈ 2 good airs = UBER
	HypeClean = 12, -- v7 6 → 12: CLEAN landing
	HypeSloppy = -8, -- SLOPPY landing
	HypeBoostDrain = 16, -- v7 22 → 16: per second of Boost (full meter ≈ 6 s) — Boost competes less with the Uber
	BoostAccel = 55, -- studs/s² on the snow while boosting
	BoostMaxSpeedMul = 1.3, -- board top speed × while boosting
	BoostMinHype = 5, -- needs at least this to start

	-- ── Uber tricks v5 (GDD §3-ter): full Hype + BOOST (E / pad B / BOOST button) in the air — Jump works too —, the
	-- stick picks one. Keyframed animations (Ride/Anim/Library): the board leaves the feet. Touch down before
	-- UberSafeAt of the move → crash. Hype empties after one.
	UberTime = 1.4, -- v7 1.6 → 1.4 (with UberGravityMul it still lasts ≈ 1.6–1.8 s of air): s for the whole move (F8)
	UberSafeAt = 0.72, -- v7 0.82 → 0.72: landing before this share of the move = crash (board not under the feet); clips remapped (Anim/Driver)
	UberMinLandIn = 0.7, -- v7 0.9 → 0.7 (the float makes up for it): s to touch-down needed to start one (no suicide ubers off a small hop)
	UberGravityMul = 0.55, -- v7: gravity × this during an Uber until UberSafeAt (SSX float: the move fits M kickers and reads long)
	UberHypeKeep = 0.35, -- v7: share of the meter left after an Uber (the next one comes sooner)
	UberBuffer = 0.35, -- v7: s a BOOST press just before / at take-off waits to start the Uber
	-- v8 (Daniil 18:24 «после Uber пусть делает трюки дальше»): after an Uber (its end, or past UberSafeAt on a fresh
	-- GRAB / stick press) the air is free again — spins, flips, grabs, another Uber (meter allowing). Tricks after an
	-- Uber add to the same air (MixBonus); a 2nd Uber in one air pays × (1 + UberChainBonus), 3rd × (1 + 2·…).
	UberChainBonus = 0.5,
	-- v2 (GDD §4.4): the 6 ski Ubers (Dir: None / Side / Nose / Tail / NoseSide / TailSide of the raw stick)
	Ubers = {
		Superman = { Points = 2500, Dir = "None" }, -- body flat, skis off the feet held behind the back
		["Helicopter Poles"] = { Points = 2800, Dir = "Side" }, -- flat spin, the crossed poles a rotor over the head
		["Pole Handstand"] = { Points = 3000, Dir = "Nose" }, -- upside down on the crossed poles, skis to the sky
		["Kip Flip"] = { Points = 3400, Dir = "Tail" }, -- skis kicked off, a backflip without them, back on
		["Iron Cross Sky"] = { Points = 3000, Dir = "NoseSide" }, -- a giant Iron Cross, the poles up in a V
		["Ski Juggle"] = { Points = 3200, Dir = "TailSide" }, -- skis snap off and orbit the body, back on the feet
	},
}

-- Cash of a banked combo: EconomyConfig.ComboCash (one formula for the client and the server's validation).
local economy: any = nil
function TrickConfig.Cash(points: number, multiplier: number, factor: number?): number
	if economy == nil then
		local ok, res = pcall(function()
			return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("EconomyConfig") :: ModuleScript)
		end)
		economy = if ok and type(res) == "table" then res else false
	end
	if economy and type(economy.ComboCash) == "function" then
		return economy.ComboCash(points, multiplier, factor)
	end
	return math.floor(points * multiplier * 0.05 * (factor or 1) + 0.5)
end

-- Points of a spin of `deg` (multiple of 180).
function TrickConfig.SpinPointsOf(deg: number): number
	if deg < 180 then
		return 0
	end
	local p = TrickConfig.SpinPoints[deg]
	if p then
		return p
	end
	return TrickConfig.SpinPoints[1440] + (deg - 1440) / 180 * TrickConfig.SpinPointsPer180Beyond
end

function TrickConfig.FlipPointsOf(count: number): number
	if count <= 0 then
		return 0
	end
	return TrickConfig.FlipPoints[count] or (TrickConfig.FlipPoints[3] + (count - 3) * 800)
end

return TrickConfig
