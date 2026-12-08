# progression (11.11): задания, награды за время, табло TOP SPENDERS / MOST PLAYED
GDD «Решения Daniil 11.11 12:06» п.1, 2, 4. Снимок «до» общих файлов: `docs/snapshots/progression/before/` (net.zap, RunManager, MonetizationService).

## Проверка
- `luau-compile` всех новых и изменённых файлов — 0 ошибок; офлайн-тест QuestLogic (ролл дневных, неделя, цепочка 12 шагов + второй круг, метрики/обрезка, тексты с мн. числом) — ок.
- Play (≈12:28–12:35 мск; Play запустил не я — кто-то из агентов/Daniil с `RideDevAutoStart=2`, я только читал): `[Progression] quests / playtime / stat boards ready`, `[Progression] client ready`, ошибок нашего кода нет. На экране справа: FREE REWARDS 00:28 (тикает), QUESTS «new in 14:30:12», дневное «Break 5 bones» → DONE после заезда, недельное «Break 200 bones» 8/200, цепочка «Ride 2 runs» 1/2, «Bank a 9,000 point combo» 1,322/9,000. В заезде — 3 строки, прямоугольник 977..1227 × 165..307 при экране 1243×588: не пересекается с UBER-подсказкой (выше, зазор 8 px) и HUD. Табло TOP SPENDERS / MOST PLAYED нарисованы (в Studio без API — топ сервера, пусто: «Be the first supporter!»).
- Кадры (Edit, сторис): `docs/snapshots/progression/phone_lobby_ride_v1.jpg` — сверху лобби на телефоне (FREE REWARDS, QUESTS, 5 строк — ок), снизу заезд на телефоне ДО правки: 3 строки налезали на BOOST/TUCK → исправлено: на телефоне в заезде 1 строка справа сверху левее R (y 18..62 design, BOOST начинается с y≈81 при 844×390). `pc_lobby_v0.jpg` — ранний вариант (текст обрезался — исправлено подгонкой размера). Кадр после правок не снят: Studio перестал показывать GUI в кадре. В Play screen_capture — чёрный.
- После кадров: лобби-список перенесён с Canvas «tall» на «hud» (на телефоне tall давал текст ~9 px); телефон — плотные строки 52 px.
- Не проверено вживую: CLAIM награды за время (код = Kart + Mutate), кейс-награды (CaseService.GrantRobuxCase), реальные Robux (Id = 0), OrderedDataStore с API.

## 1. Задания — автозачисление (проще для игрока: без кнопки CLAIM)
- `src/shared/QuestConfig.luau` — 22 шаблона: Style за заезд / всего, комбо ×N, банк комбо, Uber, флипы, грэб конкретного типа (Indy/Mute/Melon/Method/Stalefish/Japan/Nose/Tail), грэбы, перила, MPH, кости, XL-прыжки (Ramp `Size=XL`), полёт в одном прыжке, спин, финиш, заезды на SUNSET PINES / PEAK, заезды, метры, чистые приземления, кувырки и обороты в падении. Награды: дневные $300/$600/$1000 + 60/120/220 XP; недельное $6000 + 1200 XP + Gear Case; цепочка 12 шагов $400→$2500, шаги 4/8/12 — кейс (редкий предмет); после 12-го — круг заново, цели ×1.5.
- `src/shared/QuestLogic.luau` — чистые функции (UTC день/неделя, ролл, текст, применение, обрезка заявки клиента).
- Сервер `src/server/Progression/QuestService.luau`: профиль `Data.Quests` (новый ключ, DataVersion не менял). Дневные — 00:00 UTC (03:00 мск), недельное — понедельник 00:00 UTC. Метрики: из проверенного RunEnd (`RunEvents`) + заявка клиента `QuestRunStats` (Uber, флипы, грэбы, перила, XL, полёт, спин, чистые) — обрезана по времени заезда, Uber ≤ Style/2000+1. Ждёт заявку 4 с, потом считает без неё. Награда: Cash в том же Mutate, XP через ProgressionService.Grant, кейс через CaseService.GrantRobuxCase (рулетка у клиента). Studio: атрибут игрока `DevQuest = "Reroll" | "Done"`.
- Клиент `src/client/Progression/init.luau`: счётчики по `Ride.Event` (Landed / GrindEnd / Takeoff), отправка после RunResult.
- UI: `ui/hud/QuestList.luau` (справа по центру; лобби — плашка FREE REWARDS + QUESTS + строки: иконка, текст, полоска «3/5», награда; заезд ПК — 3 невыполненные строки 44 px справа по центру, полупрозрачно; заезд телефон — 1 строка справа сверху левее R, потому что правая половина ниже занята JUMP/GRAB/BOOST/TUCK), `ui/hud/QuestToast.luau` («QUEST COMPLETE! / WEEKLY / CHALLENGE COMPLETE!» + «+$600 +120 XP», въезжает справа, 3 с, очередь), `ui/hud/ProgressionHost.luau` (свои ScreenGui `SnowQuests` DO 6, `SnowQuestToast` DO 31; скрыт при открытом окне и на итогах).
- Иконки — только из набора Daniil (Theme.Img: Star/Flame/Crown/Gift/Skull).

