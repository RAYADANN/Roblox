--!strict
-- CardConfig: the 8 prototype ability cards (GDD v2 §5) — every number lives here. Owner: coder-combat.
-- HitRadius (v7): studs from the target's CHASSIS BOX surface (projectile size + leeway), not from its centre.
-- UI reads Name / Rarity / Description / Color (player-facing text: English only, no emoji, GDD v2 §0; icons = Shared.CardIcons pictures). Cones are HALF-angles (±deg around the nose).
-- Adding a card: an entry here + src/server/ItemService/Cards/<Id>.luau with Fire(kart, ctx).
-- RULE (Daniil 04.11 16:01): every card kills a 100 HP car when ~70% of its projectiles land (Damage per card is set
-- so). No stuns / slows / knockback anywhere. Only exception: FrostCannon freezes (no damage) and RAMMING a frozen
-- car destroys it (credited to the rammer). CombatAutotest "rule70" checks the numbers.

local rgb = Color3.fromRGB

local CardConfig = {}
CardConfig.KillHP = 100 -- every car's HP since v6 (rule 70% is measured against it)

-- v5 (Daniil 04.11 14:41): EnergyWave removed; HomingRockets (Rocket Salvo, Epic) + BlackHole (Legendary) added
-- v8 (Daniil 04.11, skills v6): + SpiritWave (L), RubberFist (L), SwordRain (M); BlackHole is shown as "Hollow Void"
-- v9 (skills v6, vfx batch 5): + LaserRifle (R), SawBoomerang (R), ChainLightning (E), ShadowClones (E)
-- v10 (skills v6, vfx batch 6): + Shotgun (C), Rocket (C), SeekerMissile (R), TeslaCoil (R)
-- v12 (skills v6, vfx batch 7): + BarrelBomb (C), SpikeTrap (C), Firework (C), LightningStorm (E) — all 24
CardConfig.Order = { "MachineGun", "FrostCannon", "TrampolineMine", "Shotgun", "Rocket", "BarrelBomb", "SpikeTrap",
	"Firework", "BowlingBall", "Turret", "LaserRifle", "SawBoomerang", "SeekerMissile", "TeslaCoil", "SkyHammer",
	"HomingRockets", "ChainLightning", "ShadowClones", "LightningStorm", "SpiritWave", "RubberFist", "BlackHole",
	"MeteorRain", "SwordRain" }
CardConfig.DefaultDeck = { "MachineGun", "FrostCannon", "HomingRockets", "BlackHole" }
CardConfig.DeckSize = 4

CardConfig.RarityColor = {
	Common = rgb(200, 205, 215),
	Rare = rgb(70, 160, 255),
	Epic = rgb(180, 90, 255),
	Legendary = rgb(255, 190, 40),
	Mythic = rgb(255, 70, 110),
}

