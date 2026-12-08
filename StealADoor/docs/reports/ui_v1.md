# ui v1 — весь UI зоны 1 (полный цикл)
17.11.2026 · ui. Стиль — **Be a Lucky Block** [Утверждено Daniil]: тёплые оранжево-коричневые панели, толстые тёмные обводки, FredokaOne, большие зелёные кнопки с ценой, вкладки-пилюли; радужный тег редкости (Grow a Garden 2), попап «до → после» (+1 Spider Arm). Тексты игроку — английские.
Проверка: `luau-lsp analyze` (Roblox-типы, rojo sourcemap) по `src/client/ui` и `src/ui` — **0 ошибок, 0 предупреждений**. Play не запускал, Studio через MCP не трогал (занят builder), картинок не загружал. Чужой код не менял. Снапшот «до» (src + образцы): `docs/snapshots/ui_v1/bundle.tgz` (удалить не могу — нет прав на удаление), «после»: `docs/snapshots/ui_v1/ui_v1.tgz`.

## Как устроено (стек Snowboard: React-Lua + Flipper)
- **Точка входа — свой LocalScript** `src/client/ui/Boot.client.luau` (запускается сам внутри StarterPlayerScripts.Client.ui). `src/client/Boot.client.luau` coder-systems **не трогал** — согласовывать ничего не нужно.
- Boot: ждёт `Client.Systems` и `Client.Run` → `Run.BuiltinSkip = false`, `Run.BuiltinBanner = false` (свои Skip и баннер) → заменяет `Run/Signs.Make` на нашу табличку двери (как разрешил coder-core; с pcall-откатом на их табличку, ошибка ui конвейер не сломает) → запускает метки в мире → монтирует React в 2 ScreenGui: `DoorHUD` (CoreUISafeInsets — HUD не лезет под топбар и вырез) и `DoorUI` (на весь экран — окна, попапы, подсказки).
- UI трогает игру **только через `ui/Bridge.luau`** (Systems, Run, конфиги). В stories Bridge подменяется на `src/ui/stories/MockBridge.luau` — реальные компоненты на моковых данных.
- Адаптив по `roblox-starter/docs/UI_ADAPTIVITY.md`: всё в дизайн-пикселях 1280×720, ОДИН UIScale на кластер HUD (`util/Layout.Hud`, на телефоне ×1.3 для читаемости) и ОДИН fit-scale на окно (`util/Layout.Fit`). Тир (phone/tablet/desktop) меняет только раскладку: на телефоне меню 2×2 уходит в верхний левый угол, чтобы не встретиться с Cash/Speed. Окно на телефоне занимает и строку топбара, если не задевает кнопки Roblox по горизонтали (+15 % размера).
- Анимации (studio-ui §4): окно 0.85→1 Back 0.28 с + затемнение, закрытие 0.14 с; нажатие 0.93 + пружина (Flipper); числа докручиваются с пульсом; блик-пробег только у главной кнопки экрана; тап по затемнению = закрыть; одно окно за раз.

