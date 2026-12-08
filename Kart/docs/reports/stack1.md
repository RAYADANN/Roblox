# Стек, этап 1 из 3: Wally-пакеты + ProfileStore (coder, 05.11)

## Что перенесено из roblox-starter (только стек)
- Корень Kart: `wally.toml` (name = "daniil/kart"), `wally.lock` (корневой пакет переименован в daniil/kart, версии те же), `rokit.toml`, `selene.toml`, `stylua.toml`, `.gitignore`, `.luaurc` (languageMode и typeCheckLevel = `nonstrict`, алиасы shared/server/client).
- Папки `Packages/` (React, ReactRoblox, Flipper, Promise, Signal, Trove), `ServerPackages/` (ProfileStore 1.0.3), `DevPackages/` (Jest). Скопированы как есть, версии совпадают с lock, `wally install` не нужен.
- НЕ брали: AGENTS.md, README, docs/, .cursor, .github, net.zap, tests/, tools/, код шаблона.
- `default.project.json`: добавлены `ReplicatedStorage.Packages` ($path Packages) и `ServerScriptService.ServerPackages` ($path ServerPackages). Узлы Shared / Server / Client не трогали. Старый файл: `docs/snapshots/stack1_0511/default.project.json`.
- Rojo подхватил новый project.json сам, перезапуск не понадобился: в Studio есть ReplicatedStorage.Packages.React и ServerScriptService.ServerPackages.ProfileStore (проверено execute_luau, Edit). Тестовый скрипт ProfileStoreTest в игру не попадает (у пакета свой project.json, там только модуль).

## Слой данных: `src/server/PlayerData.luau`
Сделан по образцу `ProfileManager` из шаблона, но в стиле Kart (модуль-синглтон, nonstrict):
- `ProfileStore.New("PlayerData_v1", TEMPLATE)`; при входе `StartSessionAsync("<UserId>")` с Cancel, если игрок ушёл; потом `AddUserId` и `Reconcile`.
- Session lock: если тот же игрок открыл второй сервер, ProfileStore забирает сессию, на старом срабатывает `OnSessionEnd` и игрока кикает. Если профиль не загрузился, тоже кик с просьбой перезайти.
- При выходе `EndSession` (сохранение и снятие лока); в `BindToClose` то же для всех.
- Mock: в Studio без доступа к API ProfileStore сам переходит на хранилище в памяти (`DataStoreState ~= "Access"`). Ничего не сохраняется, игра не падает. В Output: `[PlayerData] loaded <name> (MOCK NoAccess): ...`.
- `Start()` можно вызывать повторно без вреда; вызывается из KartBoot (он работает и на тест-паде KartTestSpawn) и из CombatBoot.
- API: `Get(p)`, `Profile(p)` (только для Monetization), `IsLoaded(p)`, `WaitForProfile(p, timeout)`, `Mutate(p, fn)`, `AddCoins(p, n)`, `AddStats(p, kills, matches)`, событие `OnLoaded(p, data)`.
- `leaderstats.Coins` — только зеркало `Data.Coins` (PlayerData пишет его после загрузки и после каждого Mutate). Также ставится атрибут игрока `Vip` (bool) для UI.
- `EquippedKart` ≠ "" и есть в KartConfig.Cars → после загрузки ставится атрибут `SelectedCar` (KartService уже его читает).

### Шаблон данных (Profile.Data)
```
Coins = 0
Vip = false
OwnedKarts = {}        -- { [carName] = true }, DefaultCar не хранится (есть всегда)
EquippedKart = ""      -- "" = KartConfig.DefaultCar
OwnedKillFx = {}       -- { [fxName] = true }
PurchaseHistory = {}   -- PurchaseId чеков (строки), старые первыми, максимум 100
Stats = { Kills = 0, Matches = 0 }
```

## Миграция монет
- Раньше: `MatchCoins` на карте → в конце матча `Coins.Payout()` прибавлял к `leaderstats.Coins` (без сохранения).
- Теперь (`src/server/RoundService/Coins.luau`): начисление за KO не изменилось (MatchCoins +25, HUD LastKOReward). `Payout()` вызывает `PlayerData.AddCoins(p, MatchCoins)` и `PlayerData.AddStats(p, Kills, 1)`, leaderstats обновляется через зеркало. Если игрок ушёл до подиума, монеты матча не сохраняются (так было и раньше).
- Сохранённых данных раньше не было, переносить нечего.

