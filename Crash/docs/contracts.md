# Контракты между агентами — «Падение к ядру», этап 1 (серый прототип)

Владелец документа: лид. Менять контракт может только лид (после согласования с Даниилом, если это дизайн).
Источник правды по игре: `docs/GDD.md`. Здесь — только технические договорённости, чтобы агенты не мешали друг другу.

## 0. Стадия
Сейчас СТАДИЯ ПРОТОТИПА: серый UI и серые модели-заглушки разрешены. Финальное качество не делаем, пока Даниил не скажет «выходим из прототипа».
Рэгдолл — исключение: он должен ощущаться как в финале.

## 1. Кто чем владеет (трогать чужое запрещено)

| Агент | Владеет | Как работает |
|---|---|---|
| Строитель | `Workspace.Map` (всё внутри) | напрямую в Studio через MCP |
| 3D-агент | `ServerStorage.Vehicles`, `ServerStorage.Cases` | напрямую в Studio через MCP (прототип: модели из деталей Studio, Blender — для финала) |
| Кодер | `src/**` кроме `src/client/ui/**`; `net.zap`, `tests/`, `default.project.json`, `wally.toml`, `rokit.toml`, конфиги | файлы в `C:\Projects\Roblox\Crash`, в Studio попадают через Rojo |
| UI-агент | `src/client/ui/**` | файлы, через Rojo |
| Тестер, критик | ничего не правят | читают, играют, пишут отчёты в `docs/reports/` |

Нужна правка в чужой зоне → запишите запрос в свой отчёт, лид передаст.

## 2. Карта (`Workspace.Map`) — строитель

Ось: игроки стартуют на вершине, полосы разгона направлены по **−Z**, обрыв и тоннель уходят вниз и по −Z. Ед. изм. — studs. Персонаж ~5 studs ростом.

```
Workspace.Map
  Hub (Model)                     — площадка на вершине, декор-блокаут
  Garages (Folder)
    Garage_1 … Garage_8 (Model)   — атрибут GarageIndex:number
      Slots (Folder)
        Slot_1 … Slot_12 (Part)   — атрибут SlotIndex:number; место под машину/кейс, верх детали = пол места, LookVector = куда смотрит машина
      CashRegister (Part)          — касса, у входа
      Showcase (Part)              — подиум витрины у входа
      SignAnchor (Part)            — место под табличку с ником (SurfaceGui сделает UI-агент)
      Spawn (Part)                 — где появляется хозяин
  LaunchLanes (Folder)
    Lane_1 … Lane_4 (Model)       — атрибут LaneIndex:number
      StartPad (Part)              — зона/кнопка старта (кодер повесит ProximityPrompt)
      VehicleSpawn (Part)          — где ставится машина; LookVector = направление разгона
      Track (Part)                 — прямая полоса разгона, длина 160 studs
      TimingStart (Part, CanCollide=false, Transparency=1) — где появляется полоска тайминга
      Barrier (Part, тег LaunchBarrier) — барьер у края обрыва
      LaunchPoint (Part, CanCollide=false, Transparency=1) — точка вылета игрока, LookVector = направление вылета (вперёд и ~25° вниз)
  CliffEdge (Part, CanCollide=false, Transparency=1) — ноль глубины: depth = CliffEdge.Position.Y − bodyY
  Tunnel (Folder)
    Zone_1 (Model)  атрибуты: ZoneIndex=1, ZoneName="Свалка", TopDepth:number, BottomDepth:number
      Geometry (Folder)   — стены/пол/потолок тоннеля
      Obstacles (Folder)  — препятствия с тегами (ниже)
      CaseSpots (Folder)  — Part'ы (CanCollide=false, Transparency=1) с тегом TunnelCaseSpot — возможные места парящих кейсов
      Gate (Part)         — ворота на нижней границе зоны (CanCollide=false), атрибут ZoneIndex
    Zone_2 (Model)  то же, ZoneName="Старая шахта"
    Bottom (Part, тег StopCatch) — финальная ловушка внизу зоны 2 (в прототипе тоннель заканчивается тут)
```

Тоннель: идёт по диагонали (~45° от горизонтали, решение Даниила), ОТКРЫТ сверху (без потолка — желоб со стенами по бокам), ширина 40–50 studs. Гаражи с крышей. Прототип: зона 1 ≈ 250 studs глубины, зона 2 ≈ 300 studs глубины (в атрибутах TopDepth/BottomDepth, баланс потом).

### Теги препятствий (CollectionService) и атрибуты
| Тег | Тип по GDD | Атрибуты (числа) | Что делает (реализует кодер) |
|---|---|---|---|
| `Bouncer` | помощник: батут/покрышка/гриб | `BounceForce` (studs/s, по умолчанию 90) | отбрасывает тело по нормали |
| `Booster` | помощник: вентилятор/трамплин/вагонетка | `BoostSpeed` (по умолч. 40) | добавляет скорость вдоль LookVector детали |
| `Brake` | тормоз: сетка/сугроб/вода/балка-тормоз | `Damping` (0..1, по умолч. 0.6) | гасит скорость |
| `Breakable` | ломаемое: коробка/балка/кристалл | `ComboPoints` (по умолч. 3), `EnergyLoss` (0..1, по умолч. 0.15) | ломается при ударе, даёт комбо |
| `StopSurface` | уступ/сетка, где удобно застрять | — | подсказка для остановки (детали проработаны) |
| `StopCatch` | ловушка (вода, сетка, дно) | — | заход сразу завершается |
| `LaunchBarrier` | барьер у обрыва | — | машина разбивается об него |
| `TunnelCaseSpot` | точка парящего кейса | `ZoneIndex` | кодер спавнит кейс в части точек |

Всё без тегов в `Geometry` = стены (обычный удар, гасит энергию).
Требования: все детали Anchored; коллизия простая (без мелких деталей с коллизией); декор без коллизии (`CanCollide=false`, `CanQuery=false`, `CanTouch=false`).

