--!strict
-- SfxConfig: кандидаты звуков Snowboard (роль sound, 09.11.2026).
-- ВАЖНО: ничего не загружено в Roblox и не вставлено в Studio. Все id взяты из Creator Store (поиск, бесплатные).
-- Звуки ждут "да" Daniil (правило проекта). Длительности помечены "?" там, где в описании ассета их нет.
-- Authors: ProSoundEffects / APMOfficial (официальные библиотеки Roblox), остальные — обычные авторы Store.
-- Подключение к RideConfig.Sfx / RideAudio делает coder-ride по запросу lead; этот файл — единый реестр.

export type SfxDef = {
	Asset: string,
	Volume: number,
	Pitch: number?,
	Loop: boolean?,
}

local SfxConfig: { [string]: SfxDef } = {
	-- ── Езда ──────────────────────────────────────────────────────────────────────
	Carve = { Asset = "rbxassetid://9125964572", Volume = 0.55, Loop = true }, -- Snowboard Various Impacts Dropping Onto Snow 18 (ProSoundEffects), 4.6 c; уже в RideConfig. Запас: 9125964092 (2.6 c)
	Wind = { Asset = "rbxassetid://5113213873", Volume = 0.5, Loop = true }, -- wind_loop_02 (WOOFER137); уже в RideConfig. Запас: 85352789269452 loop_wind_01 (WhistleAcousticMan)
	Creak = { Asset = "rbxassetid://9120877442", Volume = 0.5, Pitch = 0.9, Loop = true }, -- Wood Fence 2 (ProSoundEffects), 1.9 c, скрип дерева; запас: 9119687722 Swing Set Swing 2 (2.6 c)
	Boost = { Asset = "rbxassetid://9114377525", Volume = 0.7 }, -- Fast Whoosh Bys Air Mass Pass Bys 2 (ProSoundEffects), 2.4 c; запас: 9114159112 Doppler Whooshes 2 (2.1 c)

	-- ── Приземление и удары ──────────────────────────────────────────────────────
	LandSnow = { Asset = "rbxassetid://9125964297", Volume = 0.7 }, -- Snowboard Impacts Dropping Onto Snow 14 (ProSoundEffects), 2.2 c; уже в RideConfig (Land). Запас: 9125963771 (1.2 c)
	HitSnow = { Asset = "rbxassetid://9125964398", Volume = 0.8 }, -- Snowboard Impacts Dropping Onto Snow 16 (ProSoundEffects), 1.8 c. Запас: 9119312087 Snowballs Hit Coat Back 4 (1.8 c)
	HitWood = { Asset = "rbxassetid://9119909107", Volume = 0.8 }, -- Table Hit Hand Smacks On Wood 10 (ProSoundEffects), 0.8 c. Запас: 9120877442 Wood Fence 2
	HitRock = { Asset = "rbxassetid://9118597103", Volume = 0.9 }, -- Rock Hit Dirt Impact 3 (ProSoundEffects), 0.8 c. Запас: 9118609285 Rock Hits Rock 10 (1.2 c)

	-- ── Крах ──────────────────────────────────────────────────────────────────────
	Bone1 = { Asset = "rbxassetid://9113542363", Volume = 0.9 }, -- Bone Cracks 10 (ProSoundEffects), 0.6 c, короткий сухой
	Bone2 = { Asset = "rbxassetid://9113542694", Volume = 0.9 }, -- Bone Cracks 16 (ProSoundEffects), 1.2 c, средний
	Bone3 = { Asset = "rbxassetid://9119560180", Volume = 0.8 }, -- Squishy Bone Cracks 10 (ProSoundEffects), 2.2 c, влажный/тяжёлый
	CrashBurst = { Asset = "rbxassetid://9119312076", Volume = 0.9 }, -- Snowballs Hit Coat Back 2 (ProSoundEffects), 2.0 c, снежный взрыв; слоем под HitSnow 9125964398

	-- ── Игровые события ─────────────────────────────────────────────────────────────
	Pickup = { Asset = "rbxassetid://130378474223829", Volume = 0.6 }, -- Coin Pickup (Daily Sounds); уже в Kart. Запас: 111800271424476 coinsfx (Moe21YT)
	CountdownTick = { Asset = "rbxassetid://72469458991898", Volume = 0.6 }, -- VB400 Beep (QuitUnexpectedly), ? c; СЛАБЫЙ кандидат на 3-2-1 (простой бип)
	CountdownGo = { Asset = "rbxassetid://9126123087", Volume = 0.7 }, -- Tone Clusters High Pitch Ringy 4 (ProSoundEffects), 0.6 c; СЛАБЫЙ кандидат на GO (светлый звон)
	RecordFanfare = { Asset = "rbxassetid://93219962075549", Volume = 0.8 }, -- levelwin (KAYAKNYA COMMUNITY), ? c; запас: 91714740388595 levelUp.wav (Blockout Games), ? c; 9042409054 Fanfare Sting (APMOfficial, 6 c)

	-- ── UI ───────────────────────────────────────────────────────────────────────
	UiClick = { Asset = "rbxassetid://88442833509532", Volume = 0.5 }, -- ui-simple-button-click (AmbientSorcery), ? c. Запас: 72467819049463 ClickUp (reaIuni)
	Purchase = { Asset = "rbxassetid://97539362955458", Volume = 0.7 }, -- Coin Sack Drop (Tw4_1rkMelu), ? c. Запас: 111800271424476 coinsfx (Moe21YT)

	-- ── Музыка (без слов; APM — библиотека Roblox, проверить на слух) ───────────────
	MusicLobby = { Asset = "rbxassetid://9042040977", Volume = 0.35, Loop = true }, -- Simplicity (a) (APMOfficial), 106 c, тёплая атмосфера. Запас: 1835322104 Hopeful Contemplation 60A (APMOfficial), ? c
	MusicRide = { Asset = "rbxassetid://1848107453", Volume = 0.35, Loop = true }, -- Adrenalin Overkill C (APMOfficial), ? c, энергичная. Запас: 9048541013 Battleground (APMOfficial), ? c
}

return SfxConfig
