--!strict
-- MusicConfig (роль sound v2, 10.11.2026, GDD §0-bis «как в SSX»): треки и ручки динамической музыки.
-- Все треки — APMOfficial (официальная лицензированная библиотека Roblox, «Courtesy of APM Music»). Artist = поле для UI плеера.
-- v3 (11.11): +14 треков в плейлист заезда; каждый id проверен GetProductInfo (Creator = APMOfficial) + PreloadAsync (IsLoaded, TimeLength).
-- Ничего не загружено в Roblox. Длительности проверены в Studio (PreloadAsync + TimeLength, 10.11).
-- СТАТУС: кандидаты, ждут «да» Daniil. Прослушать: Play в Studio → клавиша [ → dev-панель (Audio/DevPanel).
-- Порядок в Ride = порядок плейлиста (первый трек — первый заезд, дальше по кругу).

export type Track = { Id: number, Name: string, Artist: string, Len: number, Volume: number, Note: string? }

local MusicConfig = {}

-- ── Заезд: жёсткий рок / метал / панк, без вокала ────────────────────────────────────────────────────────
MusicConfig.Ride = {
	{ Id = 9038389507, Name = "Fight Fuel (b)", Artist = "APM Music", Len = 154.1, Volume = 0.5, Note = "Battle Ready Rock Riffs: мрачное интро → рвущие риффы" },
	{ Id = 9043019379, Name = "Forged In Fire A", Artist = "APM Music", Len = 156.4, Volume = 0.5, Note = "Hard Rock Guitar Action: heavy metal rock 122 bpm, соло-гитары" },
	{ Id = 9038388156, Name = "Master Blaster (a)", Artist = "APM Music", Len = 137.4, Volume = 0.5, Note = "быстрый riff-rock, драйвовые барабаны" },
	{ Id = 9044604772, Name = "Face Full Of Courage Underscore", Artist = "APM Music", Len = 128.9, Volume = 0.45, Note = "Pedal To The Metal 3: метал, двойная бочка, без лидов" },
	{ Id = 9043018829, Name = "Lightning Strike A", Artist = "APM Music", Len = 152.8, Volume = 0.5, Note = "hard rock 126 bpm, «для экстрим-спорта»" },
	-- v3 (11.11): +14 треков APMOfficial, 1.5–4 мин, рок / панк / метал. Вокал на слух не проверен для id без описания (см. docs/reports/sound_v3.md).
	{ Id = 1839853991, Name = "Primal Instinct", Artist = "APM Music", Len = 236.6, Volume = 0.5, Note = "Juice Music «KICK OFF»: энергичный динамичный рок" },
	{ Id = 9043387140, Name = "Raw Dawg (Underscore)", Artist = "APM Music", Len = 157.1, Volume = 0.5, Note = "Badass Sport: гритти инди-рок, без вокала (underscore)" },
	{ Id = 9038252543, Name = "Rock the Chequered Flag", Artist = "APM Music", Len = 197.8, Volume = 0.45, Note = "Cezame Metal Factory: heavy/power metal «для экстрим-спорта»" },
	{ Id = 1845374864, Name = "Punk Culture", Artist = "APM Music", Len = 146.0, Volume = 0.5, Note = "панк" },
	{ Id = 1839809533, Name = "Energetic Punk Rock", Artist = "APM Music", Len = 100.0, Volume = 0.5, Note = "панк-рок" },
	{ Id = 1839809746, Name = "Boardercross", Artist = "APM Music", Len = 105.7, Volume = 0.5, Note = "спорт-рок про борд" },
	{ Id = 1839809817, Name = "Drag Racer", Artist = "APM Music", Len = 119.8, Volume = 0.5, Note = "спорт-рок" },
	{ Id = 1839809770, Name = "Burning Wheels", Artist = "APM Music", Len = 105.8, Volume = 0.5, Note = "спорт-рок" },
	{ Id = 1839809534, Name = "Fast Run", Artist = "APM Music", Len = 106.1, Volume = 0.5, Note = "быстрый рок" },
	{ Id = 1839809826, Name = "Highway To LA", Artist = "APM Music", Len = 114.5, Volume = 0.5, Note = "рок" },
	{ Id = 9039423886, Name = "Final Effort (b)", Artist = "APM Music", Len = 126.4, Volume = 0.5, Note = "Ded Good «Action Drama»: тяжёлый рок-гибрид, дисторшн-риф" },
	{ Id = 1845738513, Name = "Backseat Rock", Artist = "APM Music", Len = 172.0, Volume = 0.5, Note = "рок" },
	{ Id = 1840309764, Name = "Raw Muscle (A)", Artist = "APM Music", Len = 178.0, Volume = 0.5, Note = "жёсткий рок" },
	{ Id = 1844502076, Name = "Rage Machine", Artist = "APM Music", Len = 134.1, Volume = 0.5, Note = "тяжёлый рок/метал" },
} :: { Track }

-- Запас для заезда (в dev-панели, в плейлист не входят, пока Daniil не скажет)
MusicConfig.RideAlt = {
	{ Id = 9038389813, Name = "Locked and Loaded (b)", Artist = "APM Music", Len = 144.2, Volume = 0.5, Note = "грязный тяжёлый рифф" },
	{ Id = 9038390360, Name = "Going for Speed (b)", Artist = "APM Music", Len = 154.3, Volume = 0.5, Note = "гаражный панк-рок" },
	{ Id = 9039854430, Name = "One In A Million F", Artist = "APM Music", Len = 106.4, Volume = 0.5, Note = "METALWORKS: гибрид метал-рок 96 bpm" },
	{ Id = 1839854183, Name = "Ultimate Rush", Artist = "APM Music", Len = 207.1, Volume = 0.45, Note = "электро-рок: гитары + синты" },
	{ Id = 1848107453, Name = "Adrenalin Overkill C", Artist = "APM Music", Len = 76.6, Volume = 0.45, Note = "кандидат sound v1" },
} :: { Track }

-- ── Лобби: тоже рок, но спокойнее (мид-темп грув) ────────────────────────────────────────────────────────
MusicConfig.Lobby = {
	{ Id = 9043015324, Name = "I Will Return B", Artist = "APM Music", Len = 146.9, Volume = 0.35, Note = "hard rock ритм-подложка 81 bpm, без лидов" },
	{ Id = 9038389225, Name = "Finger on the Trigger (b)", Artist = "APM Music", Len = 148.8, Volume = 0.35, Note = "фузз-бас, развязный мид-темп грув" },
} :: { Track }

MusicConfig.LobbyAlt = {
	{ Id = 9038389986, Name = "Driven to Dreams (b)", Artist = "APM Music", Len = 152.6, Volume = 0.35, Note = "чистые гитары в интро, потом рок-грув" },
	{ Id = 9042040977, Name = "Simplicity (a)", Artist = "APM Music", Len = 106.1, Volume = 0.3, Note = "кандидат sound v1 (не рок)" },
} :: { Track }

-- v4 (11.11 18:19): «почему всего 2 песни?» — плейлист лобби расширен до 14 треков: 2 спокойных + 3 из запаса + 9 треков заезда
-- (мид-темп рок), все с громкостью лобби 0.35. Все id уже проверены (GetProductInfo = APMOfficial, PreloadAsync) в v2/v3.
do
	local lobbyVolume = 0.35
	local function addFrom(list: { Track }, ids: { number })
		for _, want in ids do
			for _, t in list do
				if t.Id == want then
					table.insert(MusicConfig.Lobby, { Id = t.Id, Name = t.Name, Artist = t.Artist, Len = t.Len, Volume = lobbyVolume, Note = t.Note })
				end
			end
		end
	end
	addFrom(MusicConfig.RideAlt, { 9038389813, 9038390360, 9039854430, 1839854183 })
	addFrom(MusicConfig.LobbyAlt, { 9038389986 })
	addFrom(MusicConfig.Ride, { 9043387140, 1845738513, 1839809826, 9039423886, 1839853991, 1840309764, 1839809534, 9038389507 })
end


-- ── Стингеры (короткие музыкальные удары) ─────────────────────────────────────────────────────────────────
MusicConfig.Stingers = {
	Record = { Id = 9045702179, Name = "Roll With The Punches (link)", Artist = "APM Music", Len = 4.8, Volume = 0.8, Note = "Hybrid Electro Sport: бит + перегруз, 4.8 c" },
	RecordAlt = { Id = 9042409054, Name = "Day Of The Election Sting 2", Artist = "APM Music", Len = 6.0, Volume = 0.7, Note = "кандидат v1, оркестровый" },
	RecordAlt2 = { Id = 1841324088, Name = "Kooky Rock Out Sting (a)", Artist = "APM Music", Len = 6.7, Volume = 0.7, Note = "рок-стинг, чуть шуточный" },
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