## Экраны
| Экран | Что показывает / делает | Файл |
|---|---|---|
| **HUD** | слева: меню 2×2 — Shop (розовая, блик), Speed (синяя), Rebirth (фиолетовая, красный «!» когда перерождение доступно), Index (оранжевая); снизу слева: Cash (зелёный, докрутка, +$/с) и Speed (стат K/M/B, ботинок-заглушка, «+19 Speed/s on treadmill», всплывающие «+9.6» от SpeedTrain); справа: кнопка защиты; сверху: плашки x2 LUCK (таймер, имя покупателя, радужная обводка) и «Base full! N waiting». В мире остаются только Cash/Speed. | `hud/Hud, Menu, Stats, Protect, TopChips` |
| **Защита (кнопка/состояние)** | «Lock Base» (зелёная, блик) → `LockBase()`; «Locked 0:45» (синяя, таймер); «Locked — while you're in a door» (авто-защита). | `hud/Protect` |
| **Shop (Robux)** | вкладки Featured / Gamepasses / Pets: x2 Server Luck (таймер если активно, «Bought by …»), Instant Unpack, x2 Speed, VIP (Owned), эксклюзивные питомцы (тег редкости, $/с). Кнопки — зелёные с R$ и ценой из MonetizationConfig. | `windows/Shop` |
| **Speed Shop** | Treadmill: «Level 3 → 4», «+19/s → +31/s», зелёная кнопка $ (серая, если не хватает), карточка x2 Speed, «FREE Speed! Join J-inx Games» (Claim); Trails: 10 карточек (Buy $ / Equip / Equipped, множитель); Speed Packs: сетка как в Steal An Egg (+150K … +1B SPEED, R$). | `windows/SpeedShop` |
| **Rebirth «до → после»** | Cash x1 → x1.5, Protect 60s → 70s; требования: $ (есть/надо, зелёный/красный) и N питомцев редкости (тег); «Rebirth!» (серая «Not ready yet», если не хватает); MAX. Сервер сам берёт самых дешёвых подходящих. | `windows/Rebirth` |
| **Карточка питомца** | открывается промптом «Manage» над МОИМ питомцем: имя, редкость (радуга для Godly/Secret), мутация, Exclusive, Level до→после, доход до→после (с множителем перерождений), «Upgrade $X» (главная), «Sell $Y» — второе нажатие «Sure?» (защита от случайной продажи). Питомца украли/продали — окно закрывается. | `windows/PetCard` |
| **Index** | 7 миров пилюлями, по 6 питомцев: заглушка-картинка, имя, тег, $/с; стоящие на базе — яркие «x2», остальные затемнены. «On your base: N / 44». | `windows/Index` |
| **Welcome back** | OfflineEarnings: «+$18.4K», «Your pets worked for 2h 05m», Collect! | `windows/Offline` |
| **Распаковка «You got X!»** | Unpacked: затемнение (темнее для редких), лучи (Rare+; больше лучей и быстрее с редкостью), крупное имя цветом редкости (радуга для Godly/Secret/Rainbow), теги, $/с; Flipper-пружины: выскок с перелётом + покачивание. 3.2 с (Legendary+ 4.5 с), тап = закрыть, очередь. | `overlays/UnpackPopup`, `components/Rays` |
| **Оповещения** | тосты (Notify сервера как есть; кражи: «X is stealing your Wood Dragon! Hit them with your bat!» — крупные красные; «You stole …», «Your … is back»; «Rebirth 2! Cash x2»; «Door bought!»). Баннер на весь сервер сверху: редкая распаковка (имя + тег редкости), «X bought x2 LUCK for everyone!», перерождение. | `overlays/Toasts, Announce, Feed` |
| **Билборд мира** | огромное имя мира цветом мира + «Grab the lootbox and run back!» / «Spectating»; при первом входе — после кат-сцены. | `overlays/WorldBanner` |
| **Skip кат-сцены** | «Skip >>» внизу справа через `Cutscene.SkipAfter` → `Run.SkipCutscene()`. | `overlays/SkipButton` |
| **Погоня** | взял лутбокс → «RUN!» (пульс) + красная виньетка по краям; Safe → «SAFE! Walk into the portal»; Caught → «CAUGHT! Try again!»; вынес → «Lootbox secured!». | `overlays/ChaseHint` |
| **Табличка двери** | имя двери, редкость цветом, цена зелёным (или «Your door»/«Name's door»), «>> Speed 5K» — красная, если мой стат меньше (перекрашивается по атрибуту Speed), «Any Speed» для Common. Для конвейера и дверей у баз. | `world/DoorSign` |
| **Над питомцем на базе** | [LOCKED 0:45] · мутация · ИМЯ · редкость · $/с зелёным · Lv. Над лутбоксом: «Forest Lootbox» · «Rare Door» · таймер 0:45 → READY!; у моего лутбокса промпт «Unpack now R$29». | `world/ItemTags` |
| **Таблички базы** | над базой «YOUR BASE» / «Name's Base» / «Free base» + LOCKED таймер; над моей LockButton «LOCK BASE / step here» или «LOCKED 0:45»; на UpgradeBoard — табличка Lucky Block «Slots 10 > 11», «Unlocks the 2nd floor!», зелёная кнопка цены → `UpgradeBase()`; MAX; на чужих — владелец и число мест. | `world/BaseSigns` |

## Файлы
`src/client/ui/`: `Boot.client.luau`, `Root.luau` (слои + контексты), `Bridge.luau`, `Theme.luau` (палитра, кнопки, редкости, мутации, шрифты, шкала текста 64/40/30/22/17, сетка 8), `Icons.luau` (реестр иконок-заглушек), `Context.luau`, `WindowStore.luau`;
`components/` Text, Corner, Panel, Button, Icon, CloseButton, Tabs, RarityTag, Window, Card, Scroll, BeforeAfter, CountUp, Rays;
`hooks/` useSignal, useTween, useSpring (Flipper), usePress, useNow, useData, useLayout, useWave;
`hud/` Hud, Menu, Stats, Protect, TopChips; `windows/` Registry, Shop, SpeedShop, Rebirth, PetCard, Index, Offline;
`overlays/` Toasts, Announce, UnpackPopup, ChaseHint, WorldBanner, SkipButton, Feed; `world/` Gui, DoorSign, ItemTags, BaseSigns; `util/` Format, Layout, join.
`src/ui/stories/`: `mount.luau`, `MockBridge.luau`, `Mocks.luau`, `Screens.luau` + **45 stories** (Hoarcekat: ReplicatedStorage.UI.stories).

## Подключение к сигналам и действиям
| Источник | UI |
|---|---|
| `Systems.DataChanged` (PlayerDataSync) | HUD Cash/доход/Speed/скорость дорожки, Pending, бейдж Rebirth, все окна (цены, Owned, уровни, трейлы) |
| `Systems.BaseChanged` (BaseSync) | защита (HUD, над предметами, над базой, LockButton), карточка питомца, Index, требования Rebirth, UpgradeBoard |
| `Systems.SpeedTrain` | всплывающие «+N» над Speed |
| `Systems.Unpacked` | попап «You got X!» |
| `Systems.Announcement` | баннер сервера (Unpack / Luck / Rebirth) |
| `Systems.Notify` | тосты (тексты сервера) |
| `Systems.StealAlert` | тосты кражи (Stolen/Lost — тревога) |
| `Systems.RebirthDone` | тост + закрыть окно Rebirth |
| `Systems.OfflineEarnings` | окно Welcome back |
| `Systems.ServerLuck()` (атрибуты workspace) | плашка x2 LUCK, карточка в Shop |
| `Run.StateChanged` | HUD в мире (меню/защита скрыты) |
| `Run.LootboxGrabbed / Safe / Caught / RunDone / WorldLeft` | подсказки погони + виньетка |
| `Run.WorldEntered / CutsceneStarted / CutsceneEnded` | билборд мира, кнопка Skip |
| `Run.BuyResult` (ok) | тост «Door bought!» (ошибки шлёт сервер через Notify) |
| атрибуты моделей `workspace.BaseItems.*` (Kind, Pet, Rarity, Mutation, Level, Income, World, Door, ReadyAt, Base, Slot, OwnerUserId, Protected) | метки над предметами, промпты Manage / Unpack now |
| атрибут игрока `Speed` | цвет «Speed» на табличках дверей |
| Действия | `LockBase, UpgradeBase, UpgradePet, SellPet, Rebirth(), UpgradeTreadmill, BuyTrail, EquipTrail, ClaimGroupReward, Buy(key[, slot])`, `Run.SkipCutscene` |

## Stories (lead снимает скриншоты; pc 1920×1080, phone 844×390, tablet 1024×768)
HUD: `Hud_PC`, `Hud_Phone`, `Hud_Tablet`, `Hud_LuckPendingLocked`, `Hud_RebirthReady_Phone`, `Hud_InWorld` · Shop: `Shop_Featured`, `Shop_LuckActive`, `Shop_Gamepasses`, `Shop_Pets`, `Shop_Phone` · Speed: `SpeedShop_Treadmill`, `SpeedShop_Treadmill_Poor`, `SpeedShop_Trails`, `SpeedShop_Packs`, `SpeedShop_Phone` · Rebirth: `Rebirth_NotReady`, `Rebirth_Ready`, `Rebirth_Max`, `Rebirth_Phone` · Питомец: `PetCard_Gold`, `PetCard_Rainbow`, `PetCard_Max`, `PetCard_Phone` · Index: `Index_Forest`, `Index_Space`, `Index_Phone` · `Offline`, `Offline_Phone` · Распаковка: `Unpack_Common`, `Unpack_Uncommon_Gold`, `Unpack_Legendary`, `Unpack_Secret_Rainbow`, `Unpack_Phone` · Погоня: `Chase_Run`, `Chase_Safe`, `Chase_Caught`, `Chase_Loop`, `Chase_Phone` · Мир: `WorldBanner_Forest`, `WorldBanner_Skip`, `WorldBanner_Phone` · Оповещения: `Feed_Toasts_Announce`, `Feed_Phone` · Метки в мире (таблички дверей всех 5 редкостей, питомцы с мутациями/замком, лутбоксы, 4 состояния UpgradeBoard): `World_Labels`.
Для скриншота лучше выбирать stories без цикла: Hud_PC, Shop_Featured, SpeedShop_Treadmill, Rebirth_Ready, PetCard_Rainbow, Unpack_Secret_Rainbow (снимать через ~1 с после старта цикла), Chase_Run, World_Labels.

## Иконки, нужные от Daniil (сейчас — цветные квадраты-заглушки с буквой)
Как подключить: вписать `Image = "rbxassetid://…"` в `src/client/ui/Icons.luau` — компонент сам заменит заглушку. Стиль: как в Be a Lucky Block — объёмные, яркие, толстая тёмная обводка, без фона (PNG 256×256, прозрачный).
| Id | Где | Что нарисовать |
|---|---|---|
| Cash | HUD, цены $, Rebirth, карточка питомца | пачка купюр / монета с $ |
| Speed | HUD Speed, паки Speed Shop, табличка двери | кроссовок/ботинок с крылышком (как в Steal An Egg) |
| Robux | все кнопки за Robux | значок Robux |
| Shop | кнопка меню | тележка/корзина |
| SpeedShop | кнопка меню | ботинок с молнией |
| Rebirth | кнопка меню | круговые стрелки |
| Index | кнопка меню | книга/альбом с лапкой |
| Shield | кнопка защиты (не защищено), Rebirth «Protect» | щит |
| Lock | кнопка защиты (защищено) | замок |
| Luck | x2 Server Luck (магазин, плашка) | клевер «x2» |
| SpeedX2 | магазин | ботинок + «x2» |
| Vip | магазин | корона VIP |
| SkipUnpack | магазин | песочные часы / перемотка |
| Lootbox | плашка «Base full» | коробка со знаками вопроса (как Mystery Box) |
| Trail | Speed Shop → Trails | комета/след (лучше по 1 на каждый из 10 трейлов) |
| Group | бесплатная скорость | логотип J-inx Games |
| Upgrade | карточка питомца (уровень, кнопка) | зелёные стрелки вверх (как у Lucky Block) |
| Sell | кнопка продажи | мешок/монета |
| Pet | картинка питомца (карточка, Index, распаковка, эксклюзивы) | лапка-заглушка; **лучше рендер модели питомца** (ViewportFrame — сделаю, когда 3d отдаст модели) |
| Offline | Welcome back | луна/сон |
| Treadmill, Base, Arrow, Steal, Gift, Close | зарезервировано (сейчас не на экране или текстом) | по желанию |

## Что нужно от других (через lead)
- **coder-systems:** 1) список «когда-либо полученных» питомцев в PlayerDataSync — без него Index показывает только тех, кто сейчас на базе, а не коллекцию; 2) `LockBase` из HUD работает только рядом с LockButton (сервер шлёт «Step on your Lock button!») — оставить так (кнопка HUD = подсказка/таймер) или разрешить блокировку из HUD откуда угодно (как кнопка в Steal a Brainrot)? 3) доход над чужими питомцами — атрибут `Income` без множителя перерождений владельца; если нужен с множителем — атрибут `CashMult` на модели базы.
- **coder-core:** ничего не трогал; `Signs.Make` подменяется в рантайме (по их разрешению). Событие `CutsceneDone` не нужно UI.
- **builder:** имена `workspace.Lobby.Bases.Base<N>`, `LockButton` (Part с тегом), `UpgradeBoard` (Part или SurfaceGui на Part — наш SurfaceGui встаёт на ту же грань, их SurfaceGui локально скрывается; лицевая сторона Part = Front). Табличка владельца висит над верхом габарита базы.
- **3d:** модели питомцев → сделаю картинки через ViewportFrame вместо заглушки Pet.
- **sound:** UI-звуки не подключены (нет модуля звука) — нужны id: клик, открыть/закрыть окно, покупка, «You got X!» по редкостям, RUN!/SAFE!/CAUGHT!, тревога кражи, тост.

