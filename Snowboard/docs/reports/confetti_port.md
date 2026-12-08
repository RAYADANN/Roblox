# confetti-port (14.11) — конфетти покупки за Robux из AnimeTycoon 1:1

## Что сделано
- `src/client/ui/fx/Confetti.luau` — копия AnimeTycoon `Confetti.luau` без изменений логики (дождь 70 % по всей ширине + мягкий взрыв 30 % в центре на 0.38 высоты, GRAVITY 480, flutter, flip, fade, длительность 5.2 с, кап `maxCount or 520`). Изменены только зависимости:
  - `theme.Colors.*` → наш `ui/Theme`: gold → `Color.Gold`, goldHi → `Hud.Gold.fill[1]`, primary → `Ride.AccentDeep`, primaryHi → `Ride.Accent`, success → `Button.Buy.Fill[2]`, sellHi → `Button.Buy.Light`; остальные 8 цветов — как в оригинале.
  - проверка `SettingsManager.isReduceMotion()` (кап 36) убрана: в нашем `SettingsStore` такой опции нет.
  - Отдельного ограничения для телефона в оригинале нет (только общий кап 520) — сохранено как есть.
- `src/client/ui/fx/FxOverlay.luau` — API оригинала (`setHost / getLayer / clear`), хост — свой ScreenGui `SnowFx`: IgnoreGuiInset, ScreenInsets None, ResetOnSpawn false, DisplayOrder 40 (над окнами 21, результатами 22, тостами 30; под рулеткой кейсов 100 и dev-панелями). Слой не перехватывает ввод.
- `FxKit.luau` не переносился: он только собирает другие FX AnimeTycoon (CoinRain, FloatText…), которых у нас нет; вызов идёт напрямую.
- Вызов (`src/client/ui/UiRoot.luau`, onReply): `ShopReply{action = "Robux", ok = true}` → `Confetti.play({ count = 420 })`. Этот ответ сервер шлёт только после выдачи: `ProductService.Grant` (developer products, ProcessReceipt / Studio DevAction) и `PromptGamePassPurchaseFinished` → `GrantPass` (game passes). Отмена / ошибка / попытка — нет ответа ok → нет конфетти. Кейсы (свой CaseResult) и Revive (ReviveGo) не задеты; Cash-покупки (Weekly за Cash, BuyBoard и т. п.) — без конфетти.
- Звук (`src/client/Audio/Sfx.luau`): на тот же ответ к уже существующему `Purchase` добавлен `ConfettiPop` — как в оригинале (`purchase` + `confetti_pop`).
- `src/shared/SfxConfig.luau`: `ConfettiPop = rbxassetid://76586276648178, Volume 0.715` (ассет AnimeTycoon того же владельца, ничего не загружалось).
- Старое `components/Confetti.luau` (окно FREE BOARD) не трогал — там своё конфетти, по задаче оставлено.

## Проверка
- `luau-compile`: 5 файлов OK.
- Studio: Rojo синкает и Client, и Shared (fx/2 модуля, ConfettiPop в SfxConfig есть).
- Play (1, ~2 мин из-за зависшего screen_capture; SkipLoading → nil, RideDevAutoStart/Armed = nil; Place не сохранён):
  - Полный путь «покупка → ответ сервера → конфетти» проверить НЕ удалось: сервер в Studio не стартовал до конца. `MonetizationService.Start` (правка агента монетизации) ждёт `Services:WaitForChild("MonetizationTest")`, а этого модуля в Studio нет (на диске `src/server/Services/MonetizationTest.luau` есть — Rojo его не синкнул). Boot стоит → не запущены RunManager, PlayService, PodiumService, FxRelayService, DevService (нет «[Snowboard] server ready», DevAction Buy.* не работает). Это не моя часть — передать coder-products-v2 / проверить Rojo.
  - Сам эффект проверен на клиенте прямым вызовом (`fx/Confetti.play({count = 420})` + `Sfx.Play("ConfettiPop")`): ScreenGui SnowFx создан (DisplayOrder 40, IgnoreGuiInset, ScreenInsets None), через 0.9 с 361 частица (183 уже видимы — дождь стартует с задержкой до 2.4 с, как в оригинале), звук rbxassetid://76586276648178. Ошибок нет.
  - Кадр `docs/reports/shots/confetti_port.jpg` не снят — screen_capture таймаут.

## Нужна дополнительная проверка
После починки старта сервера: 1 Play, тест-покупка любого Robux-товара (Studio DevAction / тестовый промпт) → конфетти + ConfettiPop; отмена промпта → ничего.
