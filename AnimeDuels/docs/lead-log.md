# AnimeDuels — журнал lead

## 17.11.2026
- 20:10 Задача от Daniil: аниме-игра в формате MVS Duels, упор на VFX/модели/UI/ощущение/анти-чит. Lead — Claude.
- 20:15 Конкуренты (roblox.com + трекеры): аниме-версии MVS нет. Рядом: клоны MVS (Knife VS Gun DUELS ~9,6K, Traitor VS Sheriff ~6K, Weapon Duels), аниме-арены (Anime Ability Arena пик 27K, Ability Arena пик 18K), Dueling Grounds (пик 19K), Anime League (~50–600). Showdown: Anime FPS Jutsu Shooter — 11 онлайн.
- 20:20 Создан проект `C:\Projects\Roblox\AnimeDuels` из roblox-starter (src, tests, docs, пакеты Wally установлены), конфиги rokit/selene/stylua/.luaurc — из Snowboard. Папки: docs/references, docs/reports, docs/snapshots, docs/level, assets/models, assets/vfx, tools/blender, figma.
- 20:40 Написан GDD v1 (`docs/GDD.md`). Ждём ответы Daniil на §19 и старт этапа 1 (референсы).

## 18.11.2026
- 11:20 Daniil подключил Studio (place 72258846381597) и Rojo — синк работает. Старт реализации v0.1 «за один день».
- 11:30 GDD: добавлены §4.3-bis (отбивание пули клинком) и §17-bis (объём v0.1). Написан contracts.md. net.zap переписан под бой/матч/профиль, Zap сгенерирован (zap 0.6.29 в Linux VM, ~/bin/zap).
- 11:40 Запущены параллельно: coder-combat, coder-systems, researcher (референсы на одобрение), level-designer (блокаут арены и лобби). Визуальные роли (3d, vfx, ui/Figma, builder) — после «да» Daniil по референсам.
- 11:35 Daniil: v0.1 = одна карта + один клинок + один пистолет сразу финального качества, без серых блоков. GDD §17-ter. Блокаут — только раскладка для builder. Ждём референсы → затем 3d, vfx, builder, ui (Figma) параллельно.
- 11:37 Daniil одобрил референсы. Запуск 3d, builder, vfx, ui (Figma).
- 12:40 coder-systems, coder-combat, coder-integration, 3d (Kageboshi: клинок+револьвер, циан #2EDCFF) сданы. UI v1 (Figma) отклонён Daniil: «не по-роблоксовски» → референсы ui_roblox собраны, ждём выбор стиля A/B/смесь. Связь с ПК обрывалась ~12:25.
- 13:10 vfx сдан (20 шаблонов, стенд VfxLab, Fx.luau; без скриншотов — screen_capture падал). Lead поправил CombatEvents: InkVeil Hit → Fx Active на жертве; Fx.Prewarm при старте клиента.
- 13:30 integration-2: арена Y+300, свет по матчу, красный контур врагов. Lead: ArenaSpacing 1000→2000 (фон ~1900 studs), contracts обновлены. Запущены: 3d (3 варианта пистолета), vfx (светлый стенд), ui v2 (стиль «смесь» в Roblox).
- 13:35 Daniil: «нужна другая механика, а не рискин с аниме-обёрткой» — направление пересматриваем. UI v2 остановлен lead (замок освобождён). Остальная работа на паузе.
