# Shop backend — покупки, кейсы, ежедневные награды, настройки (coder-shop, 07.11)

Снимки до правок: `docs/snapshots/shop_backend_0711/`. Ничего не удалялось.

## События Zap (net.zap, перегенерировано zap 0.6.29)
| Событие | Направление | Данные |
|---|---|---|
| BuyCase | C→S | `{ caseId, count: 1|3|10, deal: bool }` — кейс за баксы; deal = витрина дня |
| CaseResult | S→C | `{ caseId, source: Bucks|Robux|Daily, ok, error?: NotLoaded|BadCase|NoBucks|Busy|DealOver, spent, refund, items[..10] { kind: Skill|KillFx|Kart, id, rarity, isNew, refund } }` |
| ClaimDaily | C→S | — |
| DailyState | S→C | `{ day 1..7, claimed, streak, nextAt (os.time 00:00 UTC), justClaimed, bucks }` — после загрузки профиля и после ClaimDaily |
| SaveSettings | C→S | `{ musicVolume, sfxVolume, cameraShake, effectsQuality: Low|High, language: EN|RU }` |
| SettingsSync | S→C | то же — после загрузки профиля |
| ShopTest | C→S | key, только Studio: `Cases.1..3`, `Coins.1..3`, `VIP.1` (пока id = 0), служебные `Daily.Reset`, `Bucks.Add` (+10000) |

## Сервер
- **Новый `src/server/ShopService.luau`**: ролл (один `Random.new()` на сервер, шансы только из `BucksShopConfig`), выдача в
  профиль через `PlayerData.Mutate` (OwnedCards / OwnedKillFx / OwnedKarts), дубликаты, BuyCase, ClaimDaily, Settings, VIP.
  - BuyCase: цена `prices.x<count>` или `featuredPrice` (deal: кейс должен быть кейсом дня по `featured(os.time())` и count = Featured.amount,
    иначе `DealOver`); проверка баланса и списание в одном Mutate без yield; затем `AddBucksSpent(price)`. Анти-спам 0.4 с (`Busy`).
  - **[Решение lead] дубликат**: предмет уже есть → `isNew = false`, возврат `floor(цена / count × 0.3)` баксов за предмет
    (`BucksShopConfig.DuplicateRefund = 0.3`). Daily-кейс: 30% от x1. Robux-кейс: `RobuxCase.refundBucks = 300` [mock]. Daniil может поменять.
  - Стартовые предметы (DefaultDeck, ClassicBoom, GoKart) считаются «уже есть» → дубликат.
  - Daily: `Data.DailyRewards { Day, LastDay }` (LastDay = номер UTC-дня). Вчера забрал → следующий день (после 7 → 1); пропуск → день 1
    (`ResetOnMiss`). Bucks → +amount; Case → бесплатный ролл 1 шт. + CaseResult source=Daily. Повторный claim в тот же день — ничего.
  - Settings: `Data.Settings` (ключи = SettingsStore.Defaults), значения кламп/валидация, анти-спам 0.5 с.
  - VIP: `GrantVip` → `Data.Vip = true` (атрибут игрока Vip), `OwnedKarts[ProductConfig.VIP.Kart]`; при загрузке `UserOwnsGamePassAsync` (если id ≠ 0).
- **Monetization.luau**: обработчики ProcessReceipt для `ShopCases[i]` → `GrantRobuxCase(Count)` и `ShopBucks[i]` → `GrantBucksPack(Bucks)`
  (id 0 не регистрируются); идемпотентность прежняя (PurchaseHistory + ждём сохранения). `PromptGamePassPurchaseFinished` → GrantVip.
  Studio: `ShopTest`. Запускает `ShopService.Start()`.
- **PlayerData.luau**: шаблон + `DailyRewards`, `Settings` (Reconcile добавит в старые сейвы).
- **RoundService/Coins.luau**: VIP → баксы матча × `ProductConfig.VIP.BucksMultiplier` (1.5); на подиуме показывается итог.

