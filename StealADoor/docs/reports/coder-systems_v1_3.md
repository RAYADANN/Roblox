# coder-systems v1.3 — промпты магазинов/витрины/VIP, лидерборды
17.11.2026 · coder-systems. luau-lsp strict — 0 ошибок; Play не запускался; только моя зона.

## Сделано
1. **Промпты лобби** — клиентский модуль `src/client/Systems/WorldPrompts.luau`. Промпты создаются локально (имя `SystemsPrompt`) и досоздаются раз в 2 с, на случай если StreamingEnabled выгрузит часть лобби.
   - `Lobby.Shops.<SpeedShop|TrailsShop|RobuxShop>.PromptAnchor` → «Open» (ObjectText = атрибут `Shop`) → сигнал **`Systems.ShopRequested(shopName)`**. ui открывает: SpeedShop → вкладка Treadmill, TrailsShop → Trails, RobuxShop → магазин Robux.
   - `Lobby.Showcase.Pedestal<i>` → «Buy» → `Systems.Buy(i-й эксклюзив)`: порядок — питомцы-товары в MonetizationConfig.List. Сейчас эксклюзивов 2 (Pedestal1 = NeonUnicorn, Pedestal2 = CrownDragon); у Pedestal3 промпта нет, пока не добавлен третий товар.
   - `Lobby.VipDoor.DoorSpot` → «Get VIP» → `Systems.Buy("VIP")`; промпт скрыт, если у игрока уже есть атрибут `Vip`.
2. **Лидерборды** — `src/server/Services/LeaderboardService.luau`, стартует в Boot после Monetization. Раз в 60 с значения игроков сервера записываются в OrderedDataStore (`TopCash_v1`, `TopSpeed_v1`), затем берётся топ-10 и выводится на `Lobby.Leaderboards.<CashBoard|SpeedBoard>.Screen.Gui`. Если DataStore недоступен (Studio без API), показывается топ игроков текущего сервера. Значения сокращаются: Cash «$1.2M», Speed «1.2M».
   - Разметка для ui: `Gui.Rows` (Frame + UIListLayout, по умолчанию Position 0.05/0.22, Size 0.9/0.74) → `Row1..Row10` (Frame, атрибуты `Rank`, `UserId`) → TextLabel `Rank` / `Name` / `Value`. Заголовок builder `Gui.Frame.Label` не трогаю.

## Для contracts.md
- `Lobby.Shops.<Name>` (атрибут `Shop`, `PromptAnchor`, `Sign.Gui`) — промпт `SystemsPrompt` (клиент) → `Systems.ShopRequested(name)`.
- `Lobby.Showcase.Pedestal1..3` → эксклюзивы по порядку MonetizationConfig; `Lobby.VipDoor.DoorSpot` → покупка VIP (`SystemsPrompt`).
- `Lobby.Leaderboards.<CashBoard|SpeedBoard>.Screen.Gui.Rows.Row<N>.{Rank,Name,Value}` — пишет сервер.
- OrderedDataStore: `TopCash_v1`, `TopSpeed_v1`.

## Вопросы
- Нужен ли третий эксклюзив для Pedestal3 (имя, редкость, доход, цена)? Решает Daniil.
