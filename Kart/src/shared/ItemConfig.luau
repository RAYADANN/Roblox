--!strict
-- ItemConfig: combat numbers outside the cards (GDD v2 §2–§4, §6): match, HP, coins, leader growth, hit feel, bots.
-- Card numbers: CardConfig. Tune by playing, not in code. Owner: coder-combat.

local rgb = Color3.fromRGB

local ItemConfig = {
	-- Match (GDD §2): 8 karts, 5:00 free-for-all with respawns, score = knockouts, podium top-3 for 6 s
	Match = {
		Karts = 8, -- players + bots fill up to this
		IntroTime = 2.2, -- camera fly-over before the 3-2-1
		CountdownFrom = 3,
		MatchTime = 300,
		PodiumTime = 6,
		MinPlayers = 1,
		-- flow 07.11 (Daniil): Lobby (vote + queue) → Intro → Countdown → Play → Podium cut-scene → Lobby
		LobbyTime = 20, -- s of voting / queueing between matches (dev: workspace attribute CombatLobbyTime)
		LobbyAllQueued = 5, -- everyone on the server pressed PLAY: the lobby timer drops to this (s)
		LeaderboardInterval = 60, -- s between leaderboard refreshes (OrderedDataStore write + top read)
		LeaderboardSize = 10,
		StartBoostEnabled = false, -- Daniil 03.11: no boosts of any kind
		StartBoostTime = 1.0,
		StartBoostEarly = 0.35,
		StartBoostLate = 0.2,
		StartBoostBotChance = 0.5,
	},

	-- HP / death (GDD §2)
	Health = {
		RespawnTime = 2, -- Daniil 03.11 (was 3)
		MinRespawn = 1, -- a "respawn faster" perk never goes below this
		AutoRespawn = 5, -- players press RESPAWN after RespawnTime; the server respawns them itself after this (death screen 05.11)
		InvulnTime = 1.5,
		-- car HP squeezed into 80–150 (Daniil 03.11) until KartConfig.Cars carries the new numbers (coder-kart)
		MinCarHP = 80,
		MaxCarHP = 150,
		HideDelay = 0.35, -- the wreck explodes first, then the kart is hidden/anchored until respawn
		HazardDamage = 40,
		HazardLock = 1.2, -- no second lava hit right after being put back on the edge
		AssistWindow = 6, -- s: a lava/self death credits whoever damaged the victim last within this window
		RespawnClearance = 30, -- prefer respawn points at least this far from living karts
	},

	-- Coins (v6, Daniil 04.11): only a fixed reward per knockout, kept in kart.MatchCoins, paid out at the end
	Coins = {
		PerKO = 25,
	},

	-- Growing leader (GDD §4): streak without dying → level; Boss at 6
	Growth = {
		Levels = {
			-- v6 (Daniil 04.11 16:04): no gameplay edge for the leader — same size, same HP, no ram damage.
			-- Only the status (KING, crown/aura VFX, bots hunt him). Player-facing name: KING (code id: Boss).
			{ Streak = 2, Scale = 1.0, HP = 1.0 },
			{ Streak = 4, Scale = 1.0, HP = 1.0 },
			{ Streak = 6, Scale = 1.0, HP = 1.0 },
		},
		BossLevel = 3,
		RamEnabled = false, -- old Boss ram (RamPerMass × Mass on contact); off since v6
		RamPerMass = 9,
		RamMinSpeed = 22,
		RamCooldown = 1.0,
		RamCheck = 0.1,
		RamReach = 5.5, -- studs between chassis edges (× boss scale)
	},

	-- Hazard (lava pits): chassis inside the pit footprint and below top+Height
	Hazard = { CheckInterval = 0.1, Height = 7 },

	-- Hit feel (client). Reference: freeze frame, damage number, ping to the shooter
	Feel = {
		HitStopVictim = 0.07,
		HitStopAttacker = 0.05,
		HitStopKO = 0.09,
		TraumaVictim = 0.45,
		TraumaAttacker = 0.2,
		FovKickVictim = 7,
		FovKickAttacker = 3,
		BlinkRate = 10, -- invulnerability blink (Hz)
		BlinkTransparency = 0.7,
		SmallHit = 10, -- damage below this: no freeze frame for the victim (machine-gun bullets)
	},

	-- Bots: same KartController as the player; difficulty only changes reaction/aim/decisions.
	Bot = {
		Difficulty = "Medium",
		Levels = {
			Easy = { Reaction = 0.5, Aim = 8, FireChance = 0.6, EvadeChance = 0.3 },
			Medium = { Reaction = 0.3, Aim = 12, FireChance = 0.85, EvadeChance = 0.6 },
			Hard = { Reaction = 0.15, Aim = 16, FireChance = 1.0, EvadeChance = 0.9 },
		},
		-- v11 (04.11, Daniil: "weaken the bots, no mythic skills"). All the numbers that make bots weaker than before.
		-- Their own driving (speed, steering, unstuck, navigation) is untouched.
		Weak = {
			NoMythic = true, -- bots never hold Mythic cards: a Mythic in a bot's deck is re-rolled into a non-Mythic card
			ReactionMin = 0.6, -- s between the target becoming shootable and the shot (was Levels.Reaction 0.3)
			ReactionMax = 0.9,
			AimErrMin = 6, -- deg: the bot shoots with the target this far off its nose (random side, was 0)
			AimErrMax = 10,
			CardHoldMin = 1, -- s the bot keeps a fresh card before it may use it (was 0)
			CardHoldMax = 3,
			HomingChance = 0.6, -- multiplies the fire roll for homing cards (was 1.0)
			Homing = { SkyHammer = true, HomingRockets = true, ShadowClones = true, ChainLightning = true, SeekerMissile = true },
		},
		DecideInterval = 0.2,
		RepathInterval = 1.0,
		WaypointReach = 14,
		SteerFullAngle = 30, -- deg off-target → full steer
		-- U-turns: goal further off than this → full lock + gas so the auto-drift takes the turn
		DriftTurnAngle = 75,
		-- wall feelers: rays ahead-left/right; a wall closer than FeelerLen pushes the steer away
		FeelerLen = 16, -- 26 swerved off the upper ring's rails (03.11 A/B: 45.6 → 46.6)
		FeelerAngle = 28,
		FeelerPush = 1.2,
		PullWidth = 0, -- >0 = widen the string-pulling sight check; 2.5 cost ~10 studs/s (paths stopped pulling)
		WallMargin = 14, -- waypoints are shifted away from walls closer than this
		-- targets
		BossWeight = 120, -- studs taken off a target's distance score for being the Boss…
		GrowthWeight = 25, -- per growth level
		FrozenRamRange = 30, -- v6: a frozen rival this close (and ahead) is rammed — the frost kill (v11: 60 → 30, see Weak)
		ClaimPenalty = 55,
		HuntJitter = 40,
		HuntHold = { 3, 5.5 },
		MaxHuntersPerBot = 2,
		MaxHuntersBoss = 4,
		CloseRange = 16,
		ExtendTime = 1.4,
		ExtendDist = 70,
		RoamMin = 60,
		RoamMax = 170,
		LeadTime = 0.35,
		TurnCost = 90,
		OrbitRadius = 32, -- a box/pile closer than this and far off the nose is skipped (orbiting it at crawl speed)
		-- card use
		MachineGunRange = 150,
		FrostRange = 130,
		FrostSlowRange = 70, -- v5b: the ice ball is slow (50 studs/s) — fire only this close
		BallRange = 120,
		BallLane = 7, -- target within this many studs of the ball's straight line
		HammerSpot = 12, -- a rival predicted within this of the hammer point
		WaveLane = 5, -- target within this many studs of the beam line…
		WaveRange = 260,
		MineChaseRange = 45, -- someone behind closer than this → drop the mine
		MineHoldMax = 12, -- drop it anyway after holding this long
		CardHoldMax = 4, -- any card: after this long, fire at whoever is roughly ahead
		MeteorMinRivals = 2, -- rivals within MeteorRange to start the rain
		MeteorRange = 140,
		DangerAvoid = 13, -- steer away from hammer/meteor shadows closer than this
		-- a fresh player is not focus-fired: no bot targets/shoots players for PlayerGrace s after GO,
		-- then at most one hunter per player and PlayerFireGap s between bot shots at the same player
		PlayerGrace = 20,
		PlayerFireGap = 6,
		MaxHuntersPerPlayer = 1,
		-- lava
		JumpMinSpeed = 50,
		JumpMaxAngle = 20,
		RiskyBoxRadius = 24,
		LavaLookAhead = 34,
		JumpCommitTime = 1.3,
		LavaSlowThrottle = 0.7,
		-- stuck
		StuckTime = 1.0,
		StuckSpeed = 6,
		ReverseTime = 0.8, -- v5: karts no longer turn standing still (coder-kart 04.11): back out longer with opposite lock
		DetourTime = 1.0,
		HardStuckCount = 3, -- this many stucks within HardStuckWindow s → reset onto the nearest waypoint
		HardStuckWindow = 10,
		Names = { "Sparky", "Turbo", "Donut", "Comet", "Tyre", "Bolt", "Flash" },
	},

	-- Per-slot kart colours (slot 1 = first player)
	SlotColors = {
		rgb(255, 70, 90), rgb(60, 170, 255), rgb(255, 210, 40), rgb(120, 225, 80),
		rgb(200, 110, 255), rgb(255, 140, 40), rgb(60, 230, 210), rgb(255, 120, 200),
	},
}

return ItemConfig