## Покупки: `src/server/Monetization.luau`
- `ProcessReceipt` переведён на паттерн ProfileStore «кэш PurchaseId» (docs/devproducts пакета): ждём профиль; если `PurchaseId` уже в `Data.PurchaseHistory`, повторно не выдаём; иначе выдаём через обработчик (pcall, может уступать управление) и добавляем id. `PurchaseGranted` возвращается только когда id есть в `profile.LastSavedData` (после `profile:Save()` и `OnAfterSave`). Если игрока нет, профиль не загрузился или сессия потеряна — `NotProcessedYet`.
- DataStore `PurchaseHistory_v1` больше не используется (боевых продуктов ещё не было, переносить нечего). `ProductConfig.PurchaseStore` оставлен с пометкой DEPRECATED.
- REVENGE и Studio-тест `Remotes.RevengeTest` не менялись.

## Изменённые файлы (копии до правок: docs/snapshots/stack1_0511/)
- новый `src/server/PlayerData.luau`
- `src/server/RoundService/Coins.luau`, `src/server/Monetization.luau`, `src/server/KartBoot.server.luau`, `src/server/CombatBoot.server.luau`, `src/shared/ProductConfig.luau` (только комментарий)
- UI-файлы (Hud, KartLobby, KartDeath, KartShop, UiTheme) не трогали. Ничего не удаляли.

## Проверка
- Edit: все изменённые скрипты компилируются (loadstring), исходники в Studio совпадают с файлами (Rojo синхронизирован).
- Один Play около 25 с (lock `coder 14:43 до 14:53` UTC, снят): `[PlayerData] loaded <игрок> (MOCK NoAccess): Coins=0 Kills=0 Matches=0`, leaderstats.Coins = 0 (зеркало), атрибут Vip = false. Раунд дошёл до Play, KO засчитываются: MatchCoins у ботов 25/50/75/100 = Kills × 25. Ошибок скриптов нет. В Output есть только предупреждения mock-режима ProfileStore (`StudioAccessToApisNotAllowed ... ____PS`, `data will not be saved` — так и должно быть без доступа к API) и старый шум про права на ассеты.
- Не проверено в Play (матч длиннее 30 с): перенос MatchCoins в профиль на подиуме и ProcessReceipt (ProductId = 0, покупку не вызвать). Из execute_luau к живому экземпляру PlayerData не достучаться: require из плагина создаёт отдельную копию модуля. Проверка подиума — пункт 3 ниже.

### Как проверить Daniil
1. Rojo: если в Studio нет `ReplicatedStorage.Packages` / `ServerScriptService.ServerPackages`, перезапусти в папке проекта: `rojo serve` (C:\Projects\Roblox\Kart) и переподключись в плагине.
2. Play: в Output `[PlayerData] loaded <имя> (MOCK NoAccess) ...` (или `(DataStore)`, если включён доступ к API).
3. Сыграй матч до подиума: Coins в таблице игроков (leaderstats) = сумма MatchCoins; в следующем Play с доступом к API монеты остаются (в mock обнуляются, так и должно быть).
4. Настоящее сохранение: Game Settings → Security → Enable Studio Access to API Services. Это пишет в настоящий DataStore игры (ключ = UserId, store PlayerData_v1).

## Правки контракта (docs/contracts.md — делает lead)
- Строка 136: «`Coins.Payout()` переносит MatchCoins игроков в `leaderstats.Coins`» → «…в `PlayerData` (Data.Coins, ProfileStore) + Stats.Kills/Matches; `leaderstats.Coins` — зеркало профиля, пишет только PlayerData».
- Новый раздел «Данные игрока»: единственный владелец — `ServerScriptService.Server.PlayerData`; API (Get / Mutate / AddCoins / AddStats / WaitForProfile / Profile / OnLoaded); шаблон данных выше; никто не пишет в leaderstats.Coins напрямую.
- Монетизация: идемпотентность через `Data.PurchaseHistory` профиля, PurchaseGranted только после сохранения; DataStore PurchaseHistory_v1 убран.
- Структура: `ReplicatedStorage.Packages`, `ServerScriptService.ServerPackages`, wally.toml и lock — источник версий; новые пакеты только через wally.
- Атрибуты игрока: `Vip` (bool, из профиля), `SelectedCar` теперь ставится и из `EquippedKart`.

## Что осталось на этапы 2–3
- Этап 2 (Zap): скопировать/написать net.zap, сгенерировать модули, перевести `ReplicatedStorage.Remotes` (SetCar, RevengeTest, RoundState, Feed и др.) на Zap; синхронизировать профиль с клиентом (монеты, машины, VIP) через Zap, а не атрибуты/leaderstats.
- Этап 3 (React-Lua UI): перевести Hud / KartLobby / KartDeath / KartShop на React (Packages уже на месте), состояние из профиля.
- Ещё не сделано (не входило в этап): выдача VIP Game Pass → Data.Vip, покупка/экипировка машин и kill-эффектов в OwnedKarts / OwnedKillFx, обработчики ShopCoins/ShopCases/ShopBundle (ProductId = 0). Strict-режим Luau — отдельно, когда код будет типизирован.
