-- THE ANIME HEROES' KITS: what E (skill), R (ultimate) and Q (movement) do, and the
-- combo counter that feeds the ultimate.
--
-- Read on BOTH sides. The server carves the Stages; the client draws the same Stages,
-- so the VFX always line up with the hole that actually opens.
--
-- a Stage's Strike is the same shape as a VoxelConfig.Strikes entry and is fed straight
-- into VoxelDamageService:_beginStrike, so every Cast type that file knows works here.
--
--   Delay    seconds after the cast lands (after WindUp) before this stage starts
--   Forward  studs along the flat aim to move this stage's contact point
local HeroKits = {}

-- how strength scales a skill. Scale is the punch's own power scale (0.39 at level 1,
-- about 1.64 at the top); raised to Exponent and clamped, so progression is felt but a
-- level 1 skill is still a real skill.
HeroKits.Power = {
	Exponent = 0.6,
	Min = 0.62,
	Max = 1.45,
	-- ultimates lean a little harder on strength
	UltimateBonus = 1.1,
}

-- server side limits on a cast request
HeroKits.Net = {
	-- how far from the root the cast may start. casts start at the root, this is only
	-- a sanity bound on the heading the client sends
	MaxHeadingDrift = 0.2,
}

HeroKits.Combo = {
	-- seconds without a hit before the combo drops
	Window = 2.6,
	-- at most this many hits count per second, so a 30-sphere cast reads as a flurry,
	-- not as 30 hits in one frame
	MaxPerSecond = 14,
	-- a structure collapsing counts as extra hits
	CollapseBonus = 3,
	-- the multiplier is a MultiplierService source, so it shows in the hud breakdown
	Source = "Combo",
	Categories = { "Cash", "Strength" },
	Tiers = {
		{ At = 10, Name = "NICE", Mult = 1.1, Color = Color3.fromRGB(120, 220, 255) },
		{ At = 25, Name = "GREAT", Mult = 1.25, Color = Color3.fromRGB(110, 255, 150) },
		{ At = 50, Name = "AWESOME", Mult = 1.5, Color = Color3.fromRGB(255, 220, 70) },
		{ At = 100, Name = "INSANE", Mult = 1.75, Color = Color3.fromRGB(255, 120, 40) },
		{ At = 200, Name = "GODLIKE", Mult = 2, Color = Color3.fromRGB(255, 60, 140) },
	},
}

HeroKits.Ultimate = {
	-- charge (0..1) per counted hit. ~70 hits fills it
	PerHit = 1 / 70,
	-- extra charge every time a new combo tier is reached
	TierBonus = 0.08,
	-- hits made BY the ultimate do not refill it
	NoChargeWhileCasting = true,
}

-- THE BASIC ATTACK (LMB). damage is the old punch -- same radius, same power curve,
-- same crits -- so the economy does not move. what changes per hero is the SHAPE of
-- the crater, the vfx, and a 4 hit chain whose last hit is a FINISHER.
HeroKits.Basic = {
	-- hits in a chain; the last one is the finisher
	Chain = 4,
	-- seconds between punches before the chain resets (the punch cooldown is 0.7)
	Window = 1.6,
	-- the finisher's crater radius, as a multiplier. 1.35 wider is ~2.5x the material
	-- on that one hit, which is about +35% over a whole chain
	FinisherRadius = 1.35,
	-- how hard the finisher throws the debris, as a multiplier on the punch's impulse
	FinisherImpulse = 1.8,

	Heroes = {
		-- a SLASH: the crater is a capsule across the aim instead of a ball. the
		-- radius shrinks as the length grows so the material taken stays the same
		-- (4/3 k^3 + L k^2 = 4/3 with L 1.4 gives k ~ 0.75)
		-- Style picks the crater (Slash) and the vfx renderer:
		--   Slash      blade arcs across the hit
		--   Lightning  crackle + small ring, shockwave cone finisher
		--   Orb        energy flash, point blank orb finisher
		--   Impact     heavy shockwave, cone finisher
		--   Flame      fire burst, fire orb finisher
		-- Burst / Finish are VFX.Heroes prefabs; Tint recolours them to Color.
		Tanjiro = { Style = "Slash", SlashLength = 1.4, SlashRadius = 0.75, Color = Color3.fromRGB(70, 175, 255), Accent = Color3.fromRGB(215, 245, 255), Burst = "WaterSlash", Finish = "WaterBurst" },
		Deku = { Style = "Lightning", Color = Color3.fromRGB(70, 255, 120), Accent = Color3.fromRGB(230, 255, 240), Burst = "LightningBurst", Finish = "Shockwave" },
		Naruto = { Style = "Orb", Color = Color3.fromRGB(80, 175, 255), Accent = Color3.fromRGB(235, 250, 255), Burst = "Swirl", Finish = "Shockwave" },
	},
}

function HeroKits.BasicFor(id: string?)
	return HeroKits.Basic.Heroes[id or ""]
end

