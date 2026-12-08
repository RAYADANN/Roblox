--!strict
-- Звуковые события. Все id — бесплатные ассеты Creator Store / Toolbox, загрузка проверена (docs/reports/sound_ui_v1.md).

export type SoundEntry = {
	id: string,
	volume: number,
	start: number?, -- с, с какого места играть (длинные клипы режем)
	length: number?, -- с, сколько играть (затем быстрый фейд и стоп)
	pitchMin: number?, -- случайная высота (PlaybackSpeed)
	pitchMax: number?,
	dedupe: string?, -- звуки с одним ключом не накладываются (SoundManager: окно 0,07 с) — клик кнопки + звук действия = один клик
}

-- BladeArena (sound v1, docs/reports/sound_v1.md). Варианты: blade_<событие>_<n> (список — в client/audio/CombatAudio).

local SoundDatabase: { [string]: SoundEntry } = {
	-- ===== UI v1 (sound_ui_v1): кнопки, окна, вкладки, тумблер =====
	ui_hover = { id = "rbxassetid://131677038997771", volume = 0.8, start = 0, length = 0.196, pitchMin = 0.97, pitchMax = 1.03, dedupe = "hover" }, -- Daniil UI Hover Sound (PlaybackLoudness ~29 → ×0,8 = эфф. ~23, тише клика); только ПК (Sfx.hover)
	ui_click = { id = "rbxassetid://139719503904449", volume = 10, start = 0, length = 0.12, pitchMin = 0.97, pitchMax = 1.03, dedupe = "click" }, -- Daniil UI_Click: исходник очень тихий (PlaybackLoudness ~7,7 при любой Volume) → Volume 10 = эфф. ~77 (ui-sfx 01.12)
	ui_confirm = { id = "rbxassetid://139719503904449", volume = 10, start = 0, length = 0.12, pitchMin = 0.85, pitchMax = 0.85, dedupe = "click" }, -- Daniil UI_Click, ниже
	ui_open = { id = "rbxassetid://109046701437055", volume = 0.45, start = 0, length = 0.35, pitchMin = 1.1, pitchMax = 1.15, dedupe = "window" },
	ui_close = { id = "rbxassetid://109046701437055", volume = 0.4, start = 0, length = 0.35, pitchMin = 0.8, pitchMax = 0.85, dedupe = "window" },
	ui_tab = { id = "rbxassetid://139719503904449", volume = 9, start = 0, length = 0.12, pitchMin = 1.1, pitchMax = 1.15, dedupe = "click" }, -- Daniil UI_Click, выше
	ui_toggle_on = { id = "rbxassetid://139719503904449", volume = 10, start = 0, length = 0.12, pitchMin = 0.97, pitchMax = 1.03, dedupe = "click" }, -- = ui_click (Daniil: у всех кнопок одинаковый клик)
	ui_toggle_off = { id = "rbxassetid://139719503904449", volume = 10, start = 0, length = 0.12, pitchMin = 0.97, pitchMax = 1.03, dedupe = "click" }, -- = ui_click
	ui_equip = { id = "rbxassetid://139719503904449", volume = 10, start = 0, length = 0.12, pitchMin = 0.8, pitchMax = 0.8 }, -- Daniil UI_Click, ниже
	ui_claim = { id = "rbxassetid://139719503904449", volume = 10, start = 0, length = 0.12, pitchMin = 0.7, pitchMax = 0.7 }, -- Daniil UI_Click, ещё ниже
	sell_success = { id = "rbxassetid://134583420216867", volume = 0.5, start = 0, length = 0.45 },
	sell_fail = { id = "rbxassetid://15675032796", volume = 0.45, start = 0, length = 0.13, pitchMin = 0.7, pitchMax = 0.7 },

	-- ===== Монеты (CoinFly): вылет из кнопки и приход в плашку =====
	coin_fly = { id = "rbxassetid://80977935658780", volume = 0.25, start = 0, length = 0.5, pitchMin = 1.1, pitchMax = 1.3 }, -- Daniil Coin Collect (пик 0,46; НЕ звук убийства)
	coin_land = { id = "rbxassetid://80977935658780", volume = 0.35, start = 0, length = 1.07, pitchMin = 1.0, pitchMax = 1.0 }, -- Daniil Coin Collect
	case_charge = { id = "rbxassetid://3406813517", volume = 0.4, start = 0, length = 1.1, pitchMin = 1.0, pitchMax = 1.0 },
	case_shake = { id = "rbxassetid://116826852542735", volume = 0.45, start = 0, length = 0.18, pitchMin = 0.9, pitchMax = 1.15 },
	case_slam = { id = "rbxassetid://84745874435786", volume = 0.6, start = 0, length = 1.0, pitchMin = 1.0, pitchMax = 1.0 },
	case_roll_start = { id = "rbxassetid://9114374049", volume = 0.45, start = 0, length = 0.7, pitchMin = 0.9, pitchMax = 0.9 },
	case_tick = { id = "rbxassetid://134410911353980", volume = 0.6, start = 0, length = 0.18, pitchMin = 1.0, pitchMax = 1.0 }, -- Daniil tick
	case_tick_final = { id = "rbxassetid://134410911353980", volume = 0.8, start = 0, length = 0.18, pitchMin = 0.8, pitchMax = 0.8 }, -- Daniil tick
	reveal_common = { id = "rbxassetid://137357606937971", volume = 0.45, start = 0, length = 1.9 },
	reveal_rare = { id = "rbxassetid://90459740584113", volume = 0.5, start = 0, length = 2.6 },
	reveal_epic = { id = "rbxassetid://128526733840627", volume = 0.6, start = 0, length = 3.1 },
	reveal_legendary = { id = "rbxassetid://71806017567681", volume = 0.7, start = 0, length = 3.5 },
	reveal_mythic = { id = "rbxassetid://119620526223720", volume = 0.75, start = 0, length = 3.8 },
	reveal_mythic_layer = { id = "rbxassetid://135848425992250", volume = 0.6, start = 0, length = 2.6 }, -- поверх reveal_mythic с задержкой

	-- World VFX (Roblox catalog / classic; pcall-safe if revoked)
	vfx_impact = { id = "rbxassetid://123831782919481", volume = 0.5, start = 0, length = 0.5 },
	vfx_crit = { id = "rbxassetid://102207687355605", volume = 0.6, start = 0, length = 0.7 },
	vfx_cast = { id = "rbxassetid://73449917268585", volume = 0.45, start = 0, length = 0.8 },
	vfx_whoosh = { id = "rbxassetid://9114374049", volume = 0.4, start = 0, length = 0.7, pitchMin = 0.9, pitchMax = 0.9 },
	vfx_spark = { id = "rbxassetid://9114221327", volume = 0.35 },
	vfx_heal = { id = "rbxassetid://4612374036", volume = 0.45, start = 0, length = 1.5 },
	vfx_slam = { id = "rbxassetid://84745874435786", volume = 0.65, start = 0, length = 1.2 },
	vfx_charge = { id = "rbxassetid://3406813517", volume = 0.4, start = 0, length = 1.2 },

	-- sound-v2 28.11: у blade_* выставлен start = начало звука в ассете (ассеты PSE начинаются с тишины 0.1–1.5 с), см. docs/reports/sound_v2.md
	-- BladeArena: бросок (3 свиста, Pro Sound Effects "Whooshes - Bys")
	blade_throw_1 = { id = "rbxassetid://122795737772215", volume = 0.6, start = 0, length = 0.42, pitchMin = 1.0, pitchMax = 1.06 }, -- Daniil knife swing
	blade_throw_2 = { id = "rbxassetid://122795737772215", volume = 0.6, start = 0, length = 0.42, pitchMin = 0.94, pitchMax = 1.0 }, -- Daniil knife swing
	blade_throw_3 = { id = "rbxassetid://122795737772215", volume = 0.6, start = 0, length = 0.42, pitchMin = 1.08, pitchMax = 1.14 }, -- Daniil knife swing
	blade_draw = { id = "rbxassetid://9125901929", volume = 0.5, start = 0.41, length = 0.4, pitchMin = 0.95, pitchMax = 1.1 },
	blade_flip = { id = "rbxassetid://9125899723", volume = 0.4, start = 0.31, length = 0.35, pitchMin = 1.0, pitchMax = 1.2 },
	blade_grab = { id = "rbxassetid://9119748925", volume = 0.45, start = 0.29, length = 0.4, pitchMin = 0.95, pitchMax = 1.1 },
	blade_clink_1 = { id = "rbxassetid://9116689911", volume = 0.6, start = 0, length = 0.3, pitchMin = 1.0, pitchMax = 1.25 },
	blade_clink_2 = { id = "rbxassetid://9119072660", volume = 0.45, start = 0, length = 0.3, pitchMin = 1.3, pitchMax = 1.6 },
	blade_reload_end = { id = "rbxassetid://9116653976", volume = 0.55, start = 0, length = 0.35, pitchMin = 1.1, pitchMax = 1.2 },
	-- втыкание по материалам
	blade_stick_metal = { id = "rbxassetid://103868854357784", volume = 0.5, start = 0, length = 1.03, pitchMin = 1.15, pitchMax = 1.3 }, -- Daniil Knife Hit Wall
	blade_stick_concrete = { id = "rbxassetid://103868854357784", volume = 0.5, start = 0, length = 1.03, pitchMin = 0.9, pitchMax = 1.05 }, -- Daniil Knife Hit Wall
	blade_stick_wood = { id = "rbxassetid://103868854357784", volume = 0.5, start = 0, length = 1.03, pitchMin = 0.75, pitchMax = 0.9 }, -- Daniil Knife Hit Wall
	blade_stick_other = { id = "rbxassetid://103868854357784", volume = 0.5, start = 0, length = 1.03, pitchMin = 1.0, pitchMax = 1.1 }, -- Daniil Knife Hit Wall
	blade_hit = { id = "rbxassetid://139520673393967", volume = 0.4, start = 0, length = 0.37, pitchMin = 0.97, pitchMax = 1.05 }, -- Daniil Hit sound (пик 0,81 → эфф. 0,32)
	blade_hit_confirm = { id = "rbxassetid://139520673393967", volume = 0.4, start = 0, length = 0.37, pitchMin = 1.0, pitchMax = 1.0 }, -- Daniil Hit sound (попадание по врагу, моё)
	ui_toast = { id = "rbxassetid://96690073387037", volume = 0.5, start = 0, length = 0.5, pitchMin = 1.25, pitchMax = 1.35 }, -- бывший blade_hit_confirm (звук тостов экономики EcoToast)
	blade_kill = { id = "rbxassetid://136993031050456", volume = 0.6, start = 0, length = 1.08, pitchMin = 1.0, pitchMax = 1.0 }, -- Daniil MoneyCollect and Kill sound
	blade_headshot = { id = "rbxassetid://102207687355605", volume = 0.75, start = 0, length = 0.7, pitchMin = 1.1, pitchMax = 1.15 },
	blade_kill_chime = { id = "rbxassetid://4612374209", volume = 0.7, start = 0, length = 1.2, pitchMin = 1.25, pitchMax = 1.3 },
	blade_streak_2 = { id = "rbxassetid://4612374209", volume = 0.8, start = 0, length = 1.2, pitchMin = 1.5, pitchMax = 1.5 },
	blade_streak_3 = { id = "rbxassetid://4612374209", volume = 0.9, start = 0, length = 1.6, pitchMin = 1.75, pitchMax = 1.75 },
	blade_death = { id = "rbxassetid://139795256698131", volume = 0.7, start = 0, length = 0.9, pitchMin = 1.0, pitchMax = 1.0 }, -- Daniil DiePlayer
	blade_respawn = { id = "rbxassetid://9116416120", volume = 0.5, start = 1.5, length = 0.8, pitchMin = 1.0, pitchMax = 1.0 }, -- sound-v2: было start=0 → играла 0.8 с тишины
	-- движение
	blade_step_concrete = { id = "rbxassetid://87061775498714", volume = 0.55, start = 0, length = 0.43, pitchMin = 0.95, pitchMax = 1.05 }, -- Daniil Walk
	blade_step_metal = { id = "rbxassetid://87061775498714", volume = 0.55, start = 0, length = 0.43, pitchMin = 1.1, pitchMax = 1.25 }, -- Daniil Walk, выше
	blade_step_wood = { id = "rbxassetid://87061775498714", volume = 0.55, start = 0, length = 0.43, pitchMin = 0.8, pitchMax = 0.92 }, -- Daniil Walk, ниже
	blade_jump = { id = "rbxassetid://9114374049", volume = 0.25, start = 0, length = 0.3, pitchMin = 0.8, pitchMax = 0.9 },
	blade_land = { id = "rbxassetid://9118587494", volume = 0.6, start = 0.21, length = 0.3, pitchMin = 0.8, pitchMax = 1.0 },
	blade_slide_loop = { id = "rbxassetid://136880713327520", volume = 0.6, start = 0, length = 0.42, pitchMin = 1.0, pitchMax = 1.0 }, -- Daniil Side Dash: ОДИНОЧНЫЙ рывок в начале слайда (не луп)
	blade_wallrun_step = { id = "rbxassetid://9118588165", volume = 0.35, start = 0.06, length = 0.2, pitchMin = 1.4, pitchMax = 1.7 },
	-- Daniil: новые ключи
	ui_level_up = { id = "rbxassetid://112485797063762", volume = 1.4, start = 0, length = 1.54 }, -- UI - Level Up (PlaybackLoudness ~48 → ×1,4 = эфф. ~68; ui-sfx 01.12)
	ui_shop_open = { id = "rbxassetid://127488139302452", volume = 0.7, start = 0, length = 1.96, dedupe = "window" }, -- Shop Bell open
	music_lobby = { id = "rbxassetid://129098116998483", volume = 0.3 }, -- Background lobby (150 с, луп; CombatAudio.bindMusic, группа BladeMusic)
	-- UI
	ui_tick = { id = "rbxassetid://134410911353980", volume = 0.7, start = 0, length = 0.18, pitchMin = 1.0, pitchMax = 1.0 }, -- Daniil tick
	ui_tick_final = { id = "rbxassetid://134410911353980", volume = 0.9, start = 0, length = 0.18, pitchMin = 1.25, pitchMax = 1.25 }, -- Daniil tick, выше
	ui_match_end = { id = "rbxassetid://84745874435786", volume = 0.7, start = 0, length = 1.4, pitchMin = 0.8, pitchMax = 0.8 },
	ui_vote_open = { id = "rbxassetid://3406813517", volume = 0.45, start = 0, length = 0.8, pitchMin = 1.2, pitchMax = 1.2 },
	ui_vote_pick = { id = "rbxassetid://113397864512278", volume = 0.45, start = 0, length = 0.2, pitchMin = 1.1, pitchMax = 1.1, dedupe = "click" },
}

return SoundDatabase
