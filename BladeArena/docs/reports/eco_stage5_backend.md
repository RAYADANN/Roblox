# Этап 5: бэкенд экономики, кейсов и магазина (coder «eco», 22.11)

Сделан только бэкенд. UI и `src/client/ui` я не трогал. Контракт описан в `docs/contracts.md`, раздел «Экономика».

## Что сделано
1. **Валюты.** Монеты и гемы. Гемы покупаются за Robux через Developer Products (7 пакетов, как в RA: 25 / 130 / 220 / 500 / 800 / 2000 / 5000). VIP даёт +10 % к каждому пакету.
   - `ProcessReceipt` идемпотентный:
     - PurchaseId хранится в профиле (последние 100);
     - перед покупкой в `shop.pending[productId]` записывается, что именно игрок покупает;
     - `PurchaseGranted` возвращается только после того, как профиль сохранится с этим PurchaseId. Иначе ответ `NotProcessedYet`, Roblox повторит запрос, а второй выдачи не будет.
   - Чек, по которому непонятно, что выдать, компенсируется гемами по курсу 1 гем за 1 Robux.
2. **Кейсы.** Rookie (≈ Daily, Rare), Crown (≈ Royal, Legendary), Nebula (≈ Holo, Mythic), Ronin (≈ Shogun, Mythic).
   - Цены в монетах 1200 / 4000 / 9000 / 20000, в гемах 12 / 40 / 90 / 200 (как в RA).
   - Шанс Mythic: 0.5 / 2 / 5 / 10 %. У Royal в спецификации RA шанса нет, 2 % — моё предложение.
   - Состав: скины, ножи и Kill FX из `LoadoutConfig` по редкостям. Предметы по умолчанию и ивентовые (Dragon и его скины, Void) не выпадают. Если в редкости нет предметов, её шанс делится между остальными пропорционально.
   - Открытие только на сервере. Случайность берётся из битов GUID v4 (`SecureRandom`), это криптографический источник.
   - Дубликат превращается в монеты: 150 / 400 / 800 / 1500 / 4000 по редкости.
   - Инвентарь кейсов хранится в профиле как ×N.
   - Бесплатный Rookie выдаётся раз в UTC-сутки, пропущенные дни не копятся.
   - Открытие ×1 или ×3.
   - Клиенту уходит событие `CaseOpened`: результат и лента рулетки на 48 плиток, выигрыш на 40-й.
3. **Магазин.**
   - **Featured:** 3 предложения, только из того, чего у игрока ещё нет.
   - **Limited:** 3 скина. Ротация каждые 10 минут, одинаковая на всех серверах: ротация считается от UTC-времени, а генератор не зависит от сервера. После смены ротации покупку старого предмета ещё принимают 30 с.
   - **Sets:** 5 пар скинов с бонусами.
   - **Cases:** покупка за монеты или гемы.
   - **Gems:** 7 пакетов.
   - **Passes:**
     - 2× Coins удваивает KillCoins (KnifeKill.coins уже приходит удвоенным). Для квестов, побед и Daily есть `EconomyServer.addCoins(player, n, "Quest")`.
     - VIP: атрибут `VIP`, тег `[★ VIP ★]` в чате и +10 % гемов.
4. **Подарки работают, это не заглушка.** Получатель должен быть другом покупателя (проверка `IsFriendsWith`).
   - Если он на этом сервере, подарок выдаётся сразу. Если нет — через `ProfileStore:MessageAsync`, и он получит его при входе. Повторная доставка отсекается.
   - Пасс подарить через Roblox нельзя, поэтому подарок пасса — отдельный Developer Product `Gift*`. Он ставит флаг в профиле получателя, и пасс работает как купленный.
5. **Zap.** Бинарник zap 0.6.29 (Linux) я запускал в облачном контейнере. Проверка: из старого `net.zap` он генерирует тот же код, что лежал в проекте; разница только в порядке объявлений типов. Новые события: `EconomySync`, `EconomyRequest`, `CaseBuy`, `CaseOpen`, `CaseOpened`, `ShopPurchase`, `ShopResult`, `GiftReceived`.
6. **Тесты Lune:** `tests/CaseLogic.test.luau` (8) и `tests/ShopLogic.test.luau` (10).
   - Покрыто: частоты редкостей на 200k бросков, Mythic 5 % и 10 %, pity, лента рулетки, дубликаты, граница суток, детерминизм и смена ротации, отсутствие повторов в ротации, Featured, VIP-бонус, выдача наборов.
   - Результат: 18 / 18. Запуск: `lune run tests` (раннер написан под lune 0.8.x).

