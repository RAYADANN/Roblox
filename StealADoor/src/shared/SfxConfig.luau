--!strict
-- SfxConfig (sound v2, Steal a Door, 17.11.2026): единый реестр звуков и музыки зоны 1. Ничего не загружено в Roblox —
-- только существующие бесплатные ассеты Creator Store (в основном ProSoundEffects / APMOfficial). Выбор: по 1 лучшему
-- кандидату из docs/reports/sound_v1.md; в слабых категориях (защита, апгрейд, перерождение, ошибка, дорожка) — лучший
-- доступный, они помечены «ЗАГЛУШКА». Daniil слушает → что не понравилось, меняем строку Asset (запасные — в Alt).
-- Group: "Music" | "Sfx" | "UI" (шины SoundService, Audio/Groups). Variants — случайный выбор на каждый запуск;
-- Pitch × (1 ± PitchJitter). Start/Dur — окно из длинной записи; Loop — петля (музыка, дорожка).
-- Подключение к событиям — src/client/Audio/Events.luau.

export type Cand = { Id: number, Name: string }
export type SfxDef = {
	Asset: string,
	Volume: number,
	Group: string,
	Pitch: number?,
	PitchJitter: number?,
	Loop: boolean?,
	Variants: { string }?,
	Start: number?,
	Dur: number?,
	Name: string?,
	Alt: { Cand }?,
}

local function id(n: number): string
	return "rbxassetid://" .. n
end

