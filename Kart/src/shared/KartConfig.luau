--!nonstrict
-- KartConfig: every tuning number for kart feel lives here (GDD §2). Tune by playing, not in code.
-- Owner: coder-kart.

local KartConfig = {
	-- v3 (03.11, GDD «Правки Daniil 23:39/23:44»): smaller, slower, grippy; auto-drift without turbo; no boost,
	-- no jumps, no wall bounce. Chassis ≈ 0.69 of v2 (VisualLength 9.4 → 6.5).
	-- v4 (04.11, Daniil 14:59): cars ×1.5 bigger (VisualLength 6.5 → 9.75; chassis, rays, hover, camera ×1.5),
	-- slower (37 studs/s), no turning on the spot, ALL cars share one set of driving stats (look only), perks off.
	-- Chassis (invisible physics box). Hovers on 4 raycast springs.
	ChassisSize = Vector3.new(5.85, 1.8, 9.0), -- v3 3.9×1.2×6.0 ×1.5
	ChassisDensity = 0.7,
	ChassisElasticity = 0, -- with ElasticityWeight 100 in KartService: walls never bounce the car
	ChassisElasticityWeight = 100,
	CornerInset = Vector3.new(2.475, 0, 3.525), -- v3 (1.65, 0, 2.35) ×1.5; -- ray origins (±X, ±Z) from chassis centre

	-- Suspension (acceleration units, mass independent)
	SuspRest = 2.4, -- v3 1.6 ×1.5; spring length below chassis bottom
	SuspStiffness = 520, -- accel per unit compression ratio
	SuspDamping = 24,
	GroundStick = 45, -- extra accel into the ground while grounded (hugs slopes/crests)
	SlopeGravityCancel = 0.8,
	AirGravityExtra = 60,
	-- ramp crests: no flying off (v3). Upward speed below CrestMaxUp is damped in the air and the car is pulled
	-- down while ground is within GroundSnapDist under it. Combat launches (faster up) are not touched.
	CrestMaxUp = 45,
	CrestUpDamp = 14,
	GroundSnapDist = 6, -- v3 4 ×1.5
	GroundSnapAccel = 260,
	KnockUpMin = 25, -- a velocity jump upward bigger than this = combat knock, not a collision

	-- Speed (studs/s). Per car in Cars; MaxSpeed here = reference for audio/camera fallbacks
	MaxSpeed = 37, -- v4: all cars (was 44–54)
	ReverseSpeed = 18, -- v3 20
	AccelFalloff = 0.55, -- accel(x) = Accel * (1 - AccelFalloff * x^2), x = speed/max
	Brake = 120, -- full speed → 0 in ~0.4 s
	IcedBrakeMul = 1.5, -- FrozenUntil (FrostCannon): stop to 0 in ~0.3 s, input ignored
	OverSpeedDrag = 60, -- above the cap (after a shove / downhill)

	-- Steering (deg/s): per car in HandlingTable
	TurnRate = 150, -- reference only (other karts' visual wheel steer)
	TurnFullAtSpeed = 14, -- v4: turn rate grows smoothly 0 → full from 0 to this speed (was 10)
	TurnInPlace = 0, -- v4 (Daniil): no turning on the spot (was 0.6). Like a real car: no speed → no turn
	GripDrift = 7, -- lateral grip in a drift: slip is redirected forward, this sets how fast velocity follows the arc
	AirTurnMul = 0.35,
	AirControlAccel = 10,

	-- Auto-drift (GDD v2 §1, kept by Daniil 23:44): starts by itself when near-full lock is held at speed for
	-- AutoDriftHold s (per Handling). Light corrections never reach the hold time. NO mini-turbo after it.
	AutoDriftSteer = 0.8, -- |steer| needed (keyboard = 1, analog stick ≥ 80%)
	AutoDriftMinThrottle = 0.3,
	AutoDriftExitSteer = 0.3,
	AutoDriftExitGrace = 0.15,
	AutoDriftOppositeTime = 0.3,
	AutoDriftCooldown = 0.3,
	DriftMinSpeed = 14,
	DriftTurnBase = 0.7, -- yaw as fraction of TurnRate when steer neutral during drift
	DriftTurnRange = 0.35, -- ± steering widens / tightens the arc
	DriftVisualAngle = 24, -- body yaw vs actual velocity (deg)
	DriftVisualAngleRange = 5,
	DriftChargeOutwardMul = 0.75,
	SparkTimes = { 0.8, 1.6, 2.6 }, -- spark levels = looks only (no turbo)

	-- Landing
	LandMinAirTime = 0.3,
	SpinOutTime = 1.2, -- used when combat calls KartService.SpinOut
	LandImpactMin = 25,

	-- Collisions (v3: no bounce, no spin; kart-kart = light shove by mass)
	ImpactMin = 10, -- unexpected delta-v (studs/s) to count as a hit
	HitGripMul = 0.25, -- grip while shoved (BumpStunTime): the push is felt, then grip returns
	BumpStunTime = 0.22,
	BumpPushExtra = 0.25,
	BumpMassExp = 0.5,
	BumpMassMax = 1.6,
	BumpMaxSpeed = 55,

	-- Uprighting / anti-softlock
	AlignRespGround = 60, -- keeps the body on our heading; any hit torque is undone at once
	AlignRespAir = 20,
	StuckResetTime = 3.0,
	FallResetY = -60,

	-- Visual (client only)
	VisualLength = 9.75, -- v3 6.5 ×1.5; -- roster models are scaled so their longest horizontal side = this
	VisualHover = 1.29, -- v3 0.86 ×1.5; -- chassis bottom height above ground at rest (= SuspRest * (1 - (g+stick)/stiffness))
	-- wheel parts: name contains one of these AND lies within a wheel radius of a wheel centre
	WheelPatterns = { "wheel", "rim", "hub", "dish", "tire", "tyre", "spoke", "bolt", "sidestripe", "caster" },
	WheelSpinMul = 1, -- visual wheel spin = speed / radius * this
	WheelSteerMax = 28, -- deg front wheels at full steer
	LeanRollMax = 3, -- v3: small, no rocking -- deg body roll in turns
	LeanPitchBrake = 1.5, -- deg nose dive on braking
	LeanPitchAccel = 1, -- deg nose up on throttle
	LeanResponse = 8,
	LandSquash = 0, -- v3: no squash
	PlaceholderSparks = true, -- coder-kart spark particles until VFX ships Fx.DriftSparks
	SparkColors = {
		Color3.fromRGB(70, 170, 255),
		Color3.fromRGB(255, 150, 40),
		Color3.fromRGB(200, 80, 255),
	},

	-- Camera (client)
	-- v3: car is smaller → closer/lower, but looks further ahead (aiming down the arena)
	-- v4: lead's 04.11 camera (15 / 8 / 2.2 / 20 / 1.2) ×1.5 with the car: same angle, car fills the same share
	CamDistance = 22.5,
	CamHeight = 12,
	CamFocusHeight = 3.3,
	CamLookAhead = 30,
	CamSpeedPullback = 1.8, -- extra distance at top FORWARD speed (v5: capped at max speed, shoves add nothing)
	CamStiffness = 60, -- spring k
	CamDamping = 13, -- spring c (≈critical)
	CamYawFollow = 8, -- how fast the camera heading follows the kart (1/s)
	CamFovBase = 70,
	CamFovSpeed = 75,
	CamDriftRoll = 2,
	-- v5: no trauma shake / FOV kicks from combat, walls or Fx (Daniil 04.11). Only a tiny jolt on own hit / own kill.
	CamJoltAmp = 0.15, -- studs, max offset
	CamJoltTime = 0.12, -- s

	-- Audio (client). Free Creator Store sounds; credits in docs/audio_credits.md
	Sfx = {
		Engine = "rbxassetid://9112787430", -- Go Kart Engine Constant 1 (ProSoundEffects)
		Skid = "rbxassetid://109487442763183", -- Tire Squealing / Screeching Loop
		Land = "rbxassetid://9114036511", -- Deep Impacts 7 (ProSoundEffects)
		Wall = "rbxassetid://9120188871", -- Toolbox Impact Wood Metal 12 (ProSoundEffects)
		SparkTick = "rbxassetid://130378474223829", -- Coin Pickup (Daily Sounds)
		Bump = "rbxassetid://9118730532", -- Rubber Ball 8 (ProSoundEffects)
	},
	EnginePitchIdle = 0.75,
	EnginePitchMax = 1.55,
	EngineVolume = 0.55,
	OtherKartVolumeMul = 0.6,
	SkidVolume = 0.5,

	-- Spawn
	AutoSpawnOnJoin = true, -- RoundService may switch this off and spawn itself via KartFactory
	DefaultVisual = "Toolbox/GoKart", -- path inside workspace._VehicleRoster (or ReplicatedStorage.KartRoster)
	DefaultCar = "GoKart",
	SkidMarks = false, -- false = vfx Fx.SkidMarks draws tyre marks (lead 03.11)
	SkidLifetime = 2.6,
	SkidWidth = 1.05, -- v3 0.7 ×1.5
	HoverBob = 0.22, -- studs, UFO visual bob
	CamScaleExp = 0.8, -- camera distance/height × Scale^this (bigger kart → camera pulls back)
}

-- Cars. v4 (Daniil 04.11 14:59): «убери все статы» — every car drives the same (BaseCar below); cars differ only
-- by look (Path). Class / Perk stay as data for the UI and for later, Perk has NO effect while PerksEnabled = false.
-- The stat fields are still filled in per car (copied from BaseCar) so old readers (combat Health.MaxHP) keep working.
KartConfig.PerksEnabled = false
KartConfig.BaseCar = { MaxSpeed = 37, Accel0to95 = 1.0, Handling = 4, MaxHP = 100, Mass = 2, Size = 1.0 } -- = v3 GoKart feel, slower
KartConfig.CarOrder = { "GoKart", "PizzaScooter", "OldTaxi", "PoliceCruiser", "GarbageTruck", "MiniTank", "UFOHover", "OfficeChairRacer" }
-- Rarity (coder 06.11, from the ui-inv mock, waits for Daniil): inventory card colour / sort only, no gameplay.
KartConfig.Cars = {
	GoKart = { Path = "Toolbox/GoKart", Class = "Light", Perk = "BoostOnKO", Rarity = "Common" },
	PizzaScooter = { Path = "Toolbox/PizzaScooter", Class = "Light", Perk = "BoostOnBox", Rarity = "Common" },
	OldTaxi = { Path = "GarageVault/OldTaxi", Class = "Medium", Perk = "QuickRespawn", Rarity = "Rare" },
	PoliceCruiser = { Path = "GarageVault/PoliceCruiser", Class = "Medium", Perk = "SeeBoss", Rarity = "Rare" },
	GarbageTruck = { Path = "GarageVault/GarbageTruck", Class = "Heavy", Rarity = "Epic" }, -- v6: CoinMagnet removed, new perk later
	MiniTank = { Path = "CrystalCore/MiniTank", Class = "Heavy", Perk = "FirstHitShield", Rarity = "Epic" },
	UFOHover = { Path = "DragonEgg/UFOHover", Class = "Odd", Perk = "Hover", Rarity = "Legendary" },
	OfficeChairRacer = { Path = "JunkCrate/OfficeChairRacer", Class = "Odd", Perk = "SpinDrift", Rarity = "Mythic" },
}
for _, car in KartConfig.Cars do
	for k, v in KartConfig.BaseCar do
		car[k] = v
	end
end
-- v3: no perk gives speed. BoostOnKO / BoostOnBox are switched off (Trigger kept as data for the next perks);
-- QuickRespawn only makes the respawn RespawnFaster s quicker (read by combat). SpinDrift = sharper drift only.
KartConfig.Perks = {
	BoostOnKO = { Trigger = "KO", Disabled = true },
	BoostOnBox = { Trigger = "Box", Disabled = true },
	QuickRespawn = { Trigger = "Respawn", RespawnFaster = 1.0 },
	SeeBoss = {},
	FirstHitShield = {},
	Hover = { HoverRestMul = 1.8, HoverDamping = 30, HoverNormalRate = 4 },
	SpinDrift = { DriftTurnMul = 1.2, DriftAngleAdd = 8 },
}
-- Stat → feel. Index = stat value 1..5.
KartConfig.HandlingTable = {
	TurnRate = { 125, 137, 150, 162, 175 }, -- deg/s
	SteerResponse = { 14, 16, 18, 20, 22 }, -- input smoothing 1/s (≈50–70 ms to full lock)
	TurnAtMaxSpeed = { 0.8, 0.83, 0.86, 0.89, 0.92 },
	AutoDriftHold = { 0.42, 0.37, 0.32, 0.28, 0.24 }, -- s of near-full lock before auto-drift
	AutoDriftMinSpeedFrac = { 0.6, 0.56, 0.52, 0.48, 0.45 }, -- × MaxSpeed
}
KartConfig.MassTable = {
	YawResponse = { 34, 30, 26, 22, 18 }, -- 1/s: weight in the turn-in (~30–55 ms), not a lag
	GripNormal = { 30, 28, 26, 24, 22 }, -- lateral grip: no slides outside a drift
	Density = { 0.45, 0.6, 0.85, 1.15, 1.5 }, -- chassis density: engine collision shares by mass
	BrakeMul = { 1.1, 1, 0.95, 0.9, 0.85 },
	Coast = { 24, 22, 20, 18, 16 },
}

local profileCache = {}
-- Derived per-car tuning. Accel at 0 is solved from Accel0to95 for accel(x) = A·(1 − f·x²):
-- t95 = (Max/A) · atanh(√f·0.95)/√f.
function KartConfig.Profile(carName: string?)
	local name = carName and KartConfig.Cars[carName] and carName or KartConfig.DefaultCar
	if profileCache[name] then
		return profileCache[name]
	end
	local car = KartConfig.Cars[name]
	local H, M = KartConfig.HandlingTable, KartConfig.MassTable
	local h, m = math.clamp(car.Handling, 1, 5), math.clamp(car.Mass, 1, 5)
	local rf = math.sqrt(KartConfig.AccelFalloff)
	local x = rf * 0.95
	local integral = 0.5 * math.log((1 + x) / (1 - x)) / rf
	local perk = KartConfig.PerksEnabled and KartConfig.Perks[car.Perk] or {}
	local p = {
		Name = name,
		Car = car,
		Perk = car.Perk,
		PerkData = perk,
		MaxSpeed = car.MaxSpeed,
		Accel = car.MaxSpeed * integral / car.Accel0to95,
		Mass = m,
		Handling = h,
		TurnRate = H.TurnRate[h],
		SteerResponse = H.SteerResponse[h],
		TurnAtMaxSpeed = H.TurnAtMaxSpeed[h],
		AutoDriftHold = H.AutoDriftHold[h],
		AutoDriftMinSpeed = H.AutoDriftMinSpeedFrac[h] * car.MaxSpeed,
		YawResponse = M.YawResponse[m],
		GripNormal = M.GripNormal[m],
		Density = M.Density[m],
		Brake = KartConfig.Brake * M.BrakeMul[m],
		Coast = M.Coast[m],
		DriftTurnMul = perk.DriftTurnMul or 1,
		DriftAngleAdd = perk.DriftAngleAdd or 0,
		Hover = KartConfig.PerksEnabled and car.Perk == "Hover",
		Size = car.Size or 1,
	}
	profileCache[name] = p
	return p
end

-- Roster path ("Toolbox/GoKart") or car name → car name (nil if the path is not one of the 8 cars).
function KartConfig.CarFromPath(pathOrName: string?): string?
	if not pathOrName then
		return nil
	end
	if KartConfig.Cars[pathOrName] then
		return pathOrName
	end
	for name, car in KartConfig.Cars do
		if car.Path == pathOrName then
			return name
		end
	end
	return nil
end

return KartConfig