## Конфиги
- `BucksShopConfig`: + `DuplicateRefund`, + `RobuxCase` (DemonicCase, пул Robux-машин OldTaxi 45 / PoliceCruiser 30 / MiniTank 16 / UFOHover 7 / OfficeChairRacer 2 — mock).
- `ProductConfig`: `ShopCoins` → **`ShopBucks`** (поле `Coins` → `Bucks`, mock 1000/3000/8000); `ShopCoins` оставлен алиасом.
  Атрибуты кнопок в place остались `Coins.N` (KartShopView маппит на ShopBucks). `VIP` + `BucksMultiplier = 1.5`, `Kart = "VipRacer"` [заглушка].

## Клиент (вид не трогал)
- **Новый `src/client/ShopClient.luau`** (стартует из KartUI.client): buyCase / claimDaily / devPurchase, daily() + dailyChanged,
  caseResult (Signal), очередь CaseOpening, синк настроек (SettingsStore.changed → SaveSettings с задержкой 1 с; SettingsSync → SettingsStore.load).
  Net подгружается лениво — стори Hoarcekat работают без игры.
- **`src/client/ui/CaseOpening.luau` (заглушка, API для vfx)**: `CaseOpening.Play(result) → Promise` (резолв по окончании сцены),
  `IsPlaying()`. result = CaseResult. Предметы уже в профиле на момент Play. Несколько результатов — по очереди (ShopClient ждёт Promise).
- BucksShop `Info.buy` → BuyCase. Rewards: прогресс из DailyState, CLAIM → ClaimDaily (оптимистично, ответ сервера поправит).
  KartShopView: id = 0 в Studio → ShopTest (бесплатная выдача), иначе как раньше Prompt*.

## Правки контракта (для lead, v18)
- Сеть: BuyCase, CaseResult, ClaimDaily, DailyState, SaveSettings, SettingsSync, ShopTest (Studio).
- Профиль: + DailyRewards {Day, LastDay}, Settings {MusicVolume, SfxVolume, CameraShake, EffectsQuality, Language}.
- Сервер: ShopService — единственный, кто роллит кейсы и выдаёт награды магазина; ProcessReceipt по-прежнему только Monetization.
- Клиент: CaseOpening.Play(result) → Promise — API кат-сцены (vfx); ShopClient — единственная точка запросов магазина.
- ProductConfig.ShopBucks (было ShopCoins, алиас оставлен). VIP: атрибут игрока Vip, ×1.5 баксов за матч.

## Проверка (Studio, 1 Play ~60 с, MOCK ProfileStore)
Bucks.Add +10000 → SkillCase x10 (−3400, 10 предметов, 7 дублей × 102 = +714) → KillFxCase x3 (−1650) → кейс дня KillFxCase x3 deal (−1160 = 1650×0.7)
→ deal на чужой кейс = `DealOver` → Robux-кейс x10 через ShopTest (5 пулов машин, дубли × 300) → набор Coins.2 +3000 → VIP.1 (атрибут Vip = true)
→ ClaimDaily день 1 (+100); повтор — ничего; Daily.Reset → день 2 (+150); Daily.Reset → день 3 = SkillCase (CaseResult Daily, дубль +120).
Итог баланса сошёлся до бакса (10266 → 10536). CaseOpening-заглушка получила все результаты по очереди. Ошибок в Output нет.
Не проверено вживую: SaveSettings запись (нет лога; проверить реджойном с API-доступом), реальные покупки (id = 0), UserOwnsGamePassAsync.
Как проверить самому: Play → лобби → BUCKS SHOP (кнопки OPEN), REWARDS (CLAIM), KartShop (кнопки цен в Studio дают бесплатно).

## Открыто для Daniil
- Цены/шансы/награды — mock; refund 30% и 300 за дубль Robux-машины; суммы наборов баксов; VIP-машина `VipRacer` и бакс-машины без моделей
  (лежат в OwnedKarts, но Equip их не примет, пока нет `KartConfig.Cars`).
- Создать Developer Products / Game Pass и вписать id в ProductConfig.