-- attribute names, one place
HeroKits.Attr = {
	SkillReady = "HeroSkillReady", -- server time the skill is ready again
	Ult = "HeroUlt", -- 0..1 charge
	Combo = "Combo",
	ComboTier = "ComboTier",
	ComboEnds = "ComboEnds", -- server time the combo drops
	Casting = "HeroCasting", -- server time the current cast ends
}

-- MOVEMENT abilities that are not the engine's Flight or Leap. keyed by the value in
-- the hero's Movement slot.
HeroKits.Movement = {
	FlowDash = {
		Style = "Dash",
		Distance = 36,
		Time = 0.24,
		Cooldown = 2.2,
		Color = Color3.fromRGB(70, 180, 255),
		Accent = Color3.fromRGB(200, 240, 255),
	},
	Shunshin = {
		Style = "Blink",
		Distance = 30,
		Cooldown = 1.8,
		Color = Color3.fromRGB(255, 160, 50),
		Accent = Color3.fromRGB(255, 255, 255),
	},
}

HeroKits.Heroes = {
	Tanjiro = {
		Display = "Tanjiro",
		Color = Color3.fromRGB(70, 180, 255),
		Accent = Color3.fromRGB(255, 120, 40),
		Prop = "Katana",
	},
	Deku = {
		Display = "Deku",
		Color = Color3.fromRGB(80, 255, 130),
		Accent = Color3.fromRGB(230, 255, 240),
		HandFx = "LightningBurst",
	},
	Naruto = {
		Display = "Naruto",
		Color = Color3.fromRGB(255, 150, 40),
		Accent = Color3.fromRGB(90, 180, 255),
		HandFx = "Swirl",
	},
}

-- SKILLS (E) and ULTIMATES (R), keyed by the value in the hero's Skill / Ability slot.
HeroKits.Casts = {
	-- TANJIRO ---------------------------------------------------------------
	WaterWheel = {
		Hero = "Tanjiro",
		Kind = "Skill",
		Name = "Water Wheel",
		Cooldown = 6,
		WindUp = 0.16,
		Anim = 2,
		Fx = "WaterWheel",
		Stages = {
			{
				Delay = 0,
				Strike = {
					Cast = "Ring",
					RingCount = 12,
					RingRadius = 8.5,
					Height = -2.2,
					Diameter = 6,
					AuraDiameter = 12,
					AuraHeight = 1,
					Duration = 0.7,
				},
			},
			{
				Delay = 0.25,
				Forward = 2,
				Strike = {
					Cast = "Crescent",
					Crescent = 6,
					Width = 18,
					Bow = 3,
					Diameter = 5,
					Travel = 22,
					Duration = 0.4,
				},
			},
		},
	},
	HinokamiKagura = {
		Hero = "Tanjiro",
		Kind = "Ultimate",
		Name = "Hinokami Kagura",
		Subtitle = "Dance of the Fire God",
		WindUp = 0.6,
		Anim = 2,
		Fx = "Hinokami",
		Stages = {
			{
				Delay = 0,
				Strike = { Cast = "Crescent", Crescent = 7, Width = 26, Bow = 5, Diameter = 6.5, Travel = 34, Duration = 0.45 },
			},
			{
				Delay = 0.38,
				Strike = { Cast = "Crescent", Crescent = 7, Width = 30, Bow = -5, Diameter = 6.5, Travel = 40, Duration = 0.45 },
			},
			{
				Delay = 0.85,
				Forward = 6,
				Strike = { Cast = "Surge", Diameter = 26, GrowFrom = 0.3, Travel = 30, Duration = 0.7 },
			},
		},
	},

	-- DEKU ------------------------------------------------------------------
	ManchesterSmash = {
		Hero = "Deku",
		Kind = "Skill",
		Name = "Manchester Smash",
		Cooldown = 6,
		WindUp = 0.22,
		Anim = 1,
		Fx = "Manchester",
		Stages = {
			{
				Delay = 0,
				Strike = { Cast = "Bloom", Diameter = 13, GrowFrom = 0.45, Duration = 0.3 },
			},
			{
				Delay = 0.05,
				Strike = { Cast = "Wave", WaveRadius = 20, RingCount = 10, Diameter = 6, Duration = 0.55 },
			},
		},
	},
	DetroitSmash = {
		Hero = "Deku",
		Kind = "Ultimate",
		Name = "Detroit Smash",
		Subtitle = "One For All 100%",
		WindUp = 0.85,
		Anim = 1,
		Fx = "Detroit",
		Stages = {
			{
				Delay = 0,
				Forward = 3,
				Strike = { Cast = "Linger", Diameter = 22, GrowFrom = 0.4, Duration = 0.35 },
			},
			{
				Delay = 0.05,
				Strike = {
					Shape = "Sphere",
					Diameter = 11,
					Depth = 5.5,
					Travel = 62,
					SweepTime = 0.6,
					Fan = 7,
					FanSpread = 44,
				},
			},
		},
	},

	-- NARUTO ----------------------------------------------------------------
	Rasengan = {
		Hero = "Naruto",
		Kind = "Skill",
		Name = "Rasengan",
		Cooldown = 6,
		WindUp = 0.32,
		Anim = 1,
		Fx = "Rasengan",
		Stages = {
			{
				Delay = 0,
				Strike = { Cast = "Drill", Clones = 2, CloneGap = 6, Diameter = 6.5, Travel = 20, Duration = 0.7 },
			},
		},
	},
	Rasenshuriken = {
		Hero = "Naruto",
		Kind = "Ultimate",
		Name = "Rasenshuriken",
		Subtitle = "Wind Style",
		WindUp = 0.75,
		Anim = 1,
		Fx = "Rasenshuriken",
		Stages = {
			{
				Delay = 0,
				Strike = { Cast = "Surge", Diameter = 14, GrowFrom = 0.5, Travel = 46, Duration = 1.1 },
			},
			{
				Delay = 1.1,
				Forward = 46,
				Strike = { Cast = "Linger", Diameter = 32, GrowFrom = 0.35, Duration = 0.9 },
			},
		},
	},
}