## 3. Машины (`ServerStorage.Vehicles`) — 3D-агент

Каждая машина — `Model` с именем = VehicleId:
- атрибуты: `VehicleId:string`, `DisplayName:string` (рус.), `Rarity:string` (`Common|Rare|Epic|Legendary|Mythic|Secret`)
- `PrimaryPart` = деталь `Body`
- деталь `RiderPoint` (CanCollide=false, Transparency=1): верх = где сидит игрок, LookVector = вперёд
- детали `Debris_*` — отлетают при ударе о барьер (3–8 штук, у редких больше)
- всё приварено к Body (WeldConstraint), Anchored=false, Massless у мелочи; модель смотрит вперёд по своему LookVector Body
- габарит в пределах 7×6×12 studs на уровне 1 (кодер масштабирует при прокачке до ×1.5)

Набор прототипа (VehicleId → DisplayName, Rarity):
`ShoppingCart` Тележка из супермаркета Common · `Scooter` Самокат Rare · `Buggy` Багги Epic · `RaceCar` Гоночный болид Legendary · `JetCouch` Реактивный диван Mythic · `SecretProto` ??? Secret

Скорости/доход НЕ в модели — их задаёт кодер в конфиге баланса.

## 4. Кейсы (`ServerStorage.Cases`) — 3D-агент
`Case_Zone1`, `Case_Zone2` — Model, PrimaryPart `Body`, атрибут `ZoneIndex`, габарит ~3×3×3. Золотой вариант кодер делает перекраской (не отдельная модель).

## 5. Состояние для UI — кодер ↔ UI-агент

Кодер предоставляет модуль `src/client/state/ClientStore.luau` (ReplicatedStorage → клиент) и модуль действий `src/client/state/ClientActions.luau`. UI-агент **читает только их**, сеть напрямую не трогает. Пока кодер не готов — UI-агент работает на моке `src/client/ui/mock/MockStore.luau` с тем же интерфейсом.

```lua
-- ClientStore: подписка на изменения
ClientStore.get(): State
ClientStore.subscribe(fn: (State) -> ()): () -> ()   -- возвращает отписку

type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret"
type Mutation = "None" | "Gold" | "Neon" | "Rainbow"
type OwnedVehicle = { uid: string, vehicleId: string, displayName: string, rarity: Rarity,
                      mutation: Mutation, level: number, maxLevel: number, speed: number,
                      incomePerSec: number, upgradeCost: number? }
type SlotContent = { kind: "Empty" } | { kind: "Vehicle", uid: string }
                 | { kind: "Case", caseId: string, zoneIndex: number, golden: boolean,
                     readyAt: number, speedUpCost: number }
type State = {
  phase: "Hub" | "Riding" | "Timing" | "Flying" | "Stopped" | "Results",
  coins: number,
  cashRegister: number,                  -- накоплено в кассе
  slots: { SlotContent },                -- общие места гаража
  slotPrice: number,                     -- цена следующего места
  caseQueue: number,                     -- кейсов в очереди (гараж полон)
  vehicles: { OwnedVehicle },
  selectedUid: string?,
  bestDepth: number,
  ragdollMode: "Soft" | "Real",          -- переключатель для Даниила
  timing: { visible: boolean, pos: number, greenFrom: number, greenTo: number,
            yellowFrom: number, yellowTo: number }?,   -- 0..1
  flight: { depth: number, combo: number, comboMult: number, zoneIndex: number,
            firstRun: boolean }?,
  result: { depth: number, isRecord: boolean, bestCombo: number, bones: number,
            coins: number, caseZone: number?, caseFromTunnel: boolean,
            golden: boolean, luckPotion: boolean }?,
  lastOpened: { uid: string }?,          -- машина, только что выпавшая из кейса
  zoneUnlocked: { zoneIndex: number, zoneName: string }?,
}

-- ClientActions
ClientActions.pressTiming()
ClientActions.skipCamera()
ClientActions.closeResults()
ClientActions.selectVehicle(uid)
ClientActions.upgradeVehicle(uid)
ClientActions.collectCash()
ClientActions.openCase(slotIndex)
ClientActions.speedUpCase(slotIndex)
ClientActions.buySlot()
ClientActions.setRagdollMode(mode)
```
Старт захода — ProximityPrompt на StartPad (кодер), не UI.
Изменение этого интерфейса — только через лида.

## 6. Отчёты
Каждый агент кладёт отчёт в `docs/reports/<агент>-<задача>.md`: что сделано, ссылки на разделы GDD, скриншоты (описания путей), что не получилось, открытые вопросы к Даниилу.

## 7. Дополнения после каркаса кодера (утверждено лидом)
- `Workspace.Runs` — рабочая папка кодера: машины и объекты во время захода. Строитель и 3D-агент туда не пишут.
- `Workspace.StreamingEnabled = false` на время прототипа (выставляется через `default.project.json`).
- Точка входа UI: `src/client/ui/init.luau` возвращает `{ start = function(store, actions) }`; клиентский boot вызывает её. UI использует только `ClientStore.get/subscribe` и `ClientActions.*`. `ClientStore.set` и `ClientStore.NONE` — внутренние, UI их не вызывает. `flight.depth`/`result.depth` уже в метрах и округлены. `timing.pos` меняется каждый кадр.
- Атрибут игрока `GarageIndex:number` — номер его гаража (ставит кодер).
- Feedback id для VFX и звука (вызываются через `Feedback.play(id, strength)` кодера): `launch_impact` (сила = редкость), `timing_perfect`, `timing_good`, `body_hit_light`, `body_hit_heavy` (сила = удар), `bone_break` (сила = кости), `bounce`, `boost`, `brake`, `break`, `stop_catch`, `stop`.