CardConfig.Cards = {
	MachineGun = {
		Name = "Machine Gun",
		Rarity = "Common",
		Description = "A burst of 8 bullets forward with light auto-aim. 6 hits destroy a car",
		Icon = "",
		Bullets = 8,
		Damage = 17, -- per bullet: 6 of 8 (75%) = 102 kills 100 HP (rule 70%, Daniil 04.11 16:01)
		Interval = 0.08,
		Speed = 130, -- + the shooter's forward speed (Daniil 04.11 14:59: "too fast"; was 220). Each bullet leaves the CURRENT muzzle
		Range = 200,
		ConeDeg = 14, -- auto-aim half-angle to pick a target
		KeepConeDeg = 35, -- the rest of the burst stays on that target while it is inside this cone
		HitRadius = 1.8, -- v7 from the chassis box (was 3.6 from a 1.5 sphere at the centre)
		Lead = true, -- aim at where the target will be when the bullet arrives
		HomingDeg = 60, -- deg/s each bullet may turn toward its target (light aim assist, a hard dodge still escapes)
		Height = 2.2,
	},
	-- [Placeholder] 3rd common slot until Daniil sends the new card list (lead 03.11 23:44). Own VFX since
	-- vfx batch 1 (04.11): Fx.FrostShot / Fx.FrostHit + ice aura from FrozenUntil (FxCards/FrostCannon).
	FrostCannon = {
		Name = "Frost Cannon",
		Rarity = "Common",
		Description = "Fires an ice ball straight ahead: it freezes the car it hits for 1.5 s. Ram a frozen car to destroy it",
		Icon = "",
		FxAs = "Frost", -- vfx batch 1: own events FrostShot / FrostHit (FrostCannon.luau calls them directly)
		Damage = 0, -- v6: freeze only; the kill is the ram (RoundService/Status ram check)
		FreezeTime = 1.5,
		-- ram kill: any rival chassis touching a frozen car (edge gap ≤ RamReach) while closing ≥ RamMinSpeed
		RamReach = 2.5,
		RamMinSpeed = 6,
		RamCheck = 0.05,
		ChargeTime = 0.25, -- Daniil 04.11 14:59: a short charge, then a slow visible ice ball
		Speed = 50, -- was 200 ("the shot is too fast"); + the shooter's forward speed
		Range = 150,
		-- v7 (Daniil 04.11 16:34): no aim assist at all, the ball flies straight along the nose. ConeDeg is only the
		-- bots' "fire when the rival is this close to my nose" half-angle now (BotService.Shoot uses ConeDeg - 3).
		ConeDeg = 8,
		HitRadius = 2.0, -- from the chassis box (ball 1.6)
	},
	TrampolineMine = {
		-- id kept as TrampolineMine (assets, Fx, decks); shown to players as "Fire Mine" (Daniil 03.11)
		Name = "Fire Mine",
		Rarity = "Common",
		Description = "Drops 3 mines behind you. A rival who drives onto one is destroyed",
		Icon = "",
		Damage = 100, -- one triggered mine = a kill (rule 70%); the burn below is only the look now
		BurnTick = 5, -- then 4 × 5 over 3 s = 20 burn
		BurnTicks = 4,
		BurnInterval = 0.75,
		-- Daniil 04.11 14:59: 3 mines in a small fan behind, no timer: only a RIVAL driving onto one sets it off
		Count = 3,
		Spread = 5, -- studs between neighbouring mines (sideways)
		BackGap = 2.5, -- studs behind the chassis' back edge (the middle mine sits 1.5 further)
		Life = 35, -- then it just disappears (no blast) so mines do not pile up on the map
		TriggerPad = 0, -- trigger = mine radius (from its model) + the kart's half-width + this
		BlastRadius = 7, -- every rival this close takes the damage (no launch since 03.11)
		MaxActive = 24,
		ShotRadius = 3, -- bullets / harpoon / ball destroy a mine this close to their path
	},
	-- v10 (skills v6, shot forward): a fan of pellets along the CURRENT nose, no auto-aim. Each pellet is a ray that
	-- stops at the first car / wall within Range; nothing past Range. Pellets on one car are summed into one hit.
	Shotgun = {
		Name = "Shotgun",
		Rarity = "Common",
		Description = "A blast of 9 pellets straight ahead at close range. 6 pellets destroy a car",
		Icon = "",
		Pellets = 9,
		SpreadDeg = 18, -- half-angle of the fan (±18° around the nose)
		Jitter = 1.5, -- deg of random offset per pellet
		Range = 30, -- no damage past this
		Damage = 17, -- per pellet: 6 of 9 (67%) = 102 kills 100 HP (rule 70%)
		HitRadius = 1.0, -- from the chassis box
		PelletSpeed = 300, -- = V5.Shotgun.Pellet Speed: damage lands when the tracer arrives
		ConeDeg = 15, -- bots: fire when the rival is this close to the nose (half-angle) and within BotRange
		BotRange = 22,
	},
	-- v10 (skills v6, projectile forward): one big rocket straight along the nose (no homing). Contact fuse on a car or a
	-- wall, or it blows up by itself after Life. Damage to every rival within BlastRadius of the blast (never the shooter).
	Rocket = {
		Name = "Rocket",
		Rarity = "Common",
		Description = "Fires a big rocket straight ahead. It explodes on contact and destroys every rival in the blast",
		Icon = "",
		Speed = 85, -- + the shooter's forward speed when he drives faster
		Life = 2.5,
		Damage = 100,
		BlastRadius = 6, -- from the chassis box (= V5.Rocket.Boom BaseRadius)
		HitRadius = 1.4, -- contact fuse, from the chassis box (rocket body ~6 long)
		Height = 2.2, -- above the ground
	},
	-- v10 (skills v6, homing): one smart missile at the car in the lock frame (shared CardTarget rule, cone like Rocket
	-- Salvo). Turn rate is limited, so a hard swerve can still shake it off; dies after Life.
	SeekerMissile = {
		Name = "Seeker Missile",
		Rarity = "Rare",
		Description = "Fires a missile that locks onto the nearest rival ahead and chases them. Swerve hard to shake it off",
		Icon = "",
		ConeDeg = 70, -- FULL cone ahead for the target (and the lock frame)
		Range = 100,
		Speed = 65,
		HomingDelay = 0.15, -- flies straight this long, then turns
		TurnDeg = 150, -- deg/s turn limit (radius ~25 at 65)
		Life = 4,
		Damage = 100,
		BlastRadius = 4, -- from the chassis box
		HitRadius = 1.4, -- contact fuse
		Height = 2.4,
		ClimbRange = 25, -- flat distance to the target where it matches the target's height
		RetargetDeg = 35, -- target died: the nearest rival within this half-angle of the heading
	},
	-- v10 (skills v6, deploys itself): a Tesla coil behind the kart for Life s. Every ZapEvery s it strikes the nearest
	-- rival within Radius it can see (from the orb). It has HP like the Turret: rivals' shots / blasts break it.
	TeslaCoil = {
		Name = "Tesla Coil",
		Rarity = "Rare",
		Description = "Places a Tesla coil behind you for 6 s. It zaps the nearest rival in range. 2 zaps destroy a car",
		Icon = "",
		Life = 6,
		ZapEvery = 0.5,
		FirstZap = 0.6, -- s after placing (the coil rises out of the floor in 0.5 s)
		Radius = 30, -- flat studs from the coil to the rival's chassis box
		Damage = 50, -- per zap: 2 zaps kill (12 zaps per coil)
		HP = 60, -- rivals' shots / blasts take HitDamage off (4 hits)
		HitDamage = 15,
		OrbY = 9.7, -- = V5.TeslaCoil.Coil OrbY: line-of-sight checks start here
		BackGap = 4, -- studs behind the chassis' back edge
		HitRadius = 2.5, -- bullets this close to the coil's centre hit it
		Size = Vector3.new(3, 11, 3), -- server stub (hidden locally by FxCards.TeslaCoil)
		TestWait = 6.6,
	},
	-- v12 (skills v6, deploys itself): an explosive barrel behind the kart. A RIVAL touching it, or a rival's shot /
	-- blast, sets it off: Damage to every rival within BlastRadius (never the owner). Quietly gone after Life.
	BarrelBomb = {
		Name = "Barrel Bomb",
		Rarity = "Common",
		Description = "Drops an explosive barrel behind you. It blows up when a rival touches or shoots it and destroys every rival nearby",
		Icon = "",
		Life = 30,
		BackGap = 4.5, -- studs from the chassis' back edge to the barrel centre (~6 behind the car)
		Radius = 1.6, -- barrel body (= V5.BarrelBomb.Barrel, d 3.2)
		Height = 4.2,
		TriggerPad = 0.6, -- touch = chassis box within Radius + this (flat)
		BlastRadius = 10, -- from the chassis box (= V5.BarrelBomb.Boom BaseRadius)
		Damage = 100, -- a kill
		HitRadius = 1.8, -- rivals' bullets this close to the centre set it off
		ChainDelay = 0.12, -- s before a barrel caught in another blast goes off (reads as a chain)
		EndDelay = 1.0, -- s the server barrel lives after BarrelBoom (the event must find it on the clients)
		MaxActive = 24, -- = TrampolineMine.MaxActive (all owners; the oldest goes first)
	},
	-- v12 (skills v6, deploys itself): a spike plate behind the kart; the first RIVAL to drive onto it takes Damage.
	-- One use, no slow. Rivals' shots break it. Quietly gone after Life.
	SpikeTrap = {
		Name = "Spike Trap",
		Rarity = "Common",
		Description = "Drops a spike trap behind you. The first rival who drives onto it is destroyed",
		Icon = "",
		Life = 30,
		Size = 8, -- square side, studs (visual pad 7x7 + leeway)
		BackGap = 1.5, -- studs from the chassis' back edge to the trap's near edge
		TriggerPad = 0.3, -- the chassis box must reach this far into the square
		Damage = 100, -- a kill
		HitRadius = 3, -- rivals' bullets this close to the centre break it
		EndDelay = 1.0, -- s the server trap lives after SpikeHit / break (spikes sink on the clients)
		MaxActive = 24,
	},
	-- v12 (skills v6, arena-wide): fireworks into the sky, then mini rockets dive on Count random rivals (never the
	-- caster) at the spot they will be in Fall s. A marker shows the spot: turning / braking dodges.
	Firework = {
		Name = "Firework Show",
		Rarity = "Common",
		Description = "Fires a firework show into the sky. Mini rockets dive on 4 to 6 rivals anywhere on the arena. One rocket destroys a car",
		Icon = "",
		CountMin = 4,
		CountMax = 6,
		StartDelay = 1.0, -- s from the launch to the first mini rocket (shells burst at ~0.9 s)
		Stagger = 0.15, -- s between mini rockets
		Fall = 0.6, -- s from FireworkStrike (marker) to the hit
		Lead = 1.0, -- share of the rival's velocity × Fall added to the aim spot
		Radius = 4, -- strike radius, flat, from the chassis box (= V5.Firework.Marker Radius)
		Damage = 100, -- one rocket = a kill
		SkyY = 30, -- shell bursts this high above each target's floor
		Shells = 8, -- sky bursts in all (targets first, the rest around the caster)
		TestWait = 3.0,
	},
	-- v12 (skills v6, Epic, arena-wide): Duration s of lightning on random rivals (never the caster): a glowing
	-- circle Warn s at the rival's (slightly led) spot, then the strike: Damage in Radius.
	LightningStorm = {
		Name = "Lightning Storm",
		Rarity = "Epic",
		Description = "A storm over the arena for 6 seconds. Lightning strikes your rivals. One strike destroys a car",
		Icon = "",
		Duration = 6,
		Rate = 1.5, -- strikes per second
		Warn = 0.6, -- s between StormWarn and StormStrike
		Lead = 0.7, -- light lead: share of the rival's velocity × Warn
		Radius = 4, -- strike radius, flat, from the chassis box
		Damage = 100, -- one strike = a kill
		TestWait = 7.2,
	},
	BowlingBall = {
		Name = "Bowling Ball",
		Rarity = "Rare",
		Description = "A heavy ball rolls forward and bounces off walls twice. Hit three for a STRIKE!",
		Icon = "",
		Damage = 110, -- one hit kills (100 HP for every car since v6)
		Speed = 155, -- v7 (Daniil 04.11 16:34: "too slow"): ×1.72 (was 90)
		Bounces = 2,
		HitRadius = 2.6, -- from the chassis box (ball radius 2.4)
		StrikeCount = 3,
		Life = 9,
		Radius = 2.4,
	},
	-- Daniil 04.11 14:59 (rarity: lead): a turret beside / behind the kart that shoots the nearest rival by itself
	Turret = {
		Name = "Turret",
		Rarity = "Rare",
		Description = "Deploys a turret beside you for 8 s. It shoots the nearest rival by itself. 10 hits destroy a car",
		Icon = "",
		Life = 8,
		Range = 60,
		FireRate = 4, -- shots per second
		Damage = 10, -- per bullet: 8 s × 4/s = 32 shots, 10 hits (31%) kill — stricter than the 70% rule
		Speed = 130,
		HomingDeg = 40,
		HP = 60, -- any shot / blast that crosses it takes HitDamage off
		HitDamage = 15,
		MuzzleHeight = 2.4,
		SideGap = 2, -- studs beside the chassis' side edge
		BackGap = 1, -- studs behind its centre
	},
	-- v9 (skills v6, shot forward): a short charge (attribute Charging, Fx.LaserCharge), then an instant thin beam
	-- along the CURRENT nose, no auto-aim, up to the first wall: it passes through cars and hits every one on the line.
	LaserRifle = {
		Name = "Laser Rifle",
		Rarity = "Rare",
		Description = "Charges for a moment, then fires a laser straight ahead across the arena. Every rival on the line is destroyed",
		Icon = "",
		Charge = 0.3, -- = V5.LaserRifle.Charge attribute Time (visual)
		Range = 600, -- the beam stops at the first wall / ramp before this
		HitRadius = 1.5, -- from the chassis box: line ~3 wide
		Damage = 100, -- one hit = a kill
		MuzzleExtra = 0.4, -- CardConfig.Muzzle(chassis, 0.4) — the same point FxCards.LaserRifle draws from
		ConeDeg = 20, -- bots: fire when the rival's predicted spot is this close to the nose (half-angle)
	},
	-- v9 (skills v6, projectile forward): a spinning saw flies forward, bounces off walls (≤ Bounces), then after OutTime
	-- or the last bounce flies back to the thrower (through walls) and is caught. Every touch = Damage (2 touches kill:
	-- the throw + the way back). The same car is hit at most once per Rehit s.
	SawBoomerang = {
		Name = "Saw Boomerang",
		Rarity = "Rare",
		Description = "Throws a spinning saw that bounces off walls and flies back to you. Two hits destroy a car",
		Icon = "",
		Speed = 70, -- + the thrower's forward speed when he drives faster
		ReturnSpeed = 80, -- faster than any car (37), so the saw always comes back
		Bounces = 2,
		OutTime = 1.2, -- s flying out, then it turns back
		Life = 5, -- hard cap (lost saw)
		CatchRadius = 3, -- from the thrower's chassis box: caught
		HitRadius = 3, -- from the chassis box (disc Ø ≈ 8 at V5 Saw Scale 1.3)
		Damage = 60, -- 2 touches = 120: a kill; 1 = not
		Rehit = 0.3,
		Height = 1.5, -- carrier (disc centre) above the ground; the visual adds Saw.Height 1.2
	},
	-- v9 (skills v6, homing): instant lightning on the nearest rival ahead (shared CardTarget cone), then it jumps to
	-- the nearest rival of the last one (≤ JumpRange) Jumps times. Every car in the chain takes Damage (a kill).
	ChainLightning = {
		Name = "Chain Lightning",
		Rarity = "Epic",
		Description = "Lightning strikes the nearest rival ahead and jumps to 2 more nearby. Every rival in the chain is destroyed",
		Icon = "",
		ConeDeg = 60, -- FULL cone ahead (±30°) for the first target (and the lock frame)
		Range = 70,
		Jumps = 2,
		JumpRange = 35, -- flat studs between chassis centres
		Hop = 0.09, -- s per jump (= V5.ChainLightning.Bolt attribute Hop): the damage lands with the bolt
		Damage = 100,
		Ahead = 30, -- nobody ahead: the bolt hits the ground this far ahead (no damage)
	},
	-- v9 (skills v6, homing): 3 shadow copies of the kart (server carriers at chassis height) fan out, then chase the
	-- nearest rivals ahead (one each; fewer rivals = shared). Touching a rival = Damage (a kill) + the clone vanishes.
	ShadowClones = {
		Name = "Shadow Clones",
		Rarity = "Epic",
		Description = "Summons 3 shadow clones that chase the nearest rivals ahead. A clone that reaches a rival destroys it",
		Icon = "",
		Count = 3,
		SpreadDeg = 30, -- fan: -30 / 0 / +30 around the nose
		FanTime = 0.25, -- s straight along the fan before they home in
		Speed = 55,
		TurnDeg = 240, -- deg/s turn limit: a hard swerve at close range can still shake one off
		Life = 4,
		HitRadius = 2.2, -- from the target's chassis box (a clone is a kart-sized body)
		Damage = 100,
		ConeDeg = 120, -- FULL cone ahead for the first target (and the lock frame)
		Range = 90,
		FallbackDeg = 180, -- nobody in the cone: nearest rival anywhere in front
		FallbackRange = 120,
		RetargetRange = 90, -- a clone whose target died picks the nearest rival in front of IT
		TestWait = 4.5, -- CombatDev "v5" waits this long
	},
	SkyHammer = {
		Name = "Sky Hammer",
		Rarity = "Epic",
		Description = "Locks onto the nearest rival ahead. Its shadow chases them, then the hammer drops. Swerve to dodge",
		Icon = "",
		Damage = 150,
		Radius = 9,
		-- homing (Daniil 04.11): the shadow follows the target for TrackTime, freezes for LockTime, then the slam
		TrackTime = 0.6,
		LockTime = 0.15,
		WarnTime = 0.75, -- = TrackTime + LockTime (shadow on screen in total; bots / autotest read it)
		ConeDeg = 60, -- full cone ahead for the first pick
		Range = 70,
		FallbackDeg = 180, -- full angle (≤ 90° each side): nearest rival anywhere in front
		FallbackRange = 120,
		Ahead = 25, -- nobody ahead: slam this far ahead of where the shooter will be (old behaviour)
		LeadWithShooter = true,
	},
	-- v5 (Daniil 04.11): a fan of homing rockets forward. Cones here are FULL angles (lead brief), halved in code.
	HomingRockets = {
		Name = "Rocket Salvo",
		Rarity = "Epic",
		Description = "Fires a fan of 6 homing rockets forward. Each one locks onto the nearest rival ahead. 4 hits destroy a car",
		Icon = "",
		Count = 6,
		SpreadDeg = 25, -- launch fan: ±25° around the nose
		Speed = 75,
		HomingDelay = 0.2, -- flies straight this long, then turns toward a target
		TurnDeg = 240, -- deg/s turn limit (turn radius ~18 at 75): a hard swerve still shakes off 1-2 rockets
		ConeDeg = 70, -- full cone around the rocket's heading to pick a target
		Range = 90,
		Life = 2.5,
		Damage = 26, -- per rocket: 4 of 6 (67%) = 104 kills 100 HP (rule 70%)
		BlastRadius = 4,
		HitRadius = 1.2, -- contact fuse, from the chassis box
		Height = 2.2, -- above the ground
		ClimbRange = 25, -- flat distance to the locked target where the rocket matches its height
	},
	-- v5 (Daniil 04.11): a slow sphere forward; the blast kills everyone inside. No pull (Daniil: no "pull without damage").
	-- id stays BlackHole (assets, Fx, decks); shown to players as "Hollow Void" (v8, skills v6)
	BlackHole = {
		Name = "Hollow Void",
		Rarity = "Legendary",
		Description = "A sphere of void flies forward and implodes on contact: every rival inside is destroyed",
		Icon = "",
		Speed = 55, -- v7 (Daniil 04.11 16:34: "too slow"; was 28)
		ConeDeg = 40, -- full cone ahead for the weak homing (and the lock frame, shared/CardTarget)
		Range = 120,
		TurnDeg = 25, -- deg/s: weak steer toward the target
		Life = 3, -- explodes by itself after this long
		Damage = 999,
		BlastRadius = 10,
		HitRadius = 2.2, -- touch radius from the chassis box (sphere radius + a bit)
		Radius = 1.8, -- placeholder sphere radius
		Height = 3,
	},
	-- v8 (skills v6): anime energy beam. Charge (attribute Charging), then a beam along the CURRENT nose for Duration:
	-- it rides the kart (FxCards.SpiritWave follows the chassis every frame, the server line does the same). A rival
	-- inside the line takes DPS per second of contact: 0.7 s (70% of the 1.0 s pass) = 105 kills 100 HP.
	SpiritWave = {
		Name = "Spirit Wave",
		Rarity = "Legendary",
		Description = "Charges up, then fires a huge energy beam straight ahead. Sweep it over a rival to destroy them",
		Icon = "",
		Charge = 0.6, -- read by FxCards.SpiritWave too
		Duration = 1.0, -- beam time (FxCards.SpiritWave)
		Range = 80, -- beam length (FxCards.SpiritWave)
		Width = 6, -- beam width (FxCards.SpiritWave); hit = chassis box within Width/2 + HitPad of the axis
		HitPad = 0.5,
		Tick = 0.1, -- s between hit checks (damage = DPS × real elapsed time)
		DPS = 150, -- 0.7 s in the beam = 105
		Damage = 150, -- = full 1.0 s pass (autotest / docs)
		ConeDeg = 6, -- bots: fire when the rival's predicted spot is this close to the nose (half-angle)
	},
	-- v8 (skills v6): a rubber fist shoots out along the nose and snaps back (FxCards.RubberFist, timing = the template
	-- attributes Inflate / Shoot / Hold / Back). The first rival on the line while it is out is destroyed. No knockback.
	RubberFist = {
		Name = "Rubber Fist",
		Rarity = "Legendary",
		Description = "A giant rubber fist shoots straight ahead and snaps back. The first rival it hits is destroyed",
		Icon = "",
		Range = 40, -- fist reach (FxCards.RubberFist reads Range)
		Inflate = 0.16, -- s before it leaves the bumper (same as V5.RubberFist.Fist attributes)
		Shoot = 0.2, -- s to full reach (contact ~0.36 s after the cast)
		Hold = 0.1,
		Back = 0.24,
		HitRadius = 3, -- from the chassis box: the fist + a light cone (~6 wide)
		Damage = 999,
	},
	-- v8 (skills v6, Mythic): for Duration golden portals open above rivals anywhere on the arena (never the caster);
	-- after 0.5-1 s a sword drops on that spot. The spot leads the rival's motion, so turning / braking dodges it.
	SwordRain = {
		Name = "Sword Rain",
		Rarity = "Mythic",
		Description = "For 6 seconds golden portals open above your rivals and swords rain down. One sword destroys a car",
		Icon = "",
		Duration = 6,
		Rate = 2, -- swords per second
		WarnMin = 0.5, -- s between the portal and the strike
		WarnMax = 1.0,
		Radius = 4, -- strike radius, flat, from the chassis box
		Damage = 100, -- one sword = a kill
		Lead = 1.0, -- share of the rival's velocity × warn time added to the aim spot
		Scatter = 1.5, -- studs of random offset around the aim spot
	},
	MeteorRain = {
		Name = "Meteor Rain",
		Rarity = "Mythic",
		Description = "For 6 seconds meteors rain down near your rivals. One meteor destroys a car",
		Icon = "",
		Damage = 100, -- one meteor = a kill (rule 70%)
		-- a short fire patch where each meteor lands: a kart inside catches Burn (2 × 5 over 1 s)
		PatchTime = 2,
		PatchRadius = 6,
		BurnTick = 5,
		BurnTicks = 2,
		BurnInterval = 0.5,
		Duration = 6,
		Rate = 3, -- meteors per second
		WarnTime = 0.7,
		Radius = 7,
		NearRival = 0.8, -- share of meteors aimed near a rival (rest: random arena points)
		Scatter = 12, -- studs around the rival's predicted spot
		CasterGap = 6, -- studs kept clear around the caster (now and 0.7 s ahead) on top of Radius
		Lead = 0.5, -- s of rival velocity added to the aim point
	},
}