------------------------------------------------------------------------------
-- THE REST OF THE ROSTER. same shapes as the three above, kept in one block so
-- each hero reads top to bottom: look, movement, basic attack, skill, ultimate.
------------------------------------------------------------------------------

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- one hero, every table it touches
local function hero(id: string, spec)
	HeroKits.Heroes[id] = {
		Display = spec.Display or id,
		Color = spec.Color,
		Accent = spec.Accent,
		Prop = spec.Prop,
		HandFx = spec.HandFx,
		HandTint = spec.HandTint,
		Tier = spec.Tier,
	}
	if spec.Move then
		HeroKits.Movement[spec.Move.Id] = spec.Move
	end
	local basic = spec.Basic
	basic.Color = basic.Color or spec.Color
	basic.Accent = basic.Accent or spec.Accent
	if basic.Style == "Slash" then
		basic.SlashLength = basic.SlashLength or 1.4
		basic.SlashRadius = basic.SlashRadius or 0.75
	end
	HeroKits.Basic.Heroes[id] = basic
	spec.Skill.Kind = "Skill"
	spec.Ultimate.Kind = "Ultimate"
	for _, cast in { spec.Skill, spec.Ultimate } do
		cast.Hero = id
		local theme = cast.Theme or {}
		theme.Color = theme.Color or spec.Color
		theme.Accent = theme.Accent or spec.Accent
		theme.Burst = theme.Burst or spec.Burst
		theme.Slash = theme.Slash or spec.Slash
		theme.Impact = theme.Impact or "Shockwave"
		theme.Tint = theme.Color
		cast.Theme = theme
		HeroKits.Casts[cast.Id] = cast
	end
end

-- STARTER ---------------------------------------------------------------------
hero("Zoro", {
	Tier = "Start", Color = rgb(60, 205, 95), Accent = rgb(210, 255, 220),
	Burst = "WaterSlash", Slash = "WaterSlash", Prop = "ZoroKatana",
	Move = { Id = "SwordDash", Style = "Dash", Distance = 34, Time = 0.22, Cooldown = 2.2, Color = rgb(60, 205, 95), Burst = "WaterSlash" },
	Basic = { Style = "Slash", Burst = "WaterSlash", Finish = "Sparks", Tint = true },
	Skill = { Id = "OniGiri", Name = "Oni Giri", Cooldown = 6, WindUp = 0.25, Anim = 2, Dash = { Distance = 26, Time = 0.16 }, Stages = {
		{ Delay = 0, Strike = { Cast = "Parallel", Parallel = 3, ParallelGap = 6, Layers = 3, LayerGap = 4, Diameter = 4.8, Travel = 32, Depth = 2, Duration = 0.6 } },
	} },
	Ultimate = { Id = "Asura", Name = "Asura", Subtitle = "Nine Sword Style", WindUp = 1.1, Anim = 2, Stages = {
		{ Delay = 0, Strike = { Cast = "Parallel", Parallel = 3, ParallelGap = 9, Layers = 3, LayerGap = 5, Diameter = 5.5, Travel = 46, Depth = 2, Duration = 0.7 } },
		{ Delay = 0.55, Strike = { Cast = "Crescent", Crescent = 9, Width = 34, Bow = 5, Diameter = 7, Travel = 40, Duration = 0.5 } },
	} },
})