## 8. Дополнения по запросу UI-агента (утверждено лидом)
В `State` (ClientStore) кодер добавляет:
- `zoneUnlocked.reward: { coins: number?, caseZone: number? }?`
- `runsCompleted: number` — число завершённых заходов (для обучения вместо bestDepth == 0)
- `timingResult: ("Perfect" | "Good" | "Miss")?` — результат последнего тайминга
- `caseOdds: { [zoneIndex]: { [Rarity]: number } }` — шансы кейсов из Balance (UI показывает их, а не свою копию)
- `readyAt` кейса — время в `workspace:GetServerTimeNow()`.
Строитель: атрибут `ZoneNameEn:string` у Zone_N (Zone_1 "Junkyard", Zone_2 "Old Mine").

## 9. Дополнения после этапа 1б кодера (утверждено лидом)
- State: `maxSlots`, `luckUntil`, `unlockedZones`, `notice`, `cashCollected`, `lastOpened.slot`.
- ClientActions: `skipCaseRobux(slotIndex)` (в прототипе отвечает «пока недоступен»), `storeVehicle(uid)`, `placeVehicle(uid, slotIndex)`.
- Рабочие папки кодера: `Workspace.GarageContent` (модели на местах, атрибуты для UI, в т.ч. `ReadyAt`), `Workspace.LocalTunnelCases` (клиент), `ReplicatedStorage.RuntimeAssets`.
- Feedback id: `case_pickup`, `case_open`, `cash_collect`, `zone_unlock`.
Подробности — `docs/reports/coder-stage1b.md` §3.

## 10. Дополнения после этапа 1в кодера (утверждено лидом)
- ClientActions: `ackZoneUnlocked()` (UI вызывает после показа окна «Открыта зона»), `placeCase(index)` (поставить кейс из инвентаря на свободное место; таймер стартует тогда).
- State: `notice = { id, kind, key, value? }` — ключ локализации вместо текста (список ключей `notice.*` — coder-stage1c.md); `caseInventory` (кейсы, не поместившиеся в гараж и очередь); `autoCollect: boolean` (геймпасс автосбора кассы); `displayNameEn` у машин; `zoneUnlocked.zoneNameEn`.
- Кейсы в тоннеле — общие объекты мира в `Workspace.TunnelCases` (зона кодера); поле `tunnelCases` из старта захода удалено.
- Полоска тайминга показывается только когда `timing` не пустой (появляется за ~1,25 с до барьера).

## 11. Мастерская для кейса (решение Даниила: вариант 3 «Мини-мастерская»)
- Строитель делает шаблон `ServerStorage.GarageProps.CaseWorkshop` (Model, зона строителя): ограждение, верстак, инструменты, ножничный подъёмник, тёплая лампа. Деталь `Lift` (PrimaryPart) — верх = где стоит кейс; `Attachment` `TimerAnchor` — место таймера (BillboardGui UI-агента); деталь `Footprint` (невидимая, CanCollide=false) = габарит места, по ней кодер выравнивает шаблон по Slot. Всё Anchored, мелочь без коллизии.
- Кодер: пока на месте кейс, ставит клон CaseWorkshop на CFrame места и кейс на `Lift`; после открытия кейса мастерская убирается, на месте появляется машина.
- Боковые места гаража смотрят к центру двора (решение Даниила), задний ряд — ко входу.

## 12. ПЕРЕСМОТР ЯДРА (решение Даниила, 28.10, референс — Roblox «Break Your Bones»). Заменяет противоречащие пункты выше.
- **Барьера у обрыва нет.** Машина с игроком на крыше разгоняется по полосе и съезжает с обрыва в тоннель. При въезде в тоннель (зона `Workspace.Map.Tunnel.SeparationZone`, Part без коллизии, CanTouch=true — делает строитель на входе в желоб) игрок и машина разделяются и падают дальше отдельно. `LaunchBarrier` больше не используется (строитель удаляет барьеры).
- **Тайминг остаётся** (бонус к скорости на краю обрыва, полоска появляется за ~1,25 с до края). **Смещения в полёте нет.**
- **Пол тоннеля скользкий**, тело и машина скользят и кувыркаются, а не тормозят. **Препятствия мягкие**: отклоняют и подбрасывают, но почти не гасят скорость (купола, клинья, отбойники, шипы). **Батут подбрасывает вверх**, сохраняя скорость вдоль склона. **Ускоритель/трамплин (стрелки)** разгоняет.
- **Где останавливается тело:** профиль желоба становится положе с глубиной (строитель) → быстрое тело уезжает дальше. В конце зоны 2 — финиш `StopCatch`. Застрял надолго — заход завершается.
- **Деньги = кости + машина.** Каждый сильный удар тела ломает кость (тип: Skull, Ribs, Arm, Leg, Spine… — список в Balance), за кость — деньги (всплывающая цифра у тела). Каждая отлетевшая деталь машины (Debris_*, отрываются от ударов о препятствия в тоннеле) — тоже деньги. Редкая машина — больше деталей и денег.
- **Новый игрок начинает с тележкой.**
- Теги препятствий по-прежнему `Bouncer`, `Booster`, `Breakable`, `StopCatch`; новый тег `Bumper` (мягкий купол/отбойник: отклоняет, ломает кости, скорость почти не теряется); тег `Brake` больше не ставится. Атрибуты числами, как раньше (`BounceForce`, `BoostSpeed`, `BumperForce`).
- Экономика кейсов меняется — см. GDD «Пересмотр ядра»; детали магазина кейсов будут отдельной задачей.

