--!strict
-- SfxConfig (роль sound v2, 10.11.2026, GDD §0-bis «звуки сочные, как в SSX»): единый реестр звуков.
-- Ничего не загружено в Roblox: всё — существующие бесплатные ассеты Creator Store; почти всё ProSoundEffects /
-- APMOfficial (официальные библиотеки Roblox). Длительность (Len, с) проверена в Studio 10.11 (PreloadAsync + TimeLength).
-- СТАТУС: кандидаты, ждут «да» Daniil. Прослушать: Play в Studio → клавиша [ → dev-панель, «PICK» печатает строку.
-- Asset — основной; Variants — случайный выбор на каждое проигрывание (против повторов); Alt — запасные кандидаты
-- только для прослушивания в панели. Pitch ± PitchJitter случайно (5–10 %, skill D).
-- Подключение к событиям — src/client/Audio/Sfx.luau. Петли доски Carve/Wind/Land/Bump в RideAudio (coder-ride) —
-- их id в RideConfig.Sfx; ниже то, что coder-ride может подставить туда после «да» (Boost, Creak, EdgeCarve, Skid).

export type Cand = { Id: number, Name: string, Len: number }
export type SfxDef = {
	Asset: string,
	Volume: number,
	Pitch: number?,
	PitchJitter: number?,
	Loop: boolean?,
	Variants: { string }?,
	Alt: { Cand }?,
	Name: string?, -- что за запись (для панели)
}

local function id(n: number): string
	return "rbxassetid://" .. n
end

local SfxConfig: { [string]: SfxDef } = {
	-- ── Езда (петли RideAudio: id для RideConfig.Sfx) ───────────────────────────────────────────────────────
	Carve = { Asset = id(9125964572), Volume = 0.55, Loop = true, Name = "Snowboard Impacts Onto Snow 18 (PSE) 4.6 c" },
	Wind = { Asset = id(5113213873), Volume = 0.5, Loop = true, Name = "wind_loop_02 (WOOFER137) 2.1 c" },
	Creak = { Asset = id(9120877442), Volume = 0.5, Pitch = 0.9, Loop = true, Name = "Wood Fence 2 (PSE) 1.9 c" },
	Skid = { Asset = id(9125955711), Volume = 0.5, Loop = true, Name = "Skateboard Constant Rolling 14.7 c (PSE)" }, -- для RideConfig.Sfx.Skid

	-- ── Трюки ────────────────────────────────────────────────────────────────────────────────────────────────
	Ollie = { Asset = id(9125958103), Volume = 0.8, PitchJitter = 0.08, Name = "Skateboard Tail Kick Up 10 (PSE) 1.4 c",
		Alt = { { Id = 9125958267, Name = "Skateboard Tail Kick Up Cu 1 (PSE)", Len = 2.2 } } },
	AirRush = { Asset = id(9125742262), Volume = 0.6, Loop = true, Name = "Plasma Trails Airy Whooshing Windy 2 (PSE) 33 c — свист в воздухе, громче с высотой",
		Alt = { { Id = 9119462099, Name = "Spiraling Wind Data Tunnel 1 (PSE)", Len = 18 } } },
	Spin = { Asset = id(9126283592), Volume = 0.55, PitchJitter = 0.1, Name = "Wood Swish Ruler Whoosh 17 (PSE) 0.7 c",
		Variants = { id(9126283592), id(9126283272), id(9126283906) } },
	Grab = { Asset = id(9119313203), Volume = 0.6, PitchJitter = 0.08, Name = "Snowballs Hit Leather Coat 5 (PSE) 0.9 c — шлепок перчатки по доске",
		Alt = { { Id = 9113563794, Name = "Box Grab Department Store 24 (PSE)", Len = 0.6 } } },
	LandClean = { Asset = id(9125965053), Volume = 0.9, PitchJitter = 0.06, Name = "Snow Impact Big Hits Stomping 1 (PSE) 0.8 c — плотный «стомп»",
		Variants = { id(9125965053), id(9125965330) } },
	LandSloppy = { Asset = id(9125965109), Volume = 0.8, PitchJitter = 0.06, Name = "Snow Impact Big Hits Stomping 2 (PSE) 1.3 c + скрежет" },
	GrindStart = { Asset = id(9125690749), Volume = 0.8, PitchJitter = 0.06, Name = "Metal Slide Box On Desk 9 (PSE) 2.2 c — «клац» на перила" },
	GrindLoop = { Asset = id(9116893787), Volume = 0.6, Loop = true, Name = "Metal Tank Scrape 4 (PSE) 6.5 c — луп скрежета",
		Alt = { { Id = 9116623543, Name = "Metal Drum Drag 2 (PSE)", Len = 5.7 } } },
	Boost = { Asset = id(9114377525), Volume = 0.8, Name = "Fast Whoosh Bys Air Mass 2 (PSE) 2.4 c — рывок",
		Alt = { { Id = 9114159112, Name = "Doppler Whooshes 2 (PSE)", Len = 2.1 } } },
	BoostRiser = { Asset = id(1837834257), Volume = 0.5, Name = "REVERSE HARD STOP Noise Build 01 (APM) 3.4 c — подъём под Boost" },
	UberReady = { Asset = id(9039693350), Volume = 0.6, Name = "Dramatic Whoosh (APM) 3.4 c — шкала Hype полная" },
	Uber = { Asset = id(9113966184), Volume = 0.7, Name = "Crash Cymbal Metal Hit 2 (PSE) 5.6 c — всплеск Uber (+ MusicHit)" },
	NearMiss = { Asset = id(9120718279), Volume = 0.8, PitchJitter = 0.08, Name = "Whoosh Fast Swish By 1 (PSE) 1.5 c — «вжух»",
		Variants = { id(9120718279), id(9120714365) } },
	TrickBonus = { Asset = id(9126283272), Volume = 0.35, Pitch = 1.3, Name = "короткий свиш на бонус-чип (SPEED/BIG AIR)" },

	-- ── Музыкальные удары (идут в группу Music) ─────────────────────────────────────────────────────────────
	MusicHit = { Asset = id(1837830314), Volume = 0.9, Name = "BOOM Simple Ambient Thump 04 (APM) 2.8 c — «дроп» на CLEAN",
		Alt = { { Id = 1837830213, Name = "BOOM Deep Boom 06 (APM)", Len = 3.3 } } },
	ComboBanked = { Asset = id(9114023886), Volume = 0.6, Name = "Cymbal Crashing Hits Ringing 1 (PSE) 3.2 c — стингер BANKED" },
	ComboLost = { Asset = id(1837830263), Volume = 0.7, Name = "BOOM Deep Boom 12 (APM) 3.2 c — глухой провал" },
	Scratch = { Asset = id(9118086936), Volume = 0.9, Name = "Record Scratch 1 (PSE) 1.9 c — крах, музыка обрывается",
		Alt = { { Id = 9118088194, Name = "Record Scratch And Rasp 9 (PSE)", Len = 1.0 } } },

	-- ── Удары и крах ─────────────────────────────────────────────────────────────────────────────────────────
	LandSnow = { Asset = id(9125964297), Volume = 0.7, Name = "Snowboard Impacts Onto Snow 14 (PSE) 2.2 c (= RideConfig.Sfx.Land)" },
	HitSnow = { Asset = id(9125964398), Volume = 0.8, PitchJitter = 0.08, Name = "Snowboard Impacts Onto Snow 16 (PSE) 1.4 c",
		Variants = { id(9125964398), id(9119312087) } },
	HitWood = { Asset = id(9119909107), Volume = 0.8, PitchJitter = 0.08, Name = "Table Hit On Wood 10 (PSE) 0.6 c",
		Alt = { { Id = 9120884238, Name = "Wood Hit Bump On Concrete 1 (PSE)", Len = 1.1 } } },
	HitRock = { Asset = id(9118597103), Volume = 0.9, PitchJitter = 0.08, Name = "Rock Hit Dirt Impact 3 (PSE) 0.8 c" },
	BodyFall = { Asset = id(9113470178), Volume = 0.8, PitchJitter = 0.06, Name = "Body Fall Heavy 3 (PSE) 2.2 c — тело о снег" },
	Bone1 = { Asset = id(9113542363), Volume = 1, PitchJitter = 0.06, Name = "Bone Cracks 10 (PSE) 0.6 c — сухой" },
	Bone2 = { Asset = id(9113542694), Volume = 1, PitchJitter = 0.06, Name = "Bone Cracks 16 (PSE) 1.1 c — средний" },
	Bone3 = { Asset = id(9119560180), Volume = 0.9, PitchJitter = 0.06, Name = "Squishy Bone Cracks 10 (PSE) 2.2 c — тяжёлый (бедро, таз, позвоночник, череп)" },
	Bone4 = { Asset = id(9113544629), Volume = 1, PitchJitter = 0.06, Name = "Bone Cracks 32 (PSE) 0.9 c — длинный треск",
		Alt = { { Id = 9113542645, Name = "Bone Cracks 15 (PSE)", Len = 0.9 }, { Id = 9113542856, Name = "Bone Cracks 23 (PSE)", Len = 0.7 } } },
	CrashBurst = { Asset = id(9119316414), Volume = 0.9, Name = "Snow Impact Big Hits Semi-Deep 1 (PSE) 2.1 c — снежный взрыв",
		Alt = { { Id = 9119312076, Name = "Snowballs Hit Coat Back 2 (PSE) — кандидат v1", Len = 1.7 } } },

	-- ── Игра и UI ────────────────────────────────────────────────────────────────────────────────────────────
	Pickup = { Asset = id(130378474223829), Volume = 0.6, PitchJitter = 0.05, Name = "Coin Pickup (Daily Sounds) 0.5 c" },
	UiClick = { Asset = id(72467819049463), Volume = 0.5, PitchJitter = 0.04, Name = "ClickUp (reaIuni) 0.2 c",
		Alt = { { Id = 88442833509532, Name = "ui-simple-button-click (v1) — всего 0.03 c, почти не слышно", Len = 0.03 } } },
	Purchase = { Asset = id(134810204798705), Volume = 0.7, Name = "Cash Register (CoderSays) 2.1 c",
		Alt = { { Id = 97539362955458, Name = "Coin Sack Drop (v1)", Len = 0.6 } } },
	PurchaseFail = { Asset = id(1837830263), Volume = 0.4, Pitch = 1.4, Name = "глухой «бум» выше тоном — не хватает Cash" },
	RecordFanfare = { Asset = id(93219962075549), Volume = 0.8, Name = "levelwin (v1) — запас к стингеру MusicConfig.Stingers.Record" },
	CountdownTick = { Asset = id(72469458991898), Volume = 0.6, Name = "v1, в v4 отсчёта нет" },
	CountdownGo = { Asset = id(9126123087), Volume = 0.7, Name = "v1, в v4 отсчёта нет" },
}

return SfxConfig
