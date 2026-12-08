## Отчёт: coder-systems — этап 0 (Board → Bike, безопасный запуск без ассетов)

Сделано:
1. Переименование Board → Bike (скрипт по токенам, 160 файлов src + net.zap; список замен — ниже).
   - Модули/файлы: BikeConfig, BikeService, BikeAura (shared + client Vfx), BikeAnim, BikeCustom (server/Util), Ride/Bike.luau,
     ui/components/BikeView, окно ui/windows/Bikes (+ BikeCard), Locker/BikeStats, сторис Bikes_* / *_Bikes* / Locker_Bike*.
   - character.Bike, атрибут игрока Bike, атрибуты моделей BikeId / BikeSlot, тег BikeAura, Assets.Bikes, Assets.BikeParts,
     окно "Bikes", ключи ProductConfig "Bike.<Id>", поля профиля OwnedBikes / EquippedBike / BikeCustom, RideConfig.BikeModelScale и др.
   - Zap: EquipBike, BuyBike, SetBikeCustom, ownedBikes, equippedBike, bikeId, bikeCustom… Пересобран zap 0.6.29
     (linux-бинарь в контейнере, проверка: на старом net.zap даёт тот же код, отличие только в порядке export type).
   - Тексты игрока: BOARDS → BIKES, BOARD SHOP → BIKE SHOP, FREE BIKE, «Bike updated» и т.д.
   - НЕ тронуто (не про доску): Leaderboard*, LeaderBoard*, StatBoard*/StatBoards (+ Progression.Board/BoardChanged — это табло),
     Billboard*, Keyboard*, checkerboard, offers_onboarding, Snowboard* (RenderStep-имена, комментарии), трюк Boardslide
     (набор трюков — coder-ride, §4.4), имена предметов (Hoverboard), ссылки на отчёты Snowboard (3d_boards_v4 и т.п.).
     Атрибут точки пьедестала `Board` = "AllTime"|"Server" (какое табло) — оставлен Board.
   - Прочее: Version.Game = "Bike", print "[Bike] … ready", DataService.StoreName = "BikePlayerData_v1" (новый ключ).
2. Безопасный запуск: код уже почти везде мягкий (FindFirstChild + warn, заглушка велосипеда в BikeService).
   Исправлено одно место — экран загрузки (src/first/Loading/Preloader.luau): ждал Assets 10 с и Lobby 10 с подряд → загрузка
   висела 20 с до таймаута. Теперь: game.Loaded → FindFirstChild("Assets") + 1 warn; Lobby — FindFirstChild, при StreamingEnabled
   ждём Config.LobbyWait = 5 с, + 1 warn. Загрузка 20.3 с → 6.8 с (остаток — RequestStreamAroundAsync по точке старой горы).

Файлы: src/** (160), net.zap, src/server/net/NetServer.luau, src/client/net/NetClient.luau (сгенерированы),
src/first/Loading/Preloader.luau, src/first/Loading/Config.luau (LobbyWait). Снимок до правок: docs/snapshots/stage0_before_rename/.

Как проверил: Studio «Bike», 2 Play по ~15–20 с + открытие окон Bikes / Locker / Shop / CashShop через UiDevWindow. Ошибок нет.
Оставшиеся предупреждения (ожидаемые):
- DataStore/OrderedDataStore «Studio access to APIs is not allowed» — в Studio не включён API Services; профиль MOCK, игра работает.
- [Loading] Assets missing / Lobby missing, [Vfx] Assets.Vfx missing — нет ассетов и лобби (этап 0).
- [GroupReward] GROUP_ID = 0 — нужен id группы от Daniil.
- [Loading] failed assets: 94 + «rbxassetid://203785492 Asset type does not match» — id из PreloadList/конфигов Snowboard
  (иконки, звуки); в 1-м прогоне ещё и SslConnectFail (сеть Studio). Разобрать, когда ui/sound заменят ассеты.

Не проверено: заезд/крах/повтор (нет карты, DropIn, велосипеда — ехать нельзя); покупки; пьедесталы и табло (нет лобби).
Известные проблемы / не сделано:
- DataVersion оставлен 5 (GDD §9 «с 1»): сброс на 1 требует убрать миграции v2–v5 из DataService, иначе они будут гоняться
  каждый раз — сделаю отдельной задачей по команде lead. Новый ключ хранилища уже стоит.
- Экран загрузки показывает «SNOWBOARD UNIVERSE» (Loading/Config GAME_TITLE, Variants/A) — нужно название игры от Daniil (ui).
- Config.StreamPoints экрана загрузки — координата горы Snowboard; поправить, когда builder сделает карту.
- Много внутренних имён/комментариев про «деку», FootFront/FootBack, Edge — это модель доски в Ride; переделает coder-ride на этапе 2.
Нужно от lead: обновить docs/contracts.md (Board→Bike имена: BikeConfig, BikeService.Attach, character.Bike, Assets.Bikes,
Assets.BikeParts/BikeSlot, BikeAura/BikeId, окно "Bikes", Zap EquipBike/BuyBike/SetBikeCustom, ownedBikes, "Bike.<Id>").
Studio: замок снят (статус ГОТОВО), place не сохранялся, атрибуты workspace не ставились.