local SfxConfig: { [string]: SfxDef } = {
	-- ── Музыка (петли, кроссфейд в Audio/Music) ───────────────────────────────────────────────────────────
	MusicLobby = { Asset = id(1837710635), Volume = 0.45, Group = "Music", Loop = true, Name = "Play Time (APM) — весёлая, лобби",
		Alt = { { Id = 1845742740, Name = "Fun Gang (APM)" }, { Id = 1848275378, Name = "Life Is A Peach 60 (APM)" } } },
	MusicForest = { Asset = id(9042623779), Volume = 0.5, Group = "Music", Loop = true, Name = "Spring Weaver (APM) 116 c — сказочный лес",
		Alt = { { Id = 1847063040, Name = "Pixies C (APM)" } } },
	MusicChase = { Asset = id(1848107453), Volume = 0.55, Group = "Music", Loop = true, Name = "Adrenalin Overkill C (APM) — погоня",
		Alt = { { Id = 1839622618, Name = "Fighting Fear (APM)" }, { Id = 107651138576223, Name = "Night Fight 1 (APM)" } } },

	-- ── UI ──────────────────────────────────────────────────────────────────────────────────────────────────
	UiClick = { Asset = id(88442833509532), Volume = 0.6, Group = "UI", PitchJitter = 0.04, Name = "ui-simple-button-click (AmbientSorcery)",
		Alt = { { Id = 74354585591493, Name = "Default Button Sound - 1" } } },
	Error = { Asset = id(9118413281), Volume = 0.6, Group = "UI", Pitch = 1.1, Name = "Robot Servos High Pitch Scis 133 (PSE) 1 c — ЗАГЛУШКА",
		Alt = { { Id = 98396066857216, Name = "Error (Rosedinosaur1414)" } } },
	Upgrade = { Asset = id(9044739323), Volume = 0.6, Group = "Sfx", Name = "Sugar Crash sting (APM) 4 c — апгрейд/«Success», ЗАГЛУШКА",
		Alt = { { Id = 9041792228, Name = "How The Story Goes (APM)" } } },

	-- ── Деньги ──────────────────────────────────────────────────────────────────────────────────────────────
	Purchase = { Asset = id(97539362955458), Volume = 0.8, Group = "Sfx", PitchJitter = 0.04, Name = "Coin Sack Drop (Hyeon_Ill) — покупка двери",
		Alt = { { Id = 111800271424476, Name = "coinsfx" } } },
	CoinTick = { Asset = id(130378474223829), Volume = 0.22, Group = "Sfx", PitchJitter = 0.08, Name = "Coin Pickup (Daily Sounds) — доход" },
	CashBag = { Asset = id(9121189379), Volume = 0.7, Group = "Sfx", Name = "BagOfCoins (DataSigh) — офлайн-доход, доставка" },

	-- ── Двери / порталы ─────────────────────────────────────────────────────────────────────────────────────
	PortalOpen = { Asset = id(9120052909), Volume = 0.55, Group = "Sfx", Name = "Time Breach Sting 1 (PSE) 3.2 c — дверь встала" },
	PortalEnter = { Asset = id(9120718279), Volume = 0.8, Group = "Sfx", PitchJitter = 0.06, Name = "Whoosh Fast Swish By 1 (PSE) 1.5 c" },
	PortalExit = { Asset = id(9114159112), Volume = 0.7, Group = "Sfx", Name = "Doppler Whooshes 2 (PSE) 2.1 c" },

	-- ── Хранитель (3D, у модели) ────────────────────────────────────────────────────────────────────────────
	GuardianRoar = { Asset = id(9116296503), Volume = 1.0, Group = "Sfx", Pitch = 0.7, PitchJitter = 0.04, Name = "Lion Roar Cu 7 (PSE) 2.6 c, питч 0.7 = бас медведя — ЗАГЛУШКА (чистого медведя нет)",
		Alt = { { Id = 9113980319, Name = "Creature Mix Giant Crab Monster Roar Growl 1 (PSE)" } } },
	GuardianGrowl = { Asset = id(9113980644), Volume = 0.8, Group = "Sfx", Pitch = 1.1, PitchJitter = 0.06, Name = "Giant Crab Monster Roar Growl 4 (PSE) 2.9 c — удар хранителя" },
	GuardianStep = { Asset = id(9125965053), Volume = 0.9, Group = "Sfx", Pitch = 0.7, PitchJitter = 0.06, Variants = { id(9125965053), id(9125965330) },
		Name = "Snow Impact Big Hits Stomping 1 (PSE) 0.8 c, питч 0.7 для веса" },

	-- ── Забег ───────────────────────────────────────────────────────────────────────────────────────────────
	LootboxGrab = { Asset = id(9113563794), Volume = 0.8, Group = "Sfx", PitchJitter = 0.05, Name = "Box Grab Department Store 24 (PSE) 0.6 c" },
	LootboxSparkle = { Asset = id(130378474223829), Volume = 0.5, Group = "Sfx", Pitch = 1.4, Name = "Coin Pickup, питч 1.4 — блеск лутбокса" },
	Caught = { Asset = id(9114036511), Volume = 0.9, Group = "Sfx", PitchJitter = 0.04, Name = "Deep Impacts 7 (PSE) 2.2 c — поймали" },
	CaughtCrack = { Asset = id(9113542363), Volume = 0.5, Group = "Sfx", PitchJitter = 0.06, Name = "Bone Cracks 10 (PSE) 0.6 c — слой на рэгдолл" },
	Safe = { Asset = id(1848281810), Volume = 0.7, Group = "Sfx", Name = "Everything Works Out - Tag2 (APM) 3 c — сейф-зона" },
	RunDone = { Asset = id(9041792228), Volume = 0.8, Group = "Sfx", Name = "How The Story Goes (APM) 4 c — вынес лутбокс" },

	-- ── Распаковка (раскрытие по редкости) ──────────────────────────────────────────────────────────────────
	UnpackL1 = { Asset = id(130378474223829), Volume = 0.6, Group = "Sfx", Name = "Coin Pickup — Common/Uncommon" },
	UnpackL2 = { Asset = id(9047100306), Volume = 0.8, Group = "Sfx", Name = "Hustler Sting 2 (APM) 4 c — Rare/Epic/Legendary" },
	UnpackL3 = { Asset = id(9042409054), Volume = 0.9, Group = "Sfx", Name = "Fanfare Sting (APM) 6 c — Mythic/Godly/Secret" },
	UnpackL3Layer = { Asset = id(9113966184), Volume = 0.5, Group = "Sfx", Name = "Crash Cymbal Metal Hit 2 (PSE) 5.6 c — слой под фанфары" },
	Announce = { Asset = id(9113966184), Volume = 0.3, Group = "Sfx", Pitch = 1.2, Dur = 2, Name = "Crash Cymbal, тихо — чужой вау-дроп на сервере" },

	-- ── Кража / бита ────────────────────────────────────────────────────────────────────────────────────────
	StealAlarm = { Asset = id(9118805558), Volume = 0.7, Group = "Sfx", Dur = 1.8, Name = "Sci Fi Alarm Klaxon 1 (PSE) 6.9 c, режем до 1.8 с",
		Alt = { { Id = 9100608788, Name = "Raid alarm (kdan555)" }, { Id = 8080601605, Name = "Short Alarm (nou_xs)" } } },
	StealDrop = { Asset = id(9113135630), Volume = 0.7, Group = "Sfx", Pitch = 0.8, Dur = 1.0, Name = "Apartment Bumps 5 (PSE) — предмет уронили" },
	BatSwing = { Asset = id(9126283592), Volume = 0.7, Group = "Sfx", PitchJitter = 0.1, Variants = { id(9126283592), id(9126283272), id(9126284094) },
		Name = "Wood Swish Ruler Whoosh 17 (PSE) 0.7 c — замах" },
	BatHit = { Asset = id(9119909107), Volume = 0.9, Group = "Sfx", PitchJitter = 0.06, Name = "Table Hit on Wood 10 (PSE) 0.8 c — попадание" },
	BatHitLayer = { Asset = id(9118628761), Volume = 0.5, Group = "Sfx", PitchJitter = 0.06, Name = "Rock Impacts 9 (PSE) 0.5 c — слой" },

	-- ── Защита базы (ЗАГЛУШКИ: в официальных библиотеках слабо) ────────────────────────────────────────────
	ProtectOn = { Asset = id(9120052909), Volume = 0.45, Group = "Sfx", Pitch = 1.6, Dur = 1.2, Name = "Time Breach Sting 1 (PSE), питч 1.6, 1.2 с — щит вкл — ЗАГЛУШКА",
		Alt = { { Id = 84590104457978, Name = "PowerUp (yeeeeeetking)" } } },
	ProtectOff = { Asset = id(1837834284), Volume = 0.5, Group = "Sfx", Dur = 1.2, Name = "REVERSE HARD STOP Noise Build 06 (APM) — щит выкл — ЗАГЛУШКА" },

	-- ── Перерождение (ЗАГЛУШКА) ─────────────────────────────────────────────────────────────────────────────
	Rebirth = { Asset = id(9042409054), Volume = 0.9, Group = "Sfx", Name = "Fanfare Sting (APM) 6 c" },
	RebirthBreach = { Asset = id(9120052909), Volume = 0.7, Group = "Sfx", Name = "Time Breach Sting 1 (PSE) 3.2 c — прорыв под фанфары" },

	-- ── Беговая дорожка (ЗАГЛУШКА) ──────────────────────────────────────────────────────────────────────────
	Treadmill = { Asset = id(9125955711), Volume = 0.35, Group = "Sfx", Loop = true, Name = "Skateboard Constant Rolling 14.7 (PSE) — ровный гул ремня",
		Alt = { { Id = 82061425977808, Name = "Repair Tool Activation Loop 01 (Zeroolen83)" } } },
}

return SfxConfig
