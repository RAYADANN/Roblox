# Кодер — этап 2б: экономика после пересмотра (contracts §13)

## Что сделано
1. **Кейсы в заходе убраны**: кейс по месту остановки, гарантия (pity), золотой кейс, кейсы в тоннеле. Удалены `server/run/TunnelCases`, `client/flight/TunnelCaseClient`, события `TunnelCasePickup/TunnelCaseResult`, папка `Workspace.TunnelCases` больше не создаётся, `ReplicatedStorage.RuntimeAssets` (нужен был только тоннелю) — тоже. Зелье удачи за заход оставил (влияет на шансы купленных кейсов) — [вопрос Даниилу: оставить?].
2. **Касса и доход убраны**: `IncomeService`, `CashTick/CashCollected`, офлайн-доход, геймпасс «Автосбор», `Balance.RarityIncomePerSec`, `Mutations.IncomeMult`. **Миграция сохранений v1 → v2** (`PlayerData.migrate`): монеты кассы → на баланс; поля cashRegister/lastSeen/autoCollect/runsWithoutCase удаляются; старые кейсы зон → уровни (зона 1 → Common, 2 → Rare, 3 → Epic, 4 → Legendary, 5+ → Mythic; золотой — на уровень выше) — в местах, очереди и инвентаре кейсов. Проверено вызовом migrate на данных v1: касса 555.7 + 100 → 655 монет, кейс зоны 2 золотой → Epic.
3. **Магазин кейсов за монеты**: уровни Common/Rare/Epic/Legendary/Mythic в `Balance.Cases` (цена, распаковка, цена ускорения за минуту, шансы редкости) [Предложение]:

   | Уровень | Цена | Распаковка | Ускорение/мин | Common | Rare | Epic | Legendary | Mythic | Secret |
   |---|---|---|---|---|---|---|---|---|---|
   | Common | 500 | 1 мин | 20 | 75 % | 22 % | 3 % | — | — | — |
   | Rare | 2 500 | 3 мин | 40 | 35 % | 50 % | 13 % | 2 % | — | — |
   | Epic | 10 000 | 10 мин | 80 | 10 % | 30 % | 48 % | 10 % | 2 % | — |
   | Legendary | 40 000 | 20 мин | 160 | — | 15 % | 35 % | 40 % | 9 % | 1 % |
   | Mythic | 150 000 | 45 мин | 320 | — | — | 20 % | 40 % | 35 % | 5 % |
   | Robux | R$ 199 (заглушка) | 1 мин | 20 | — | — | — | — | 85 % | 15 % |

   Заход тележкой даёт ~250–700 монет, т.е. Common-кейс ≈ 1 заход. Покупка: ProximityPrompt «Купить» на `Hub.CaseShop.Pedestal_<Tier>` (держать 0.3 с, текст «Кейс «Эпический» — 10000 монет») и `ClientActions.buyCase(tier)`. Купленный кейс → свободное место / очередь / инвентарь кейсов, таймер в мастерской по уровню. На подставках — витринные модели `Case_<Tier>` (Workspace.ShopDisplay, моя рабочая папка). Модели кейсов в гараже и на витрине — `ServerStorage.Cases.Case_<Tier>` (3D), запасной — Case_Common/Case_Zone1. Перекраска «золотого кейса» удалена целиком (неон Mythic/Robux не трогается).
