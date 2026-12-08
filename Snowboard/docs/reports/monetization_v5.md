# Монетизация v5 (coder-systems, 11.11) — GDD «Монетизация v5»
Снимки: `docs/snapshots/monetization_v5/before/` (до), `after/` (после + `offline_test.luau`).
Проверка: `luau-compile` всех изменённых файлов + NetServer/NetClient — 0 ошибок; офлайн-тест конфигов (шансы кейсов = 100 %, ролл 100 000 раз совпадает с шансами, витрина 4 недели подряд, наборы/Starter/витрина ссылаются на существующие Id, Robux-доски не сильнее лучших Cash-досок); 1 Play в Studio: выдача КАЖДОГО из 32 товаров через `Buy.<key>` + повторные оплаты разовых + старые ключи ui + BuyWeekly — сервер и клиент без ошибок скриптов (только шум загрузки ассетов/DataStore в Studio).
**Все Id товаров = 0 — заполнит Daniil** (пропуски, developer products). Пока Id = 0, в Studio покупка выдаётся бесплатно, вне Studio — не продаётся.

## Что сделано
1. **Game passes** (`EconomyConfig.Robux.Passes`): VIP (249 R$) — проверено: +25 % Cash, доска Aurora, тег (атрибут Vip), VIP-след TrailGold + Scarf_Aurora; **x2 Cash — 2 R$**; **x2 XP — 2 R$** (новый: `Data.XpX2`, опыт за заезд ×2 в RunManager — RunResult.xp уже удвоен; задания и награды за время — без множителя). Старый пропуск ExclusiveBoard (Comet) больше не продаётся — Comet теперь developer product; прежние владельцы пропуска получат Comet, если Id задан.
2. **Revive = 9 R$ всегда**: один товар, без роста цены, `MaxPerRun = 255` (без лимита).
3. **Наборы** — `BundleConfig` (5 шт., разовые, `Data.Bundles`):

| Ключ | Набор | Цена | По отдельности | Выгода | Содержимое |
|---|---|---|---|---|---|
| Bundle.IceRider | Ice Rider Pack | 199 | 349 | −43 % | Ice Blade + TrailIce + Glacier шлем/рюкзак + 10 000 Cash |
| Bundle.Viper | Neon Viper Pack | 249 | 399 | −38 % | Neon Viper + TrailRainbow + Goggles_Phoenix |
| Bundle.Comet | Comet Set | 599 | 999 | −40 % | Comet + TrailLightning + шлем/очки/варежки Comet |
| Bundle.Phantom | Phantom Pack | 999 | 1399 | −29 % | Phantom + Wings_Ice + FinExplosion (ждёт «да» Daniil) + Helmet_Horns |
| Bundle.Celestial | Celestial Pack | 1799 | 2499 | −28 % | Celestial + Halo_Gold + Jetpack + TrailLightning + 25 000 Cash |
4. **Витрина недели** — `WeeklyConfig` + `WeeklyShopService`: 3 предмета (слоты Доска / След / Финишер; неодобренные финишеры пропускаются → добор из пула), ротация по номеру недели (понедельник 00:00 UTC), повтор не раньше полного круга. Цена — Cash (Zap `BuyWeekly`, только пока на витрине) или R$ (товар `Weekly.<Id>`, оплаченное выдаётся и после смены недели). Пул 8 предметов: 3 доски, 3 следа, 2 финишера (Source = "Weekly", больше нигде не продаются). Сейчас: WeeklyTiger (499 R$), TrailVoid (249 R$), TrailSakura (40 000 Cash).
5. **Кейсы** — `CaseConfig`: все кейсы (Gear, Style, **Secret**) с предметами, редкостями и шансами в % (шанс на экране = реальный: ролл теперь по весам CaseConfig). **Secret Case** (только Robux: x1 99 / x3 279 / x10 849): Legendary 42 % ×2, Mythic 7.5 % ×2, Secret 1 %; гарантия Mythic+ каждые 10 открытий без Mythic+; дубль доски → 5000 Cash. Новая редкость **Secret** во всех типах (BoardConfig, CosmeticConfig.Rarities, CaseConfig.Rank).
6. **Доски за Robux** (BoardConfig, Source = "Robux", разово навсегда): Neon Viper (Epic) 199, Comet (Legendary) 449, Phantom (Mythic) 799, Celestial (Mythic) 1499. Статы ≤ Dragon (лучшая Cash-доска 138/1.40/1.50) — не pay-to-win.
7. **Starter Pack** 99 R$ (разово, `Data.StarterPack`): случайная Epic-доска из IceBlade/Katana/Phoenix, которой нет (все есть → Cash), 25 000 Cash, TrailFire. **Наборы Cash**: 49 → 2 700 (+10 %), 149 → 8 600 (+15 %), 399 → 24 000 (+20 %), 999 → 65 000 (+30 %).
8. **Один ProcessReceipt** (`MonetizationService`): все developer products из `ProductConfig` → `ProductService.Grant(key)`; идемпотентность по PurchaseId, PurchaseGranted только после сохранения профиля; **TOP SPENDERS** — хук progression `StatBoardService.AddSpent` в той же записи для каждого товара (пропуски — его же хук на PromptGamePassPurchaseFinished). Повторная оплата разового товара → Cash = цена × 50 (оплата не сгорает); дубль доски в наборе → Cash за доску.

