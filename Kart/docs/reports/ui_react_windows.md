# Отчёт ui-shop2 — окна React: магазин монет, настройки, награды, 07.11

## Итог
- Три окна на React, каждое со своим акцентом и раскладкой; открываются из лобби, анимации фундамента (открытие Back + затемнение,
  закрытие 0.14 с, поочерёдное появление блоков), ошибок скриптов нет (проверено в Edit-рендере и в Play ≈25 с).
- Скриншоты: `docs/reports/shots/ui_react_coinshop.jpg`, `ui_react_settings.jpg`, `ui_react_rewards.jpg` (rewards — в Play на арене).

## 1. CoinShop — магазин за монеты (зелёно-золотой)
- Вкладки СВЕРХУ: Skills / Kill FX / Karts; справа от них баланс монет с зелёным «+» (→ Robux-магазин, раздел Coins).
- Сверху витрина **DEAL OF THE DAY**: крупная плашка с бликом, кейс дня x3 со скидкой −30% (качающийся стикер), старая цена
  зачёркнута, таймер «NEW DEAL IN hh:mm:ss» до 00:00 UTC; кейс меняется каждый день по кругу.
- Ниже — кейс активной вкладки: плашка кейса (покачивается), POSSIBLE REWARDS — 5 карточек редкости (модель скилла / буквы,
  имя, редкость, шанс %), кнопки OPEN x1 / x3 / x10 с ценой и иконкой монеты, на x10 лента BEST VALUE. Не хватает монет → серая кнопка.
- Конфиг: `src/shared/CoinShopConfig.luau` — кейсы, 5 наград с шансами, цены x1/x3/x10, витрина, и **отдельный список
  `CoinCars`** (машины только за монеты: StreetRacer, IceCreamVan, DuneBuggy, MonsterTruck, RocketSled — заглушки, моделей нет).
  Они не пересекаются с Robux-машинами (KartConfig.CarOrder).
- Покупка: `Info.buy` печатает в Output (`[CoinShop] BuyCase …`).

## 2. Settings — компактная тёмно-синяя панель (760×560, по центру, не на весь экран)
- Music / Sounds — слайдеры (тянуть или тапнуть, шаг 5%), Camera Shake — переключатель ON/OFF, Effects — LOW/HIGH,
  Language — EN/RU (сегменты с едущей пилюлей). Строки въезжают по очереди.
- Хранение: `src/client/ui/SettingsStore.luau` — пока только на сессию + атрибуты LocalPlayer `Setting_<key>`
  (MusicVolume, SfxVolume, CameraShake, EffectsQuality, Language), чтобы игровые скрипты могли читать без UI.

## 3. Rewards — календарь 7 дней (розово-оранжевый, 1100×700)
- Дни 1–6 сеткой 3×2, день 7 — высокая плитка BIG PRIZE справа. Сегодня: яркая, пульсирует свечение + «дыхание», метка TODAY;
  полученные — зелёная галочка; будущие — затемнение + замок. Снизу STREAK n/7 и большая CLAIM (блик).
- CLAIM (кнопка или плитка дня): плитка «вспыхивает», галочка выпрыгивает, кнопка → «COME BACK IN hh:mm:ss». Печать в Output.
- Награды: `src/shared/DailyRewardsConfig.luau` (мок: монеты 100/150/250/350, кейсы на 3/6/7 день). Прогресс — мок сессии (день 4).
- Бейдж «4» на плитке Rewards не трогал.

## Вход в окна (лобби)
- `KartLobby.client.luau` — только обработчики: плитки Settings / Rewards → `WindowStore.open`. Новых плиток нет.
- Магазин монет: **«+» у счётчика монет** (Root.Coins.Plus). В шаблоне его нет — скрипт создаёт зелёную круглую «+» справа от
  суммы (если Daniil добавит свою `Plus` в шаблон — возьмётся она). Плитка Shop по-прежнему открывает Robux-магазин.
- В лобби-стори «+» не видна (она создаётся скриптом игры).

## Что изменено в общем (Inventory не сломан)
- `components/Window.luau`: масштаб считается от канвы 1295×826 для всех окон — маленькие окна (Settings, Rewards) остаются
  маленькими, а не растягиваются на весь экран. Инвентарь (1295×826) не изменился.
