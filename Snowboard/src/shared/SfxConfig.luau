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
	Start: number?, -- v4: TimePosition старта, с (вырезать «поп» из длинной записи)
	Dur: number?, -- v4: остановить через Dur с (с быстрым затуханием)
	Max: number?, -- crowd: макс. длительность, с (после — плавное затухание хвоста)
}

local function id(n: number): string
	return "rbxassetid://" .. n
end

local SfxConfig: { [string]: SfxDef } = {
	-- ── Езда (петли RideAudio: id для RideConfig.Sfx) ───────────────────────────────────────────────────────
	Carve = { Asset = id(9125964572), Volume = 0.55, Loop = true, Name = "Snowboard Impacts Onto Snow 18 (PSE) 4.6 c" },
	Wind = { Asset = id(9125742111), Volume = 0.35, Loop = true, Name = "Plasma Trails Constant Airy Whooshing Windy 1 (PSE) 18 c — ветер (v3: вместо чужого WOOFER137)" },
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
	GrindLoop = { Asset = id(9116893787), Volume = 0.5, Pitch = 0.9, Loop = true, Name = "Metal Tank Scrape 4 (PSE) 6.5 c — луп скрежета",
		Alt = { { Id = 9116623543, Name = "Metal Drum Drag 2 (PSE)", Len = 5.7 } } },
	Boost = { Asset = id(9114377525), Volume = 0.8, Name = "Fast Whoosh Bys Air Mass 2 (PSE) 2.4 c — рывок",
		Alt = { { Id = 9114159112, Name = "Doppler Whooshes 2 (PSE)", Len = 2.1 } } },
	BoostRiser = { Asset = id(1837834257), Volume = 0.5, Name = "REVERSE HARD STOP Noise Build 01 (APM) 3.4 c — подъём под Boost" },
	UberReady = { Asset = id(9039693350), Volume = 0.6, Name = "Dramatic Whoosh (APM) 3.4 c — шкала Hype полная" },
	Uber = { Asset = id(9113966184), Volume = 0.7, Name = "Crash Cymbal Metal Hit 2 (PSE) 5.6 c — всплеск Uber (+ MusicHit)" },
	NearMiss = { Asset = id(9120718279), Volume = 0.8, PitchJitter = 0.08, Name = "Whoosh Fast Swish By 1 (PSE) 1.5 c — «вжух»",
		Variants = { id(9120718279), id(9120714365) } },
	-- v5 trick-presentation (10.11, кандидаты, ждут «да» Daniil; только официальные PSE/APM из Creator Store)
	GrabRustle = { Asset = id(9113824230), Volume = 0.45, Pitch = 1.15, PitchJitter = 0.08, Name = "Cloth Movement 24 (PSE) 1.0 c — шорох куртки под шлепком грэба" },
	Tweak = { Asset = id(9043342825), Volume = 0.3, Pitch = 1.25, Name = "REVERSE NOISE HARD END 01 (APM) 2 c → ×1.8 ≈ 1.1 c — нарастание твика, «щелчок» на ≥0.8",
		Alt = { { Id = 9043342931, Name = "REVERSE NOISE HARD END 02 (APM)", Len = 2 } } },
	ExclaimNice = { Asset = id(9126123087), Volume = 0.4, Pitch = 1.0, Dur = 0.45, Name = "Tone Clusters Ringy (PSE) 0.54 c ×1.3 — NICE! (v3: вместо чужого Coin Pickup)" },
	ExclaimHuge = { Asset = id(9047103106), Volume = 0.45, Name = "All It Takes Sting 2 (APM) — HUGE!" },
	ExclaimMassive = { Asset = id(9046178426), Volume = 0.5, Name = "Yes Sting 2 (APM, Fresh Trailers) — MASSIVE!",
		Alt = { { Id = 1840076509, Name = "Through the Roof (sting) (APM)", Len = 2 } } },
	ExclaimInsane = { Asset = id(1840028292), Volume = 0.55, Name = "Toccata (sting) (APM) хор + индустриальный удар — INSANE!" },
	TrickBonus = { Asset = id(9126283272), Volume = 0.35, Pitch = 1.3, Name = "короткий свиш на бонус-чип (SPEED/BIG AIR)" },

	-- ── Толпа (v6 crowd, 10.11, кандидаты; Wrestling Crowd = арена/трибуны PSE, Len проверена PreloadAsync) ───
	-- Уровни по множителю банка: ×2–3 Crowd1 · ×4–6 Crowd2 · ×7–9 Crowd3 (+свист) · ×10/Uber Crowd4 (+свист). Вариации — Variants.
	Crowd1 = { Asset = id(9120974378), Volume = 0.42, PitchJitter = 0.04, Max = 3.2, Name = "Wrestling Crowd 3 (PSE) 4.3 c — гул одобрения, волна",
		Variants = { id(9120974378), id(9120974402) },
		Alt = { { Id = 9120974402, Name = "Wrestling Crowd 4 (PSE) волна", Len = 4.1 }, { Id = 9120974507, Name = "Wrestling Crowd 5 (PSE)", Len = 4.0 } } },
	Crowd2 = { Asset = id(9120974515), Volume = 0.55, PitchJitter = 0.04, Max = 4.2, Name = "Wrestling Crowd 6 (PSE) 5.3 c — аплодисменты, волна",
		Variants = { id(9120974515), id(9120974700), id(9120974708) },
		Alt = { { Id = 9120974700, Name = "Wrestling Crowd 9 (PSE)", Len = 4.6 }, { Id = 9120974708, Name = "Wrestling Crowd 8 (PSE)", Len = 3.8 },
			{ Id = 1840084272, Name = "Claps Fast (APM) ритмичные хлопки", Len = 14.8 }, { Id = 9113138157, Name = "Applause Tight 3 (PSE) малая комната — слишком камерно", Len = 20 } } },
	Crowd3 = { Asset = id(9120975307), Volume = 0.65, PitchJitter = 0.04, Max = 4.0, Name = "Wrestling Crowd 2 (PSE) 3.5 c — овация со свистом",
		Variants = { id(9120975307), id(9120975406), id(9120975564) },
		Alt = { { Id = 9120975406, Name = "Wrestling Crowd 4 (PSE) свист", Len = 4.15 }, { Id = 9120975564, Name = "Wrestling Crowd 6b (PSE) свист", Len = 2.8 },
			{ Id = 9113273657, Name = "Bar Crowd Yelling 1 (PSE) вопли/хлопки", Len = 11.1 } } },
	Crowd4 = { Asset = id(9120975204), Volume = 0.8, PitchJitter = 0.03, Max = 6.0, Name = "Wrestling Crowd 2 (PSE) 9.5 c — стадион ревёт (хвост режется на 6 c)",
		Variants = { id(9120975204), id(9120975130), id(9120973417) },
		Alt = { { Id = 9120975130, Name = "Wrestling Crowd 1 (PSE) пиро+свист", Len = 12.1 }, { Id = 9120973417, Name = "Wrestling Crowd 1b (PSE) пиро→крик", Len = 12.0 },
			{ Id = 9120974094, Name = "Wrestling Crowd 3b (PSE) двойная волна", Len = 7.2 }, { Id = 1844574679, Name = "Jubelnde Menge (APM) — 36.6 c, длинно", Len = 36.7 } } },
	CrowdWhistle = { Asset = id(9125997043), Volume = 0.35, PitchJitter = 0.05, Name = "Stadium Whistle Two Males Loud Calls (PSE) 2.3 c — слой свиста на ×7+" },
	CrowdOoh = { Asset = id(9114013034), Volume = 0.3, Max = 2.4, Name = "Crowd Reaction 2 (PSE) 5.0 c — «ооох» на эффектный крах (тихо)",
		Alt = { { Id = 9114010229, Name = "Crowd Disappointment 2 (PSE) 6.6 c", Len = 6.6 }, { Id = 9114010280, Name = "Crowd Disappointment 1 (PSE) 8.3 c", Len = 8.3 } } },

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
	Pickup = { Asset = id(9126123087), Volume = 0.45, Pitch = 0.95, PitchJitter = 0.04, Dur = 0.4, Name = "Tone Clusters Ringy (PSE) 0.54 c — «дзынь» пикапа (v3: вместо чужого Coin Pickup)" },
	-- 11.11 19:39 Daniil: свой звук «ui button click» (лежал в workspace). PSE-попы/стук по дереву — отклонены.
	UiClick = { Asset = id(110059654435553), Volume = 0.5, Pitch = 1, Name = "ui button click — звук Daniil" },
	Purchase = { Asset = id(74417157313184), Volume = 0.6, PitchJitter = 0.03, Name = "= RewardClaim (Daniil 19.11: звук покупки как у награды; был Tone Clusters Ringy ×0.8)" },
	-- confetti-port 14.11 (Daniil): AnimeTycoon SoundDatabase «confetti_pop» (asset of the same owner, used as is) — with the
	-- confetti after a Robux purchase (ShopReply{action = "Robux", ok}).
	ConfettiPop = { Asset = id(76586276648178), Volume = 0.715, Name = "confetti_pop — из AnimeTycoon (звук Daniil)" },
	PurchaseFail = { Asset = id(1837830263), Volume = 0.4, Pitch = 1.4, Name = "глухой «бум» выше тоном — не хватает Cash" },


	-- ── sfx-rewards 19.11: клейм наград и рулетка кейсов (кандидаты Creator Store, ничего не загружено; Len проверена
	-- PreloadAsync в Studio-клиенте этого опыта: IsLoaded=true). Громкость относительно UiClick 0.5.
	RewardClaim = { Asset = id(74417157313184), Volume = 0.6, PitchJitter = 0.03, Name = "fit_archive_donation_chime 1.15 c — подтверждающий «дзинь» получения награды",
		Alt = { { Id = 91735091370012, Name = "UI synth_success (CoreKit) 0.70 c", Len = 0.7 }, { Id = 77868357899507, Name = "fit_archive_purchase_chime 0.50 c", Len = 0.5 },
			{ Id = 96659579913194, Name = "PathComplete 1.65 c", Len = 1.65 }, { Id = 135996502799215, Name = "Upgrade 0.90 c", Len = 0.9 } } },
	CaseTick = { Asset = id(114475771299615), Volume = 0.5, PitchJitter = 0.06, Name = "Blox_WheelTick_01 0.11 c — щелчок на каждой карте под указателем",
		Alt = { { Id = 127634741885020, Name = "tick (jsbv) 0.08 c", Len = 0.08 }, { Id = 110948579458469, Name = "ui_click_2 0.19 c", Len = 0.19 } } },
	CaseStop = { Asset = id(3299794881), Volume = 0.6, Name = "Slot Machine Stop 0.58 c — «дзынь» остановки ленты",
		Alt = { { Id = 128062463831151, Name = "896_CheckPoint 2.22 c", Len = 2.22 } } },
	CaseCard = { Asset = id(77868357899507), Volume = 0.4, PitchJitter = 0.04, Name = "fit_archive_purchase_chime 0.50 c — карточка x3/x10 по очереди (pitch растёт)" },
	CaseWinCommon = { Asset = id(91735091370012), Volume = 0.55, Name = "UI synth_success (CoreKit) 0.70 c — Common/Uncommon, короткий",
		Alt = { { Id = 135996502799215, Name = "Upgrade 0.90 c", Len = 0.9 } } },
	CaseWinRare = { Asset = id(1840076509), Volume = 0.5, Name = "Through the Roof (sting, APM) 2.25 c — Rare",
		Alt = { { Id = 9040476898, Name = "Early Bird - Hit1 (APM) 2.64 c", Len = 2.64 }, { Id = 112318048963203, Name = "OrbRainbow 0.87 c", Len = 0.87 } } },
	CaseWinEpic = { Asset = id(9047103106), Volume = 0.5, Name = "All It Takes Sting 2 (APM) 3.45 c — Epic",
		Alt = { { Id = 9047100306, Name = "Hustler Sting 2 (APM) 4.36 c", Len = 4.36 } } },
	CaseWinLegendary = { Asset = id(9046178426), Volume = 0.6, Name = "Yes Sting 2 (APM) 3.42 c — Legendary fanfare",
		Alt = { { Id = 115475565309914, Name = "Roll With The Punches (Sting, APM) 3.27 c", Len = 3.27 }, { Id = 80287318963864, Name = "FullFinisher 6.64 c", Len = 6.64 } } },
	CaseWinMythic = { Asset = id(1840028292), Volume = 0.65, Name = "Toccata (sting, APM) 3.47 c хор + удар — Mythic/Secret (+ MusicHit слоем)",
		Alt = { { Id = 119620526223720, Name = "Explosion Prize 3.84 c", Len = 3.84 }, { Id = 1843946260, Name = "Twentyfourseven Sting 3 (APM) 8.36 c", Len = 8.36 } } },

	CountdownGo = { Asset = id(9126123087), Volume = 0.7, Name = "v1, в v4 отсчёта нет" },
}

return SfxConfig
