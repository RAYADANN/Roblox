# Sound UI v1 (BladeArena)

Роль: звук. Только бесплатные ассеты Creator Store / Toolbox (search_asset), ничего не загружено в Roblox, место не сохранялось.
**Проверка загрузки:** Studio Blade Arena, Edit, Sound в SoundService + `ContentProvider:PreloadAsync`, затем `IsLoaded` и `TimeLength`. Все id из таблицы ниже: `IsLoaded = true`, длина > 0.
**На слух не проверено** — выбор по названию, описанию и длине. Daniil, послушай и скажи, что заменить.

## Таблица «событие — id — длина — источник»

| Событие (ключ SoundDatabase) | Asset ID | Длина, с (играет) | Источник |
|---|---|---|---|
| ui_hover | 139719503904449 | 0,12 | UI_3_Clicks_02_Hover, CoreCraft Studio |
| ui_click, ui_vote_pick (alias) | 113397864512278 | 0,20 | UI Click 1, 0FFZ3TI |
| ui_confirm | 15675059323 | 0,37 | Roblox_UI_Bright_Click, Roblox |
| ui_tab (вкладки, док, Segmented) | 15675032796 | 0,13 (pitch 1,2) | Roblox_UI_Small_Click, Roblox |
| ui_toggle_on / ui_toggle_off | 17779566040 | 1,03 → играет 0,25 (pitch 1,15 / 0,9) | minimal-pop-click-ui, Mister_Myrder |
| ui_open (открытие окна) | 109046701437055 | 0,35 (pitch 1,1) | Skybound_Gacha_CardFlip, N4W1N |
| ui_close (закрытие окна) | 109046701437055 | 0,35 (pitch 0,8) | то же |
| ui_equip (EQUIP) | 129357758561508 | 0,23 | item_equipped, gdaget |
| ui_claim (Claim награды) | 117904822279498 | 1,33 | Reward Chime, Hyeon_Ill |
| coin_fly (вылет монеты) | 74808928827904 | 0,32 (pitch 0,95–1,25) | coin3, Scattz_1 |
| coin_land (приход в плашку) | 607665037 | 0,52 (pitch растёт 1,0 → 1,35 по залпу) | coins_get, HeyOverHere |
| case_charge (заряд при старте) | 3406813517 | 1,90 → играет 1,1 | Power_Up, thienbao2109 |
| case_shake (тряска, импульсы) | 116826852542735 | 0,18 | Skybound_Gacha_EggShake, N4W1N |
| case_slam (удар-раскрытие крышки) | 84745874435786 | 2,22 → играет 1,0 | Skull Crusher ground 3, Kiwy2021 |
| case_roll_start (старт рулетки) | 9114374049 | 2,23 → играет 0,7 (pitch 0,9) | Pro Sound Effects, Whooshes Bys (был в blade_throw_1) |
| case_tick (тик рулетки) | 134329097481839 | 0,28 | case opening tick, hozhuponeby |
| case_tick_final (остановка ленты) | 134329097481839 | 0,28 (pitch 0,7, громче) | то же |
| reveal_common | 137357606937971 | 1,90 | Skybound_Gacha_Reveal_Common, N4W1N |
| reveal_rare | 90459740584113 | 2,61 | Skybound_Gacha_Reveal_Rare, N4W1N |
| reveal_epic | 128526733840627 | 3,14 | Skybound_Gacha_Reveal_Epic, N4W1N |
| reveal_legendary | 71806017567681 | 3,50 | Skybound_Gacha_Reveal_Legendary, N4W1N |
| reveal_mythic | 119620526223720 | 3,84 | Explosion Prize, bmxcre |
| reveal_mythic_layer (+0,25 с поверх mythic) | 135848425992250 | 2,62 | KKC Reveal Legendary, Skogzs |
| sell_success / sell_fail | 134583420216867 / 15675032796 | 0,45 / 0,13 (pitch 0,7) | coin2, Scattz_1 / Roblox |

Громкость растёт по редкости: common 0,45 → rare 0,5 → epic 0,6 → legendary 0,7 → mythic 0,75 (+ слой 0,6).

