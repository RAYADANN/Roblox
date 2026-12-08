# UI: экран Loadout v1 — копия Revolver Arena (20.11)

Studio: только «Blade Arena». Лок `ui-loadout 14:24–14:50 мск`, снят. Place не сохранялся, ничего не удалялось
(временный проверочный ScreenGui `LoadoutCheck`, Archivable=false, создан и убран мной). Иконки не рисовались и не загружались.
Эталон: все 15 кадров `docs/references/ra/loadout/guns_*.jpg`, `killfx_*.jpg` просмотрены. Раскладка снята в px кадра RA / 1.5 (холст 1280×720).

## 1. Что повторено 1:1 (RA → у нас)
- Слева сверху: иконка (слот) + «Loadout» + подзаголовок. По центру сверху монеты и гемы: число, жёлтое/красное подчёркивание, зелёный «+» (заглушка).
- Левая часть: пилюля PREVIEW, крупное имя с обводкой, строка «РЕДКОСТЬ ТИП» цветом редкости (`RARE KNIFE`, `MYTHIC KILL EFFECT`).
- 3D-предмет: ViewportFrame, нож лежит по диагонали остриём вправо-вверх, медленное покачивание, «потяни — поверни» (мышь/палец).
  Подиума-кольца в RA нет (зелёный круг на кадрах — пол лобби), поэтому не добавлял.
- Кнопки под превью по источнику предмета: Shop — красная «монеты» + зелёная «гемы» и «Unlock it with coins or gems»; Case — фиолетовая OPEN CASES с бейджем ENTER (Enter нажимает) + «Drops from the Daily Case»; Unobtainable — тёмная с замком + подпись ивента. Kill FX: над ценой REPLAY, −, +.
- Kill FX превью как в RA: красный блочный манекен в мире перед камерой в прямоугольнике превью, эффект — тот же `CombatFx.playKillFx`, повтор каждые 3,2 с (через 2 с тело возвращается). Фон: BlurEffect у ножей/скинов, DepthOfField у Kill FX (манекен в фокусе).
- Справа панель: колонка вкладок KNIVES / SKINS / KILL FX (миниатюра на фоне цвета редкости надетого, подпись, имя надетого зелёным, галочка-слот, у выбранной белый фон и стрелка-слот), под ними Q / E (листают вкладки, геймпад LB/RB). Заголовок, «N / M owned», фильтры All / Knife(Skin) / Event (белый + зелёное подчёркивание), сетка 4 в ряд с прокруткой.
- Карточка: верх цвета редкости (закрытая — темнее + замок), низ — редкость и имя; рамка цвета редкости, Mythic — радуга; выбранная — белая рамка; надетая — зелёная + ярлык EQUIPPED; наведение — карточка крупнее + кольцо вокруг замка. Сортировка как в RA: надетый → купленные → закрытые, от Mythic к Common.
- Нижний док: Leave, Loadout (активная: плашка + жёлто-зелёная подпись, нажатие закрывает экран), Cases, Tasks, Pass, Ranked, Shop — заглушки.
- Нажатия: сжатие 0.93 + отскок, наведение 1.03, появление экрана 0.96→1 (back, 0.22 с), звук `ui_click`.

Своё (без этого не работает, на решение Daniil): купленный, но выбранный предмет показывает тёмную кнопку EQUIPPED (в кадрах RA не видно, что там); клик по купленной карточке сразу надевает. Сеты «IT'S IN THIS SET» (баннер с ценой набора) не делал — наборов у нас нет.

## 2. Открытие
Лобби нет → в любое время, как отдельный экран поверх боя: клавиша **B** (геймпад **Y**), подсказка «B Loadout» в KeyHints, на телефоне кнопка **LOADOUT** под таблицей счёта. Закрыть: B / Y или «Loadout» в доке.
Пока открыт: курсор свободен, HUD (`GameUI`) и руки скрыты, клики не бросают нож (подложка ловит ввод), атрибут LocalPlayer `LoadoutOpen` (ArenaBridge не перехватывает курсор).

