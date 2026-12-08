# Sound v1 (BladeArena)

Статус: звуки подключены кодом, **нужна твоя оценка на слух** — агент не может прослушать ассеты, выбор сделан по описанию в Creator Store.
Загрузок своих файлов в Roblox нет: только бесплатные ассеты Creator Store.
Источник «Pro» = ProSoundEffects (профессиональная библиотека, лицензирована Roblox, вылеты по модерации маловероятны). «Community» = обычный автор Creator Store (проверь/замени). «Starter» = id из шаблона (уже были в SoundDatabase).

Код: `src/shared/data/SoundDatabase.luau` (blade_*, ui_*), `src/client/audio/CombatAudio.luau`, запуск `src/client/AudioBoot.client.luau`.
Длинные клипы режутся полями `start/length` + фейд 0.08 с; высота случайная `pitchMin..pitchMax`.

| Событие (ключ) | Asset ID | Название | Автор | Где играет |
|---|---|---|---|---|
| blade_throw_1 | 9114374049 | Fast Pass By Airy Whooshes Windy 8 | Pro | свой бросок (2D), чужой (3D); 3 варианта по кругу |
| blade_throw_2 | 9114157694 | Doppler Whooshes Crackly Airy Bursts 1 | Pro | то же |
| blade_throw_3 | 9114159112 | Doppler Whooshes Crackly Airy Bursts 2 | Pro | то же |
| blade_draw | 9125901929 | Scissor Scrape Sharpening Blades Metal Shing 5 | Pro | анимсобытие knife_in_hand (новый кунай) |
| blade_flip | 9125899723 | Scissor Scrape Sharpening Blades Metal Shing 5 | Pro | анимсобытие flip (осмотр) |
| blade_grab | 9119748925 | Sword Slide Into Scabbard 2 | Pro | grab/plant, начало перезарядки, начало слайда (тише, ниже) |
| blade_clink_1 | 9116689911 | Metal Impacts 2 | Pro | анимсобытие clink (звон клинков при перезарядке) |
| blade_clink_2 | 9119072660 | Shield Clang As Hit Metal Sword Hubcap 1 | Pro | clink, второй вариант (выше) |
| blade_reload_end | 9116653976 | Metal Hits 5 | Pro | ReloadEnd |
| blade_stick_metal | 9119072660 | Shield Clang As Hit Metal Sword Hubcap 1 | Pro | Stuck: Metal/DiamondPlate/CorrodedMetal/Foil или KnifeStick=metal (3D) |
| blade_stick_concrete | 9118588165 | Rock Drop On Concrete Drops Breaks 10 | Pro | Stuck: Concrete/Brick/Slate/Rock/Granite/... (3D) |
| blade_stick_wood | 9120915583 | Wood Impacts 10 | Pro | Stuck: Wood/WoodPlanks (3D) |
| blade_stick_other | 9120229395 | Toy Wood Wagon Tip Over Bumps Rattles 8 | Pro | Stuck: прочие материалы (3D) |
| blade_hit | 9113571074 | Boxing Hits 14 | Pro | попадание в игрока: своё (2D), чужое (3D), в меня (2D, тише/ниже) |
| blade_hit_confirm | 9113849571 | Starter vfx_crit | Starter | хитмаркер-«дзынь» поверх hit, только мои попадания |
| blade_kill | 9113849381 | Starter vfx_slam | Starter | моё убийство (яркий, 2D) |
| blade_kill_chime | 9113839663 | Starter vfx_heal | Starter | моё убийство, колокольчик поверх |
| blade_streak_2 / _3 | 9113839663 | Starter vfx_heal (pitch 1.5 / 1.75) | Starter | DOUBLE / TRIPLE+ (через 0.12 с после kill) |
| blade_death | 9113535297 | Body Slam Struggle And Thump 1 | Pro | моя смерть (2D); смерть чужих — 3D тише |
| blade_respawn | 9116416120 | Magic Swoosh Fast Zooming Pass Bys Airy 5 | Pro | появление персонажа (CharacterAdded) |
| blade_step_concrete | 87061775498714 | Concrete Footstep | IDogeffI (Community) | шаги по умолчанию, шаг каждые 9 studs, громкость от скорости |
| blade_step_metal | 134351094806091 | MetalWalk2 | bolyhossus (Community) | шаги по Metal/DiamondPlate/CorrodedMetal/Foil |
| blade_step_wood | 9120880314 | Wood Grab Muted Thuds 15 | Pro | шаги по Wood/WoodPlanks (приблизительно) |
| blade_jump | 9114374049 | Fast Pass By Airy Whooshes (тихо, pitch 0.85) | Pro | выход в Air (не из стены/перелаза) |
| blade_land | 9118587494 | Rock Drop On Concrete Drops Breaks 2 | Pro | приземление (Air>=0.25 с), громкость от времени в воздухе |
| blade_slide_loop | 9118886448 | Searing Bursts 14 | Pro | луп, пока MoveState=Slide и скорость>4 |
| blade_wallrun_step | 9118588165 | Rock Drop On Concrete Drops Breaks 10 (pitch 1.5) | Pro | шаги по стене (каждые 6 studs) |
| ui_tick / ui_tick_final | 9114221327 | Starter vfx_spark (pitch 1.5 / 2.0) | Starter | таймер матча: каждую секунду 10..4 / 3..1 |
| ui_match_end | 9113849381 | Starter vfx_slam (pitch 0.8) | Starter | MatchEnded |
| ui_vote_open | 9113818454 | Starter vfx_charge (pitch 1.2) | Starter | VoteStarted |
| ui_vote_pick | 9114221327 | Starter vfx_spark (pitch 1.2) | Starter | свой голос принят (VoteUpdated с yourVote) |

## Слабые места (честно)
- Шаги, спарк/тик UI, kill-звук собраны из того, что нашлось поиском; топ-шутерного «тука» ножа в плоть в бесплатной библиотеке не нашлось (blade_hit — боксёрский удар, глухой «тук»). Лучше заменить, если у тебя есть любимые референсы.
- Нет: отдельного звука «инспекта» (используются события flip/clink из анимации рук), чужих шагов (дорого, по GDD не нужно), музыки.
- Громкость: общий SoundGroup `BladeSfx`/`BladeUi` в SoundService — под настройки (`SettingsManager`) вешается позже.

Замена звука = поменять `id` в `SoundDatabase.luau`, код не трогать.