hero("Killua", {
	Tier = "Start", Color = rgb(120, 205, 255), Accent = rgb(240, 250, 255),
	Burst = "LightningBurst", HandFx = "LightningBurst", HandTint = true,
	Move = { Id = "Godspeed", Style = "Blink", Distance = 34, Cooldown = 1.4, Color = rgb(120, 205, 255), Burst = "LightningBurst" },
	Basic = { Style = "Lightning", Burst = "LightningBurst", Finish = "Shockwave", Tint = true },
	Skill = { Id = "Thunderbolt", Name = "Thunderbolt", Cooldown = 6, WindUp = 0.22, Anim = 1, Dash = { Distance = 24, Time = 0.14 }, Stages = {
		{ Delay = 0, Strike = { Cast = "Chain", Chain = 4, Diameter = 10, Travel = 28, Duration = 0.5 } },
	} },
	Ultimate = { Id = "Whirlwind", Name = "Godspeed: Whirlwind", Subtitle = "Lightning Palm", WindUp = 0.9, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Chain", Chain = 9, Diameter = 8.5, Travel = 44, Duration = 0.9 } },
		{ Delay = 0.9, Forward = 44, Strike = { Cast = "Bloom", Diameter = 20, GrowFrom = 0.4, Duration = 0.4 } },
	} },
})

hero("Denji", {
	Tier = "Start", Color = rgb(255, 95, 40), Accent = rgb(255, 215, 160),
	Burst = "Sparks", Slash = "FireSlash", Prop = "Chainsaw",
	Move = { Id = "ChainsawDash", Style = "Dash", Distance = 38, Time = 0.24, Cooldown = 2.4, Color = rgb(255, 95, 40), Burst = "Sparks" },
	Basic = { Style = "Slash", Burst = "Sparks", Finish = "FireSlash", Tint = true },
	Skill = { Id = "ChainsawRush", Name = "Chainsaw Rush", Cooldown = 6, WindUp = 0.35, Anim = 2, Dash = { Distance = 26, Time = 0.55 }, Stages = {
		{ Delay = 0, Strike = { Cast = "Line", Diameter = 6, Travel = 30, Layers = 2, LayerGap = 4, Duration = 0.7 } },
	} },
	Ultimate = { Id = "ChainsawMan", Name = "Chainsaw Man", Subtitle = "Full Throttle", WindUp = 1.0, Anim = 2, Stages = {
		{ Delay = 0, Strike = { Cast = "Parallel", Parallel = 2, ParallelGap = 7, Layers = 3, LayerGap = 4, Diameter = 6, Travel = 44, Duration = 0.8 } },
		{ Delay = 0.6, Strike = { Cast = "Crescent", Crescent = 8, Width = 30, Bow = -4, Diameter = 6.5, Travel = 30, Duration = 0.45 } },
	} },
})

-- MIDDLE ----------------------------------------------------------------------
hero("Sasuke", {
	Tier = "Mid", Color = rgb(120, 110, 255), Accent = rgb(225, 225, 255),
	Burst = "LightningBurst", HandFx = "LightningBurst", HandTint = true,
	Move = { Id = "FlashBlink", Style = "Blink", Distance = 32, Cooldown = 1.6, Color = rgb(120, 110, 255), Burst = "LightningBurst" },
	Basic = { Style = "Lightning", Burst = "LightningBurst", Finish = "Shockwave", Tint = true },
	Skill = { Id = "Chidori", Name = "Chidori", Cooldown = 7, WindUp = 0.6, Anim = 1, Dash = { Distance = 24, Time = 0.2 }, Stages = {
		{ Delay = 0, Strike = { Cast = "Drill", Clones = 0, Diameter = 7, Travel = 26, Duration = 0.55 } },
	} },
	Ultimate = { Id = "Kirin", Name = "Kirin", Subtitle = "Heavenly Lightning", WindUp = 1.3, Anim = 1, Stages = {
		{ Delay = 0, Forward = 10, Strike = { Cast = "Stamp", StampRadius = 14, BiteDiameter = 20, Duration = 1.0 } },
		{ Delay = 0.62, Forward = 10, Strike = { Cast = "Bloom", Diameter = 20, GrowFrom = 0.4, Duration = 0.4 } },
	} },
})

hero("Luffy", {
	Tier = "Mid", Color = rgb(255, 60, 60), Accent = rgb(255, 235, 210),
	Burst = "Shockwave",
	Basic = { Style = "Impact", Burst = "Shockwave", Finish = "Sparks", Tint = true },
	Skill = { Id = "Gatling", Name = "Gum-Gum Gatling", Cooldown = 7, WindUp = 0.2, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Chain", Chain = 10, Diameter = 5.5, Travel = 20, Duration = 0.9 } },
	} },
	Ultimate = { Id = "BajrangGun", Name = "Bajrang Gun", Subtitle = "Gear Fifth", WindUp = 1.2, Anim = 1, Stages = {
		{ Delay = 0, Forward = 6, Strike = { Cast = "Slam", Diameter = 8, SlamDiameter = 30, SlamSpread = 14, Duration = 2 } },
	} },
})