## Замена битых id

Проверка в Studio: эти id не загружаются («Asset type does not match»). Найдено ещё три сломанных, не из списка задачи: 9113849571 (vfx_crit и blade_hit_confirm, играют в бою и в тостах), 9114224577 (vfx_impact), 9113819053 (vfx_cast). Отчёт ui_v4_stage5 называл vfx_crit рабочим — это не так, звука не было. Заменено всё.

| Ключ | Был (битый) | Стал | Длина, с | Источник |
|---|---|---|---|---|
| vfx_charge, ui_vote_open | 9113818454 | 3406813517 | 1,90 (играет 1,2) | Power_Up, thienbao2109 |
| vfx_slam, blade_kill, ui_match_end | 9113849381 | 84745874435786 | 2,22 (играет 1,2) | Skull Crusher ground 3, Kiwy2021 |
| vfx_whoosh | 9113818650 | 9114374049 | 2,23 (играет 0,7, pitch 0,9) | Pro Sound Effects (id как в blade_throw_1) |
| blade_kill_chime, blade_streak_2, blade_streak_3 | 9113839663 | 4612374209 | 1,50 (играет 1,2) | bling_diamond_pickup_1, thienbao2109 |
| vfx_heal | 9113839663 | 4612374036 | 2,01 (играет 1,5) | bling_big_diamond_pickup, thienbao2109 |
| vfx_crit | 9113849571 | 102207687355605 | 2,05 (играет 0,7) | OMORI SFX - CRITICAL HIT, S0M3THING4 |
| blade_hit_confirm | 9113849571 | 96690073387037 | 3,60 (играет 0,5, pitch 1,3) | SparkleHit, LooseLipLucyy |
| vfx_impact | 9114224577 | 123831782919481 | 2,09 (играет 0,5) | Punch 6, yanggengmianshi |
| vfx_cast | 9113819053 | 73449917268585 | 2,26 (играет 0,8) | Arm Cannon Burst, GleonoffG |

Остальные 44 id из SoundDatabase (blade_*, ui_tick и др.) проверены тем же способом, все загружаются.

## Код

- `src/shared/data/SoundDatabase.luau`: новые ключи, замены, поле `dedupe` (звуки с одним ключом не накладываются в окне 0,07 с).
- `src/client/core/SoundManager.luau`: переписан. Отдельный Sound на каждый вызов (тики рулетки перекрываются), `start/length`, случайный pitch, фейд 0,08 с, группы SoundService: `BladeUi` (ui_, case_, reveal_, coin_, sell_), `BladeSfx`, `BladeHit`. Громкость = Master × Effects из Settings, группы создаёт SettingsApply. Предзагрузка UI-звуков `preloadUi`.
- `src/client/ui/ra/kit/Sfx.luau` (новый, `Kit.Sfx`): hover, click, tab, toggle, open, close.
- Подключено: `kit/Button` (hover и click, проп `sfx`: строка, `false` или nil = ui_click), `kit/DockItem`, `kit/TabBar`, `kit/Toggle` (Segmented, OnOff), `lobby/parts/PageFrame` (открытие и закрытие окна), `eco/CaseOpening` (заряд, тряска, удар, старт ленты, тики, reveal по редкости, EQUIP), `lobby/LoadoutPage` (EQUIP), `tasks/CoinFly` (вылет и приход каждой монеты), `tasks/TasksRoot` (Claim: ui_claim).

## Ограничения и вопросы

- Кнопка играет ui_click, а в онклике у старых экранов свои ui_click / ui_confirm / ui_vote_pick: за счёт `dedupe = "click"` слышен один клик.
- Звуки открытия и закрытия окна: CardFlip на разной высоте, настоящего «swoosh» в Creator Store не нашёл (поиск пуст). Если звучит не то, замена в одну строку.
- Luau не прогонял: линтеров (selene, stylua) в окружении нет, Play не запускал. Проверь в Play: открытие кейса ×1 и ×3, Claim в Tasks, вкладки, тумблер в Settings.
- Daniil: reveal_mythic выбран по названию (Explosion Prize + слой KKC Legendary), послушай.