## 13. Кейсы и гараж после пересмотра (решения Даниила, 28.10)
- Кейсы в заходе НЕ выпадают (ни по глубине, ни в тоннеле). `TunnelCaseSpot`, `Workspace.TunnelCases`, гарантия, золотой кейс по заходу — убираются.
- Кейсы ПОКУПАЮТСЯ в магазине кейсов в хабе за монеты. Уровни кейсов по редкости [Предложение лида]: `Case_Common`, `Case_Rare`, `Case_Epic`, `Case_Legendary`, `Case_Mythic` — в каждом гача машин со смещением шансов к своей редкости (таблица в Balance). Robux: `Case_Robux` — гарантированно максимальная редкость (Mythic/Secret) + гарантированная мутация, машина случайная.
- Купленный кейс ставится в гараж на общее место и распаковывается по таймеру в мастерской (как сейчас, §11). Очередь/инвентарь кейсов — как сейчас.
- Машины в гараже НЕ приносят пассивный доход: касса, офлайн-доход и геймпасс «Автосбор» убираются. Машину можно ПРОДАТЬ за монеты (цена по редкости × мутация × уровень, в Balance).
- Еженедельный магазин за Robux: 3 машины максимальной редкости с мутацией, набор меняется раз в неделю (детерминированно по номеру недели UTC, одинаково для всех серверов). В прототипе — без реальной покупки, заглушка.
- Деньги за кости растут с глубиной: множитель по зоне / глубине удара (Balance).
- Модели кейсов: 3D-агент делает `ServerStorage.Cases.Case_<Tier>` по контракту §4 (атрибут `Tier` вместо `ZoneIndex`). Старые Case_Zone1/2 удаляются после перехода кода.
- Магазин в хабе: строитель делает `Workspace.Map.Hub.CaseShop` (Model) с подставками `Pedestal_<Tier>` (Part, верх = где стоит витринный кейс, атрибут Tier) и `RobuxPedestal`, плюс `WeeklyShop` с `Pedestal_W1..W3`. Покупка — ProximityPrompt (кодер) + окно магазина (UI).

## 14. Интерфейсы после 2а/2б (утверждено лидом; подробности — coder-stage2a.md, coder-stage2b.md)
- События: `Separate`, `BoneBroken`, `CarPartBroken`, `BuyCase`, `SellVehicle`, `BuyWeekly`.
- Итог захода: `boneCoins`, `carCoins`, `boneList`, `carParts`, `coins` = общая сумма.
- State: `breakEvents` (поток для всплывающих сумм у тела), `caseShop`, `weeklyShop`, `caseOdds` по индексу уровня 1..6; у слотов `tier` вместо `zoneIndex/golden`; у машин `sellPrice` вместо `incomePerSec`.
- ClientActions: `buyCase(tier)`, `sellVehicle(uid)`, `buyWeekly(index)`.
- Feedback: `separation`, `bumper`, `bone_break`, `car_part`.
- Notice: `notice.case_bought`, `notice.vehicle_sold`, `notice.cant_sell_last`, `notice.cant_sell_selected`, `notice.no_vehicle`.
- Устаревшие поля (касса, доход, кейс за заход, `zoneIndex`, `collectCash`) временно оставлены нейтральными; удаляются после перехода UI.

## 15. Меню машины в гараже (решение Даниила)
- State: `nearVehicle: string?` — uid машины, у которой игрок нажал ProximityPrompt «Машина» (видит только владелец, E, 9 studs). ClientActions: `closeVehicleMenu()`. UI показывает «Улучшить» (upgradeVehicle) и «Продать» (sellVehicle). Меню закрывается само при отходе, продаже, старте захода.
- Balance.CarParts.RarityMult = 1 / 1.5 / 2 / 3 / 4 / 6 (решение Даниила).

## 16. Решения Даниила 31.10 + новые агенты
- **Всё в игре — на английском.** Никакого русского текста ни на карте (таблички, ворота, вывески, атрибуты ZoneName), ни в UI. ZoneName = английское название (Junkyard, Forest, Old Mine, Ice Caves, Crystal Caves, Lost City, Magma, Core). UI — только английский (русскую таблицу не показывать, язык не переключается).
- **Studio id сменился:** `a7235fd8-ebaf-4dbc-9d49-1818c3e74cd6` (плейс Crash).
- **Сочность, пункты 1–5:** замедление времени на сильных ударах (кодер), эффекты ударов/разрушения (VFX-агент), звук и музыка (звуковой агент), камера — тряска/FOV (кодер), комбо и «CRIT!» (кодер — логика и state, UI — показ).
- **Зоны владения новых агентов:**
  - VFX-агент: `src/client/vfx/**` + `ReplicatedStorage.VFX` (эмиттеры, текстуры). Вызывается кодом кодера через `Feedback.play(id, data)` — кодер добавляет вызов `Vfx.play(id, data)` и больше ничего в VFX не трогает.
  - Звуковой агент: `src/client/audio/**` + `SoundService.Game` (Sound-объекты, группы). Вызов — `Audio.play(id, data)` из того же `Feedback.play`. Звуки — только из Roblox Creator Store (бесплатные, без брендов) или загруженные Даниилом.
  - Общий список Feedback id — §7, §14 + новые от кодера (`slowmo_start`, `combo_step`, `crit`).
- **Порядок строителя:** английские таблички → больше препятствий в Шахте → лобби (хаб) и гаражи → зона 4.
- **3D-агент:** после лобби — весь транспорт, тщательно, каждая машина.

## 18. Экономия токенов (решение Даниила 31.10) — для лида и всех агентов
- Новая большая задача — новый агент с коротким брифом и ссылками на отчёты/контракт, а не продолжение старого агента с огромным контекстом.
- Простые роли (звуковой агент, тестер, правки текста/атрибутов) — на более дешёвой модели (Sonnet). Кодер и строитель — на сильной.
- Скриншоты — только итоговые 2–3 кадра на задачу. Серии заходов — 1–2 захода на машину.
- Агенты читают из документов только нужные разделы, не перечитывают GDD и чужие отчёты целиком без нужды.
- Мелкие правки (атрибуты, тексты, контракт) лид делает сам.