-- Box (GDD §2 + Daniil 03.11): 12 points, respawn 3 s, roulette 0.5 s; full hand → the box breaks, nothing given
CardConfig.Box = {
	RespawnTime = 3,
	PickupRadius = 6.5,
	RollTime = 0.5,
	Size = 4.2,
	Hover = 1.5,
}
CardConfig.UseCooldown = 0.25

-- muzzle point of a kart: front edge of its chassis, from the chassis' own size (karts are rescaled at runtime) —
-- used by the server bullets and by the client tracers so both start at the same place on the kart
function CardConfig.Muzzle(c: BasePart, extra: number?): (Vector3, Vector3)
	local lv = c.CFrame.LookVector
	local f = Vector3.new(lv.X, 0, lv.Z)
	f = f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
	return c.Position + f * (c.Size.Z * 0.5 + (extra or 0.5)) + Vector3.new(0, c.Size.Y * 0.5, 0), f
end

function CardConfig.Get(id: string?)
	return id and CardConfig.Cards[id] or nil
end

-- "A,B,C,D" → { A, B, C, D } (only valid, unique ids; falls back to DefaultDeck when fewer than 1)
function CardConfig.ParseDeck(s: any): { string }
	local out = {}
	if type(s) == "string" then
		for id in string.gmatch(s, "[^,%s]+") do
			if CardConfig.Cards[id] and not table.find(out, id) and #out < CardConfig.DeckSize then
				table.insert(out, id)
			end
		end
	end
	if #out == 0 then
		return table.clone(CardConfig.DefaultDeck)
	end
	return out
end

function CardConfig.RandomDeck(rng: Random?): { string }
	local pool = table.clone(CardConfig.Order)
	local out = {}
	local r = rng or Random.new()
	while #out < CardConfig.DeckSize and #pool > 0 do
		table.insert(out, table.remove(pool, r:NextInteger(1, #pool)))
	end
	return out
end

return CardConfig
