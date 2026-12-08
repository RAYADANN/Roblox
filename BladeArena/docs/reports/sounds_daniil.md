# sounds_daniil — звуки Daniil в игре (01.12)

Источник: Workspace.Sounds (13 Sound). «?» (136811265205147) не использован. Старые файлы: tools/sounds_daniil/_old_SoundDatabase.luau, _old_CombatAudio.luau.

| Звук Daniil | Ключи SoundDatabase | Где играет |
|---|---|---|
| UI_Click | ui_click (0,7), ui_confirm (pitch 0,85), ui_tab (1,1), ui_equip (0,8), ui_claim (0,7) | кнопки Kit.Button, вкладки, подтверждения, экипировка, награды |
| ui-Button (0,03 с) | ui_hover (0,25, без length) | наведение на кнопки/док/вкладки |
| DiePlayer | blade_death | CombatAudio, Kill: смерть своя (2D) и чужая (3D) |
| Walk | blade_step_concrete / metal / wood (pitch 1,0 / 1,17 / 0,86) | CombatAudio.bindMovement, шаги по FloorMaterial |
| UI - Level Up | ui_level_up (новый, 0,7) | CombatAudio.bindMatch: QuestClient.LevelUp (дебаунс 1,6 с) |
| Shop Bell open | ui_shop_open (новый, 0,7) | PageFrame.Frame: открытие страницы Shop (остальные окна — ui_open) |
| MoneyCollect and Kill sound | blade_kill (0,6), coin_fly (pitch 1,2–1,5, 0,5 с), coin_land (0,45) | убийство своё; CoinFly (вылет и приход монет) |
| tick | ui_tick (0,7), ui_tick_final (pitch 1,25), case_tick (0,6), case_tick_final (pitch 0,8) | отсчёт 10..1 с матча; рулетка кейса, страницы Cases/Shop/Pass |
| Side Dash | blade_slide_loop (имя сохранено, теперь одиночный) | CombatAudio.bindMovement: один раз при входе в MoveState=Slide; лупа и Sound SlideLoop убраны |
| Background lobby | music_lobby (новый, 0,3) | CombatAudio.bindMusic: Looped Sound LobbyMusic в SoundGroup BladeMusic (Settings→Music), играет при InLobby=true; выход в матч — фейд 1,5 с и пауза; возврат — фейд-ин 2 с с того же места |
| knife swing | blade_throw_1/2/3 (pitch 1,0–1,06 / 0,94–1,0 / 1,08–1,14) | бросок ножа (VARIANTS.throw) |
| Knife Hit Wall | blade_stick_concrete/metal/wood/other (pitch 0,9–1,05 / 1,15–1,3 / 0,75–0,9 / 1,0–1,1) | втыкание ножа, 3D |

Громкости: оценка по AudioAnalyzer (пик/RMS, грубо) относительно соседей: UI_Click и Shop Bell тихие (пик 0,04–0,06) — подняты до 0,7–0,9; Knife Hit Wall пик ~1,0 — 0,5; остальные 0,45–0,7. На слух не проверялось, возможна подстройка Daniil.

## Ключи, которым звук Daniil НЕ назначен (нужны ещё звуки)
`ui_open`, `ui_close`, `ui_toggle_on`, `ui_toggle_off`, `sell_success`, `sell_fail`, `case_charge`, `case_shake`, `case_slam`, `case_roll_start`, `reveal_common`, `reveal_rare`, `reveal_epic`, `reveal_legendary`, `reveal_mythic`, `reveal_mythic_layer`, `vfx_impact`, `vfx_crit`, `vfx_cast`, `vfx_whoosh`, `vfx_spark`, `vfx_heal`, `vfx_slam`, `vfx_charge`, `blade_draw`, `blade_flip`, `blade_grab`, `blade_clink_1`, `blade_clink_2`, `blade_reload_end`, `blade_hit`, `blade_hit_confirm`, `blade_headshot`, `blade_kill_chime`, `blade_streak_2`, `blade_streak_3`, `blade_respawn`, `blade_jump`, `blade_land`, `blade_wallrun_step`, `ui_match_end`, `ui_vote_open`, `ui_vote_pick`

Главное из них: ui_open/ui_close (окна), ui_toggle_on/off, sell_success/fail, case_charge/shake/slam/roll_start, reveal_common..mythic(+layer), blade_hit/hit_confirm/headshot/kill_chime/streak_2/3, blade_draw/flip/grab/clink/reload_end, blade_jump/land/wallrun_step/respawn, ui_match_end/vote_open/vote_pick, vfx_*.