## Файлы
- Новые:
  - конфиги: `src/shared/config/EconomyConfig.luau`, `CasesConfig.luau`, `ShopConfig.luau`;
  - логика: `src/shared/economy/CaseLogic.luau`, `ShopLogic.luau`;
  - сервер: `src/server/economy/EconomyServer.luau`, `PurchaseServer.luau`, `Catalog.luau`, `SecureRandom.luau`, `EconomyDev.luau`;
  - клиент: `src/client/economy/EconomyClient.luau`, `ChatTags.luau`, `src/client/EconomyBoot.client.luau`;
  - тесты: `tests/CaseLogic.test.luau`, `tests/ShopLogic.test.luau`.
- Изменённые:
  - `net.zap` и NetServer/NetClient (перегенерированы);
  - `src/shared/types/PlayerData.luau`: в профиле новые поля `cases`, `shop`, `passes`, `purchaseIds`;
  - `src/server/core/ProfileManager.luau`: добавлены `getProfile`, `setMessageHandler`, `messageAsync`;
  - `src/server/init.server.luau`: запуск экономики; MonetizationManager из шаблона, который давал +500 монет за любой продукт, больше не запускается;
  - `src/server/combat/KillResolver.luau`: умножение на `CoinMultiplier`, одна вставка в зоне combat;
  - `tests/init.luau`.

## Проверка в Studio (19:50–19:51 мск, замок `eco` взят и снят)
Play запустился, сервер был готов меньше чем за 1 с.

Команда из консоли сервера `game.ServerScriptService.EconomyDev:Invoke("open", "Rookie", 3)`:
- выпало: Tactical (Common), Kunai@Mecha (Rare), Tanto (Rare);
- в профиле стало `opened = 3`, ножи и скин отмечены как купленные.

Дальше проверил:
- Ronin ×3: выпали TwinFang@BlackOpal, TwinFang@AmethystFrost, Kunai@Whirlwind.
- Тестовые покупки без окна оплаты (в Studio продукты с id = 0 выдаются сразу):
  - `set:Shadow`: +2 скина и +1 Crown;
  - `gems:GemStack`: +130 гемов;
  - `pass:DoubleCoins`: `CoinMultiplier = 2`;
  - повторная покупка `set:Shadow`: отказ, причина «owned».
- `EconomySync` на клиенте: монеты, гемы, кейсы, 3 Limited (до смены 532 с), Featured (`CaseStack`, `Starlight`, `Storm`; Shadow выпал, потому что уже куплен), Daily через 7,1 ч.

Ошибок от нового кода в консоли нет. TexturePack и ContentId 203785492 — старые предупреждения, они были и до этих изменений. Place не сохранял.

## Решения за Daniil (сейчас стоят предложения)
1. Названия кейсов (Rookie / Crown / Nebula / Ronin), наборов и бандлов, состав наборов.
2. Шансы: Crown Mythic 2 % и остальные проценты; компенсация за дубликаты; гарантия (pity): Crown — Legendary за 10 открытий, Nebula — Mythic за 50, Ronin — Mythic за 25. Pity можно убрать, удалив поле в конфиге.
3. Если из кейса выпал скин на нож, которого у игрока нет, сейчас открывается и сам нож (`GrantKnifeWithSkin`). Иначе скин бесполезен, но так можно получить Hunter/Fang без покупки.
4. Mythic-пул сейчас почти пустой: в кейсах только Prism (Kill FX), потому что все Mythic-скины ивентовые. Нужны Mythic-скины.
5. Цены Limited в Robux по тиру редкости: Mythic 199, Legendary 79, Epic 49.

## Что нужно до релиза
- Создать Developer Products и Game Passes в Creator Hub и вписать id в `EconomyConfig` (сейчас везде 0). Без этого в игре покупка отвечает «notConfigured».
- UI (отдельный этап): читать `EconomyClient` (контракт в `docs/contracts.md`). Список друзей для подарка UI берёт сам через `Players:GetFriendsAsync`.