4. **Case_Robux**: только Mythic/Secret + гарантированная мутация (Gold 60 / Neon 30 / Rainbow 10). Покупки нет: `buyCase("Robux")` и RobuxPedestal отвечают Notice `notice.robux_unavailable`; выдать в Studio — `DbgAction(player, "grantRobuxCase")`.
5. **Еженедельный магазин**: 3 машины редкости Mythic/Secret с мутацией (`ShopLogic.weeklyOffers`, детерминированный генератор от номера недели UTC, смена в понедельник 00:00 UTC, одинаково на всех серверах и на клиенте). Пары «машина+мутация» в неделе не повторяются. Модели машин с мутацией стоят на `Hub.WeeklyShop.Pedestal_W1..W3`, prompt «Купить» → «недоступно». `ClientActions.buyWeekly(index)` — то же. Studio: `DbgAction(player, "grantWeekly", index)`. Цены R$ 399/799 — заглушка. В прототипе всего 2 машины Mythic/Secret (JetCouch, SecretProto), поэтому одна машина повторяется с разной мутацией.
6. **Продажа машины**: цена = `Sell.RarityPrice` (100/600/2500/10000/40000/120000) × мутация (1/1.5/2/3) × (1 + 0.25 × (уровень−1)) [Предложение]. `ClientActions.sellVehicle(uid)`. Нельзя продать последнюю машину (`notice.cant_sell_last`) и выбранную для захода (`notice.cant_sell_selected`); в заходе действия экономики не принимаются. Место освобождается, кейс из очереди встаёт на него.
7. **State для UI** (ClientStore):
   - `caseShop: { {tier, tierIndex, price, robuxPrice?, unpackSeconds, odds, guaranteedMutation} }` — порядок витрины, Robux последним;
   - `weeklyShop: { week, endsAt (unix UTC), offers: { {index, vehicleId, displayName, displayNameEn, rarity, mutation, robuxPrice} } }`;
   - `vehicles[i].sellPrice`; слоты-кейсы и `caseInventory` получили `tier`; `caseOdds` теперь по `tierIndex` (1..6 = Common…Mythic, Robux).
   - **Устаревшие поля оставлены с нейтральными значениями, чтобы текущий UI не упал**: `cashRegister = 0`, `autoCollect = false`, `cashCollected = nil`, `incomePerSec = 0`, `result.caseZone = nil / caseFromTunnel = false / golden = false`, у кейсов `zoneIndex = tierIndex`, `golden = false`; `ClientActions.collectCash()` ничего не делает; `CaseLogic.adjustedOdds` со старой сигнатурой оставлен для `ui/data/CaseOdds`. Уберу после перехода UI.

## Контракт — [Предложение] (в коде, net.zap перегенерирован)
- `type CaseTier = enum { Common, Rare, Epic, Legendary, Mythic, Robux }`.
- `SlotContent`: `zoneIndex`, `golden` → `tier: CaseTier?`; `caseId = "Case_<Tier>"`.
- `StateSync`: убраны `cashRegister`, `autoCollect`; `caseInventory: { tier }[]`. `OwnedVehicle`: `incomePerSec` → `sellPrice`.
- `RunResult`: убраны `caseZone`, `caseFromTunnel`, `golden`.
- Новые события клиент → сервер: `BuyCase(CaseTier)`, `SellVehicle(uid)`, `BuyWeekly(u8)`; дублируются в `EconomyAction` (`buyCase` с uid = уровень, `sellVehicle`). Убраны `CashTick`, `CashCollected`, `TunnelCasePickup`, `TunnelCaseResult`, действие `collect`.
- Атрибуты кейса в гараже: `Tier` вместо `ZoneIndex`/`Golden`.
- Новые ключи Notice (UI добавить строки): `notice.case_bought` (success), `notice.vehicle_sold` (value = монеты), `notice.cant_sell_last`, `notice.cant_sell_selected`, `notice.no_vehicle`.

## Для UI-агента
Окно магазина кейсов по `caseShop` + `buyCase`, недельный магазин по `weeklyShop` (+ таймер до `endsAt`), кнопка «Продать» по `sellPrice` + `sellVehicle`, строки новых Notice; убрать кассу (HubHud/Garage/GarageSigns — `CashRegister` в гаражах больше нет), доход машин, «кейс за заход» в итогах, золотые кейсы; карточка кейса — по `tier`. Подсказки смещения в полёте (`flight_shift_*`) тоже убрать (2а).