## Проверки
- Play: CombatAudio started, ошибок звуков в консоли нет; LobbyMusic играет в лобби (vol 0,3, группа BladeMusic ×0,6 из Settings); при InLobby=false затухает за ~2 с и пауза, при возврате — 0,3 с того же места.
- Механика SoundPool/CombatAudio не менялась (правки: bindMovement — слайд, bindMatch — level up, новый bindMusic).
- Workspace.Sounds: не culled ShowcaseCuller (в имени нет «Showcase»), Playing=false, автозапуска нет. Реплицируется клиентам — её можно перенести в ServerStorage (ничем не используется, id в SoundDatabase). Не удалял.
- Place не сохранялся; Studio-лок взят и освобождён.

---
# sounds_daniil, партия 2 (01.12)

Копии до правок: tools/sounds_daniil2/_old_SoundDatabase.luau, _old_CombatAudio.luau. Workspace.Sounds перенесена в ServerStorage.Sounds (не удалялась). «?» не тронут.

| Звук Daniil | Ключи | Где играет |
|---|---|---|
| UI Hover Sound (0,196 с, пик 0,21) | ui_hover (0,2, dedupe hover; заменил ui-Button) | наведение на кнопки/док/вкладки кита, только ПК (Sfx.hover не играет при тач-вводе) |
| Hit sound (0,37 с, пик 0,81) | blade_hit, blade_hit_confirm (0,4, pitch ~1,0) | попадание по врагу (моё: один слой blade_hit_confirm вместо двух), чужие 3D, в меня попали |
| Coin Collect (1,07 с, пик 0,46) | coin_fly (0,25, pitch 1,1–1,3, 0,5 с), coin_land (0,35) | CoinFly (раньше играл звук убийства) |
| UI_Click | ui_toggle_on, ui_toggle_off = ui_click | переключатели ON/OFF |

Громкость по пику (AudioAnalyzer): эфф. пик hit ~0,32, kill ~0,27, coin ~0,12–0,16, hover ~0,04. UI_Click очень тихий (пик 0,044, эфф. ~0,03) — не менял, если мало, скажи.

## Что звучало на убийстве поверх нового (CombatAudio, Kill)
1. blade_kill (Daniil MoneyCollect and Kill) — оставлен.
2. blade_kill_chime (старый сток-колокольчик 4612374209) — ОТКЛЮЧЁН на убийстве (остался только в награде PassPage).
3. blade_headshot (сток 102207687355605) при хэдшоте и blade_streak_2/3 (тот же chime, выше) при серии — ОСТАВЛЕНЫ: у Daniil для них звука нет. Если нужно только его звук — скажи, уберу.
4. coin_fly/coin_land использовали ТОТ ЖЕ ассет, что blade_kill (MoneyCollect) — отсюда «двойной» звук при монетах; теперь Coin Collect.
5. blade_hit + blade_hit_confirm в момент попадания (на убийственном броске приходит Hit, затем Kill) — теперь один слой Hit sound; на убийственном броске он всё равно звучит вместе с kill (подавление требует знать про убийство заранее) — скажи, нужно ли.
6. VFX-слои убийства/попадания (Death, Hit_Player, KillFx): Sound-слоёв нет, vfx_* на них не играют (vfx_* только в пресетах способностей/кейсов). Sound-инстансов в шаблонах нет.
7. EcoToast использовал blade_hit_confirm (pitch 1,2) для тостов экономики — чтобы не играл Hit sound, вынесен в новый ключ ui_toast со старым ассетом.

## Единый клик UI
Kit.Button играл ui_click на Activated; Toggle/TabBar/DockItem — ui_tab/ui_toggle. Не из кита остались голые TextButton (ShopPage, CasesPage, LoadoutPage, CrosshairTab, Showcase, PlayCluster, ServerList, DailyQuests, PassPromo, SegmentSlider, RarityCard и др.). Централизованно: SoundManager.hookGlobalClick (запуск из CombatAudio.start и preloadUi) вешает на ЛЮБУЮ GuiButton в PlayerGui Activated; если за 0,06 с кнопка не сыграла свой UI-звук — играет ui_click. Дублей с кнопками кита нет (они помечают _lastUiAt). Кнопки с sfx=false получат клик (таких не нашёл). Не проверено живым кликом (в Play нельзя имитировать), проверено: звуки играют, ошибок нет.

## Ключи без звука Daniil (остались)
ui_open, ui_close, sell_success, sell_fail, case_charge, case_shake, case_slam, case_roll_start, reveal_common..mythic(+layer), vfx_impact/crit/cast/whoosh/spark/heal/slam/charge, blade_draw, blade_flip, blade_grab, blade_clink_1/2, blade_reload_end, blade_headshot, blade_kill_chime, blade_streak_2/3, blade_respawn, blade_jump, blade_land, blade_wallrun_step, ui_match_end, ui_vote_open, ui_vote_pick (ui_toggle_on/off и blade_hit(+confirm) теперь закрыты).

Вопрос к Daniil: звук «?» (136811265205147, 0,53 с) — для чего?

Play-проверка: ошибок звука нет. Place не сохранялся, Studio-лок освобождён.
