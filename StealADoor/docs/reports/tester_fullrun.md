# tester_fullrun: полный цикл зоны Forest (17.11.2026)
tester · Play 2 раза. Place не сохранял. Скриншотов НЕТ (screen_capture таймаут 80 с, окно Studio скрыто; RenderStepped на клиенте не идёт: 0 кадров/с).

Главная проблема прогона: в mock-профиле Cash=100 = ровно одна Common-дверь, мир выбирается случайно из пула {Forest, Ice} (DoorConfig.Common.Worlds). Оба Play выпали на Ice (stub-мир без медведя/анимаций/Lootbox-варианта). Деньги выдать нельзя (require серверных модулей из execute_luau даёт отдельный экземпляр, без данных игрока).

| # | Шаг | Итог | Причина |
|---|---|---|---|
| 1 | Конвейер | OK по расчёту / визуально не проверено | путь z=-180..180 (3 узла, x=0), Reverse=true: от последнего узла к первому, yaw=FacingYaw90+ConveyorYaw90 -> дверь смотрит по ходу (к узлу 1). Модели в ClientConveyor стоят на (0,-1000,0): двигает RenderStepped, а он не идёт в скрытом окне. Створки двери на базе открыты (Leaf_L/R разведены). «Справа налево» не проверить без камеры |
| 2 | Покупка -> база -> вход -> кат-сцена | Покупка, установка на DoorSpot, вход (State InWorld, телепорт в Entry) OK; кат-сцена НЕ проверена | мир был Ice (stub), медведя нет. Покупка с расстояния (TooFar) корректно отклоняется, у двери — ok |
| 3 | Лутбокс на пьедестале, в руках | Forest не проверено; Ice: лутбокс-заглушка (1 часть), при взятии висит над игроком (Y+5.8) | LootboxVariants.Forest.Common есть (6 частей, PrimaryPart Body), но в игре не наблюдался |
| 4 | Хранитель Wake/Run/Hit | В игре с логикой Guardian.luau НЕ проверено. Подтверждено отдельно (клон Forest-медведя в workspace, сервер): Wake 1.0 с, Run 0.7 с цикл, AdjustSpeed(60/40=1.5) применяется; Hit 0.6; Sleep/Idle играют; маркеры приходят: Wake Roar 0.44, Impact(Slam) 0.73; Run Step Front 0.03/Hind 0.36; Hit Impact(Swipe) 0.32 | на Ice-заглушке хранитель после Grab не двигался (gdist 10.3 за 6 с, State=Carrying, без треков) — возможно игрок в SafeZone, не уточнено. Поимка/рэгдолл/возврат лутбокса не проверены |
| 5 | Выход -> база -> распаковка -> Idle питомца | Частично: Ice-цикл: MoveTo к Exit, State->Lobby, дверь и копия удалены, лутбокс на Slot1 (ReadyAt +20 с для Common), через ~20 с авто-распаковка в Pet=ArcticFox (anchored 1/1, треков нет). Idle Forest-питомцев не проверен | нужен Forest-лутбокс |
| 6 | Кража/бита | не проверено | второго игрока эмулировать нельзя (один клиент Studio) |
| 7 | Консоль | см. ниже | |

## Консоль
- Ошибок и варнингов игры: ни одной.
- `Infinite yield possible on PlayerScripts:WaitForChild("PlayerModule")` — Client.Run.Cutscene строка 30 (из Play, при входе в мир). Возможно штатно в скрытом окне/Freecam, но стоит проверить: нужен ли PlayerModule в Cutscene, и есть ли он у PlayerScripts.
- `[AntiCheat] moved too fast (160 studs in 0.55s)` x2 — от моих телепортов, не баг.
- `StudioAccessToApisNotAllowed` (DataStore, TopCash_v1/TopSpeed_v1/____PS) — среда Studio без API access, не баг.
- `[ZAP] N events in queue for ConveyorSync/PlayerDataSync` — артефакт теста (мой отдельный экземпляр NetClient без слушателя), не баг игры.
- Игнор: rbxassetid://203785492.

## Что нужно, чтобы закончить проверку Forest
1. Дать тестеру детерминизм: временно (в режиме тест) Worlds={"Forest"} у Common или команда/атрибут «следующий мир». Либо стартовый Cash >= 200 на mock-профиле для повторной покупки.
2. Нужен доступ к игровому экземпляру серверных модулей (например `_G.__TEST` в Studio) для выдачи денег/телепорта без AntiCheat.
3. Скриншоты: Studio в фокусе (окно не скрыто) — иначе RenderStepped и screen_capture не работают.
4. Возможная находка (не проверено): шаблон Forest содержит Pedestal как Model (PrimaryPart Top), а Run использует Parts.Pedestal.Position — проверить WorldCopy на Forest.
