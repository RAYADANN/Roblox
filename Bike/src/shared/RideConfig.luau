--!strict
-- RideConfig: every number of the descent (GDD §3.4, §4, §4.4). Tune by Daniil's rides, never in code.
-- Owner: coder-ride. Units: studs, seconds, studs/s; *Deg = degrees; "1/s" = exponential rate.
-- Lean: −1..+1, + = weight toward the bike nose (downhill), − = toward the tail.
-- v2 (Daniil 23:32 «тяжёлое, но честное»): comments «было → стало» mark every number v2 changed or added.
-- Live tuning in Studio: F8 panel (Ride/DevTune.client) writes into this table and prints a line to copy back.
-- v3 (GDD §4-bis, Daniil 10.11 11:39 + 11:44): a real snowboard (edge θ / body φ / stance / switch / hockey stop) and
-- much higher speed (cruise ~110–150 on steep parts, peaks ~180–220). «v3» marks every number v3 changed or added.
-- v6 (Daniil 14:45, GDD «Правки после заезда по Terrain C»): speed +25 % (cruise 150–190, peaks 240+), every
-- speed threshold ×1.25 so the bike feels the same; walls = ramps (Ride/Wall.luau); cinematic cameras. «v6» marks it.

local RideConfig: any = {
	-- ── BICYCLE v1 (coder-ride v1, GDD §4.2–4.5, 13.11) — Bike rides on the snowboard core with these ─────────────
	-- All numbers are starting values; Daniil tunes them after a ride (F8 panel or here).
	BikeMode = true, -- true = bicycle physics / pose / landing rules; false = the old snowboard (kept for reference)
	-- pedals (W / stick up) and brakes (S / stick down / C)
	PedalInputFrom = 0.3, -- stick/key Y above this = pedalling (full at 1)
	PedalFollow = 8, -- 1/s the pedal effort follows the input
	PedalAccel = 32, -- studs/s² of pedal push at a standstill …
	PedalMaxSpeed = 60, -- … fading to 0 here (pedal ceiling; downhill the slope takes you far beyond)
	BrakeInputFrom = 0.3, -- stick/key Y below −this on the ground = brakes
	BikeBrakeDecel = 70, -- studs/s² of braking (≈ 150 → 0 in ~2 s)
	BikeBrakeGripMul = 0.75, -- × tyre grip while braking (the rear wheel skids a little)
	BikeBrakeTurnMul = 0.7, -- × turn rate while braking
	BikeBrakeSkid = 0.6, -- Skid value (sound / dust) at a hard brake from 60+ studs/s
	BikeRollFriction = 3, -- v3 1.2 → 3: studs/s² rolling resistance on dirt (coasting 60 → 0 on a flat ≈ 13 s)
	BikeBackRollBrake = 40, -- studs/s² that stop the bike rolling backwards on a rise
	-- coder-ride v3 (Daniil 13.11 22:09): a real bicycle — no push-off, coasting stops, downhill = slope only
	BikeStandStart = true, -- run start (DropIn / dev free ride): speed 0, the bike stands until W (no push-off)
	BikeHoldUntilPedal = true, -- … and is held still (foot down) even on a slope until the first W
	BikeAirDrag = 0.0004, -- studs/s² per (studs/s)² of air drag: 100 → 4, 200 → 16 (downhill top speed = slope vs this)
	BikeHoldSpeed = 2, -- studs/s: slower, no pedals and the slope can't beat rolling resistance → fully stopped
	BikeWallPushOff = 14, -- studs/s off a wall at launch on the bike (= WallPushOff; GDD §3 «любая стенка = трамплин», lead 13.11: keep)
	BikeWallKickUp = 22, -- studs/s up at a wall apex / bounce on the bike (= WallKickUp; only after riding into a wall at speed)
	BikeWallLipKickUp = 10, -- studs/s up when a wall ends under the bike (= WallLipKickUp)
	BikeBoosters = false, -- map Booster pads add speed without input — off on the bike
	BikeCleanLandBoost = false, -- CLEAN landing +10 % speed (TrickConfig.CleanSpeed*) — off on the bike
	-- ── RACE client (coder-ride race, GDD «Режимы игры v1»). Server numbers (crash time, rewards…) = RaceConfig ─────
	Race = {
		CrashSeconds = 2.5, -- s of ragdoll before the respawn (RaceConfig.CrashTime wins; GDD ≤ 2.5). RaceConfig GateSlack / MissMargin / MissedAutoRespawn / RespawnUp / Countdown / FinishGlide also win over the numbers below
		HypeKeepOnCrash = 0.5, -- share of the Hype meter kept after a race crash (SSX: a fall costs, not everything)
		GateMargin = 6, -- studs added round a gate's opening (forgiving: the game plays on the player's side)
		GateMissReach = 260, -- studs from a gate's centre: crossing its plane farther away is not «missed» (other line)
		MissedAutoRespawn = 8, -- s with MISSED CHECKPOINT → respawn at the last gate (0 = off; R does it at once)
		FallBelow = 220, -- studs below the last gate (or grid) → respawn (fell off the map)
		RespawnUp = 3, -- studs above the ground at a respawn
		RespawnAhead = 6, -- studs past the gate (toward the next one) the respawn point is
		RespawnFade = 0.18, -- s of the black fade in / out around the respawn
		AutoLeave = 15, -- s after RaceFinish (me) → back to the lobby if ui did not take the results screen
		BotInterpDelay = 0.1, -- s the bot poses render behind the newest server sample (2 ticks at 20 Hz)
		BotExtrapolate = 0.15, -- s a bot may be extrapolated past its last sample (late packet)
		BotPoseFar = 450, -- studs from the camera: farther, no bot pose (only its CFrame)
		BotPoseMid = 160, -- studs: farther, the pose updates at BotMidRate
		BotMidRate = 15, -- Hz of the pose between Mid and Far
		BotInterpFar = 900, -- studs: farther, the bot CFrame is left to replication (no smoothing)
		BotLeanDeg = 22, -- ° the bot bike leans at Steer = ±1
		BotStandSpeed = 70, -- studs/s: faster, the bot stands over the frame (like Others)
	},
	TutorialEnabled = false, -- v3: the scripted tutorial (freezes + autopilot to a kicker) is off for the bike (to redo)
	-- steering (A/D / stick X): an arc of radius R(speed)
	BikeTurnRadiusLow = 12, -- studs at a crawl (tight)
	BikeTurnRadiusHigh = 115, -- studs at full speed (wide, stable)
	BikeTurnSpeedLo = 20, -- speed where the radius starts to grow …
	BikeTurnSpeedHi = 200, -- … and where it is widest
	BikeCrawlYawDeg = 70, -- °/s minimum turn rate at a crawl (turning the bike round on the spot)
	BikeYawMaxDeg = 140, -- °/s turn rate cap
	BikeYawFollow = 9, -- 1/s the turn rate follows the steer (no snap)
	BikeLatGrip = 420, -- studs/s² sideways tyre grip (× bike Grip): above it the bike drifts
	BikeLatRate = 25, -- 1/s the tyres kill the sideways slide
	BikeLeanG = 190, -- studs/s² «gravity» for the lean: lean = atan(v·ω / this)
	BikeLeanMaxDeg = 48, -- ° max frame lean into a turn
	BikeLeanFollow = 10, -- 1/s the frame lean follows
	BikeAirLevel = 4, -- 1/s the frame levels (lean, wheel fit) in the air
	BikeBarLowDeg = 26, -- ° handlebar turn at full steer slowly …
	BikeBarHighDeg = 7, -- … and at full speed (the bars barely move fast)
	-- two wheels on the ground (render): front/rear rays pitch the frame so both wheels touch
	BikeWheelReach = 2.5, -- studs the rays look below the physics contact
	BikeWheelMaxDeg = 35, -- ° the wheel line may differ from the smoothed normal (more = ignored)
	BikeWheelFollow = 18, -- 1/s
	BikeHalfBaseDefault = 1.8, -- studs, half wheelbase until the rig tells the real one
	-- air / landing (GDD §4.4)
	BikeSpinSettleDeg = 360, -- the spin assist settles on whole turns (a bike lands front first)
	BikeRearFirstDeg = 20, -- ° nose-up at touch-down forgiven (rear wheel first = still CLEAN)
	BikeFrontFirstDeg = 12, -- ° nose-down at touch-down …
	BikeFrontFirstImpact = 25, -- … with this much impact (studs/s into the ground) = at best SLOPPY
	-- rig animation
	BikeGear = 2.2, -- wheel turns per crank turn (pedalling cadence)
	BikeCrankMaxRate = 14, -- rad/s crank cap (spinning out)
	BikeCrankMinRate = 4, -- rad/s crank at least while pedalling (setting off)
	-- rider pose (BikeRider): bike-frame studs / °
	BikeSeatLift = 0.3, -- pelvis (LowerTorso) above the Seat point
	BikeSeatBack = 0.05, -- … and behind it
	BikeStandLift = 0.85, -- standing: pelvis this much above the seat …
	BikeStandFwd = 0.45, -- … and this much forward (over the cranks)
	BikeStandFrom = 70, -- studs/s: from here the rider gets up …
	BikeStandFull = 120, -- … fully standing at this speed
	BikeStandSlopeDeg = 8, -- downhill steeper than this → standing
	BikePedalStand = 0.35, -- share of standing while pedalling hard (out of the saddle)
	BikePelvisSeatDeg = 12, -- ° pelvis tipped forward seated …
	BikePelvisStandDeg = 22, -- … and standing
	BikeChestSeatDeg = 22, -- ° chest forward seated (reach the bars) …
	BikeChestStandDeg = 30, -- … and standing
	BikeCrouchDrop = 0.55, -- studs the pelvis drops at full crouch (bunny-hop charge, landing)
	BikeCrouchPitchDeg = 10,
	BikeCrouchChestDeg = 14,
	BikeChargeCrouch = 0.9, -- crouch at a full jump charge
	BikeBrakeCrouch = 0.25, -- crouch while braking (weight back and down)
	BikeBodyLeanDeg = 8, -- ° extra body lean into the turn at the max frame lean
	BikeSteerTwistDeg = 10, -- ° shoulders / head turn into the steer
	BikeHeadLevel = 0.75, -- share of the torso tilt the neck cancels (eyes on the trail)
	BikeAnkleAbove = 0.3, -- ankle joint above the pedal point …
	BikeAnkleBack = 0.12, -- … and behind it (ball of the foot on the pedal)
	BikeWristAbove = 0.05, -- wrist joint above the grip point …
	BikeWristBack = 0.2, -- … and behind it (toward the rider)
	-- v2 tricks (Ride/BikeRider channels, Anim/BikeLib)
	BikeFootOnBar = Vector3.new(0, -0.15, 0.1), -- Cliffhanger / Lazy Boy: ankle vs the grip point (feet hooked under)
	BikeHandOnSeat = Vector3.new(0, 0.3, 0), -- Seat Grab: wrist vs the seat point
	BikeFlipPivotY = 0.2, -- Bike Flip: the bike loops round this point (rider space, studs above the HRP)
	-- dev free ride (Studio only, Ride/DevStart): the V2 map has no Lobby / DropIn yet (builder). While there is no
	-- DropIn in workspace, Play starts a free ride from the V2 lobby edge; R / crash → back to the start.
	DevFreeRide = {
		Enabled = true,
		Start = Vector3.new(0, 2560, -3030), -- V2 lobby (builder_v2: flat 660×420 around (0, 2522, −3230)), south edge
		Look = Vector3.new(0, 0, 1), -- downhill = +Z
		RestartDelay = 2.5, -- s after a crash
	},

	-- ── Speed (GDD §4.2) ─────────────────────────────────────────────────────────────────────────────
	StartSpeed = 40, -- v3 30 → 40: push-off at the gate (without initialVelocity) — snowboard only (bike: BikeStandStart)
	DropInMinSpeed = 14, -- v4: drop-in from the lobby edge starts with the walking velocity, at least this
	StartMeterGrace = 1.5, -- v4: s after the start the edge meters (catch / washout) can't finish a fall (drop-in at a crawl)
	MinSpeed = 6, -- the bike never stalls on a flat (anti-softlock) — snowboard only; the bicycle stops (v3)
	SlopeAccel = 72, -- v6 60 → 72 (reach the higher cruise as fast as before); v3 42 → 60: accel per unit sin(slope along the travel): 15° ≈ 15.5 studs/s² at low speed
	AbsoluteMaxSpeed = 265, -- v6 220 → 265 (peaks 240+); v3 140 → 220: hard ceiling; boosters/tuck peaks up to it (server RunConfig.AbsoluteMaxSpeed must be ≥ 290)
	AirOverSpeedDrag = 90, -- v9: studs/s² of air drag above AbsoluteMaxSpeed (> AirGravity: a long fall levels off) …
	AirOverSpeedMax = 15, -- v9: … and never more than this above it (server run check ≥ 290)
	OverSpeedDecay = 7, -- studs/s² back toward bike MaxSpeed after a boost (a boost lasts ~3 s)
	SnowFriction = 1.0, -- studs/s² on Snow = the flat BASE (the edge drags more, EdgeDragMul)
	IceFriction = 0.25, -- studs/s² on Ice (faster, but see IceGrip / IceWobble)
	RockFriction = 8, -- v6 14 → 8 (canyon rock is ridden now, not a crash); v5 Terrain Rock/Slate/Basalt: studs/s² — the base scrapes on stone
	RockCrashSpeed = 1e9, -- v6 95 → off (Daniil: only Obstacles and very bad landings crash); v5: riding onto rock this fast = crash
	RockLandCrash = 120, -- v6 45 → 120 (only a really bad landing); v5: landing on rock with this much impact (studs/s into it) = crash "Impact"
	EdgeDragMul = 2, -- v3: friction × (1 + this × edge engagement): a carving edge drags more than the flat base
	FinishBrake = 28, -- studs/s² after the Finish: the rider glides to a stop
	-- Bike stats when BikeConfig has no entry. MaxSpeed: slope pull fades to 0 there (quadratic).
	-- Stability: × green-zone width and × self-return. Grip: × sideways grip. 1 = starter bike.
	BikeDefaults = { MaxSpeed = 90, Stability = 1, Grip = 1 },
	MaxSpeedMul = 1.62, -- v6 1.3 → 1.62 (Rookie 146, tuck 164, lean fwd ~185; Comet 211 → 236); v3 1.0 → 1.3: × every bike's MaxSpeed (Rookie 90 → 117, Comet 130 → 169; + tuck ×1.12)

	-- ── Fore/aft lean changes the physics, not only the bar (v2 new) ─────────────────────────────────
	-- forward (nose down): less drag, harder pull, higher top speed — but bumps throw you further over the nose.
	-- back (tail down): brakes and lifts the nose; at speed the tail overloads easily (see ToppleBackMul).
	LeanFwdAccel = 0.9, -- new: slope pull × (1 + this × forward lean) → +27% at Lean 0.3, +70% at the red edge
	LeanFwdMaxSpeed = 0.3, -- new: bike MaxSpeed × (1 + this × forward lean)
	LeanFwdDrag = 0.6, -- new: friction × (1 − this × forward lean)
	LeanBackBrake = 26, -- new: studs/s² braking × back lean (full back ≈ a hard heel slide)
	LeanBackMaxSpeed = 0.35, -- new: MaxSpeed × (1 − this × back lean)
	BikePitchDeg = 7, -- new: bike/body pitch per unit Lean (nose dips forward, lifts back) — readable at a glance

	-- ── Tuck (GDD §4.3: +speed, −turn, +stability) ──────────────────────────────────────────────────
	AutoTuckSpeed = true, -- Daniil 11.11: прирост скорости Tuck всегда включён (Shift больше не нужен для скорости)
	TuckBlend = 6, -- 1/s in/out
	TuckAccelMul = 1.3, -- slope pull ×
	TuckMaxSpeedMul = 1.12, -- MaxSpeed ×
	TuckTurnMul = 0.6, -- v3: × edge at full input in Tuck (less turn)
	TuckDisturbMul = 0.75, -- balance disturbances ×

	-- ── Snowboard v3 (GDD §4-bis, Ride/Edge.luau + Controller) ─────────────────────────────────────────────
	-- Edge θ (the bike on its toe/heel edge, the player's A/D / stick X) carves R ≈ SidecutRadius·cos θ. The edge holds
	-- LeanG·tan(θ + AngOutDeg) studs/s² sideways; over it the bike skids (braking + Skid). The body inclination φ
	-- follows atan(F/LeanG) with inertia. Falls: CATCH (new edge bites while the body leans the old way; sideways
	-- slide on a flat/downhill edge at speed; bump while flat at speed) and WASH (body leans further in than the force
	-- holds — too much edge slow, ice). Modelled in Python on 40/80/120/150 (see docs/reports/coder-ride_v1.md v3).
	SidecutRadius = 170, -- v3: studs; carve radius at θ: 170·cos θ (30° → 147, 55° → 98). Carving radius ↑ = wider arcs
	LeanG = 160, -- v3: studs/s² "gravity" for the inclinations (game scale; φ = atan(F / LeanG))
	EdgeMaxDeg = 55, -- v3: θ at full input
	LowSpeedEdgeMin = 0.55, -- v4: share of EdgeMaxDeg at full input at a crawl …
	LowEdgeLo = 15, -- v4: … up to this speed, full from LowEdgeHi
	LowEdgeHi = 75, -- v6 60 → 75
	EngageDeg = 2, -- v3: below = the flat base (no carve)
	EngageFullDeg = 8, -- v3: fully engaged edge from here
	FlatDeg = 3, -- v3: attribute Edge = "Flat" below this
	EdgeRateDeg = 320, -- v3 (was 120 body roll): °/s the bike rolls edge to edge (ankles/knees are quick; the body is not)
	ToeRateMul = 1.2, -- v3: toe edge comes quicker («резче», easier to over-do)
	HeelRateMul = 0.9, -- v3: heel slower, steadier
	ToeRadiusMul = 0.92, -- v3: toe carves a bit tighter
	SwitchEdgeRateMul = 0.75, -- v3: switch: slower edge changes
	SwitchTolMul = 0.85, -- v3: switch: smaller tolerances (catch/wash)
	SwitchStabilityMul = 0.8, -- v3: switch: × fore/aft Stability (narrower green, weaker self-return)
	AngOutDeg = 22, -- v3: edge grip covers inclinations up to θ + this (more → more grip on a light edge)
	IncMaxDeg = 75, -- v3: grip never beyond this inclination
	EdgeGripMul = 1.0, -- v3: × edge grip (F8 «сцепление канта»; × bike Grip × Difficulty)
	IceGripMul = 0.6, -- × edge grip on Ice
	EdgeLatRate = 30, -- v3: 1/s an engaged edge kills the sideways slide (up to its grip)
	BaseLatRate = 3, -- v3: 1/s on the flat base: it slides
	BaseLatGrip = 30, -- v3: studs/s² the flat base holds sideways (a mild side bank holds; steeper → put it on edge)
	SkidBrake = 22, -- v3: studs/s² braking × |sin slip| (sideways plow) — plus the edge's own grip
	KeyEdgeRise = 4, -- v3: keys: edge input builds up /s (full in 0.25 s, × Setting_TiltSensitivity)
	KeyEdgeFall = 8, -- v3: keys: lets go /s
	AnalogEdgeFollow = 14, -- v3: 1/s stick → edge input smoothing
	PivotLowDeg = 80, -- v3: °/s twisting the bike at a crawl (fades out PivotFadeLo → PivotFadeHi)
	PivotFadeLo = 20,
	PivotFadeHi = 70,
	PivotBackDeg = 60, -- v3: °/s extra pivot × weight on the tail (S): «легче развернуться»
	AlignSpeed = 8, -- v3: below this (after a stop) the bike swings back into the fall line
	AlignRateDeg = 90,
	-- body (the "инерция корпуса")
	BodyStiffness = 70, -- v3: 1/s² body spring toward the needed inclination (lower = heavier, slower transitions)
	BodyDamping = 15, -- v3: 1/s
	BodyRateDeg = 240, -- v3: °/s max inclination speed
	ForceFollow = 15, -- v3: 1/s smoothing of the sideways force the body feels
	AngInToe = 28, -- v3: angulation: the body may stay this much more upright than a toe edge (knees in)
	AngInHeel = 34, -- v3: … than a heel edge («присел на стул»)
	AngReleaseDeg = 12, -- v3: letting go never flattens the bike faster than the body comes up (bike ≥ φ − this)
	-- falls
	TolInDeg = 16, -- v4 12 → 16 «езда проще»: WASH: body may lean this much further in than the force holds
	TolInSlowDeg = 16, -- v4 10 → 16: + this at a crawl (TolSlowLo → TolSlowHi studs/s fades it)
	TolSlowLo = 25,
	TolSlowHi = 60,
	WashRate = 2.5, -- v3: wash meter fill /s × (excess/CatchRefDeg + MeterBias)
	CrossTolDeg = 36, -- v4 30 → 36 «езда проще» (× Difficulty 0.7 → 51°): CATCH «порог зацепа»: |θ new| + |φ old| beyond this (× Difficulty, × switch) at speed
	CrossSpeedLo = 50, -- v6 40 → 50; v3: no transition catch below; full from CrossSpeedHi
	CrossSpeedHi = 140, -- v6 110 → 140
	SkidFrom = 0.3, -- v3: |sin slip| from which a sideways slide can catch the downhill edge
	ChatterFrom = 50, -- v6 40 → 50; v3: skid chatter starts above this speed …
	ChatterDegPer10 = 3, -- v3: … ° per 10 studs/s: the uphill edge must be at least that high (80 → 12°, 120 → 24°)
	CatchRate = 4, -- v3: catch meter fill /s × (excess/CatchRefDeg + MeterBias)
	CatchRefDeg = 10,
	MeterBias = 0.25,
	MeterRecover = 2.5, -- v3: meters drain /s when fixed
	PreDangerMax = 0.7, -- v3: predictive warning the moment a risky move starts (Danger before the meter)
	-- hockey stop (Brake) and switch 180
	BrakeEdgeDeg = 22, -- v3: uphill edge during a hockey stop …
	BrakeEdgeSteerDeg = 18, -- v3: … + this × edge input (steer into the stop = a harder, safer edge at speed)
	BrakePivotDeg = 260, -- v3: °/s the bike swings across
	BrakeGripMul = 0.5, -- v3: × edge grip while stopping (80 → 0 in ~1 s)
	StopSpeed = 1.5, -- v3: below this with Brake held = standing still
	BrakeReleaseHold = 0.4, -- v3: s after releasing Brake before the anti-softlock minimum speed returns
	BrakeCrouch = 0.35, -- v3: extra knee bend while braking («глубокий упор»)
	BrakeArmOutDeg = 15, -- v3: arms wider while braking
	SpinRateDeg = 420, -- v3: °/s of the switch 180 (≈ 0.43 s)
	SpinEdgeDeg = 6, -- v3: the uphill edge held during the 180 (low: at speed the chatter beats it → catch)
	SpinGripMul = 0.25, -- v3: grip while spinning (the bike slides round, keeps most of the speed)
	-- bumps on the edge
	BumpFlatDeg = 6, -- v3: a bump while |θ| below this (or while sliding sideways) at speed = the downhill edge bites
	BumpEdgeKickDeg = 4, -- v3: otherwise it drives the bike deeper onto its edge (× disturbance)
	BumpCatchSpeed = 112, -- v6 90 → 112; v4 70 → 90: from this speed …
	BumpCatchFullSpeed = 165, -- v6 130 → 165; v3: … to this
	BumpCatchAdd = 0.8, -- v4 1.1 → 0.8: catch meter added (× 0.4 → 1 over that range): at 130+ flat on a bump = catch
	AngBodyShare = 0.8, -- v3: pose: pelvis tilts by this × (body − bike) inclination
	BikeHalfWidth = 0.62, -- lift so the edge, not the base, touches the snow when rolled

	-- ── Ground following ────────────────────────────────────────────────────────────────────────────
	RayLift = 3, -- ray origin above the body along the normal (copes with rises between frames)
	ProbeOffset = 1.8, -- nose/tail rays ± along the bike (3-ray average kills seam jolts)
	SnapDist = 1.5, -- v9 2.5 → 1.5 (Daniil 20:16 «приварен к земле»): studs the snow may fall away under the bike in one
	-- sub-step and still hold it (only where the crest check below keeps it on the snow: concave / flat / gentle rolls)
	-- v9 crest lift-off (GroundStep.crestLiftOff): leave the snow when it falls away faster than a free flight
	CrestLiftOff = true,
	CrestMargin = 1.15, -- × the ballistic drop ahead the snow must fall away by (higher = stays on the snow longer)
	CrestMinGap = 0.6, -- studs on top of that (voxel ripple never launches; lower = flies off smaller rolls)
	CrestLookTime = 0.12, -- s of travel ahead the crest is judged over (≈ 21 studs at 180 studs/s)
	CrestMinLook = 5, -- studs: the shortest look-ahead (slow riding)
	CrestMinSpeed = 45, -- studs/s: slower = always on the snow
	RampSnapDist = 0.3, -- leaving a Ramp: let go at once
	NormalFollow = 14, -- 1/s bike-normal smoothing on the ground
	TerrainNormalFollow = 8, -- v5: on Terrain (voxel ripple) the bike follows the 5-ray normal slower
	TerrainSideOffset = 0.9, -- v5: studs: the 2 extra edge rays on Terrain (± bike right)
	AirUpFollow = 2, -- 1/s the body levels toward world up in the air
	MinGroundUp = 0.35, -- normal.Y below this = wall, not ground
	BikeThickness = 0.22,
	MaxStepDt = 1 / 20, -- longer frames are clamped (hitch never launches the rider)
	MaxStepTravel = 2, -- v3: studs per physics sub-step (v6: 265 studs/s at 60 fps = 3 sub-steps, at 20 fps 7; seams/ramps never skipped)
	MaxSubSteps = 8, -- v3: cap per frame

	-- ── Air / ramps (GDD §3.5, §12.1) ───────────────────────────────────────────────────────────────
	RampsEnabled = true, -- false = Ramp parts are plain ground (no launch)
	RampPop = 14, -- v5 10 → 14: extra studs/s along the ramp normal at take-off
	RampSizePop = { S = 0, M = 8, L = 18, XL = 30 }, -- v5: + studs/s by the Ramp's Size attribute (SSX giant airs)
	AirGravity = 60, -- v5 120 → 60 (SSX; the Zone1 park jumps are built for 60 — level-designer v2): studs/s² in the air
	HangMul = 0.8, -- v5: gravity × this at the apex (mild: the park's jump arcs assume a plain 60) (|vertical speed| → 0) — the SSX hang …
	HangVy = 30, -- v5: … fading out by this vertical speed
	MaxAirTime = 9, -- v5 6 → 9: s; longer = fell off the world → crash "fall"
	LandMinAir = 0.25, -- shorter hops aren't judged (v4: the landing judgement itself → TrickConfig)
	-- v10 micro-air (Daniil 19:39 «на скорости кочки подбрасывают на 10 см — и начинаются трюки»): a take-off that is
	-- not a real jump (no ollie / kicker / wall / rail) is a micro-air when its ballistic forecast at the lip stays
	-- under BOTH limits: A/D keep carving, W/S lean (no flip), no tricks / combo / trick pose, the landing is never
	-- judged. Outgrown in the air (a lump that was a launcher) → tricks unlock from that moment (A/D / W/S re-press).
	MicroAirEnabled = true,
	MicroAirMaxTime = 0.45, -- s: forecast flight longer than this = a real air (tricks)
	MicroAirMaxHeight = 2, -- studs above the snow (along its normal) at the apex: higher = a real air
	MicroAirSteerMul = 0.9, -- × the ground carve yaw rate while skimming (the edge keeps biting the air)
	MicroAirUpFollow = 8, -- 1/s the bike keeps meeting the snow below (lands flush, like a concave roll)
	MicroAirPredictDt = 0.04, -- s: forecast step (≤ 12 rays per take-off)
	LandImpactKick = 0.008, -- backward lean kick per studs/s of impact (knees absorb)
	LandLeanCrash = 0.75, -- |Lean| at touch-down → crash "landing" over nose/tail (Balance.LandCrash)
	AirLeanReturn = 3, -- v4: 1/s² fore/aft lean returns to centre in the air / on a rail (W/S = flip there)
	CrashAirSpinKeep = 0.8, -- v4: share of the air spin/flip the ragdoll keeps when crashing in the air
	LandCompressRef = 60, -- impact (studs/s) that gives full knee compression

	-- ── Balance fore/aft (GDD §4.1; v2 = inverted pendulum) ─────────────────────────────────────────
	GreenHalf = 0.36, -- v4 0.32 → 0.36 «езда проще» (× Difficulty 0.7 → ×1.28 = 0.46): |Lean| ≤ this = green (× bike Stability × Difficulty)
	YellowHalf = 0.78, -- 0.85 → 0.78: ≤ this = yellow; beyond = red
	RedHoldTime = 0.3, -- v4 0.2 → 0.3: s in red → crash
	LeanHardLimit = 1.0, -- beyond → crash at once
	LeanClamp = 1.1,
	DisturbRefSpeed = 68, -- v6 55 → 68; v3 40 → 55 (speeds ×1.35): disturbance × (speed / 55)^1.2
	DisturbExp = 1.2,
	DisturbMax = 4, -- cap of that factor (v6 ≈ 215 studs/s)
	InputAccel = 10, -- lean accel per unit input (W/S, stick, slider; keys/pad × Setting_TiltSensitivity)
	InputSoftLimit = 0.45, -- v4 0.7 → 0.45 «езда проще»: input loses push as Lean reaches this (≈ the green edge)
	InputSoftCut = 1.0, -- v4 0.85 → 1.0: holding W parks you at the green edge (Studio sim: W held 8 s = over the nose before). v2: push lost at InputSoftLimit. Holding W parks you in yellow
	--   up to ~70 studs/s; faster the topple wins → holding W = over the nose in ~1 s (tap it, don't hold it)
	AirInputMul = 0.6, -- air: input still sets the lean for the landing; disturbances and self-return pause
	Damping = 4.0, -- 4.5 → 4.0: 1/s on lean velocity (less "mud", the body keeps moving)
	SelfReturnLow = 5, -- 8 → 5: spring to centre at ≤ SelfReturnLowSpeed (you still stand by yourself slowly)
	SelfReturnHigh = 1.2, -- v4 0.6 → 1.2 «езда проще» (W held at 130 no longer tips you over by noise); v2 1.5 → 0.6: at ≥ SelfReturnHighSpeed almost nothing holds you but your hands
	SelfReturnLowSpeed = 56, -- v6 45 → 56; v3 35 → 45
	SelfReturnHighSpeed = 145, -- v6 115 → 145; v3 85 → 115
	Topple = 0.7, -- v4 1.0 → 0.7 «езда проще»; v2: pendulum pull away from centre (1/s² × Lean) at ≥ ToppleSpeedHigh — "ты не устоишь сам"
	ToppleSpeedLow = 75, -- v6 60 → 75; v3 45 → 60: no topple below
	ToppleSpeedHigh = 175, -- v6 140 → 175; v3 105 → 140: full topple from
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
		Level = 0.7, -- v4 1.0 → 0.7 «езда проще, кайфово сразу» (GDD §3-bis): risk moves to tricks and landings
		Mul = { Green = 1, Disturb = 1, SelfReturn = 1, Topple = 1, EdgeCatch = 1, EdgeGrip = 1 }, -- v3: EdgeCatch × catch tolerances
		Exp = { Green = -0.7, Disturb = 1, SelfReturn = -1, Topple = 1, EdgeCatch = -1, EdgeGrip = -0.5 },
	},

	-- ── Track elements (GDD §3.4) ───────────────────────────────────────────────────────────────────
	BoosterAdd = 35, -- v3 25 → 35: studs/s per booster, stacks to AbsoluteMaxSpeed
	BumpRepeat = 0.45, -- s: a long Bump part kicks again after this while still inside
	BumpCompress = 0.45, -- knee compression impulse
	SoftSpeedMul = 0.65,
	SoftCompress = 0.6,
	SoftWallPush = 70, -- studs/s² outward while touching a SoftWall
	SoftWallSpeedLoss = 0.35, -- share of speed per second while touching
	SoftWallSteer = 5, -- v3: × 0.2 rad/s: motion + bike turn back from the bank together (was a nose-only turn → fake skid)
	WallProbe = 2.5, -- studs looked ahead (beyond this frame's travel) for untagged walls
	WallMaxUp = 0.35, -- normal.Y below this = wall (= MinGroundUp: anything steeper than ground)
	WallCrashSpeed = 1e9, -- v6 28 → off: untagged walls never crash (Ride/Wall: ramp or slide along)
	ContactBox = Vector3.new(4.6, 5.5, 2.4), -- (along bike, up, across) query box around the rider
	ContactBelow = 0.8, -- the box reaches this far under the deck (thin boosters on the snow)
	VolumeMargin = 0.5, -- extra studs around non-queryable volumes (Finish)
	FallKillMargin = 30, -- crash "fall" this far above workspace.FallenPartsDestroyHeight

	-- ── v6 Walls = ramps (Daniil 14:45 «любая стенка как трамплин»; Ride/Wall.luau) ─────────────────────────────
	-- Any steep surface that is not an Obstacle (Terrain canyon walls, steep banks, kerbs, untagged Parts) met at
	-- speed: the speed turns along the surface (the part going INTO it is sent up the wall), the bike sticks to it
	-- by its normal, rides up / along; at the lip, at the apex (climb speed gone) or after WallMaxTime it launches
	-- with its momentum + a kick off the wall → air → tricks. Flown into from the air = the same (the air is paid).
	WallRideEnabled = true,
	WallRideMaxUp = 0.7, -- «порог стена/склон»: normal.Y below this (steeper than ~46°) can be ridden as a wall …
	WallEnterTurnDeg = 20, -- … if it turns the surface by at least this vs the ground under the bike (no ripple)
	WallMinNormalY = -0.25, -- below = a ceiling / overhang: never ridden, slide along it
	WallRideMinSpeed = 40, -- studs/s: slower = slide along the wall (still no crash)
	WallMinInto = 3, -- studs/s into the surface needed to count as hitting it
	WallUpBias = 0.85, -- share of the speed INTO the wall that is sent up it (quarterpipe); 0 = only the glancing part
	WallKeep = 0.97, -- speed kept on a glancing entry …
	WallKeepHeadOn = 0.82, -- … and head-on (blend by the angle)
	WallMaxClimb = 150, -- studs/s: climb speed cap at entry (a 260 head-on would go 500 studs up)
	WallGravityMul = 1.0, -- × AirGravity pulling down along the wall (the arc of a wall ride)
	WallFriction = 3, -- studs/s² on the wall
	WallNormalFollow = 22, -- «прилипание»: 1/s the bike follows the wall normal (curved Terrain)
	WallSnapDist = 4, -- studs: the wall may curve away this much and still hold the bike
	WallExitUp = 0.78, -- normal.Y back above this = rideable ground again (GroundStep)
	WallNoseFollow = 10, -- 1/s the bike turns along the motion on the wall
	WallStallSpeed = 18, -- studs/s up the wall: below (after climbing) = apex → launch
	WallMaxTime = 2.2, -- s on one wall at most → launch
	WallBounceMaxUp = 0.3, -- near-vertical wall (normal.Y below) met at a glance (no climb): wall ride …
	WallBounceTime = 0.35, -- … for this long, then the bounce up (WallKickUp)
	WallPushOff = 14, -- «сила вылета»: studs/s off the wall (along its normal) at launch …
	WallKickUp = 22, -- … + up at an apex / stall launch (wall-ride bounce) …
	WallLipKickUp = 10, -- … + up when the wall ends under the bike (lip)
	WallAirUpFollow = 3.2, -- 1/s the body levels toward world up after a wall launch (vs AirUpFollow 2)
	WallVisualFollow = 16, -- 1/s the rendered rider turns onto the new surface (the physics snaps, the eye doesn't)
	WallLandYawDeg = 70, -- flown into a wall: spin error ≤ this = paid CLEAN-ish (never a crash, only an Uber)
	WallLandFlipDeg = 70, -- … flip error ≤ this

	-- ── Crash hand-off (GDD §5: ragdoll = coder-systems) ────────────────────────────────────────────
	-- v2: the tumble matches the cause (Ride.Crashed info.crashType + info.angularVelocity):
	--   OverNose (balance/landing nose-first) · OnBack (tail) · EdgeCatch (thrown onto the leaning side) ·
	--   Washout (bike slides out, fall on the inside hip) · Impact (wall/obstacle) · Fall · Generic.
	CrashHop = 6, -- studs/s up added to the body velocity
	CrashSpinNose = 7, -- 5 → 7: rad/s tumble over the nose (OverNose) / onto the back (OnBack)
	CrashBackVelMul = 0.85, -- new: OnBack keeps this share of the speed (the tail digs in)
	CrashBackHop = 9, -- new: OnBack extra hop (legs fly up)
	CrashSpinWash = 5, -- rad/s roll onto the inside hip on Washout
	CrashWashSlide = 10, -- studs/s toward the outside of the turn on Washout (the bike slides out)
	-- v3 edge catch: the bike stops, the body flies on over the caught edge (axis = along the bike)
	CatchSpinHeel = 12, -- v3: rad/s backward flip onto back/head (heel = the heaviest fall)
	CatchSpinToe = 9, -- v3: rad/s face first over the head (toe)
	CatchTravelSpin = 3, -- v3: rad/s extra tumble over the leading end
	CatchVelKeep = 0.95, -- v3: body keeps this share of the speed (it flies on)
	CatchThrow = 6, -- v3: studs/s toward the caught edge
	CatchHopHeel = 12, -- v3: studs/s up (small launch)
	CatchHopToe = 9,
	CrashImpactSpin = 6, -- new: rad/s over the nose on Impact (wall/obstacle)

	-- ── Warnings (v2 new): what tells you 0.3–0.5 s before the fall ─────────────────────────────────
	DangerEdgeYellow = 0.3, -- edge meter ≥ this shows BalanceZone "Yellow" (HUD, creak, shake)
	DangerEdgeRed = 0.75, -- ≥ this shows "Red"
	FailPoseFrom = 0.6, -- danger where the body starts to "break" (arms up, torso jerks)

	-- ── Camera (GDD §4.2, §4.4, Daniil 21:12) ───────────────────────────────────────────────────────
	CamDistance = 8.2, -- v7 12.5 → 8.2 (Daniil 16:35 «камера ближе»);
	CamHeight = 3.0, -- v7 5.0 → 3.0 (Daniil 16:35 «камера ближе»); v6 5.2 → 5.0; above the body, measured along the slope behind
	CamFocusHeight = 2.9, -- v7 2.6 → 2.9 (Daniil 16:35 «камера ближе»);
	CamLookAhead = 14, -- v7 16 → 14 (Daniil 16:35 «камера ближе»); look point along the bike down the slope
	CamSpeedPullback = 2.5, -- v7 5 → 2.5 (Daniil 16:35 «камера ближе»); v3 3.5 → 5: extra distance at full speed
	RenderFallbackAfter = 0.25, -- v9: s without a RenderStep → the ride steps in Heartbeat instead (headless tests)
	CamStiffness = 70, -- spring (follows the body, lags on acceleration)
	CamDamping = 15,
	CamYawFollow = 4.5, -- (v3, kept for reference; v6 uses the spring below)
	CamYawStiffness = 14, -- v6: heading spring (critically damped): soft, no jolt when the line bends
	CamYawDampingMul = 1.0, -- v6: × critical damping
	CamSlopeFollow = 2.5, -- v8 3 → 2.5, two low-pass stages (Terrain ripple filtered); 1/s slope-pitch follow
	CamMaxLag = 3.5, -- v7 5 → 3.5 (Daniil 16:35 «камера ближе»); v6 4 → 5, soft now (pulled back at CamLagPull, no snap): studs behind its target
	CamLagPull = 6, -- v6: 1/s the excess lag is pulled in
	CamAccelLag = 0.05, -- extra distance per studs/s² of acceleration (booster kick-back)
	CamAccelLagMax = 1.8, -- v7 2.5 → 1.8 (Daniil 16:35 «камера ближе»);
	CamFovBase = 70,
	CamFovFast = 92, -- v7 102 → 92 (Daniil 16:35 «камера ближе»); v6 100 → 102; v3 90 → 100
	CamFovSpeedLow = 50, -- v6 40 → 50; v3 30 → 40
	CamFovSpeedHigh = 250, -- v6 200 → 250; v3 120 → 200
	CamFovRate = 4,
	CamRollMul = 0.1, -- v6 0.25 → 0.1 (no seasick roll); v3: camera roll = body inclination × this
	CamRollRate = 2.5, -- v6 4 → 2.5
	-- v3 «камера — продолжение игрока»: springs on the input (all in studs / °)
	CamInputFollow = 3, -- v3: 1/s how fast the offsets follow the input (soft, no seasickness)
	CamEdgeShift = 1.6, -- v3: slide toward the edge input side
	CamEdgeLook = 4, -- v3: look point into the arc
	CamEdgeRollDeg = 2, -- v6 5 → 2; v3: bank into the arc from the input
	CamTurnLead = 0.35, -- v3: s of turn ahead the look point follows along the curving line
	CamFwdCloser = 1.4, -- v7 2.2 → 1.4 (Daniil 16:35 «камера ближе»); v3: weight forward: closer …
	CamFwdLower = 0.8, -- v7 1.4 → 0.8 (Daniil 16:35 «камера ближе»); v3: … lower …
	CamFwdLookDown = 2.5, -- v3: … and tipped down the hill
	CamBackFarther = 1.6, -- v7 2.2 → 1.6 (Daniil 16:35 «камера ближе»); v3: weight back: further …
	CamBackHigher = 1.2, -- v3: … and higher
	CamBrakeFarther = 2, -- v7 3 → 2 (Daniil 16:35 «камера ближе»); v3: braking: pulls back …
	CamBrakeHigher = 1.8, -- v3: … and up
	CamSpeedLower = 0.6, -- v7 2.2 → 0.6 (Daniil 16:35 «камера ближе»); v6 1.2 → 2.2 (low angle at speed); v3: lower at top speed (with CamSpeedPullback: speed reads)
	CamSwayPos = 0.06, -- v3: living sway on a dead straight (studs)
	CamSwayRollDeg = 0, -- v6 0.35 → 0 (no roll wobble); v3
	CamSwayFreq = 0.35, -- v3: Hz
	CamSwitchTrauma = 0.12, -- v3: small jolt when the 180 lands
	CamBrakeTrauma = 0.15, -- v3: hockey stop bite (× speed/100)
	CamTuckDistMul = 0.88, -- v7 0.82 → 0.88 (Daniil 16:35 «камера ближе»); closer to the body in Tuck
	CamTuckHeightMul = 0.8,
	CamShakePos = 0.45, -- studs at trauma 1 (shake = trauma²)
	CamShakeRotDeg = 1.2,
	CamShakeFreq = 22,
	CamTraumaDecay = 1.4, -- per second
	CamYellowTrauma = 0.3, -- v6 0.5 → 0.3 (calmer); trauma floor at full danger (either axis)
	CamSpeedTrauma = 0.1, -- v7 0.22 → 0.1 (Daniil 16:35 «камера ближе»); v6: trauma floor at full speed (× speed01²): a fine buzz at 240, nothing at cruise
	CamBumpTrauma = 0.3,
	CamBoostTrauma = 0.25,
	CamSoftTrauma = 0.35,
	CamWallTrauma = 0.3,
	CamLandTraumaPerSpeed = 0.006, -- per studs/s of landing impact
	-- v4/v5 SSX camera (docs/references/ssx «camera»)
	CamAirPullback = 6, -- v7 10 → 6 (Daniil 16:35 «камера ближе»); v6 9 → 10; v5: studs further back at full air (6 m → 10–14 m in SSX) …
	CamAirRise = 5.5, -- v7 9 → 5.5 (Daniil 16:35 «камера ближе»); v6 6 → 9; v5: … and higher (the height and the ground under the rider read)
	CamAirFrom = 0.3, -- v5: s of air before it starts …
	CamAirFull = 1.2, -- v5: … and s more to full
	CamAirIn = 1.5, -- v5: 1/s follow going out …
	CamAirOut = 4, -- v5: … coming back after the landing
	CamFocusYFollow = 6, -- v8 10 → 6 (Daniil 18:24 «камера трясётся на буграх»); v7: 1/s the look point follows bumps vertically (with velocity feed-forward; ×2 in the air)
	CamVelYFollow = 4, -- v8: 1/s low-pass of the vertical velocity used as feed-forward on the snow (lower = calmer on bumpy Terrain)
	CamFocusYMax = 1.5, -- v8 (was hard-coded): studs the smoothed look point may differ from the real one
	CamMicroAir = 0.25, -- v8: s — a landing after a shorter hop (a Terrain lump at speed) shakes / dips the camera only …
	CamMicroAirMul = 0.2, -- v8: … × this (real kickers, drops and tagged Bumps keep the full jolt)
	-- v8 zoom (Daniil 18:24 «камеру отдалять/приближать»): CamDistance = default; the player's value = Setting_CamZoom
	CamZoomMin = 6, -- studs
	CamZoomMax = 24,
	CamZoomWheelStep = 1.5, -- studs per wheel notch
	CamZoomPadRate = 12, -- studs/s while D-pad up / down is held
	CamZoomPinchGain = 1, -- pinch scale → distance (2× spread = half the distance at 1)
	CamZoomRate = 10, -- 1/s the camera eases to the new distance
	CamZoomHeightPerStud = 0.3, -- camera height + this per stud beyond CamDistance (far = a bit higher, the line reads)
	CamUberCloser = 2, -- v7 5 → 2 (Daniil 16:35 «камера ближе»); v5: studs closer during an Uber
	CamAirLookDown = 0.35, -- v6: in the air the look point drops by this × height above the snow (the drop reads) …
	CamAirLookDownMax = 14, -- v6: … at most this
	CamWallPullback = 0.6, -- v6: on a wall the camera is this share of the air pull-back / rise (the wall reads)
	CamDipStuds = 1.2, -- v4: touch-down dip (× impact share)
	CamDipKick = 25, -- v4: dip spring kick per stud
	CamDipStiffness = 250,
	CamDipDamping = 30,
	CamFovKickDecay = 30, -- v4: °/s the FOV punch fades
	CamCleanFovKick = 4, -- v4: ° punch on a CLEAN landing
	CamUberFovKick = 8, -- v5
	CamBoostFov = 8, -- v5: ° more while boosting
	CamPopTrauma = 0.05, -- v4: ollie
	CamSloppyTrauma = 0.3, -- v4
	CamUberTrauma = 0.15, -- v5
	CamBlendInTime = 0.6, -- v4: s the drop-in camera blends from the walking camera
	CrashCamDistance = 20,
	CrashCamHeight = 9,
	CrashCamStiffness = 25,

	-- ── Rider body (procedural, R15) ────────────────────────────────────────────────────────────────
	RideCrouch = 0.35, -- 0..1 knee bend while riding
	TuckCrouch = 1.0,
	AirCrouch = 0.7,
	AirOpenCrouch = 0.4, -- v4: legs reach for the snow just before a landing («тело раскрывается»)
	GrindCrouch = 0.5, -- v4: on a rail
	PopExtend = 0.6, -- v4: ollie: legs snap straight (negative knee bounce)
	KneeMaxDeg = 58, -- thigh flex at crouch 1 (knee = 2×)
	LegSpreadDeg = 15, -- stance width (feet ≈ ±1 stud along the bike)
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

	-- ── Placeholder bike (until the Blender bikes ship) ───────────────────────────────────────────
	BikeLength = 4.8,
	BikeWidth = 1.25,
	-- coder-systems v4 (Daniil 10.11: «доска в езде крупнее»): every bike model (server BikeService, statues) is
	-- ScaleTo(BikeModelScale) — FootFront/FootBack scale with it, so the IK stance follows: StanceHalf = 0.95 × scale.
	BikeModelScale = 1, -- bike v1: the bikes are built at R15 scale (was 1.3 for the snowboard decks)
	StanceHalf = 1.235, -- bindings at ± this along the bike (= 0.95 FootFront/FootBack of the 3d models × BikeModelScale)
	BindingFrontDeg = 15,
	BindingBackDeg = -6,
	BikeColor = Color3.fromRGB(40, 132, 220),
	BikeStripeColor = Color3.fromRGB(245, 248, 252),
	BikeBaseColor = Color3.fromRGB(28, 32, 40),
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
		Wind = "rbxassetid://9125742111", -- Plasma Trails Airy Whooshing Windy 1 (ProSoundEffects, 18 s), v3: replaces third-party wind_loop_02
		Land = "rbxassetid://9125964297", -- Snowboard dropping onto snow 14 (ProSoundEffects)
		Bump = "rbxassetid://9119314124", -- Snowboard setting down on snow 3 (ProSoundEffects)
		Soft = "rbxassetid://9125964303", -- Snowboard impacts onto snow 15 (ProSoundEffects)
		Boost = "", -- none yet (sound role; candidate 9114377525 in SfxConfig waits for Daniil's «да»)
		Creak = "", -- yellow/edge creak loop (sound role; candidate 9120877442 in SfxConfig waits for «да»)
		EdgeCarve = "", -- v3: own edge-carve loop (sound role); empty = the Carve recording pitched up
		Skid = "", -- v3: own skid/brake scrape loop (sound role); empty = the Carve recording pitched down
		Pop = "", -- v4: ollie «tock» (sound role); empty = the Bump recording pitched up
		Grind = "rbxassetid://9116893787", -- v4 sound: Metal Tank Scrape 4 (ProSoundEffects) rail loop; was empty = Carve pitched x1.7 = thin squeal
		GrindStart = "", -- v4: bike hits the rail (sound role); empty = the Land recording pitched up
		Uber = "", -- v5: Uber whoosh/stinger (sound role); empty = silent
	},
	AudioSpeedRef = 190, -- v6 150 → 190; v3 110 → 150: speed of full carve/wind
	CarveVolume = 0.55,
	IceCarveVolMul = 0.6,
	CarvePitchLow = 0.75,
	CarvePitchHigh = 1.1, -- v4: was 1.3 (edge loop reached x1.7 = whistle)
	WindVolume = 0.5,
	WindPitchLow = 0.8,
	WindPitchHigh = 1.1, -- v4: was 1.3
	CreakVolume = 0.4,
	EdgeScrapeVol = 0.6, -- edge loop louder × (1 + this × edge danger): the edge "screams" before it goes
	EdgeScrapePitch = 0.05, -- + pitch × edge danger
	BaseHissVol = 0.7, -- v3: flat-base hiss (soft) × carve level
	BaseHissPitch = 0.85, -- v3: lower than the edge
	EdgeCarveVol = 1.0, -- v3: engaged edge (sharp) × carve level × edge
	EdgeCarvePitch = 1.0, -- v3: higher, «резче»
	SkidVolume = 0.85, -- v3: sideways scrape / hockey stop
	SkidPitch = 0.7, -- v3: low and rough
	GrindVolume = 0.7, -- v4: rail slide loop
}

-- Difficulty multiplier for a system (see Difficulty). Read every frame → F8 changes apply at once.
function RideConfig.Diff(key: string): number
	local d = RideConfig.Difficulty
	return (d.Mul[key] or 1) * math.max(d.Level, 0.05) ^ (d.Exp[key] or 0)
end

return RideConfig