## API для ui (точно)
Читать прямо из `ReplicatedStorage.Shared` (сеть не нужна):
- **Список товаров**: `ProductConfig.List` → `{ Key, Kind = "Pass"|"Product", Id, PriceR, OneTime }`; `ProductConfig.Get(key)`. Купить: `RunClient.BuyProduct(key)`. Ответ: `Store.ShopReply{action = "Robux", ok, id = key, amount = Cash}` (кейсы — `Store.CaseResult`).
- **Пропуски**: ключи `Pass.VIP`, `Pass.CashX2`, `Pass.XpX2`; владение `Store.Data.vip / cashX2 / xpX2`.
- **Доски за Robux**: `BoardConfig.List` где `Source == "Robux"` (`PriceR`, ключ `"Board."..Id`); `Source == "Case"` — из Secret Case, `"Weekly"` — витрина (обе: кнопка покупки за Cash не нужна, сервер ответит RobuxOnly). `Placeholder = true` — модели 3d ещё нет.
- **Наборы**: `BundleConfig.List` → `{ Id, Name, PriceR, ValueR, Boards, Items, Cash }`, `BundleConfig.Savings(id)` → % выгоды; куплен: `table.find(Store.Data.bundles, id)`; ключ `"Bundle."..Id`.
- **Starter Pack**: `EconomyConfig.Robux.StarterPack` (`PriceR, Cash, Items, ValueR`), ключ `"Starter"`; скрыть, если `Store.Data.starterPack`.
- **Cash**: `EconomyConfig.Robux.CashPacks[i]` → `{ PriceR, Cash, Bonus }`, ключ `"Cash."..i` (или `RunClient.BuyCashPack(i)`, i = 1..4).
- **Кейсы**: `CaseConfig.List` → `{ Id, Name, Kind = "Item"|"Board", Cash? (nil = только Robux), Robux.x1/x3/x10.PriceR, PityEvery, PityMin, Items = { {Id, Kind, Name, Rarity, Chance (%)} } }` (Items отсортированы: редкие сверху). За Cash `RunClient.OpenCase`, за Robux `RunClient.BuyCaseRobux(id, n)`. Гарантия: `Store.CasePity(id)` (left/every; у Secret — Mythic+). `CaseResult.items[].id` у Secret Case — Id доски.
- **Витрина недели**: `RunClient.Weekly()` → `{ week, items = { {Kind, Id, Cat, PriceR?, Cash?} ×3 }, endsAt }`; таймер `RunClient.WeeklySecondsLeft()`; купить `RunClient.BuyWeekly(id)` (Cash → `ShopReply{action = "Weekly", ok, error = Expired|Owned|NoCash|RobuxOnly|Busy}`).
- **Revive**: без изменений API; цена всегда 9.
- Старые вызовы работают: `BuyPass("CashX2"|"VIP"|"XpX2")`, `BuyPass("ExclusiveBoard")` → покупка доски Comet; DevAction `Robux.X2/VIP/Comet/Pack1..4`, `Robux.XP2`.

