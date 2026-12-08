--!strict
-- RideConfig: every number of the descent (GDD §3.4, §4, §4.4). Tune by Daniil's rides, never in code.
-- Owner: coder-ride. Units: studs, seconds, studs/s; *Deg = degrees; "1/s" = exponential rate.
-- Lean: −1..+1, + = weight toward the board nose (downhill), − = toward the tail.

local RideConfig = {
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

	-- ── Carve: body + board roll into the arc (board on edge) ───────────────────────────────────────
	CarveRollMaxDeg = 32,
	CarveRollSpeedFull = 50, -- full roll from this speed
	CarveRollMinFrac = 0.3, -- share of the roll at a crawl
	CarveRollRate = 7, -- 1/s smoothing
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
	LandBadKick = 1.4, -- sloppy landing: lean kick away from centre
	LandSidewaysOkDeg = 25, -- board vs velocity at touch-down: clean
	LandSidewaysBadDeg = 55, -- beyond → crash "landing"
	LandImpactKick = 0.012, -- backward lean kick per studs/s of impact into the ground
	LandCompressRef = 60, -- impact (studs/s) that gives full knee compression

	-- ── Balance (GDD §4.1) ──────────────────────────────────────────────────────────────────────────
	GreenHalf = 0.45, -- |Lean| ≤ this = green. THE difficulty knob (× board Stability)
	YellowHalf = 0.85, -- ≤ this = yellow; beyond = red
	RedHoldTime = 0.25, -- s in red → crash
	LeanHardLimit = 1.0, -- beyond → crash at once
	LeanClamp = 1.1,
	DisturbRefSpeed = 40, -- disturbance × (speed / 40)^1.2
	DisturbExp = 1.2,
	DisturbMax = 4, -- cap of that factor (≈ 127 studs/s)
	InputAccel = 10, -- lean accel per unit input (W/S, stick, slider)
	InputSoftLimit = 0.7, -- input loses push as Lean reaches this in its own direction (holding W ≠ instant crash)
	AirInputMul = 0.6, -- air: input still sets the lean for the landing; disturbances and self-return pause
	Damping = 4.5, -- 1/s on lean velocity
	SelfReturnLow = 8, -- spring to centre at ≤ SelfReturnLowSpeed (newbies don't fall in the first 30 s)
	SelfReturnHigh = 1.5, -- at ≥ SelfReturnHighSpeed
	SelfReturnLowSpeed = 40,
	SelfReturnHighSpeed = 90,
	YellowSpeedLoss = 0.15, -- share of speed per second in yellow
	BaseWobble = 0.5, -- continuous noise accel (× disturbance)
	IceWobble = 1.2, -- extra noise on Ice
	WobbleFreq = 1.3, -- Hz of the noise
	TurnLeanPush = 0.5, -- carving loads the tail: backward accel × steer² × disturbance
	BumpKick = 0.6, -- lean-velocity kick (× disturbance × random 0.6–1.4)
	BumpBackChance = 0.75, -- share of bumps that throw you back (the rest forward)
	BoosterKick = 0.8, -- backward (acceleration throws you back)
	SoftKick = 1.0, -- forward (a sudden stop throws you forward)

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
	CrashHop = 6, -- studs/s up added to the body velocity
	CrashSpinNose = 5, -- rad/s tumble over the nose/tail (sign = Lean)
	CrashSpinEdge = 4, -- rad/s per rad of carve roll (falls over the edge)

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
	CamYellowTrauma = 0.4, -- trauma floor at the red edge of yellow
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
	ArmWaveYellowDeg = 38, -- arms flail in yellow
	ArmWaveFreq = 2.2,
	ElbowDeg = 30,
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
		Boost = "", -- none yet (sound role)
		Creak = "", -- yellow-zone creak loop, none yet (sound role)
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
}

return RideConfig
