--!strict
-- TrickConfig (GDD §3-bis «Трюки и комбо», contracts v4): every number of tricks, landings, rails, bonuses and the
-- combo. Owner: coder-ride. Tune by Daniil's rides (F8 panel in Studio writes here live), never in code.
-- Units: studs, seconds, studs/s; *Deg = degrees. Points are «очки трюка»; Cash comes only from a banked combo.
-- Cash of a bank = EconomyConfig.ComboCash (coder-systems owns the price per point; the server re-checks it).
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
	SpinPrewind = 0.5, -- share of SpinMaxDeg given at the pop when A/D is already held (wind-up)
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

	-- ── Grabs (hold Grab in the air; type by the stick at the moment of grabbing) ───────────────────────────
	GrabMinTime = 0.2, -- s held to count
	GrabReachTime = 0.18, -- s for the hand to reach the board (pose)
	GrabPointsPerSec = 150, -- «дольше держишь — больше очков»
	GrabMaxTime = 2.5, -- s counted at most
	GrabLandSloppy = true, -- still grabbing at touch-down → at best SLOPPY (the risk of holding too long)
	-- 8 named grabs (GDD §0-bis). Picked by the stick at the moment of grabbing (toe/heel = the side of the rider's
	-- toes/heels, Nose = W, Tail = S). Pose: Hands → Spot on the board (x toward the physical nose, studs; Toe/Heel =
	-- that edge), Board = tweak of the board in the rider's space (Lift studs up, Back studs to the heel side,
	-- Roll ° heel edge up, Pitch ° nose up, Yaw °), Chest ° forward. «Выразительно»: the tweak is what sells a grab.
	Grabs = {
		Indy = { Points = 100, Dir = "None", Hands = { Rear = { X = -0.2, Edge = "Toe" } }, Board = { Lift = 0.9, Back = 0, Roll = 0, Pitch = 0, Yaw = 0 }, Chest = 25 },
		Mute = { Points = 120, Dir = "Toe", Hands = { Front = { X = 0.3, Edge = "Toe" } }, Board = { Lift = 0.9, Back = 0, Roll = -10, Pitch = 0, Yaw = 0 }, Chest = 30 },
		Method = { Points = 180, Dir = "Heel", Hands = { Front = { X = 0.2, Edge = "Heel" } }, Board = { Lift = 1.3, Back = 0.9, Roll = 45, Pitch = 10, Yaw = 0 }, Chest = -10 },
		Stalefish = { Points = 160, Dir = "TailHeel", Hands = { Rear = { X = -0.4, Edge = "Heel" } }, Board = { Lift = 1.0, Back = 0.6, Roll = 30, Pitch = -10, Yaw = 0 }, Chest = 5 },
		Japan = { Points = 200, Dir = "NoseToe", Hands = { Front = { X = 0.6, Edge = "Toe" } }, Board = { Lift = 1.2, Back = 0.7, Roll = -35, Pitch = -25, Yaw = 15 }, Chest = 35 },
		Nose = { Points = 150, Dir = "Nose", Hands = { Front = { X = 2.2, Edge = "Mid" } }, Board = { Lift = 0.6, Back = 0, Roll = 0, Pitch = -20, Yaw = 0 }, Chest = 30 },
		Tail = { Points = 150, Dir = "Tail", Hands = { Rear = { X = -2.2, Edge = "Mid" } }, Board = { Lift = 0.6, Back = 0, Roll = 0, Pitch = 20, Yaw = 0 }, Chest = 10 },
		["Rocket Air"] = { Points = 220, Dir = "NoseHeel", Hands = { Front = { X = 2.3, Edge = "Mid" }, Rear = { X = 2.0, Edge = "Mid" } }, Board = { Lift = 1.6, Back = -0.6, Roll = 0, Pitch = 70, Yaw = 0 }, Chest = 15 },
	},
	GrabTailToe = "Indy", -- the 9th stick direction (back + toe) reuses this grab

	-- ── Points of air tricks ────────────────────────────────────────────────────────────────────────────
	OlliePoints = 25, -- a plain hop (≥ OllieMinAir); repeats in one combo decay fast (RepeatDecay)
	OllieMinAir = 0.35,
	SpinPoints = { [180] = 100, [360] = 250, [540] = 450, [720] = 700, [900] = 1000, [1080] = 1400, [1260] = 1800, [1440] = 2300 },
	SpinPointsPer180Beyond = 500, -- above the table
	FlipPoints = { 500, 1200, 2000 }, -- single, double, triple (+800 per more)
	FlipCountTolDeg = 90, -- a flip counts once its rotation is within this of a full 360 (the landing judges the rest)
	MixBonus = 0.2, -- +20 % when two or more parts are combined (spin + flip, spin + grab…)
	SwitchBonus = 0.15, -- +15 % taking off switch
	BigAirTime = 1.5, -- s: BIG AIR bonus … (GDD §3-bis; SSX airs of 3–6 s pay a lot here)
	BigAirPoints = 200, -- … + BigAirPerSec per s above it
	BigAirPerSec = 120,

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
	CleanBoostCap = 160, -- studs/s: the push never takes you above this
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
	GrindPoints = { ["50-50"] = 100, Boardslide = 150 }, -- per second
	GrindEnterPoints = 50,
	GrindBoxMulPoints = 0.8,
	GrindMinTime = 0.3, -- shorter slides don't count as a trick

	-- ── Bonuses on the go ─────────────────────────────────────────────────────────────────────────────
	NearMissDist = 4, -- studs from an Obstacle part (body centre to the part surface)
	NearMissSpeed = 80,
	NearMissPoints = 150,
	SpeedBonusAt = 150, -- (Boost makes it reachable on purpose) -- studs/s …
	SpeedBonusTime = 2, -- … held this long
	SpeedBonusReset = 135, -- drop below this to earn it again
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
	HypePerPoint = 0.02, -- per trick point (a 540 Indy ≈ 600 points = +12)
	HypeClean = 4, -- CLEAN landing
	HypeSloppy = -8, -- SLOPPY landing
	HypeBoostDrain = 22, -- per second of Boost (full meter ≈ 4.5 s)
	BoostAccel = 55, -- studs/s² on the snow while boosting
	BoostMaxSpeedMul = 1.3, -- board top speed × while boosting
	BoostMinHype = 5, -- needs at least this to start

	-- ── Uber tricks (full Hype; in the air press Jump: the stick picks one). The board leaves the feet: land it
	-- before the move is over and you crash. Pose (rider space, studs / °): Board offset & spin, hands on the board,
	-- feet (Legs) away from the bindings, Chest pitch. Hype empties after one.
	UberTime = 1.25, -- s for the whole move (in 25 %, hold, out 25 %)
	UberSafeAt = 0.85, -- landing before this share of the move = crash (board not under the feet)
	UberMinLandIn = 0.6, -- s to touch-down needed to start one (no suicide ubers off a small hop)
	Ubers = {
		Superman = { Points = 2500, Dir = "None", Board = { Lift = 3.2, Fwd = -1.6, Roll = 0, Pitch = 0, Yaw = 0, SpinDeg = 0 }, Hands = "Both", Legs = { Spread = 0.9, Back = 2.4, Up = 2.6 }, Chest = 60 },
		["Rocket Man"] = { Points = 2800, Dir = "Nose", Board = { Lift = 2.4, Fwd = -1.3, Roll = 0, Pitch = 90, Yaw = 0, SpinDeg = 0 }, Hands = "Both", Legs = { Spread = 0.15, Back = 0, Up = 0 }, Chest = -5 },
		["Kick Out"] = { Points = 3000, Dir = "Tail", Board = { Lift = 1.4, Fwd = 0, Roll = 0, Pitch = 0, Yaw = 0, SpinDeg = 900, Along = 2.6 }, Hands = "None", Legs = { Spread = 1.8, Back = 0.4, Up = 1.0 }, Chest = -15 },
		Helicopter = { Points = 3200, Dir = "Side", Board = { Lift = 4.6, Fwd = 0, Roll = 0, Pitch = 0, Yaw = 0, SpinDeg = 1080 }, Hands = "Front", Legs = { Spread = 2.0, Back = 0, Up = 0.6 }, Chest = -20 },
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
