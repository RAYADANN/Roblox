# Лобби BladeHub: лидерборды, игроки №1, витрины (coder-lb, 30.11)

Place НЕ сохранён, файлы не удалял. Бой/боты, кейсы/eco-UI, перф, шторки не трогал. Копии до правок — `tools/coder_lb/_old_*`.
Лок Studio: 15:40–16:06 мск (одна сессия; вышел за 15 мин примерно на 10 мин из-за перезапусков Play, лок снят).

## 1. Глобальные лидерборды
| Таблица | Метрика | Откуда |
|---|---|---|
| TOP SPENDERS | `stats.robux` | ProcessReceipt (`receipt.CurrencySpent` пишется в той же мутации профиля, что PurchaseId, поэтому повтор чека не задвоит; подарок засчитывается покупателю) + покупка Game Pass (цена из `GetProductInfo`, запасная — EconomyConfig) |
| MOST PLAYTIME | `stats.playtime` (с) | тик 60 с + остаток при выходе/закрытии |
| MOST KILLS | `stats.kills` | `CombatServer.Kill`, убийца — игрок |
| MOST WINS | `stats.wins` | `MatchServer.Ended`, place 1, не бот |
| TOP RATING | Elo | `RankedBoard` (переиспользован) + Elo игроков сервера из профиля |

- Хранение: профиль `PlayerData.stats` (ProfileStore) + OrderedDataStore `LB_<stat>_v1` (UserId → целое).
- Лимиты DataStore:
  - запись — только изменившиеся значения, раз в 120 с, при выходе игрока и в BindToClose;
  - чтение — топ-10 по 4 метрикам раз в 180 с.

  Клиенты получают кеш сервера. Поверх стора — свежие значения игроков этого сервера.
- Без API (Studio): `source = "local"`, таблицы строятся из игроков сервера, как Ranked «local board».
- Сеть: zap 0.6.29 перегенерирован; все 50 событий net.zap есть и в NetClient, и в NetServer.
  - `LeaderboardRequest` C→S: при входе в лобби, лимит 2 за 10 с;
  - `LeaderboardSync` S→C: JSON с топ-10 всех таблиц.
- Числа, частоты и эмоции — `shared/config/LeaderboardConfig.luau`.

## 2. Отображение
Код заполняет строки builder'а `Board.Rows.Row1..10`: `Rank`, `Avatar` (HeadShot `rbxthumb://`), `PlayerName`, `Value`. Цвета builder'а не трогаю, зелёной обводкой (`Tokens.C.equipped`) подсвечиваю только строку самого игрока.
- Форматы: время `2h 5m` / `45m`, Robux — значок Robux и `1,234`, числа и Elo с запятыми. Пустое место — «—».
- Если в таблице нет строк builder'а, код строит свои в стиле RA-кита.

## 3. Игрок №1
Сервер собирает настоящий аватар (`Players:CreateHumanoidModelFromUserId`). Из модели убираются скрипты, звуки и инструменты, коллизий нет. Шаблон лежит в `ReplicatedStorage.BA_LeaderModels.<Id>` и пересобирается только при смене лидера.

Клиент ставит локальный клон на верх `Spot1`, лицом по LookVector, в папку `Workspace.BA_LeaderStatues`. Над головой — корона (`Tokens.Icon.crown`) и ник.

Эмоции — стандартные R15 Roblox:
| Таблица | Эмоция |
|---|---|
| Spenders | Dance3 |
| Playtime | Wave |
| Kills | Dance2 |
| Wins | Cheer |
| Rating | Dance1 |

Производительность: статуи и анимации существуют только в лобби. Дальше 160 studs от камеры эмоция на паузе.

## 4. Витрины
На `PromptPart` каждой `Stand_<n>` вешается локальный ProximityPrompt (клавиша E) с именем предмета и ценой. Табличку `Sign.Plate` код пишет из конфигов:
- `Title` — имя;
- `Rarity` — тип, например «MYTHIC SKIN · KUNAI»;
- `Price` / `PriceIcon` — цена и валюта (монеты/гемы — LoadoutConfig, Robux — EconomyConfig, кейс — CasesConfig + атрибут `CaseId`).

`PriceAmount` builder'а не читается.