## Проверка в Play (Studio)
Через DbgHooks и prompt (InputHoldBegin на клиенте): без монет покупка не проходит; +10000 → Common (−500) и Rare (−2500) встали на места 2–3 в мастерские; `buyCase("Robux")` — «недоступно», монеты не списаны; grantRobuxCase → открыт → JetCouch Mythic **Gold**; продажа выбранной — отказ, продажа JetCouch Gold → +60000 (40000 × 1.5); grantWeekly 1 → SecretProto Rainbow; prompt на Pedestal_Legendary → −40000, кейс Legendary в слоте 6; витрина: 6 кейсов + 3 недельные машины (неделя 2964). Заход после изменений: итог приходит (глубина 404, Perfect, кости +15, машина +40), ошибок в консоли нет. Скриншоты `img/coder-stage2b/` (shop.jpg, pedestals.jpg — витрина; workshop.jpg — Mythic-кейс на подъёмнике мастерской с таймером). Подсказку ProximityPrompt скриншот не показывает, но в PlayerGui.ProximityPrompts она есть («Купить / Кейс «Легендарный» — 40000 монет»).
Проверки: lune 57/57 (новые тесты Shop: неделя с понедельника UTC, детерминированность и смена набора, правила продажи; CaseLogic: шансы по уровням, Robux-кейс, миграция зон), selene 0 ошибок, luau-lsp 0 ошибок (включая src/client/ui), rojo build ок.

## Вопросы Даниилу
1. Цены кейсов, шансы, цены продажи — [Предложение], нужны его числа.
2. Зелье удачи за заход оставить (сейчас 1 %, ×2 к Legendary+ в купленных кейсах 10 мин) или убрать вместе с кейсами?
3. Продажа «выбранной» машины запрещена — или разрешить, автоматически выбрав другую?

## Дополнение (решения Даниила, 28.10)
- **Меню машины в гараже**: у своей машины на месте гаража — локальный ProximityPrompt «Машина» (виден только владельцу, E / ButtonX, 9 studs; модуль `client/state/VehiclePrompts`). Нажал → `state.nearVehicle = uid`; UI показывает две кнопки: «Улучшить» → `ClientActions.upgradeVehicle(uid)`, «Продать» → `ClientActions.sellVehicle(uid)` (цена — `vehicles[i].sellPrice`, стоимость улучшения — `upgradeCost`). Закрыть — `ClientActions.closeVehicleMenu()`; само закрывается, когда игрок отошёл (prompt скрылся), машина продана/убрана или начался заход. Проверено в Play: prompt на Slot_1, нажатие → nearVehicle = v1, отошёл на 40 studs → nil. Запрет продажи выбранной/последней оставлен.
- **Контракт [Предложение]**: `State.nearVehicle: string?`, `ClientActions.closeVehicleMenu()`.
- Детали машины: множители редкости 1 / 1.5 / 2 / 3 / 4 / 6 внесены.
- Зелье удачи не трогал. Переключение Lighting по зоне тела — учту, когда строитель опишет значения.

## Чистка устаревшего (UI перешёл на новые поля), 28.10
Удалено из state/действий: `cashRegister`, `cashCollected`, `autoCollect`, `vehicles[i].incomePerSec`, `result.caseZone/caseFromTunnel/golden`, `zoneIndex/golden` у слотов-кейсов и в `caseInventory` (там теперь только `tier`), `caseOdds` (шансы — в `caseShop[i].odds`), `ClientActions.collectCash`, `CaseLogic.adjustedOdds` (старая сигнатура; осталась `oddsWithLuck`). `zoneUnlocked.reward.caseZone` не трогал (это окно «Открыта зона», всегда nil).
Отказы сервера теперь `notice.kind = "error"`: not_enough_coins, no_free_slot, all_slots_open, max_level, case_unpacking, robux_unavailable, cant_sell_last, cant_sell_selected, no_vehicle. `case_to_queue/case_to_inventory` — "warn", `case_bought/vehicle_sold` — "success".
Проверка: lune 57/57, selene 0 ошибок, luau-lsp 0 ошибок по всему src (вместе с UI), rojo build ок. Play: покупка без монет — отказ, продажа последней — отказ, Rare-кейс куплен и открыт, заход прошёл до итога, ошибок скриптов нет.
Замечено один раз: в первом заходе сразу после старта Play сервер пересчитал тайминг клиента 0.747 → 1.0 (Perfect → Miss) — похоже, `DriveBegin` пришёл с задержкой на подлагивании Studio; в серии из 32+ заходов не повторялось. Если тестер увидит Miss при попадании в зелёное — это оно, разберу отдельно.