## 3. Данные и сеть
- `src/shared/config/LoadoutConfig.luau` — каталог: 8 ножей (Kunai, Tactical — модели есть; Hunter, Tanto, Fang, TwinFang, RoyalStiletto, Dragon — модели нет, превью-заглушка KnifeModel), 5 скинов (= `Assets.KnifeFx`), 6 Kill FX — **актуальные имена** `Assets.Vfx.KillFx`: Default, Midas, Derez, Petals, Prism, Void (vfx переименовал во время задачи; в брифе были старые StarBurst/IceShatter/…). Редкости/цены — предложение (§6). `StudioOwnsAll=false`, `StudioGrant` (20 000 монет / 200 гемов только в Studio — для проверки покупок).
- `src/shared/loadout/LoadoutLogic.luau` + `tests/LoadoutLogic.test.luau` (7 тестов, все PASS под Lune 0.8.9; общий `lune run tests` падает на старом RebirthLogic.test — не мой).
- `PlayerData`: `gems`, `loadout = { knife, skin, killFx, owned[kind][id] }` (ProfileStore Reconcile добавит старым профилям).
- `net.zap` раздел `-- loadout`: S→C `LoadoutSync` (монеты, гемы, надетое, списки купленного); C→S `LoadoutEquip {kind,id}`, `LoadoutBuy {kind,id,gems}`, `LoadoutRequest`. NetServer/NetClient перегенерированы zap 0.6.29 (Linux-бинарь).
- Сервер `src/server/loadout/LoadoutServer.luau` (подключён в `init.server.luau` до `profileManager:start()`): проверка владения/цены, лимит 8 запросов/с, атрибуты Player `KnifeId`/`KnifeFx`/`KillFx`, персонаж — `CombatServer.setKnifeId` + `KnifeFx`.
- Клиент: `src/client/loadout/LoadoutController.luau`, `KillFxPreview.luau`; UI `src/client/ui/loadout/*` (Screen, parts/TopBar, PreviewPanel, RightPanel, ItemCard, ItemViewport, Dock, Prims; Tokens, Strings, View, State, Types, Mock, Root). Монтирование — `init.client.luau` (ScreenGui `LoadoutUI`, профиль modal, ZIndex Sibling).
- Правки в чужих файлах (минимальные, для «нож в руке»): `ActorRegistry` (нож нового персонажа = атрибут KnifeId игрока), `ViewmodelKnives` (нож/скин рук из атрибутов LocalPlayer), `Viewmodel` (пересборка рук при смене KnifeId/KnifeFx), `CombatClient` (свой бросок летит выбранным ножом), `ArenaBridge`/`ArenaTypes`/`MockArena`/`ArenaHud`/`Scoreboard`/`Strings`/`UiConfig` (кнопка LOADOUT, клавиша B, курсор). **Lead: занести интерфейс в contracts.md.**
- Hoarcekat: `UI.stories.Loadout` (нож за цену), `LoadoutCases` (OPEN CASES), `LoadoutKillFx` — живые клики.

## 4. Проверка (4 Play по ≤ 20–25 с, 0 ошибок в LogService)
- B открывает экран, HUD скрыт, фон размыт. Покупка Tactical за 1 000 → клик → сервер: `Player.KnifeId = Tactical`, `Character.KnifeId = Tactical` (вкладка KNIVES показывает Tactical). Kill FX: покупка Prism за 12 000 → клик → `Player.KillFx = Prism`. Монеты 20 000 → 7 000.
- Q / E листают вкладки. Манекен Kill FX: по данным стоит в прямоугольнике превью (экран 295,237 внутри якоря 44..546 × 116..358, 8,9 studs), эффект играет; в кадр попал в момент, когда тело уже растворено, — посмотреть глазами.
- Соотношения: 16:9 (Play), 19.5:9 и 4:3 (проверочный рендер в Edit) — ничего не наезжает и не обрезано.
- Кадры: Play 16:9 вкладки KNIVES и KILL FX сделаны (screen_capture, в файлы не сохранялись).

## 5. Иконки для Daniil (все — пустые ImageLabel-слоты, `LoadoutTokens.Icons`)
TitleLoadout (нож у заголовка), Coin, Gem, Lock (замок на карточке и на UNOBTAINABLE), LockRing (кольцо при наведении), Check (галочка в зелёном круге), TabArrow (белый треугольник у вкладки), Case (чемоданчик OPEN CASES), Play (▶ на REPLAY), DockLeave, DockLoadout, DockCases, DockTasks, DockPass, DockRanked, DockShop, TabKillFx (миниатюра вкладки KILL FX), + миниатюры карточек Kill FX `LoadoutTokens.KillFxThumbs[id]` (Default, Midas, Derez, Petals, Prism, Void — рендер манекена с эффектом, как в RA). Ножи и скины рисуются 3D-миниатюрами, иконки не нужны.

## 6. Решения на Daniil (через lead)
1. Редкости и цены: ножи Kunai/Tactical — Common, Hunter/Tanto — Rare, Fang/TwinFang — Epic, RoyalStiletto — Legendary, Dragon — Mythic (ивент, недоступен); Kill FX Midas/Derez/Petals — Legendary, Prism/Void — Mythic. Цены по редкости 1 000/10 … 12 000/120 (как Kill FX в RA). Petals, Tanto, TwinFang, WraithFlame — из кейса; Dragon, Void — ивент.
2. Вкладка SKINS (эффекты-скины ножа) — так понял «GUNS → SKINS». В 3D-превью эффект скина не виден (частицы не рисуются во ViewportFrame) — показывается нож.
3. Кнопка EQUIPPED и надевание кликом по купленной карточке (в RA не видно).
4. Телефон: экран масштабируется целиком как RA, на 844×390 мелкие подписи (~6 px). Нужна ли отдельная телефонная раскладка.
5. DepthOfField в Kill FX работает на высоком качестве графики; на низком фон не размыт.