hero("Ichigo", {
	Tier = "Mid", Color = rgb(210, 25, 45), Accent = rgb(255, 205, 205),
	Burst = "FireSlash", Slash = "FireSlash", Prop = "Zangetsu",
	Move = { Id = "Shunpo", Style = "Blink", Distance = 32, Cooldown = 1.6, Color = rgb(40, 40, 45), Burst = "Poof" },
	Basic = { Style = "Slash", Burst = "FireSlash", Finish = "Shockwave", Tint = true },
	Skill = { Id = "Getsuga", Name = "Getsuga Tensho", Cooldown = 7, WindUp = 0.4, Anim = 2, Stages = {
		{ Delay = 0, Strike = { Cast = "Crescent", Crescent = 6, Width = 22, Bow = 3, Diameter = 4.8, Travel = 34, Duration = 0.55 } },
	} },
	Ultimate = { Id = "FinalGetsuga", Name = "Final Getsuga Tensho", Subtitle = "Mugetsu", WindUp = 1.3, Anim = 2, Stages = {
		{ Delay = 0, Strike = { Cast = "Crescent", Crescent = 9, Width = 36, Bow = 6, Diameter = 7.5, Travel = 56, Duration = 0.8 } },
		{ Delay = 0.2, Strike = { Cast = "Surge", Diameter = 20, GrowFrom = 0.3, Travel = 50, Duration = 0.8 } },
	} },
})

hero("Levi", {
	Tier = "Mid", Color = rgb(205, 215, 230), Accent = rgb(255, 255, 255),
	Burst = "WaterSlash", Slash = "WaterSlash", Prop = "DualBlades",
	Move = { Id = "ODMDash", Style = "Dash", Distance = 48, Time = 0.26, Cooldown = 2, Color = rgb(205, 215, 230), Burst = "Poof" },
	Basic = { Style = "Slash", Burst = "WaterSlash", Finish = "Sparks", Tint = true },
	Skill = { Id = "SpinSlash", Name = "Spinning Slash", Cooldown = 7, WindUp = 0.15, Anim = 2, Stages = {
		{ Delay = 0, Strike = { Cast = "Ring", RingCount = 10, RingRadius = 6.5, Height = 0, Diameter = 5, AuraDiameter = 10, AuraHeight = 1, Duration = 0.5 } },
	} },
	Ultimate = { Id = "TitanHunter", Name = "Titan Hunter", Subtitle = "Humanity's Strongest", WindUp = 0.7, Anim = 2, Dash = { Distance = 30, Time = 0.45, Delay = 0.3 }, Stages = {
		{ Delay = 0, Strike = { Cast = "Crescent", Crescent = 6, Width = 20, Bow = 3, Diameter = 5, Travel = 18, Duration = 0.3 } },
		{ Delay = 0.3, Strike = { Cast = "Ring", RingCount = 12, RingRadius = 8, Height = 0, Diameter = 5.5, AuraDiameter = 12, AuraHeight = 1, Duration = 0.5 } },
		{ Delay = 0.7, Forward = 6, Strike = { Cast = "Crescent", Crescent = 8, Width = 28, Bow = -4, Diameter = 6, Travel = 32, Duration = 0.4 } },
	} },
})

hero("Itachi", {
	Tier = "Mid", Color = rgb(160, 0, 30), Accent = rgb(255, 100, 100),
	Burst = "FireBurst",
	Move = { Id = "CrowBlink", Style = "Blink", Distance = 30, Cooldown = 1.6, Color = rgb(25, 20, 25), Burst = "Poof" },
	Basic = { Style = "Flame", Burst = "FireBurst", Finish = "FireBurst", Tint = true },
	Skill = { Id = "Amaterasu", Name = "Amaterasu", Cooldown = 7, WindUp = 0.5, Anim = 1, Theme = { Color = rgb(30, 0, 10), Accent = rgb(255, 60, 60) }, Stages = {
		{ Delay = 0, Forward = 6, Strike = { Cast = "Linger", Diameter = 14, GrowFrom = 0.35, Duration = 2 } },
	} },
	Ultimate = { Id = "Susanoo", Name = "Susanoo", Subtitle = "Totsuka Blade", WindUp = 1.3, Anim = 2, Stages = {
		{ Delay = 0, Strike = { Cast = "Crescent", Crescent = 9, Width = 32, Bow = 6, Diameter = 7, Travel = 40, Duration = 0.6 } },
		{ Delay = 0.5, Forward = 30, Strike = { Cast = "Linger", Diameter = 26, GrowFrom = 0.4, Duration = 1.2 } },
	} },
})

hero("Vegeta", {
	Tier = "Mid", Color = rgb(150, 90, 255), Accent = rgb(235, 220, 255),
	Burst = "Swirl", HandFx = "Charge", HandTint = true,
	Basic = { Style = "Orb", Burst = "Swirl", Finish = "Shockwave", Tint = true },
	Skill = { Id = "GalickGun", Name = "Galick Gun", Cooldown = 7, WindUp = 0.65, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Line", Diameter = 7, Travel = 50, Layers = 2, LayerGap = 3.5, Duration = 0.6 } },
	} },
	Ultimate = { Id = "FinalFlash", Name = "Final Flash", Subtitle = "Prince of Saiyans", WindUp = 1.4, Anim = 1, Theme = { Color = rgb(255, 225, 90), Accent = rgb(255, 255, 230) }, Stages = {
		{ Delay = 0, Strike = { Cast = "Line", Diameter = 10, Travel = 78, Layers = 3, LayerGap = 5, Duration = 0.9 } },
		{ Delay = 0.9, Forward = 74, Strike = { Cast = "Linger", Diameter = 26, GrowFrom = 0.5, Duration = 0.6 } },
	} },
})