## 2. Награды за время (перенос Kart PlaytimeRewards)
- `src/shared/PlaytimeConfig.luau` — 12 слотов: 1/3 мин Cash, 6 мин Gear Case, 10–15 мин Cash, 20 мин Style Case, 30–50 мин, 60/90 мин Cash, 120 мин Style Case.
- Сервер `PlaytimeService.luau` (= Kart ShopService playtime): часы `Data.Playtime {Day, Seconds, Claimed}`, запись раз в 10 с без PlayerDataSync, `PlaytimeState` раз в 30 с. Studio: `workspace.DevPlaytimeFast = true` → ×30.
- Окно `ui/windows/Playtime` (6×2 карточки как Kart RewardCard: таймер / CLAIM! с бликом и пульсом / CLAIMED; «PLAYED TODAY», «New rewards in»). Открывается плашкой FREE REWARDS в списке справа (бейдж = сколько готово).
- **[Решение progression — за Daniil]** отличия от Kart: (1) часы копятся за ДЕНЬ и сбрасываются в 00:00 UTC (у Kart — за всё время, один раз; «за сессию» = бесконечные награды перезаходом); (2) забирать можно любую готовую, не строго по порядку. Нужен ли Skip All за Robux (как в Kart) — решить.

## 3. Табло лидеров
- `StatBoardService.luau`: OrderedDataStore `TopSpenders_v1` (Robux, всё время) и `MostPlayed_v1` (минуты, всё время), запись + чтение раз в 60 с, кэш, `StatBoardSync` всем и при входе; игроки сервера подмешиваются с живыми значениями; без API — топ сервера.
- Учёт Robux: `Data.RobuxSpent` — developer products в ProcessReceipt (в той же записи профиля, что PurchaseHistory → без двойного счёта), game passes — PromptGamePassPurchaseFinished (цена из GetProductInfo).
- Клиент `ui/world/StatBoards.luau` — вид как TOP RIDERS (SurfaceGui на ScreenPlane), «R$ 12,000» / «12h 30m».
- **В Studio поставил 2 табло** (клоны `Lobby.LeaderBoard` — тот же масштаб, что TOP RIDERS; ассет `Assets.Props.LeaderBoardFrame` в 1.7 раза меньше): `workspace.Lobby.TopSpenders` = pivot TOP RIDERS × CFrame(−37, 0, −2) (слева, у пьедесталов), `workspace.Lobby.MostPlayed` = × CFrame(38, 0, −14) (справа, перед забором, у хижины LOCKER), тот же поворот; надпись шапки → TOP SPENDERS / MOST PLAYED; атрибут `StatBoard`. **Place не сохранён** — сохранить (Daniil / lead); builder может подвинуть.

## Общие файлы (минимальные вставки)
- `net.zap` — в конце раздел progression: type `Quest`, события `QuestSync`, `QuestDone`, `QuestRunStats`, `PlaytimeState`, `ClaimPlaytime`, `StatBoardSync`; Zap пересобран.
- `RunManager.luau` — 2 строки: require `RunEvents` + `RunEvents.Ended:Fire(...)` после `ProgressionService.Grant`.
- `MonetizationService.luau` — 4 строки в processReceipt: `StatBoardService.AddSpent(player, receipt.CurrencySpent, profile.Data)` (pcall, ленивый require).
- Boot / UiBoot / Registry / App / лобби-HUD / DataService — НЕ трогал: свои точки входа `src/server/ProgressionBoot.server.luau`, `src/client/ProgressionBoot.client.luau`; окно `Playtime` дописывается в Registry во время работы.

## Для контракта (lead)
- Сервер: `Services/RunEvents.luau` — `RunEvents.Ended(player, info)` (runId, zone, finished, aborted, crashed, style, meters, time, maxSpeed, bones, bestCombo, maxMult, tumble, flips, revives) — шина итога заезда для новых систем.
- Профиль: `Quests`, `Playtime`, `PlaySecondsTotal`, `RobuxSpent` (без DataVersion, создаются лениво).
- Клиент: `Client.Progression` — Quests/QuestsChanged/QuestDone/Playtime/PlaytimeChanged/ClaimPlaytime/Board/BoardChanged. Окно `WindowStore.open("Playtime")`.
- builder: табло — модели `Lobby.TopSpenders` / `Lobby.MostPlayed` с `ScreenPlane` (как LeaderBoard).
- lobby-interact: если будет здание «REWARDS» — открывать `Playtime`.

## Сторис (+9)
`Quests_Lobby`, `Quests_Lobby_RewardReady`, `Quests_Lobby_Phone`, `Quests_Ride`, `Quests_Ride_Phone` (с RideHud + тач-кнопками), `Quests_Complete` (всплывашки), `Playtime_Window`, `Playtime_AllReady`, `StatBoards`. Мок — `stories/ProgressionStories.luau`.

## Риски / долг
- Заявка клиента (Uber, флипы, грэбы, перила, XL) — обрезка по времени и Style, но подделать в пределах лимитов можно; награды маленькие.
- XL-прыжок = отрыв с трамплина в 40 studs от Ramp `Size=XL` и полёт ≥ 0.8 с (тегов «пещера» нет — «перелёт пещеры» = XL).
- Прерванный заезд (R): метрики трюков всё равно считаются, «Ride N runs» — нет.
- Цены/цели — первая прикидка, тюнятся в QuestConfig / PlaytimeConfig.
