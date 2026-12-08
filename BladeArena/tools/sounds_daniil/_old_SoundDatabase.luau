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
	ui_hover = { id = "rbxassetid://139719503904449", volume = 0.22, start = 0, length = 0.12, pitchMin = 0.97, pitchMax = 1.03 },
	ui_click = { id = "rbxassetid://113397864512278", volume = 0.45, start = 0, length = 0.2, pitchMin = 0.97, pitchMax = 1.03, dedupe = "click" },
	ui_confirm = { id = "rbxassetid://15675059323", volume = 0.5, start = 0, length = 0.37, dedupe = "click" },
	ui_open = { id = "rbxassetid://109046701437055", volume = 0.45, start = 0, length = 0.35, pitchMin = 1.1, pitchMax = 1.15, dedupe = "window" },
	ui_close = { id = "rbxassetid://109046701437055", volume = 0.4, start = 0, length = 0.35, pitchMin = 0.8, pitchMax = 0.85, dedupe = "window" },
	ui_tab = { id = "rbxassetid://15675032796", volume = 0.4, start = 0, length = 0.13, pitchMin = 1.15, pitchMax = 1.25, dedupe = "click" },
	ui_toggle_on = { id = "rbxassetid://17779566040", volume = 0.35, start = 0, length = 0.25, pitchMin = 1.15, pitchMax = 1.15, dedupe = "click" },
	ui_toggle_off = { id = "rbxassetid://17779566040", volume = 0.3, start = 0, length = 0.25, pitchMin = 0.9, pitchMax = 0.9, dedupe = "click" },
	ui_equip = { id = "rbxassetid://129357758561508", volume = 0.55, start = 0, length = 0.23, pitchMin = 1.0, pitchMax = 1.0 },
	ui_claim = { id = "rbxassetid://117904822279498", volume = 0.5, start = 0, length = 1.33 },
	sell_success = { id = "rbxassetid://134583420216867", volume = 0.5, start = 0, length = 0.45 },
	sell_fail = { id = "rbxassetid://15675032796", volume = 0.45, start = 0, length = 0.13, pitchMin = 0.7, pitchMax = 0.7 },

	-- ===== Монеты (CoinFly): вылет из кнопки и приход в плашку =====
	coin_fly = { id = "rbxassetid://74808928827904", volume = 0.3, start = 0, length = 0.32, pitchMin = 0.95, pitchMax = 1.25 },
	coin_land = { id = "rbxassetid://607665037", volume = 0.4, start = 0, length = 0.52, pitchMin = 1.0, pitchMax = 1.0 },

	-- ===== Открытие кейса: заряд/тряска, удар-раскрытие, тик рулетки, reveal по редкости =====
	case_charge = { id = "rbxassetid://3406813517", volume = 0.4, start = 0, length = 1.1, pitchMin = 1.0, pitchMax = 1.0 },
	case_shake = { id = "rbxassetid://116826852542735", volume = 0.45, start = 0, length = 0.18, pitchMin = 0.9, pitchMax = 1.15 },
	case_slam = { id = "rbxassetid://84745874435786", volume = 0.6, start = 0, length = 1.0, pitchMin = 1.0, pitchMax = 1.0 },
	case_roll_start = { id = "rbxassetid://9114374049", volume = 0.45, start = 0, length = 0.7, pitchMin = 0.9, pitchMax = 0.9 },
	case_tick = { id = "rbxassetid://134329097481839", volume = 0.5, start = 0, length = 0.28, pitchMin = 1.0, pitchMax = 1.0 },
	case_tick_final = { id = "rbxassetid://134329097481839", volume = 0.75, start = 0, length = 0.28, pitchMin = 0.7, pitchMax = 0.7 },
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
	blade_throw_1 = { id = "rbxassetid://9114374049", volume = 0.75, start = 0.45, length = 0.5, pitchMin = 1.05, pitchMax = 1.25 },
	blade_throw_2 = { id = "rbxassetid://9114157694", volume = 0.7, start = 0.09, length = 0.5, pitchMin = 1.1, pitchMax = 1.3 },
	blade_throw_3 = { id = "rbxassetid://9114159112", volume = 0.7, start = 0.14, length = 0.5, pitchMin = 1.1, pitchMax = 1.3 },
	-- нож/руки (viewmodel-события)
	blade_draw = { id = "rbxassetid://9125901929", volume = 0.5, start = 0.41, length = 0.4, pitchMin = 0.95, pitchMax = 1.1 },
	blade_flip = { id = "rbxassetid://9125899723", volume = 0.4, start = 0.31, length = 0.35, pitchMin = 1.0, pitchMax = 1.2 },
	blade_grab = { id = "rbxassetid://9119748925", volume = 0.45, start = 0.29, length = 0.4, pitchMin = 0.95, pitchMax = 1.1 },
	blade_clink_1 = { id = "rbxassetid://9116689911", volume = 0.6, start = 0, length = 0.3, pitchMin = 1.0, pitchMax = 1.25 },
	blade_clink_2 = { id = "rbxassetid://9119072660", volume = 0.45, start = 0, length = 0.3, pitchMin = 1.3, pitchMax = 1.6 },
	blade_reload_end = { id = "rbxassetid://9116653976", volume = 0.55, start = 0, length = 0.35, pitchMin = 1.1, pitchMax = 1.2 },
	-- втыкание по материалам
	blade_stick_metal = { id = "rbxassetid://9119072660", volume = 0.8, start = 0, length = 0.5, pitchMin = 1.2, pitchMax = 1.5 },
	blade_stick_concrete = { id = "rbxassetid://9118588165", volume = 0.75, start = 0.06, length = 0.35, pitchMin = 1.3, pitchMax = 1.6 },
	blade_stick_wood = { id = "rbxassetid://9120915583", volume = 0.8, start = 0, length = 0.35, pitchMin = 1.2, pitchMax = 1.5 },
	blade_stick_other = { id = "rbxassetid://9120229395", volume = 0.7, start = 0.13, length = 0.3, pitchMin = 1.2, pitchMax = 1.5 },
	-- попадание / убийство / смерть
	blade_hit = { id = "rbxassetid://9113571074", volume = 0.9, start = 0.05, length = 0.3, pitchMin = 0.95, pitchMax = 1.1 },
	blade_hit_confirm = { id = "rbxassetid://96690073387037", volume = 0.5, start = 0, length = 0.5, pitchMin = 1.25, pitchMax = 1.35 },
	blade_kill = { id = "rbxassetid://84745874435786", volume = 0.7, start = 0, length = 0.9, pitchMin = 1.2, pitchMax = 1.25 },
	-- coder-hs 27.11: хедшот — тот же ассет, что vfx_crit (звонкий «крит»), чуть выше; поверх обычного звука убийства
	blade_headshot = { id = "rbxassetid://102207687355605", volume = 0.75, start = 0, length = 0.7, pitchMin = 1.1, pitchMax = 1.15 },
	blade_kill_chime = { id = "rbxassetid://4612374209", volume = 0.7, start = 0, length = 1.2, pitchMin = 1.25, pitchMax = 1.3 },
	blade_streak_2 = { id = "rbxassetid://4612374209", volume = 0.8, start = 0, length = 1.2, pitchMin = 1.5, pitchMax = 1.5 },
	blade_streak_3 = { id = "rbxassetid://4612374209", volume = 0.9, start = 0, length = 1.6, pitchMin = 1.75, pitchMax = 1.75 },
	blade_death = { id = "rbxassetid://9113535297", volume = 0.7, start = 0, length = 0.9, pitchMin = 0.8, pitchMax = 0.9 },
	blade_respawn = { id = "rbxassetid://9116416120", volume = 0.5, start = 1.5, length = 0.8, pitchMin = 1.0, pitchMax = 1.0 }, -- sound-v2: было start=0 → играла 0.8 с тишины
	-- движение
	blade_step_concrete = { id = "rbxassetid://87061775498714", volume = 0.45, pitchMin = 0.9, pitchMax = 1.1 },
	blade_step_metal = { id = "rbxassetid://134351094806091", volume = 0.4, start = 0, length = 0.35, pitchMin = 0.95, pitchMax = 1.15 },
	blade_step_wood = { id = "rbxassetid://9120880314", volume = 0.35, start = 0, length = 0.25, pitchMin = 1.0, pitchMax = 1.25 },
	blade_jump = { id = "rbxassetid://9114374049", volume = 0.25, start = 0, length = 0.3, pitchMin = 0.8, pitchMax = 0.9 },
	blade_land = { id = "rbxassetid://9118587494", volume = 0.6, start = 0.21, length = 0.3, pitchMin = 0.8, pitchMax = 1.0 },
	blade_slide_loop = { id = "rbxassetid://9118886448", volume = 0.35, start = 0.31, length = 1.5, pitchMin = 0.7, pitchMax = 0.7 },
	blade_wallrun_step = { id = "rbxassetid://9118588165", volume = 0.35, start = 0.06, length = 0.2, pitchMin = 1.4, pitchMax = 1.7 },
	-- UI
	ui_tick = { id = "rbxassetid://9125397351", volume = 0.9, start = 0, length = 0.15, pitchMin = 0.8, pitchMax = 0.8 }, -- sound-v2: было 9114221327 (не слышно)
	ui_tick_final = { id = "rbxassetid://9125397351", volume = 1.1, start = 0, length = 0.2, pitchMin = 1.0, pitchMax = 1.0 }, -- sound-v2: было 9114221327 (не слышно)
	ui_match_end = { id = "rbxassetid://84745874435786", volume = 0.7, start = 0, length = 1.4, pitchMin = 0.8, pitchMax = 0.8 },
	ui_vote_open = { id = "rbxassetid://3406813517", volume = 0.45, start = 0, length = 0.8, pitchMin = 1.2, pitchMax = 1.2 },
	ui_vote_pick = { id = "rbxassetid://113397864512278", volume = 0.45, start = 0, length = 0.2, pitchMin = 1.1, pitchMax = 1.1, dedupe = "click" },
}

return SoundDatabase