- Новые общие: `components/Panel` (плашка в акценте окна), `components/FadeIn` (поочерёдное появление блока + гаснет с окном),
  `hooks/useClock` (таймеры раз в секунду).
- `KartUI.client.luau`: `openLegacy(name, ...)` передаёт раздел в KartShop.Open; атрибут workspace **`WindowPreview`** =
  "CoinShop" | "Settings" | "Rewards" | "Inventory" открывает окно в Studio ("" — закрывает).
- `UiTheme.Windows`: обновлены только строки Layout у CoinShop / Rewards.
- Стори: `CoinShop`, `CoinShop_KillFx`, `CoinShop_Karts`, `Settings`, `Rewards`, `Rewards_Claimed` (Screens + MockData.daily).
- Копии до правок: `docs/snapshots/react_windows_0711/`. Ничего не удалено, в Roblox ничего не загружено.

## Для coder'а
1. **Net BuyCase** (клиент → сервер): `{ caseId, amount (1|3|10), deal: bool }`. Сервер: проверка цены по `CoinShopConfig`
   (deal — только кейс `CoinShopConfig.featured(os.time())`, цена `featuredPrice`), списание монет, ролл по `rewards[].chance`
   (веса), выдача в PlayerData (OwnedCards / OwnedKillFx / новый OwnedCoinKarts или общий ownedKarts), ответ
   **CaseResult** `{ caseId, items = { {kind, id, rarity, dupe} } }` + PlayerDataSync. Дубликаты — решение Daniil (вопрос ниже).
2. **Анимация открытия кейса (предложение)**: полноэкранный оверлей поверх окна → кейс в центре трясётся 0.6 с с нарастающим
   свечением цвета редкости выпавшего → вспышка + разлёт искр → карточка награды выезжает с Back и переворачивается
   (рамка/лента редкости, Mythic — радуга + доп. вспышка и звук), кнопки OK / OPEN AGAIN. Для x3/x10 — карточки веером по
   очереди (0.12 с), Skip по тапу. Это делает ui по CaseResult; coder отдаёт только результат.
3. **Settings в профиле**: поле `PlayerData.Settings = { MusicVolume, SfxVolume, CameraShake, EffectsQuality, Language }`
   (дефолты в `SettingsStore.Defaults`), событие **SaveSettings** (клиент → сервер, с троттлингом ~1 с); при загрузке —
   `SettingsStore.load(data.Settings)`. Применение: звук (SoundGroups Music/SFX ← громкость), KartCamera — не трясти при
   `Setting_CameraShake == false`, FX — Low урезает частицы, Language — когда появится локализация.
4. **Daily rewards**: поле `PlayerData.DailyRewards = { day, lastClaim }`, событие **ClaimDaily** + ответ; сервер решает
   доступность (UTC-день), сброс при пропуске (`DailyRewardsConfig.ResetOnMiss`), выдача по `DailyRewardsConfig.Days`.
   Окно ждёт `args.daily = { day, claimed }` (или поле в PlayerDataSync — тогда добавить его в PlayerDataProvider.normalise).
   Бейдж Rewards в лобби = 1, если сегодня не получено.
5. `CoinCars` — нужны модели (3d) и записи в KartConfig.Cars, иначе в карточках буквы.

## NEED_ICON
NEED_ICON_CoinShop / Settings / Rewards (заголовки), NEED_ICON_<caseId> (SkillCase, KillFxCase, CoinCarCase), NEED_ICON_Coin,
NEED_ICON_Coins (стопка в наградах), NEED_ICON_Setting<key> (5 иконок строк), NEED_ICON_<KillFx> и <CoinCar> в наградах.

## Вопросы к Daniil
- Все цены, шансы, скидка витрины (−30%, x3) и награды календаря — мок. Устраивают порядки (кейс 400–900 монет при +25 за убийство)?
- Дубликат из кейса: возвращать часть монет или разрешать дубликаты?
- 5 машин «только за монеты» — названия и редкости заглушки; какие машины туда?
- «+» у монет открывает магазин монет (тратить), а внутри него «+» ведёт в Robux-раздел Coins (купить монеты). Так ок?