-- LEGENDS ---------------------------------------------------------------------
hero("Goku", {
	Tier = "Legend", Color = rgb(80, 170, 255), Accent = rgb(235, 250, 255),
	Burst = "Swirl", HandFx = "Charge", HandTint = true,
	Basic = { Style = "Orb", Burst = "Swirl", Finish = "Shockwave", Tint = true },
	Skill = { Id = "Kamehameha", Name = "Kamehameha", Cooldown = 8, WindUp = 0.9, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Line", Diameter = 8, Travel = 60, Layers = 3, LayerGap = 3.5, Duration = 0.8 } },
	} },
	Ultimate = { Id = "SpiritBomb", Name = "Spirit Bomb", Subtitle = "Genki Dama", WindUp = 1.8, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Surge", Diameter = 32, GrowFrom = 0.55, Travel = 40, Duration = 1.6 } },
		{ Delay = 1.6, Forward = 40, Strike = { Cast = "Linger", Diameter = 32, GrowFrom = 0.6, Duration = 0.8 } },
	} },
})

hero("Gojo", {
	Tier = "Legend", Color = rgb(150, 85, 255), Accent = rgb(225, 205, 255),
	Burst = "Swirl", HandFx = "Swirl", HandTint = true,
	Move = { Id = "InfinityBlink", Style = "Blink", Distance = 36, Cooldown = 1.4, Color = rgb(150, 85, 255), Burst = "Swirl" },
	Basic = { Style = "Orb", Burst = "Swirl", Finish = "Shockwave", Tint = true },
	Skill = { Id = "LapseBlue", Name = "Lapse: Blue", Cooldown = 8, WindUp = 0.3, Anim = 1, Theme = { Color = rgb(70, 140, 255), Accent = rgb(220, 240, 255) }, Stages = {
		{ Delay = 0.12, Forward = 14, Pull = { Radius = 30, Speed = 55, Eat = 4, Time = 1.3 }, Strike = { Cast = "Linger", Diameter = 18, GrowFrom = 0.3, Duration = 1.3 } },
	} },
	Ultimate = { Id = "HollowPurple", Name = "Hollow Purple", Subtitle = "Imaginary Technique", WindUp = 1.4, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Surge", Diameter = 30, GrowFrom = 0.75, Travel = 80, Duration = 1.1 } },
	} },
})

hero("Sukuna", {
	Tier = "Legend", Color = rgb(195, 20, 40), Accent = rgb(255, 160, 160),
	Burst = "FireSlash", Slash = "FireSlash",
	Move = { Id = "CurseDash", Style = "Dash", Distance = 38, Time = 0.22, Cooldown = 2, Color = rgb(195, 20, 40), Burst = "FireSlash" },
	Basic = { Style = "Slash", Burst = "FireSlash", Finish = "Shockwave", Tint = true },
	Skill = { Id = "Dismantle", Name = "Dismantle", Cooldown = 8, WindUp = 0.2, Anim = 2, Stages = {
		{ Delay = 0, Strike = { Cast = "Parallel", Parallel = 4, ParallelGap = 6, Layers = 4, LayerGap = 4.5, Diameter = 5.5, Travel = 36, Duration = 0.45 } },
	} },
	Ultimate = { Id = "MalevolentShrine", Name = "Malevolent Shrine", Subtitle = "Domain Expansion", WindUp = 1.6, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Ring", RingCount = 14, RingRadius = 12, Height = -2.2, Diameter = 6, Duration = 0.6 } },
		{ Delay = 0.3, Strike = { Cast = "Grid", GridCols = 5, GridRows = 3, GridDistance = 3, GridHeight = 16, GridRadius = 2.6, Width = 28, ArrowDiameter = 10, ArrowTravel = 34, Travel = 30, Duration = 1.15 } },
		-- FUGA: the fire arrow, and the blast where it lands
		{ Delay = 1.6, Strike = { Cast = "Surge", Diameter = 16, GrowFrom = 0.45, Travel = 48, Duration = 0.55 } },
		{ Delay = 2.15, Forward = 48, Strike = { Cast = "Linger", Diameter = 30, GrowFrom = 0.4, Duration = 0.7 } },
		-- THE SHRINE RISING: kept LAST so the scene's stage numbers above stay put
		{ Delay = -1.4, Forward = 12, Side = 26, Strike = { Cast = "Bloom", Diameter = 32, GrowFrom = 0.3, Duration = 1.1 } },
		{ Delay = -1.2, Forward = 1, Side = 26, Strike = { Cast = "Bloom", Diameter = 28, GrowFrom = 0.3, Duration = 0.9 } },
		{ Delay = -1.2, Forward = 23, Side = 26, Strike = { Cast = "Bloom", Diameter = 28, GrowFrom = 0.3, Duration = 0.9 } },
	} },
})

