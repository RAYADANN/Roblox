--!strict
-- MusicConfig (роль sound v2, 10.11.2026, GDD §0-bis «как в SSX»): треки и ручки динамической музыки.
-- Все треки — APMOfficial (лицензированная библиотека Roblox, «Courtesy of APM Music»), инструментальные версии.
-- Ничего не загружено в Roblox. Длительности проверены в Studio (PreloadAsync + TimeLength, 10.11).
-- СТАТУС: кандидаты, ждут «да» Daniil. Прослушать: Play в Studio → клавиша [ → dev-панель (Audio/DevPanel).
-- Порядок в Ride = порядок плейлиста (первый трек — первый заезд, дальше по кругу).

export type Track = { Id: number, Name: string, Len: number, Volume: number, Note: string? }

local MusicConfig = {}

-- ── Заезд: жёсткий рок / метал / панк, без вокала ────────────────────────────────────────────────────────
MusicConfig.Ride = {
	{ Id = 9038389507, Name = "Fight Fuel (b)", Len = 154.1, Volume = 0.5, Note = "Battle Ready Rock Riffs: мрачное интро → рвущие риффы" },
	{ Id = 9043019379, Name = "Forged In Fire A", Len = 156.4, Volume = 0.5, Note = "Hard Rock Guitar Action: heavy metal rock 122 bpm, соло-гитары" },
	{ Id = 9038388156, Name = "Master Blaster (a)", Len = 137.4, Volume = 0.5, Note = "быстрый riff-rock, драйвовые барабаны" },
	{ Id = 9044604772, Name = "Face Full Of Courage Underscore", Len = 128.9, Volume = 0.45, Note = "Pedal To The Metal 3: метал, двойная бочка, без лидов" },
	{ Id = 9043018829, Name = "Lightning Strike A", Len = 152.8, Volume = 0.5, Note = "hard rock 126 bpm, «для экстрим-спорта»" },
} :: { Track }

-- Запас для заезда (в dev-панели, в плейлист не входят, пока Daniil не скажет)
MusicConfig.RideAlt = {
	{ Id = 9038389813, Name = "Locked and Loaded (b)", Len = 144.2, Volume = 0.5, Note = "грязный тяжёлый рифф" },
	{ Id = 9038390360, Name = "Going for Speed (b)", Len = 154.3, Volume = 0.5, Note = "гаражный панк-рок" },
	{ Id = 9039854430, Name = "One In A Million F", Len = 106.4, Volume = 0.5, Note = "METALWORKS: гибрид метал-рок 96 bpm" },
	{ Id = 1839854183, Name = "Ultimate Rush", Len = 207.1, Volume = 0.45, Note = "электро-рок: гитары + синты" },
	{ Id = 1848107453, Name = "Adrenalin Overkill C", Len = 76.6, Volume = 0.45, Note = "кандидат sound v1" },
} :: { Track }

-- ── Лобби: тоже рок, но спокойнее (мид-темп грув) ────────────────────────────────────────────────────────
MusicConfig.Lobby = {
	{ Id = 9043015324, Name = "I Will Return B", Len = 146.9, Volume = 0.35, Note = "hard rock ритм-подложка 81 bpm, без лидов" },
	{ Id = 9038389225, Name = "Finger on the Trigger (b)", Len = 148.8, Volume = 0.35, Note = "фузз-бас, развязный мид-темп грув" },
} :: { Track }

MusicConfig.LobbyAlt = {
	{ Id = 9038389986, Name = "Driven to Dreams (b)", Len = 152.6, Volume = 0.35, Note = "чистые гитары в интро, потом рок-грув" },
	{ Id = 9042040977, Name = "Simplicity (a)", Len = 106.1, Volume = 0.3, Note = "кандидат sound v1 (не рок)" },
} :: { Track }

-- ── Стингеры (короткие музыкальные удары) ─────────────────────────────────────────────────────────────────
MusicConfig.Stingers = {
	Record = { Id = 9045702179, Name = "Roll With The Punches (link)", Len = 4.8, Volume = 0.8, Note = "Hybrid Electro Sport: бит + перегруз, 4.8 c" },
	RecordAlt = { Id = 9042409054, Name = "Fanfare Sting", Len = 6.0, Volume = 0.7, Note = "кандидат v1, оркестровый" },
	RecordAlt2 = { Id = 1841324088, Name = "Kooky Rock Out Sting (a)", Len = 6.7, Volume = 0.7, Note = "рок-стинг, чуть шуточный" },
} :: { [string]: Track }

-- ── Динамика SSX (ручки; время — секунды, усиление — дБ) ─────────────────────────────────────────────────
MusicConfig.Mix = {
	FadeIn = 1.0, -- кроссфейд треков / лобби ↔ заезд
	FadeOut = 0.8,
	-- В воздухе: «музыка уходит за стекло» — фильтр высоких и чуть тише. Нарастает за AirIn после AirDelay
	-- (мелкие прыжки < AirDelay не трогают музыку — иначе дёргается на каждой кочке).
	AirDelay = 0.35,
	AirIn = 0.6,
	AirHighGain = -26, -- EqualizerSoundEffect.HighGain в полёте
	AirMidGain = -9,
	AirLowGain = 2, -- чуть больше низа — «гул»
	AirVolume = 0.72, -- множитель громкости в полёте
	BigAirExtra = -8, -- ещё HighGain при высоте ≥ BigAirHeight (3–6 c полёта SSX)
	BigAirHeight = 40, -- studs над снегом
	-- Приземление: CLEAN — мгновенный возврат + удар; SLOPPY — возврат за SloppyOut, без удара.
	SloppyOut = 0.35,
	CleanPunch = 1.12, -- громкость сразу после чистого приземления (затем к 1 за PunchDecay)
	PunchDecay = 0.5,
	-- Boost: громче и «открыто» (фильтр снимается сразу), пока держишь.
	BoostVolume = 1.15,
	-- Uber: всплеск громкости.
	UberVolume = 1.25,
	-- Крах: «скретч» + замедление ленты и обрыв, потом тишина под хруст костей.
	CrashSlowTime = 0.4,
	CrashSlowSpeed = 0.35, -- PlaybackSpeed в конце замедления
	-- Итоги/лобби
	ResultsDelay = 0.6, -- пауза тишины перед лобби-музыкой на экране итогов
}

return MusicConfig