## Для ui / 3d / vfx
- ui: цвет редкости **Secret** в `Theme` (нет — карточки Secret без рамки); окно Shop: строка «Comet» сейчас открывает пропуск ExclusiveBoard → лучше `BuyProduct("Board.Comet")` (BuyPass уже перенаправляет); 4-й Cash-пак; разделы Bundles / Weekly / Secret Case / Robux-доски на постаментах (GDD).
- 3d: 11 досок-плейсхолдеров (`Placeholder = true`): NeonViper, Phantom, Celestial, SecretLeg1/2, SecretMyth1/2, SecretSecret, WeeklyAurora/Candy/Tiger — заменить Id/имена по `docs/reports/3d_boards_v4.md` (файла пока нет) в BoardConfig + CaseConfig.Secret.Boards + WeeklyConfig/BundleConfig.
- vfx: новые следы TrailSakura / TrailNeon / TrailVoid и финишеры FinStarburst / FinSnowman (финишеры Approved = false — ждут Daniil).

## Изменённые файлы
Новые: `src/shared/{ProductConfig,BundleConfig,WeeklyConfig,CaseConfig}.luau`, `src/server/Services/{ProductService,WeeklyShopService}.luau`. Правки: `EconomyConfig` (пропуски, паки, Starter, Revive, XpX2Multiplier), `BoardConfig` (+11 досок, Secret, поля), `CosmeticConfig` (Secret, +5 Weekly), `CaseService` (ролл по CaseConfig, доски), `MonetizationService` (регистрация через ProductConfig), `DevService` (`Buy.<key>`), `DataService` (XpX2/StarterPack/Bundles, sync, CasePity по CaseConfig, атрибут XpX2), `RunManager` (1 строка: XP ×2), `EconomyService` (тип Action), `Boot` (+WeeklyShopService), `net.zap` (+BuyWeekly, поля, ownedBoards 64) → Zap пересобран, `RunClient/{Shop,Store,init}`.

## Риски
- Шансы Gear/Style чуть изменились по смыслу: раньше редкость без предметов (Common) падала на ближайшую; теперь просто выпадает из суммы — итог тот же (Uncommon ~59 %), но теперь ровно как в окне шансов.
- ProfileStore в Studio без API — сохранение не проверено (идемпотентность — прежний код Kart).
- Цены наборов/витрины/Secret Case и «ValueR» — предложение (Решение lead/Daniil).

## boards v4 wire (boards-wire, 11.11)
- **Конфиги**: плейсхолдеры заменены каталогом 3d v4. Secret Case = Kraken (Legendary), Mecha (Legendary), GalaxyWhale (Mythic), VoidReaper (Mythic), Seraph = Prism Seraph (Secret). Robux: NeonViper (Epic, 199), Phantom (Mythic, 799), Celestial (Mythic, 1499) — `Placeholder` снят. Редкость Secret в `BoardConfig.Rarity` уже была. Статы ограничены Dragon (138 / 1.40 / 1.50) по каждому стату: Mecha 134/1.40/1.30 (в предложении 3d Stability 1.42), GalaxyWhale 138/1.40/1.45, VoidReaper 138/1.30/1.50, Seraph 138/1.40/1.50 (предложение 3d 146/1.50/1.55 срезано), Kraken 132/1.38/1.40; Robux-доски оставил прежние (121/1.18/1.32, 136/1.38/1.45, 138/1.40/1.50). `CaseConfig.Secret.Boards` обновлён. `Placeholder = true` остался только у 3 Weekly-досок (WeeklyAurora/Candy/Tiger — их нет в каталоге 3d v4). ProductConfig менять не пришлось: он строится из BoardConfig/CaseConfig.
- **`src/client/Vfx/BoardAnim.client.luau`**: один Heartbeat; реестр через DescendantAdded по Workspace и PlayerGui (ViewportFrame: превью магазина/LOCKER). `Spin` (SpinSpeed/SpinAxis/BobAmp/BobPeriod) и `HueCycle` (HuePeriod/HueOffset, S ≥ 0.6). Приваренные детали: WeldConstraint заменяется на Weld с анимируемым C0 (только у этого клиента), Anchored (витрина, статуи, ViewportFrame): CFrame от PrimaryPart. Дальше 200 studs от камеры не анимируется (ViewportFrame — только если Visible). Сервер ничего не крутит.
- **Проверка**: `luau-compile` всех 4 файлов — ок. 1 Play: клоны Celestial (Anchored) и Seraph (WeldConstraint, как на персонаже) в workspace — Anim1/Anim2 двигаются, Neon/Neon2 перекрашиваются, Weld подменён, ошибок скриптов нет (только шум ассетов/DataStore Studio). Через реальную выдачу и надевание доски не прогонял.