hero("Saitama", {
	Tier = "Legend", Color = rgb(255, 215, 60), Accent = rgb(255, 255, 235),
	Burst = "Shockwave",
	Basic = { Style = "Impact", Burst = "Shockwave", Finish = "Sparks", Tint = true },
	Skill = { Id = "NormalPunches", Name = "Consecutive Normal Punches", Cooldown = 8, WindUp = 0.15, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Chain", Chain = 12, Diameter = 6, Travel = 22, Duration = 1 } },
	} },
	Ultimate = { Id = "SeriousPunch", Name = "Serious Punch", Subtitle = "Serious Series", WindUp = 1.5, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Surge", Diameter = 32, GrowFrom = 0.08, Travel = 70, Duration = 2 } },
	} },
})

hero("Eren", {
	Tier = "Legend", Color = rgb(255, 175, 60), Accent = rgb(255, 245, 190),
	Burst = "LightningBurst",
	Basic = { Style = "Impact", Burst = "Shockwave", Finish = "LightningBurst", Tint = true },
	Skill = { Id = "TitanStomp", Name = "Titan Stomp", Cooldown = 8, WindUp = 0.7, Anim = 1, Stages = {
		{ Delay = 0, Forward = 6, Strike = { Cast = "Stamp", StampRadius = 14, BiteDiameter = 20, Duration = 1.2 } },
	} },
	Ultimate = { Id = "FoundingTitan", Name = "The Rumbling", Subtitle = "Founding Titan", WindUp = 1.3, Anim = 1, Stages = {
		{ Delay = 0, Forward = 10, Strike = { Cast = "Stamp", StampRadius = 18, BiteDiameter = 28, Duration = 1.4 } },
		{ Delay = 0.9, Forward = 10, Strike = { Cast = "Wave", WaveRadius = 26, RingCount = 12, Diameter = 7, Duration = 0.6 } },
	} },
})

hero("Jinwoo", {
	Tier = "Legend", Display = "Sung Jinwoo", Color = rgb(135, 65, 235), Accent = rgb(215, 185, 255),
	Burst = "Poof", Slash = "WaterSlash", Prop = "Daggers",
	Move = { Id = "ShadowStep", Style = "Blink", Distance = 34, Cooldown = 1.4, Color = rgb(60, 25, 110), Burst = "Poof" },
	Basic = { Style = "Slash", Burst = "WaterSlash", Finish = "Poof", Tint = true },
	Skill = { Id = "ShadowExtraction", Name = "Shadow Extraction", Cooldown = 8, WindUp = 0.3, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Pillars", RingCount = 6, RingRadius = 10, PillarHeight = 14, Spins = 1, Diameter = 6, Duration = 2.4 } },
	} },
	Ultimate = { Id = "Arise", Name = "Arise", Subtitle = "Shadow Monarch", WindUp = 1.2, Anim = 1, Stages = {
		{ Delay = 0, Strike = { Cast = "Pillars", RingCount = 10, RingRadius = 15, PillarHeight = 20, Spins = 1.5, Diameter = 8, Duration = 3.2 } },
		{ Delay = 2.8, Strike = { Cast = "Bloom", Diameter = 20, GrowFrom = 0.4, Duration = 0.4 } },
	} },
})

-- BLADES, built in code on the server (see HeroAbilityService:_prop).
--   Hands     which hands hold one
--   Length    blade length in studs; Width its depth; Thick its thickness
--   Blade / Edge / Grip colours; Guard draws a round tsuba
HeroKits.Props = {
	Katana = { Hands = { "RightHand" }, Length = 3.6, Width = 0.32, Thick = 0.1, Blade = rgb(25, 30, 40), Edge = rgb(120, 200, 255), Grip = rgb(25, 25, 30), Guard = true },
	ZoroKatana = { Hands = { "RightHand", "LeftHand" }, Length = 3.6, Width = 0.3, Thick = 0.1, Blade = rgb(215, 220, 230), Edge = rgb(130, 255, 160), Grip = rgb(20, 90, 40), Guard = true },
	Zangetsu = { Hands = { "RightHand" }, Length = 4.6, Width = 0.9, Thick = 0.14, Blade = rgb(15, 15, 18), Edge = rgb(255, 60, 70), Grip = rgb(40, 20, 20), Guard = true },
	DualBlades = { Hands = { "RightHand", "LeftHand" }, Length = 3, Width = 0.36, Thick = 0.06, Blade = rgb(200, 205, 215), Edge = rgb(255, 255, 255), Grip = rgb(60, 60, 70), Guard = false },
	Chainsaw = { Hands = { "RightHand", "LeftHand" }, Length = 2.6, Width = 0.7, Thick = 0.18, Blade = rgb(110, 110, 115), Edge = rgb(255, 130, 40), Grip = rgb(200, 90, 30), Guard = false },
	Daggers = { Hands = { "RightHand", "LeftHand" }, Length = 1.7, Width = 0.3, Thick = 0.08, Blade = rgb(25, 20, 35), Edge = rgb(170, 110, 255), Grip = rgb(30, 25, 40), Guard = false },
}