Что происходит по нажатию:
- **Куплено** → предмет надевается. Если уже надет, промпт скрыт.
- **Монеты или гемы** → тот же поток покупки, что в Loadout (`LoadoutBuy`), затем предмет надевается. Не хватает валюты → тост и Shop → Gems.
- **Robux** → `ShopPurchase "stand:<SkinKey>"`. Это новый вид в Catalog (`server/lobbyhub/StandOffers`). Дальше обычный PurchaseServer: намерение, `PromptProductPurchase`, чек, дедуп, подарки. Продукт берётся `DevProducts["Skin_<Knife>_<Skin>"]`, если он есть, иначе `Limited<Редкость>`.

  **Сейчас у всех продуктов id = 0.** Поэтому на витринах Toxic, Spider Queen и Unicorn показывается тост «Robux price coming soon» и открывается Shop → Limited; на табличке и в промпте — «SOON» / «Coming soon».
- **Кейс** → открывается страница Cases, тост «Drops from the Crown Case». Это витрины Galaxy (Nebula) и Ripper (Crown).
- **Ивент (Unobtainable)** → тост с подписью источника.

## 5. Проверка в Play (Studio, локально)
Работает:
- Ошибок Lua нет. От модулей лидербордов в консоли только ожидаемый WARN «нет API».
- Таблицы заполнены: мои значения (kills 7, robux 79, playtime 3m) и 10 тестовых строк (`LeaderboardDev:Invoke("fake",10)`), аватарки HeadShot на месте.
- Статуи №1 стоят на Spot1 во всех 5 таблицах (Roblox, builderman, Shedletsky, John/Jane Doe), у каждой играет своя эмоция (1 трек).
- Oni (12 000 монет): куплен, надет, промпт «Equipped», на табличке «OWNED».
- Vampire (120 гемов): куплен, промпт «Equip». Сам скин не надевается, потому что нож Hunter не куплен — так работает Loadout.
- Spider Queen (Robux, id 0): открывается Shop.
- Galaxy и Ripper: открывается Cases.

Не подтверждено:
- **Тост глазами не видел.** `EcoData.Toast` отправлялся, но его текста в PlayerGui не нашёл. Добавил ленивую загрузку EcoData и Studio-print `[LobbyStands] toast: …`. Повторно проверить не успел — истекло время лока.
- **Реальная клавиша E не проверена.** `InputHoldBegin` из MCP не вызывает Triggered. Проверял хуком `LocalPlayer.BA_StandTest:Fire("Stand_6")`, он вызывает тот же обработчик.
- Скриншотов нет.

## 6. Вопросы к Daniil
1. Robux-цены витрин: отдельный продукт на каждый скин (`Skin_Dragon_Toxic` и т.п. в `EconomyConfig.DevProducts`) или цена Limited-тира по редкости (Mythic 199 / Legendary 79 / Epic 49)? Сейчас работает второй вариант, все id = 0.
2. У builder'а и в конфиге расходятся данные. Galaxy на витрине помечен «из кейса», а в LoadoutConfig продаётся за монеты; Toxic на витрине продаётся за Robux. Сейчас вид продажи берётся из PriceKind витрины, цена — из конфига. Если нужно иначе — поправить атрибут или конфиг.
3. Эмоции игроков №1 устраивают или подобрать другие (каталожные эмоции Roblox)?

## Файлы
- Новые: `src/shared/config/LeaderboardConfig.luau`, `src/shared/lobbyhub/{LeaderStats,LeaderboardFormat,StandLogic}.luau`, `src/server/lobbyhub/{LeaderboardServer,LeaderModels,StandOffers}.luau`, `src/client/lobby/{LeaderboardBoards,LobbyStands}.luau`, `src/client/LobbyHubBoot.client.luau`.
- Правки: `net.zap` (+2 события), NetClient/NetServer (генерация), `src/server/economy/PurchaseServer.luau` (учёт Robux, `onSpent`), `src/server/init.server.luau` (старт), `src/shared/types/PlayerData.luau` (поле `stats`), `docs/contracts.md` (раздел «Лидерборды и витрины лобби BladeHub»).
- Studio-хуки: `ServerScriptService.LeaderboardDev:Invoke("fake", n)` / `("add", field, n)` / `("push")`; `LocalPlayer.BA_StandTest:Fire("Stand_n")`.
