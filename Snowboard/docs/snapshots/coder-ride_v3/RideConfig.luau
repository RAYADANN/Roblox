--!strict
-- RideConfig: every number of the descent (GDD §3.4, §4, §4.4). Tune by Daniil's rides, never in code.
-- Owner: coder-ride. Units: studs, seconds, studs/s; *Deg = degrees; "1/s" = exponential rate.
-- Lean: −1..+1, + = weight toward the board nose (downhill), − = toward the tail.
-- v2 (Daniil 23:32 «тяжёлое, но честное»): comments «было → стало» mark every number v2 changed or added.
-- Live tuning in Studio: F8 panel (Ride/DevTune.client) writes into this table and prints a line to copy back.

local RideConfig: any = {
	-- ── Speed (GDD §4.2) ─────────────────────────────────────────────────────────────────────────────
	StartSpeed = 30, -- push-off at the gate
	MinSpeed = 6, -- the board never stalls on a flat (anti-softlock)
	SlopeAccel = 42, -- accel per unit sin(slope along the board): 15° ≈ 11 studs/s² at low speed → 30→80 in ~10 s
	AbsoluteMaxSpeed = 140, -- hard ceiling; boosters stack up to it
	OverSpeedDecay = 7, -- studs/s² back toward board MaxSpeed after a boost (a boost lasts ~3 s)
	SnowFriction = 1.0, -- studs/s² on Snow
	IceFriction = 0.25, -- studs/s² on Ice (faster, but see IceGrip / IceWobble)
	CarveLoss = 0.10, -- share of speed lost per second at full steer (carving bleeds speed)
	FinishBrake = 28, -- studs/s² after the Finish: the rider glides to a stop
	-- Board stats when BoardConfig has no entry. MaxSpeed: slope pull fades to 0 there (quadratic).
	-- Stability: × green-zone width and × self-return. Grip: × sideways grip. 1 = starter board.
	BoardDefaults = { MaxSpeed = 90, Stability = 1, Grip = 1 },
	MaxSpeedMul = 1.0, -- v2 new: × every board's MaxSpeed (F8 knob "max speed")

	-- ── Fore/aft lean changes the physics, not only the bar (v2 new) ─────────────────────────────────
	-- forward (nose down): less drag, harder pull, higher top speed — but bumps throw you further over the nose.
	-- back (tail down): brakes and lifts the nose; at speed the tail overloads easily (see ToppleBackMul).
	LeanFwdAccel = 0.9, -- new: slope pull × (1 + this × forward lean) → +27% at Lean 0.3, +70% at the red edge
	LeanFwdMaxSpeed = 0.3, -- new: board MaxSpeed × (1 + this × forward lean)
	LeanFwdDrag = 0.6, -- new: friction × (1 − this × forward lean)
	LeanBackBrake = 26, -- new: studs/s² braking × back lean (full back ≈ a hard heel slide)
	LeanBackMaxSpeed = 0.35, -- new: MaxSpeed × (1 − this × back lean)
	BoardPitchDeg = 7, -- new: board/body pitch per unit Lean (nose dips forward, lifts back) — readable at a glance

	-- ── Steering ─────────────────────────────────────────────────────────────────────────────────────
	TurnRateLowDeg = 105, -- deg/s at ≤ TurnSpeedLow
	TurnRateHighDeg = 52, -- deg/s at ≥ TurnSpeedHigh (wide carves at speed)
	TurnSpeedLow = 20,
	TurnSpeedHigh = 110,
	SteerRise = 5, -- input units/s toward a stronger steer (keys feel analog, no snap)
	SteerFall = 8, -- input units/s back toward centre
	SnowGrip = 9, -- 1/s sideways slip decay on Snow (× board Grip)
	IceGrip = 2.2, -- 1/s on Ice: the board drifts
	AirTurnMul = 0.5,

	-- ── Tuck (GDD §4.3: +speed, −turn, +stability) ──────────────────────────────────────────────────
	TuckBlend = 6, -- 1/s in/out
	TuckAccelMul = 1.3, -- slope pull ×
	TuckMaxSpeedMul = 1.12, -- MaxSpeed ×
	TuckTurnMul = 0.45, -- turn rate ×
	TuckDisturbMul = 0.75, -- balance disturbances ×

	-- ── Edge: the second balance axis (v2 new, Ride/Edge.luau) ────────────────────────────────────────
	-- The turn needs the body inclined by atan(v·ω / g); the body follows with inertia. Steer faster than it
	-- can roll over → CATCH an edge (crash "edge", thrown onto that side). Ask more grip than the edge holds →
	-- WASHOUT (crash "washout", board slides out, fall on the hip). Was: a cosmetic carve roll up to 32°
	-- (CarveRollMaxDeg/CarveRollSpeedFull/CarveRollMinFrac/CarveRollRate — removed).
	EdgeFollow = 10, -- new: 1/s body roll toward the needed inclination
	EdgeRateDeg = 120, -- new: °/s max roll speed (THE "перекантовка" knob: lower = flip the turn slower)
	EdgeCatchDeg = 8, -- new: ° of wrong-edge mismatch (|lean| + |need|) tolerated. Model: full A→D flip catches at
	--   ≥ 100 studs/s; a 0.15 s pause through neutral is fine up to ~130; easing in with half steer is always safe
	EdgeCatchRate = 6, -- new: catch meter fill speed (×(excess + bias)/s) → ~0.2–0.4 s warning
	EdgeWrongMinDeg = 2, -- new: the body must really lean the wrong way (not just pass through 0)
	EdgeGripAccel = 125, -- new: studs/s² sideways the edge holds (× board Grip). Snow: full steer is safe below
	--   ~135 studs/s, so only boosts + yank wash out on snow
	IceGripMul = 0.6, -- new: × on Ice. Full steer on ice washes out from ~60 studs/s, 70% steer from ~100
	EdgeUnleanedGrip = 0.55, -- new: grip share while the body hasn't leaned in yet (yank = less grip)
	EdgeWashRate = 4, -- new: washout meter fill speed
	EdgeMeterBias = 0.25, -- new: meters fill at least this fast once over the limit
	EdgeRecover = 2.5, -- new: meters drain /s when back under the limit (easing off saves you)
	WashSlide = 14, -- new: studs/s² the board drifts out as the washout meter rises (visible warning)
	AirEdgeDeg = 18, -- new: body roll from full steer in the air → a crooked landing (catch meter, not instant crash)
	BumpEdgeDeg = 4, -- new: ° a bump adds to the current inclination (× disturbance, same side) — deterministic
	LandEdgeOkDeg = 10, -- new: landing with |roll| ≤ this = clean
	LandEdgeCrashDeg = 22, -- new: beyond = caught the edge on touch-down (crash "edge"); between = catch meter
	LandEdgeCatch = 0.6, -- new: catch meter added at LandEdgeCrashDeg (scales from LandEdgeOkDeg)
	BoardHalfWidth = 0.62, -- lift so the edge, not the base, touches the snow when rolled

	-- ── Ground following ────────────────────────────────────────────────────────────────────────────
	RayLift = 3, -- ray origin above the body along the normal (copes with rises between frames)
	ProbeOffset = 1.8, -- nose/tail rays ± along the board (3-ray average kills seam jolts)
	SnapDist = 2.5, -- stay glued over crests while the ground is within this
	RampSnapDist = 0.3, -- leaving a Ramp: let go at once
	NormalFollow = 14, -- 1/s board-normal smoothing on the ground
	AirUpFollow = 2, -- 1/s the body levels toward world up in the air
	MinGroundUp = 0.35, -- normal.Y below this = wall, not ground
	BoardThickness = 0.22,
	MaxStepDt = 1 / 20, -- longer frames are clamped (hitch never launches the rider)

	-- ── Air / ramps (GDD §3.5, §12.1) ───────────────────────────────────────────────────────────────
	RampsEnabled = true, -- false = Ramp parts are plain ground (no launch)
	RampPop = 10, -- extra studs/s along the ramp normal at take-off
	AirGravity = 120, -- studs/s² (gamey, lighter than workspace gravity)
	MaxAirTime = 6, -- s; longer = fell off the world → crash "fall"
	LandMinAir = 0.25, -- shorter hops aren't judged
	LandBoost = 6, -- clean landing: +studs/s
	LandBadSpeedMul = 0.8, -- sloppy landing: speed ×
	LandBadKick = 1.4, -- sloppy landing: lean kick away from centre (× disturbance since v2)
	LandSidewaysOkDeg = 25, -- board vs velocity at touch-down: clean
	LandSidewaysBadDeg = 55, -- beyond → crash "landing"
	LandImpactKick = 0.008, -- 0.012 → 0.008: backward lean kick per studs/s of impact (knees absorb)
	LandLeanGain = 0.05, -- new: per studs/s impact × Lean: nose-down landing throws you over the nose, tail-down
	--   onto your back (deterministic)
	LandLeanCrash = 0.75, -- new (was LeanHardLimit 1.0): |Lean| at touch-down → crash "landing" over nose/tail
	LandCompressRef = 60, -- impact (studs/s) that gives full knee compression

	-- ── Balance fore/aft (GDD §4.1; v2 = inverted pendulum) ─────────────────────────────────────────
	GreenHalf = 0.32, -- 0.45 → 0.32: |Lean| ≤ this = green (× board Stability × Difficulty)
	YellowHalf = 0.78, -- 0.85 → 0.78: ≤ this = yellow; beyond = red
	RedHoldTime = 0.2, -- 0.25 → 0.2: s in red → crash
	LeanHardLimit = 1.0, -- beyond → crash at once
	LeanClamp = 1.1,
	DisturbRefSpeed = 40, -- disturbance × (speed / 40)^1.2
	DisturbExp = 1.2,
	DisturbMax = 4, -- cap of that factor (≈ 127 studs/s)
	InputAccel = 10, -- lean accel per unit input (W/S, stick, slider; keys/pad × Setting_TiltSensitivity)
	InputSoftLimit = 0.7, -- input loses push as Lean reaches this in its own direction
	InputSoftCut = 0.85, -- new (was hard-coded 0.7): push lost at InputSoftLimit. Holding W parks you in yellow
	--   up to ~70 studs/s; faster the topple wins → holding W = over the nose in ~1 s (tap it, don't hold it)
	AirInputMul = 0.6, -- air: input still sets the lean for the landing; disturbances and self-return pause
	Damping = 4.0, -- 4.5 → 4.0: 1/s on lean velocity (less "mud", the body keeps moving)
	SelfReturnLow = 5, -- 8 → 5: spring to centre at ≤ SelfReturnLowSpeed (you still stand by yourself slowly)
	SelfReturnHigh = 0.6, -- 1.5 → 0.6: at ≥ SelfReturnHighSpeed almost nothing holds you but your hands
	SelfReturnLowSpeed = 35, -- 40 → 35
	SelfReturnHighSpeed = 85, -- 90 → 85
	Topple = 1.0, -- new: pendulum pull away from centre (1/s² × Lean) at ≥ ToppleSpeedHigh — "ты не устоишь сам"
	ToppleSpeedLow = 45, -- new: no topple below
	ToppleSpeedHigh = 105, -- new: full topple from
	ToppleBackMul = 1.4, -- new: tail side topples 40% harder (on speed the tail overloads easily)
	StartGraceTime = 10, -- new: s of the run during which disturbances/topple ramp in (learn on the gentle top)
	StartGraceMul = 0.4, -- new: their share at t = 0
	YellowSpeedLoss = 0.15, -- share of speed per second off-green (either axis)
	BaseWobble = 0.6, -- 0.5 → 0.6: continuous noise accel (× disturbance)
	IceWobble = 0.6, -- 1.2 → 0.6: extra noise on Ice (ice now bites mostly through the edge: IceGripMul)
	YellowWobble = 1.2, -- new: noise × (1 + this × yellow level): yellow is really dangerous, shake grows
	NoseDownWobble = 0.5, -- new: noise × (1 + this × forward lean): fast nose-down = twitchy
	WobbleFreq = 1.3, -- Hz of the noise
	WobbleSeed = 17.3, -- new: fixed noise curve (was random per run) — same run, same wobble
	TurnLeanPush = 0.5, -- carving loads the tail: backward accel × steer² × disturbance
	BumpKick = 0.54, -- 0.6 random-sign → 0.54 always backward (× disturbance)…
	BumpLeanGain = 0.72, -- new: …+ this × Lean: nose already down → the bump throws you forward. No dice
	--   (BumpBackChance removed)
	BoosterKick = 0.8, -- backward (acceleration throws you back)
	SoftKick = 1.0, -- forward (a sudden stop throws you forward)

	-- ── Difficulty: ONE knob + per-system multipliers (v2 new) ───────────────────────────────────────
	-- Level 1 = default. Each multiplier = Mul[key] × Level^Exp[key]. Level 1.3 = narrower green, stronger
	-- disturbances/topple, weaker self-return, tighter edge. Level 0.7 = the forgiving version.
	Difficulty = {
		Level = 1.0,
		Mul = { Green = 1, Disturb = 1, SelfReturn = 1, Topple = 1, EdgeCatch = 1, EdgeGrip = 1 },
		Exp = { Green = -0.7, Disturb = 1, SelfReturn = -1, Topple = 1, EdgeCatch = -1, EdgeGrip = -0.5 },
	},

	-- ── Track elements (GDD §3.4) ───────────────────────────────────────────────────────────────────
	BoosterAdd = 25, -- studs/s per booster, stacks to AbsoluteMaxSpeed
	BumpRepeat = 0.45, -- s: a long Bump part kicks again after this while still inside
	BumpCompress = 0.45, -- knee compression impulse
	SoftSpeedMul = 0.65,
	SoftCompress = 0.6,
	SoftWallPush = 70, -- studs/s² outward while touching a SoftWall
	SoftWallSpeedLoss = 0.35, -- share of speed per second while touching
	SoftWallSteer = 5, -- 1/s heading turn back along the wall
	WallProbe = 2.5, -- studs looked ahead (beyond this frame's travel) for untagged walls
	WallMaxUp = 0.35, -- normal.Y below this = wall (= MinGroundUp: anything steeper than ground)
	WallCrashSpeed = 28, -- studs/s into an untagged wall = crash "wall"; slower = slide along
	ContactBox = Vector3.new(4.6, 5.5, 2.4), -- (along board, up, across) query box around the rider
	ContactBelow = 0.8, -- the box reaches this far under the deck (thin boosters on the snow)
	VolumeMargin = 0.5, -- extra studs around non-queryable volumes (Finish)
	FallKillMargin = 30, -- crash "fall" this far above workspace.FallenPartsDestroyHeight

	-- ── Crash hand-off (GDD §5: ragdoll = coder-systems) ────────────────────────────────────────────
	-- v2: the tumble matches the cause (Ride.Crashed info.crashType + info.angularVelocity):
	--   OverNose (balance/landing nose-first) · OnBack (tail) · EdgeCatch (thrown onto the leaning side) ·
	--   Washout (board slides out, fall on the inside hip) · Impact (wall/obstacle) · Fall · Generic.
	CrashHop = 6, -- studs/s up added to the body velocity
	CrashSpinNose = 7, -- 5 → 7: rad/s tumble over the nose (OverNose) / onto the back (OnBack)
	CrashBackVelMul = 0.85, -- new: OnBack keeps this share of the speed (the tail digs in)
	CrashBackHop = 9, -- new: OnBack extra hop (legs fly up)
	CrashSpinEdge = 10, -- 4 per rad of roll → 10 rad/s flat: EdgeCatch slam onto the side
	CrashEdgeThrow = 12, -- new: studs/s sideways throw toward the leaning side on EdgeCatch
	CrashEdgeTwist = 4, -- new: rad/s yaw added on EdgeCatch (cartwheel, not a clean roll)
	CrashSpinWash = 5, -- new: rad/s roll onto the inside hip on Washout
	CrashWashSlide = 10, -- new: studs/s toward the outside of the turn on Washout (the board slides out)
	CrashImpactSpin = 6, -- new: rad/s over the nose on Impact (wall/obstacle)

	-- ── Warnings (v2 new): what tells you 0.3–0.5 s before the fall ─────────────────────────────────
	DangerEdgeYellow = 0.3, -- edge meter ≥ this shows BalanceZone "Yellow" (HUD, creak, shake)
	DangerEdgeRed = 0.75, -- ≥ this shows "Red"
	FailPoseFrom = 0.6, -- danger where the body starts to "break" (arms up, torso jerks)

	-- ── Camera (GDD §4.2, §4.4, Daniil 21:12) ───────────────────────────────────────────────────────
	CamDistance = 12.5,
	CamHeight = 5.2, -- above the body, measured along the slope behind
	CamFocusHeight = 2.6,
	CamLookAhead = 16, -- look point along the board down the slope
	CamSpeedPullback = 3.5, -- extra distance at full speed
	CamStiffness = 70, -- spring (follows the body, lags on acceleration)
	CamDamping = 15,
	CamYawFollow = 4.5, -- 1/s heading follow
	CamSlopeFollow = 3, -- 1/s slope-pitch follow
	CamMaxLag = 4, -- studs: never further behind its target than this
	CamAccelLag = 0.05, -- extra distance per studs/s² of acceleration (booster kick-back)
	CamAccelLagMax = 2.5,
	CamFovBase = 70,
	CamFovFast = 90,
	CamFovSpeedLow = 30,
	CamFovSpeedHigh = 120,
	CamFovRate = 4,
	CamRollMul = 0.35, -- camera roll = carve roll × this (soft follow of the body lean)
	CamRollRate = 4,
	CamTuckDistMul = 0.82, -- closer to the body in Tuck
	CamTuckHeightMul = 0.8,
	CamShakePos = 0.45, -- studs at trauma 1 (shake = trauma²)
	CamShakeRotDeg = 1.2,
	CamShakeFreq = 22,
	CamTraumaDecay = 1.4, -- per second
	CamYellowTrauma = 0.5, -- 0.4 → 0.5: trauma floor at full danger (either axis)
	CamBumpTrauma = 0.3,
	CamBoostTrauma = 0.25,
	CamSoftTrauma = 0.35,
	CamWallTrauma = 0.3,
	CamLandTraumaPerSpeed = 0.006, -- per studs/s of landing impact
	CrashCamDistance = 20,
	CrashCamHeight = 9,
	CrashCamStiffness = 25,

	-- ── Rider body (procedural, R15) ────────────────────────────────────────────────────────────────
	RideCrouch = 0.35, -- 0..1 knee bend while riding
	TuckCrouch = 1.0,
	AirCrouch = 0.7,
	KneeMaxDeg = 58, -- thigh flex at crouch 1 (knee = 2×)
	LegSpreadDeg = 15, -- stance width (feet ≈ ±1 stud along the board)
	PelvisPitchDeg = 12, -- pelvis tips forward as you sink (× crouch)
	CrouchTorsoDeg = 14, -- chest forward × crouch
	TuckTorsoDeg = 26, -- extra chest forward in Tuck
	LeanTorsoDeg = 24, -- chest toward nose/tail per unit Lean
	LeanRootDeg = 8, -- pelvis toward nose/tail per unit Lean
	LeanHipShift = 0.35, -- studs the hips slide toward nose/tail per unit Lean
	TwistBaseDeg = 22, -- shoulders/pelvis open toward the nose
	TwistSteerDeg = 18, -- extra twist into the arc
	PelvisTwistShare = 0.35, -- share of the twist done by the pelvis
	HeadLookDeg = 78, -- head turns to look down the line
	HeadLevel = 0.6, -- share of torso tilt the neck cancels (eyes level)
	ArmOutDeg = 38, -- arms out for balance
	ArmOutTuckDeg = 14,
	ArmOutAirDeg = 15,
	ArmFrontDeg = 18, -- lead arm forward
	ArmBackDeg = -6, -- rear arm
	ArmTuckFrontDeg = 28,
	ArmCounterDeg = 22, -- arms swing against the Lean (counter-balance)
	ArmWaveDeg = 6, -- idle balance motion
	ArmWaveYellowDeg = 45, -- 38 → 45: arms flail in yellow / on the edge limit
	ArmWaveFreq = 2.2,
	ElbowDeg = 30,
	EdgeRefDeg = 30, -- new: inclination that reads as a full carve in the pose
	EdgeChestDeg = 14, -- new: toe-side carve: chest over the toes (heel side: back) per full carve
	EdgeHipShift = 0.35, -- new: studs the hips go over the toes / sit back over the heels per full carve
	EdgeCrouch = 0.3, -- new: extra knee bend into the arc per full carve (heel side sits lower)
	FailArmUpDeg = 55, -- new: arms thrown up as the pose breaks before a fall
	FailLeanAmp = 0.8, -- new: torso lean exaggerated × (1 + this) as the pose breaks
	FailJerkDeg = 10, -- new: torso jerk (fast noise) at full fail

	ElbowTuckDeg = 35,
	PoseStiffness = 90, -- body springs (no snaps)
	PoseDamping = 16,
	CompressStiffness = 140, -- knee bounce on bumps/landings (under-damped = a soft bounce)
	CompressDamping = 11,
	CompressKick = 7, -- compression velocity per unit impulse
	RemoteSteerRefDeg = 70, -- other riders / ghost: yaw rate (deg/s) that reads as full steer

	-- ── Placeholder board (until the Blender boards ship) ───────────────────────────────────────────
	BoardLength = 4.8,
	BoardWidth = 1.25,
	StanceHalf = 1.0, -- bindings at ± this along the board
	BindingFrontDeg = 15,
	BindingBackDeg = -6,
	BoardColor = Color3.fromRGB(40, 132, 220),
	BoardStripeColor = Color3.fromRGB(245, 248, 252),
	BoardBaseColor = Color3.fromRGB(28, 32, 40),
	BindingColor = Color3.fromRGB(30, 33, 38),

	FxSprayRate = 10, -- Hz of Fx.SnowSpray(rider, speed) updates

	-- ── Ghost (GDD §3.2) ────────────────────────────────────────────────────────────────────────────
	GhostRate = 8, -- samples/s at the start; must stay an integer power-of-two multiple (8→4→2→1): Rate is a u8 in the buffer
	GhostMaxSamples = 1200, -- ≈ 24 KB in ToBuffer (20 B/sample). On reaching it every 2nd sample is dropped and the rate halves,
	-- so the ghost always covers the whole run (150 s at 8 Hz, then 300 s at 4 Hz, 600 s at 2 Hz, 1200 s at 1 Hz).
	GhostTransparency = 0.6,
	GhostColor = Color3.fromRGB(150, 210, 255),

	-- ── Input (GDD §4.3) ────────────────────────────────────────────────────────────────────────────
	StickRadius = 60, -- px, touch steer stick
	StickDeadzone = 0.12,
	LeanTouchRange = 70, -- px of finger travel for full lean
	PadDeadzone = 0.15,

	-- ── Audio (temporary free Roblox library sounds; the sound role swaps ids here only) ────────────
	Sfx = {
		Carve = "rbxassetid://9125964572", -- Snowboard sliding scrapes 18 (ProSoundEffects), looped
		Wind = "rbxassetid://5113213873", -- wind_loop_02 (free, Creator Store)
		Land = "rbxassetid://9125964297", -- Snowboard dropping onto snow 14 (ProSoundEffects)
		Bump = "rbxassetid://9119314124", -- Snowboard setting down on snow 3 (ProSoundEffects)
		Soft = "rbxassetid://9125964303", -- Snowboard impacts onto snow 15 (ProSoundEffects)
		Boost = "", -- none yet (sound role; candidate 9114377525 in SfxConfig waits for Daniil's «да»)
		Creak = "", -- yellow/edge creak loop (sound role; candidate 9120877442 in SfxConfig waits for «да»)
	},
	AudioSpeedRef = 110, -- speed of full carve/wind
	CarveVolume = 0.55,
	IceCarveVolMul = 0.6,
	CarvePitchLow = 0.75,
	CarvePitchHigh = 1.3,
	WindVolume = 0.5,
	WindPitchLow = 0.8,
	WindPitchHigh = 1.3,
	CreakVolume = 0.4,
	EdgeScrapeVol = 0.6, -- new: carve loop louder × (1 + this × edge danger): the edge "screams" before it goes
	EdgeScrapePitch = 0.15, -- new: + pitch × edge danger
}

-- Difficulty multiplier for a system (see Difficulty). Read every frame → F8 changes apply at once.
function RideConfig.Diff(key: string): number
	local d = RideConfig.Difficulty
	return (d.Mul[key] or 1) * math.max(d.Level, 0.05) ^ (d.Exp[key] or 0)
end

return RideConfig