## §19. Lobby style decisions (Daniil, 31.10)
- Master style reference: Steal A Pet And Ride It! (docs/references.md, section MASTER STYLE).
- All 8 garages identical: variant B "Retro Auto Shop" (cream brick, brick pillars, yellow roll-up door with hazard-stripe frame, teal awnings), same colours for all. No 3D "GARAGE" letters.
- Above each garage: BillboardGui with the owner's avatar headshot icon + player name. Builder places the anchor part `SignAnchor` above the door; the BillboardGui is created by code/UI (coder fills it on garage assignment, UI styles it per master style).
- CaseShop stall stays as built in stage 1 (red/white awning, 3D CASES letters).
- Lighting: bright daytime with Terrain.Clouds for the lobby (replaces golden hour). Golden-hour backup values were kept as attributes during stage 1.

## §20. Vehicle style decisions (Daniil, 31.10)
- The 3 Monster Truck models in Workspace._VehicleStyleVariants (A orange voxel, B red premium toy, C purple dragon) are APPROVED and all three are kept as separate vehicles. Daniil: they are one style — this is the vehicle style for the whole roster (chunky toy proportions, voxel/bevelled detail, Neon accents, concept per vehicle).
- Each case must contain SEVERAL possible vehicles (collection). Roster to be expanded accordingly; all new vehicles in the same style.
- Next: VFX agent makes mutation effects Gold / Neon / Rainbow (GDD 6.3) shown on these 3 trucks.
- (31.10) Mutation LABELS (GOLD/NEON/RAINBOW BillboardGui text style) APPROVED — use them in the game. Mutation RECOLORS approved. Mutation particle VFX rejected as too weak: VFX must be a beautiful standalone element with lots of detail; model + VFX together = WOW. Rework assigned.

## §21. Case lineup (Daniil, 31.10) — 7 UNIQUE cases, each its own design (no recolours of one model)
1 Junk Crate — Common, 500 | 2 Toolbox — Uncommon, 1,200 (confirmed; rebalance later) | 3 Garage Vault — Rare, 2,500 (row B Legendary model as base) | 4 Nitro Engine — Epic, 10,000 (row C Legendary model as base) | 5 Crystal Core — Legendary, 40,000 (concept HOIST (A2b), gem +15%) | 6 Dragon Egg — Mythic, 150,000 | 7 Golden Trophy — Robux.
Lineup and names approved. Each case will hold several unique vehicles (roster to be updated for 7 cases).

## §22. Vehicle roster v2 (31.10) — 5 unique vehicles per case (Robux case 3), same style as the approved Monster Trucks
Junk Crate (Common): Shopping Cart, Lawn Mower, Office Chair Racer, Bathtub on Wheels, Trash Bin Kart
Toolbox (Uncommon): Go-Kart, Pizza Scooter, Golf Cart, Forklift, Mini Tractor
Garage Vault (Rare): Old Taxi, Ice Cream Truck, School Minibus, Tow Truck, Police Cruiser
Nitro Engine (Epic): Dune Buggy, Hot Rod, Rally Car, Fire Truck, Drag Racer
Crystal Core (Legendary): Orange Crusher (=truck A), Big Red 07 (=truck B), Shark Car, Mini Tank, Bulldozer
Dragon Egg (Mythic): Dragon Truck (=truck C), Rocket Couch, UFO Hover, Kraken Car, Lava Golem
Golden Trophy (Robux): Ghost Hearse, Mech Walker, Golden Hypercar
Secret: 1 vehicle, later.
Build location: Workspace._VehicleRoster/<CaseName>/<VehicleName> (showcase rows). Integration into ServerStorage.Vehicles + config is a later coder task.
- (31.10) Roster decisions: oversized vehicles (Shark, Hypercar, Hearse, UFO, Kraken, Ice Cream Truck, Tow Truck, Drag Racer) stay as they are for now; garage slots adapt later. Golden Trophy vehicles label = "Exclusive" (Rarity="Exclusive"). Rework approved: the 3 Robux vehicles (more premium detail) + Shark Car front.
- (31.10) Daniil: at least 6 vehicles per case → roster 42. Additions (proposed by lead, building now): Junk Crate: Wheelbarrow Racer | Toolbox: Quad Bike | Garage Vault: Garbage Truck | Nitro Engine: Muscle Car | Crystal Core: Jet Car | Dragon Egg: Phoenix Bike | Golden Trophy: Diamond Limo, Royal Chariot, Neon Jet Bike.
- (31.10) Daniil: vehicles need VFX too (non-mutation, emphasize each model, scaled by rarity; like CaseFx).

## §23. Icon style (Daniil, 31.10) — per studio bible 2.4, fixed before generating the set
Style B "Roblox studs": icons built from Roblox plastic bricks with visible studs, matte-satin plastic, soft lighting, bright Roblox colors, thin dark outline, 3/4 view, transparent PNG. Anchor: assets/icons/icon_cases_styleB_studs.png. Prompt template: docs/ui-image-prompts.md. Generated via Daniil's ChatGPT desktop app (computer use). Glossy style A rejected ("not Roblox").
- (01.11) Daniil: regular vehicle VFX must be INDIVIDUAL per vehicle, emphasizing the model (no mutation-like ground emblems/pillars/rings/auras). Rework assigned (VehicleFx v2). Daniil asleep — lead decides autonomously overnight.
- (01.11) Roster now 42 vehicles (6 per case incl. Golden Trophy). Oversized: Diamond Limo 17 long, Royal Chariot 9 tall (allowed for now). 2-wheel Neon Jet Bike, 3-wheel Wheelbarrow/Phoenix/Pizza Scooter need coder physics check.
- (01.11) UI images: no public host for uploads → for approval mockups UI agent may render PNGs in Studio via EditableImage (local preview); final upload = Daniil Bulk Import (Asset Manager) or Open Cloud later.