------------------------------------------------------------------------------
-- HERO LOOKS. what the character wears while it is this hero.
--
-- two sources, used together:
--   * a folder ServerStorage.HeroOutfits.<Hero> holding Accessories / Shirt / Pants /
--     BodyColors / a Decal named "face" -- dropped in from a morph or built by hand
--   * catalog ids below, loaded with InsertService at runtime:
--       Hair        accessory ids that replace the player's hair
--       Accessories any other accessory ids (masks, scarves, headbands)
--       Shirt/Pants clothing ASSET ids from the catalog (not image ids)
--
-- a hero with NEITHER keeps the player's own avatar and only gets its Signature.
-- Signature pieces are built in code (see HeroOutfitService) and always worn while
-- the hero look is on:
--   Headband, SlashedHeadband, StrawHat, Earrings
-- Bald removes the player's hair. Colors overrides body colours when the hero has
-- no clothing of its own (Torso / Arms / Legs / Head).
------------------------------------------------------------------------------
HeroKits.Outfits = {
	-- Hair / Head      replace the player's hair and hats
	-- Layered          3D clothing (outerwear, tops); replaces the player's layered
	--                  clothing and classic shirt
	-- Accessories      added on top (shoulders, waist, back)
	-- Shirt / Pants    classic clothing asset ids
	Tanjiro = { Hair = { 98316981152919 }, Accessories = { 89869171674706 }, Layered = { 107078660819976 } },
	Deku = { Head = { 76008687478343 }, Accessories = { 107742115571227 } },
	Naruto = { Signature = { "Headband" } },
	Zoro = {},
	Killua = {},
	Denji = { Head = { 17449533630 } },
	Sasuke = { Accessories = { 122553265119975 }, Signature = { "Headband" } },
	Luffy = { Accessories = { 108194583344331 }, Signature = { "StrawHat" } },
	Ichigo = {},
	Levi = {},
	Itachi = { Layered = { 87174264247129 }, Signature = { "SlashedHeadband" } },
	Vegeta = { Layered = { 72374015064832 } },
	Goku = {},
	Gojo = {},
	Sukuna = { Layered = { 125922134600578 } },
	Saitama = {
		Bald = true, Layered = { 98800357419229 },
		Colors = { Torso = Color3.fromRGB(255, 205, 40), Arms = Color3.fromRGB(255, 205, 40), Legs = Color3.fromRGB(255, 205, 40) },
	},
	Eren = {},
	Jinwoo = { Layered = { 72232788553391 } },
}

-- the keys a scale multiplies straight (sizes) and by its square root (reach).
local SIZE = {
	"Diameter", "AuraDiameter", "SlamDiameter", "BiteDiameter", "CoreDiameter",
	"ArrowDiameter", "GridRadius", "Depth",
}
local REACH = {
	"RingRadius", "WaveRadius", "Width", "Travel", "StampRadius", "CloneGap", "ParallelGap",
}

function HeroKits.ScaleStrike(strike, scale: number)
	local out = table.clone(strike)
	if scale == 1 then
		return out
	end
	for _, key in SIZE do
		if type(out[key]) == "number" then
			out[key] *= scale
		end
	end
	local reach = math.sqrt(scale)
	for _, key in REACH do
		if type(out[key]) == "number" then
			out[key] *= reach
		end
	end
	return out
end

-- the skill scale for a raw power scale
function HeroKits.PowerScale(raw: number, ultimate: boolean?): number
	local p = HeroKits.Power
	local s = math.clamp((raw or 1) ^ p.Exponent, p.Min, p.Max)
	if ultimate then
		s *= p.UltimateBonus or 1
	end
	return s
end

-- total length of a cast after its wind up, for cooldown / casting locks
function HeroKits.Length(cast): number
	local finish = 0
	for _, stage in cast.Stages do
		local s = stage.Strike
		local d = s.Duration or s.Grow or s.SweepTime or 0.2
		finish = math.max(finish, (stage.Delay or 0) + d)
	end
	return finish
end

function HeroKits.TierFor(combo: number): number
	local tier = 0
	for index, spec in HeroKits.Combo.Tiers do
		if combo >= spec.At then
			tier = index
		end
	end
	return tier
end

-- flat heading, the way the cast geometry uses it
function HeroKits.Flat(heading: Vector3): Vector3
	local flat = Vector3.new(heading.X, 0, heading.Z)
	if flat.Magnitude < 0.05 then
		return Vector3.zAxis
	end
	return flat.Unit
end

-- where a cast's contact sits for a given root and heading. ONE definition, so the
-- server's carve and the client's vfx start from the same point.
function HeroKits.Contact(rootPosition: Vector3, heading: Vector3): Vector3
	return rootPosition + HeroKits.Flat(heading) * 4 + Vector3.yAxis * math.clamp(heading.Y, -0.6, 0.6) * 4
end

return HeroKits