## Вопросы Daniil
1. Кнопка защиты в HUD: блокировать базу откуда угодно (как Steal a Brainrot) или только на плите LockButton?
2. Index: показывать коллекцию «когда-либо получал» (нужна доработка данных) или «что сейчас на базе» (как сейчас)?
3. Продажа питомца — двойное нажатие «Sure?» достаточно, или нужно отдельное окно подтверждения для Legendary+?
4. Окна на телефоне: основной текст ~13–14 px (как в Lucky Block на телефоне). Если мелко — сделаю отдельную «телефонную» раскладку окон (крупнее, меньше карточек в ряд).

## Известное / долги
- Play не запускался — tester: «грузится без ошибок» (ожидаю вывод `[StealADoor] ui ready`).
- Шрифт FredokaOne (встроенный). Локализации нет (игра только на английском по GDD) — тексты в коде.
- Картинки питомцев — заглушки до ViewportFrame-рендера.

## v1.1 (17.11) — магазины в лобби, лидерборды
- `Bridge.ShopRequested` (= `Systems.ShopRequested`, coder-systems v1.3) → `overlays/Feed`: SpeedShop → Speed Shop на вкладке Treadmill, TrailsShop → Speed Shop на вкладке Trails, RobuxShop → Shop на вкладке Featured.
- `world/Leaderboards.luau` (запускается из ui Boot): локально меняет вид `Lobby.Leaderboards.<CashBoard|SpeedBoard>.Screen.Gui.Rows.Row1..10`. Структура и имена не меняются, сервер по-прежнему пишет Text. Вид: тёплые плашки с тёмной кромкой, топ-3 — золото/серебро/бронза, моя строка зелёная, FredokaOne с обводкой, Cash — зелёным, Speed — голубым, пустые строки полупрозрачные. Строка перекрашивается при смене UserId/имени; доски проверяются раз в 2 с (стриминг лобби).
- Story `World_Leaderboards`. luau-lsp — 0 ошибок.

## v1.2 (17.11)
- `DoorSign.Start`: старые таблички ищутся по всей модели (`FindFirstChild("DoorSign", true)`), новая крепится к `SignAnchor` двери (coder-core v1.2); если якоря нет — к PrimaryPart. Новые двери и так приходят в `Make` с `SignAnchor`.
- OwnerSign — в рамке под палитру лобби: светлый серо-белый камень, рамка из тёмного дерева, красная полоска сверху (`BaseSigns.Plate`); «Free base» — приглушённым серым. luau-lsp: 0 ошибок. Снапшот `docs/snapshots/ui_v1/ui_v1_2.tgz`.