## §24. CORE v3 — why buy a new vehicle (Daniil, 01.11). Overrides conflicting points of §12–§13 and GDD.
- **A. Vehicle unlocks depth.** One long chute through 6–8 zones down to the Core (goal of the game). Each zone pays more per bone/part and has its own obstacles. A weak vehicle physically cannot reach the next zone; a new vehicle = new zone, not +10%. More maps only later if the game takes off.
- **B. Passive income in the garage is BACK** (reverses §13 point "no passive income"). Vehicles on garage slots earn cash per second by rarity × mutation (× rebirth etc.). Collection by cash register or as decided in balance doc.
- **C. Vehicle character in the fall.** Stats beyond speed (mass, bounce, durability/parts); unique abilities for Epic and above (exact list → Daniil approval).
- **Duplicates:** nothing special — a duplicate is just another vehicle; it can be placed on a garage slot for extra income (or sold).
- **Balance:** must not be beaten quickly; every new vehicle must feel worth wanting. Pacing table + numbers in a balance doc, approved by Daniil.
- Next: lead rewrites GDD core (loop, zones, vehicle stats, income, cases, rebirth, Index bonus, upgrade cap) + balance proposal for approval.

## §25. Case opening (Daniil, 01.11) — docs/case-opening-variants.md
- Chosen: variant **B "Crash-test"**, plus two elements from A: neighbours see the opening in the world (light pillar + the case bursting on the owner's garage slot). **Fast Open** for Common/Uncommon.
- Rules from §2 of the variants doc apply: honest colour ladder (rarity tell), "UPGRADE!" beat when the drop is above the case tier, mutation as a separate 2nd beat, skip to reveal (first open of each case and first Legendary+ play in full).
- **Pity bar YES** (Steal A Pet style "LUCKY" bar: guaranteed higher rarity after N opens; N per case → balance doc).
- **"Rarest pull on the server" board YES.**
- **Server-wide announcement from Legendary and above** (+ Rainbow mutation).
- Coder: `CaseOpened` payload must carry vehicleId, rarity, caseTier, mutation, isNew, ownedCount, chanceOneIn; new event `RarePull` for announcements.

## §26. CORE v3 APPROVED (Daniil, 01.11) — docs/GDD-core-v3.md + docs/balance/balance-v3.md are now the source of truth for the core loop and numbers
- Daniil: "do everything per the agent's recommendations" → all [Предложение] in GDD-core-v3 / balance-v3 are APPROVED, including answers Q1–Q6:
  Q1 Exclusive (Robux) = gate rank 5, mutation does NOT raise it, income 40 $/s × mutation.
  Q2 Core reachable by all three paths: Rainbow Mythic; Gold/Neon Mythic + Rebirth 6; any Mythic + Rebirth 12.
  Q3 Garage share of money 35–60 % accepted (no income cut).
  Q4 Mutation in gates: Gold/Neon +1, Rainbow +2.
  Q5 New case prices 500 / 1,200 / 6,000 / 35,000 / 200,000 / 1,500,000; Crystal Core unlocks at Rebirth 1, Dragon Egg at Rebirth 3. (Replaces §21 prices.)
  Q6 LUCKY bar resets on any result better than the case tier; N = 8/12/15/20/25/20.
- **Zone order changed (lead's proposal, approved)** to alternate warm/cold: 1 Junkyard, 2 Forest, 3 Old Mine, **4 Crystal Caves, 5 Lost City, 6 Ice Caves**, 7 Magma, 8 Core. All numbers stay bound to the zone INDEX (depth band, gate rank, money multiplier); only the theme/name of zones 4–6 moved. Where GDD-core-v3 / balance-v3 name "Ice Caves" for index 4, read "Crystal Caves"; "Crystal Caves" index 5 → "Lost City"; "Lost City" index 6 → "Ice Caves". Rebirth.RequireZone = index 4 (now Crystal Caves).
- Abilities: the 24 proposals in GDD-core-v3 approved as a base; first to implement: Rocket Couch, Kraken Car, Fire Truck.

## §27. After coder core-v3 stage 1 (lead, 01.11) — details: docs/reports/coder-core-v3-stage1.md
**Builder (Workspace.Map):**
- `Map.Tunnel.Zone_N.RarityGate` for N = 2…8: Part (or tag `RarityGate`), CanCollide=false, CanTouch=true, attributes `GateRank` (= N), `GateLaunchSpeed`. A VOLUME covering the whole drop cross-section (not a thin plane). Visual gate (rarity-coloured, lock, "RARE+" style sign in English) around it = builder's art; colour = rarity of rank N.
- A soft bumper + `StopCatch` right before each gate (bounce-back zone for blocked runs).
- Zones 4–8 in order §26 (4 Crystal Caves, 5 Lost City, 6 Ice Caves, 7 Magma, 8 Core) with attributes `ZoneIndex`, `TopDepth`, `BottomDepth`; depth bands from balance-v3.
- `Garage_N.CashRegister` (Model/Part with PrimaryPart) in every garage — the "Collect" prompt moves there.
- Case shop: 7 pedestals `Pedestal_<CaseId>` with attribute `CaseId` (JunkCrate, Toolbox, GarageVault, NitroEngine, CrystalCore, DragonEgg, GoldenTrophy — exact ids in Balance.luau). Toolbox pedestal is new.
**UI:** wire the new state per report §4 (Case Shop V2 with buyCase(caseId), cash register, Rebirth, Index, "Need a <RARITY> ride" screen, depth bar with locked zones, rarePulls / rarestPull board, LUCKY bar, case-opening from lastOpened); rarity colours incl. Uncommon (lime) and Exclusive (emerald+gold).
**VFX / sound:** new feedback ids `gate_break`, `gate_block`, `rare_pull`; `case_open` now carries rarity, mutation, upgraded.
**Known:** Neon Jet Bike tips over when unanchored (47°) — only matters if left standing; oversized vehicles vs slot 7×6×12 (Diamond Limo, Dragon Truck, Shark Car, Drag Racer, Garbage Truck, Tow Truck, Ice Cream Truck, Kraken Car, Ghost Hearse) — slot layout to adapt. Money calibration = tester series after gates + zones exist.

## §28. Decisions (Daniil, 01.11 16:40)
- Rarity gate: variant **A "Force Field"** approved (already at Zone_2 and Zone_3). Delete ServerStorage._GateVariants. Old Mine gate: the "RARE+" sign must be visible (currently hidden behind the OLD MINE zone sign).
- **Luck potion DISABLED** (Balance LuckPotionChance = 0, done by lead). Not sold for Robux.
- "Need a <RARITY> ride": full screen the FIRST time per gate, afterwards a compact strip.
- Shop, Daily, Rewards, Settings, x2 Cash must be made for real — first define WHAT we sell (monetization design → Daniil approves), then build.
- UI images: upload to Roblox first (then wire asset ids), do NOT enable "Allow Mesh / Image APIs".

## §29. Monetization decisions (Daniil, 01.11 21:18) — docs/monetization-v1.md is the base; overrides below
- Golden Trophy purchasable from minute one (NO zone-3 lock). Price 99 / 249 / 799 R$ (×1/×3/×10).
- Boost stacking: pass 2x Cash × temporary x2 × server x2 — all multiply (allowed).
- **x2 Cash temporary boost (HUD button) = 3 R$** (Daniil: "like the tops"). 2x Cash game pass stays 299.
- Rewards at launch = playtime gifts (8 gifts 3–60 min) + group join reward.
- +2 Garage Slots pass (199): builder adds 2 slots to every garage (12 → 14).
- Daily 7-day streak; free Golden Trophy on day 7 of the FIRST cycle only.
- All other items/prices per monetization-v1 recommendations.
- UI motion: current element animations look cheap — UI agent redoes motion from 2026 top-game references (SAP master), then builds remaining windows (Shop tabs, x2 Cash popup, Daily, Rewards, Settings).
- Builder: build remaining zones 4–8 (order §26) — Daniil asked to build all remaining zones now.

## §30. Zones 4–8 built + follow-ups (01.11) — docs/reports/builder-zones-4-8.md, coder-zones-4-8.md
- Zones 4–8 built (builder), garages 14 slots. Balance.Zones depths now = map (zone 3 405.2–506.9, zone 4 506.9–899.8). FallenPartsDestroyHeight −5000 in default.project.json.
- **Ambient animation tags (coder, client-only, server-time synced):** `AnimSwing`, `AnimSpin`, `AnimBob`, `AnimPulse` (CollectionService) + attribute `AnimStatic` for parts that must stay still; parameters as attributes (see coder-zones-4-8.md). Builder tags new landmarks with these instead of scripting. Moving obstacles (pendulums, gongs, debris) move on clients, server keeps them static (bodies simulate on owner's client).
- **Dev gate rank override (Studio only):** key K cycles rank; `ServerStorage.DbgHooks.DbgAction:Invoke(player, "setGateRank", N)` (0 = clear); attribute `DevGateRank`.
- Audio agent: missing sound for `gate_break` (and `gate_block`, `rare_pull`).
- Open for Daniil: Ice Caves slipperiness; faster vehicle → stronger gate launch?

## §31. Night plan (Daniil asleep 01.11 23:39 — lead decides; Studio control allowed without asking)
Priority: (2) WOW features → (1) full core loop.
Lead decisions:
- Ice Caves (zone 6) gets a clearly slippery floor (lowest friction of all zones) — its own physics.
- Gate launch scales with vehicle speed: launch = max(GateLaunchSpeed, entrySpeed × k) so faster/upgraded vehicles go deeper inside zones 4–8 (coder picks k, tester calibrates).
- Shop "Style" section: one tidy "Coming soon" card until cosmetics VFX exist.
- Dedicated painted icons for passes/boosts: later (after core loop).
Order: UI fixes (running) → case-opening "Crash-test" (builder box + 3D props → coder → VFX/UI/sound) + abilities (Rocket Couch, Kraken Car, Fire Truck) → VFX/sound pass → tester calibration → V2 for remaining old screens + onboarding.

## §32. Abilities v1 (coder, 02.11) — docs/reports/coder-abilities.md
- Net event `AbilityUse`; state `flight.ability {id,name,trigger,ready,active,usedAt,usesLeft}`; action `ClientActions.useAbility()` (Tap trigger: PC Space/E, gamepad Y, mobile UI button).
- Feedback ids (data.ability, data.rarity, source/target/position/direction): `ability_ready`, `ability_couch_rocket_start/_hit/_end`, `ability_second_chance_start/_hit/_end`, `ability_water_cannon_start/_hit/_end`. Continuous effects between _start and _end.
- Balance.Abilities; Gates.LaunchSpeedK = 0.95 (gate launch = max(current, gate launch, vehicle launch×0.95), cap 300); Ice Caves friction 0.02.
- Builder note: tagged parts inside a RarityGate volume apply only to bodies whose rank is too LOW for that gate.
- Lead decision: a body that falls out of the map is paid by its LAST depth inside the tunnel (not the bottom of the allowed zone) — coder to implement.

## §33. Case-opening cutscene v1 (coder, 02.11) — docs/reports/coder-cutscene.md
- Client: src/client/cutscene/** (CaseCutscene entry, Director, Reveal, Stage, Breakers, Shot, Kit, Seen, WorldOpen, Config). Server: src/server/world/CutsceneService.luau; save `data.cutsceneSeen` → player attribute `CsSeen`; net `CutsceneNet.CaseOpenWorld` (all clients).
- UI state `state.cutscene = {id, active, phase, revealReady, skippable, full, fast, long, upgraded, step, stepRarity, payload}` (nil when idle). Phases: Prep, Hold, Runup, Upgrade, Impact, Wall, Reveal, Card, Mutation, Exit, Fast.
- Actions: `cutsceneHoldCard()`, `cutsceneClose()`, `cutsceneSkip()`, `cutsceneSetFastOpen(on)`. UI shows CaseRevealV2 only when cutscene is nil or revealReady (matching uid); calls cutsceneHoldCard on card mount, cutsceneClose on close; hides HUD while active; may hide placeholder chrome `CaseCutsceneChrome` via Shot.setChromeVisible(false) and draw its own letterbox/SKIP.
- Feedback ids: cs_prep, cs_siren, cs_tarp_pull, cs_launch, cs_ladder_step(step, stepRarity), cs_upgrade, cs_impact, cs_wall_break, cs_pillar, cs_drive_out, cs_reveal, cs_confetti, cs_mutation, cs_skip, cs_fast, case_open_world. VFX sets cutscene `Config.WorldPlaceholder = false` when it implements case_open_world.
- Dev (Studio only): LocalPlayer.DbgCaseCutscene:Fire({vehicleId, rarity, caseTier, mutation, upgraded, forceFull}) or "skip"/"close"/"abort"/"freeze"/"unfreeze"; attributes CsPhase, CsCam.
- (02.11 follow-ups, coder-followups-02-11.md) `state.cutscene.flash = {kind, n, t, duration, color, alpha, mode}` — kinds prep_in, prep_out, tarp, upgrade, impact, wall, reveal, fill, mutation, exit_in, exit_out; UI reacts on `n` change (Studio attr CsFlash). Cutscene starts only in phase Hub (queued otherwise); close() before card aborts cleanly. Out-of-map payout = last in-tunnel depth (Balance.Validation.TunnelRayDown = 600; server log flag `out_of_map`). Garage case→vehicle visual swap delay Balance.Garage.CaseBurstSwapDelay = 1.2 s. Settings key FastOpen (default true). Workspace.VfxLocal deleted in Edit (rebuilt in Play) — never run CaseFx showcase in Edit.

## §34. Calibration fixes (02.11) — docs/reports/tester-balance-calibration.md, coder-calibration-fixes.md
- Bumpers use body armor (BumperLogic): exit = after + (before − after) × armor; Obstacles.BumperForce 70; new key Obstacles.BumperSlideMin = 5.
- ZoneFriction: [3] 0.12, [4] 0.20, [6] Ice 0.06 (correction to §31: Ice is no longer the most slippery by number — Junkyard 0.03; Ice stays slippery relative to its neighbours). Zone_3.RarityGate.GateLaunchSpeed = 110 (builder keep).
- Money provisional: CoinsPerPart 8, CoinsPerStud 0.25, Ribs/Arm/Leg 4.5/6/7.5. Epic+/Legendary/Mythic still ~0.33–0.58 of target → retune after full re-run.
- Lead decision: "pinball" fix (a) — bumper push = min(BumperForce, max(~20, incoming normal speed × 1.2)).
- Wedge spots for builder: 417 m (Old Mine right after gate 3), 268 m (Forest).
- (02.11 calibration v2, coder-calibration-v2.md) Bumper push = min(BumperForce, max(BumperMinPush=20, speed × BumperPushGain=1.2)). Rewards.CoinsPerStud replaced by per-zone `DepthPayPerZone` {0.05,0.5,1,1,3,6,12,25} and `StopZoneBonus` {0,0,240,350,2600,5100,11000,24000}, paid by server stop zone; RewardService.finishRun(..., stopZone). Ratios now: Common 0.98, Uncommon 1.06, Rare 1.00, Epic 0.74, Legendary 0.87, Mythic 0.48 — Epic+ limited by MAP stop spots (builder task §35).

### §34b Speed bands (02.11, coder report docs/reports/coder-speedbands.md)
- Booster pads: new attrs `BoostLaunchFrac` (raise to own launch speed × frac, no stacking) and `BoostPassSpeed` (min speed only for bodies whose rank opens the next gate). Defaults 0 = old behavior.
- Zone 4: rows 1–6 Frac 0.75 / Pass 200; rows 7–8 DELETE. Zone 5: rows 1–8 Frac 0.68 / Pass 190; rows 9–10 DELETE.
- `ZoneFriction[4]` 0.30; `Slide.WallFrictionMax` 0.12; every part named *Fillet* follows ZoneFriction (set at server start).
- Money: speed-band multiplier on depth pay + stop-zone bonus only (Lv1 Good ×1.00 … up to ×2.08). `StopZoneBonus[6]` 4000. `RewardService.finishRun(..., launchSpeed)`.
- Lead decision: Ice Caves (zone 6) stays slippery, no speed band there for now (Ice = the "slide" zone by design). Revisit after the next calibration.
- Lead decision: out-of-map body is paid by its max depth reached (not last in-tunnel sample); builder closes the escape spots.
- 02.11 DONE (coder-outofmap-payout.md): out-of-map / timeout / death all go through `RunManager.finalize`, paid by max in-tunnel depth (`FlightValidator.trackMaxInside`, capped by `depthCap`). Supersedes the "last in-tunnel depth" notes in §32/§33.
- Open: selene reports 2 errors + 8 warnings in files not touched by that fix — clean up in the next coder pass.
- 02.11 Builder rule: every new invisible collider must be named `EscapeBlocker_*` (camera ignores them; CameraController re-casts). DeflectorFillet_* stay visible and block the camera.
- 02.11 DONE (synced, hashes match): 9 modules from coder-camera-selene.md (StateBridge, CameraController + 7 selene files) are on disk only — paste into Studio Edit after the tester's calibration ends.
- 02.11 Lead: accepted builder's pass-only rows GateRunBooster_Pass1 (z −1516) and _Pass2 (z −2142): BoostSpeed 0, LaunchFrac 0, PassSpeed 200. Rule: a booster touch that adds 0 speed plays NO boost effect and gives NO combo points.
- 02.11 DONE (coder-boost-silent.md): zero-speed booster touch is silent (no VFX/sound/combo), threshold `Balance.Obstacles.BoostSilentBelow = 0.5`, logic `BumperLogic.boostFires`.
