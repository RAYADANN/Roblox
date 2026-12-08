# coder-systems v4 (10.11): косметика end-to-end, доска ×1.3, статуи в позе, casePity, Uber чужих, каталог 3d v3
Снимок «до»: `docs/snapshots/coder-systems_v4/` (server, RunClient, net.zap, NetClient, RideConfig/BoardConfig/RunConfig/CosmeticConfig, `CosmeticConfig_pre3dv3`).
Проверка: `luau-compile` всех файлов server/shared/RunClient/net — 0 ошибок; офлайн-тест каталога (82 предмета, 18 досок, ссылки Board/Case/редкости — 0 ошибок); Edit-кадр поз; 2 Play в Studio (замок). Кадры: `shots/systems_v4_ride.jpg` (заезд: шлем, рюкзак, варежки, графика Flames + Hyper, доска ×1.3), `shots/systems_v4_podium.jpg` (позы #1/#2/#3, Edit).

## 1. Косметика end-to-end — проверено в Play
Цепочка Net → сервер → персонаж работает: Items.All → EquipItem (шлем/маска/рюкзак/варежки/бафф/след) → на персонаже сервера и клиента 6 Accessory (RigidConstraint, у головы) → **в заезде** всё на месте, доска пересоздаётся с кастомом (`Custom=Deck_Rookie_Flames||Binding_Neon|`, детали Deck + CustomBinding) → после краха (рэгдолл) вещи на теле → после респауна снова надеты → на статуе пьедестала тоже. Fx_Trail ставится атрибутом игрока. Новые вещи 3d v3 (Halo_Gold, Jetpack, Cape_Royal, Mask_Fox) надеваются.
Почему у Daniil «не надевается» (по логу его сессии 16:20): профиль Studio MOCK (новый, Cash 0), вещи пришли наградами уровней (Helmet_Rookie L3, Goggles L5, Buff L10, Mitts L12) — **награды уровня не надеваются сами**, на персонаже не было ни одной вещи; надетым был только след TrailIce (его видно атрибутом, а рисует vfx). Предлагаю ui: в LevelUp-попапе кнопка EQUIP (зовёт `RunClient.EquipItem(id)`), Daniil — решить, надевать ли награду сразу.
Найдено и исправлено:
- **Аксессуары аватара догружаются после спавна** (в Play 1 у нового персонажа «Accessory (Handle)» пришёл позже нашего Apply) → шапки/волосы аватара могли вылезать сквозь шлем. `Util/Gear`: следим за новыми аксессуарами и прячем их, если слот занят.
- Доски без своих Deck_* (новые v3) — графика не меняется по определению (вшита в модель), UI уже пишет NOT FOR THIS BOARD.
Не моя зона, но важно: персонажи в Studio — риг на **AnimationConstraint** (не Motor6D); `Ride/Rider` и позы считают на Motor6D — coder-ride, проверить, что поза райдера не выключается («not a complete R15 rig»). В кадре заезда поза есть.

## 2. Доска ×1.3
`RideConfig.BoardModelScale = 1.3`; `BoardService.Attach` делает `ScaleTo` после кастома (доска 5.4 → 7.0 studs). FootFront/FootBack масштабируются вместе, `RideConfig.StanceHalf` = 0.95 × 1.3 = 1.235 (точки моделей ±0.95). Play: стопы клиента ровно на креплениях (LeftFoot→FootFront 0.00, RightFoot→FootBack 0.00), одна доска на персонаже.
Для других: превью LOCKER/BOARDS (одна доска во ViewportFrame) масштаб не нужен — камера вписывает. Кто строит доску сам с райдером (Replay-манекен, призрак — coder-replay/coder-ride), должен тоже `ScaleTo(RideConfig.BoardModelScale)`. Доски v3 имеют стойку 0.89–0.98 — точнее, если Rider берёт стойку из FootFront/FootBack доски (coder-ride).

## 3. Статуи пьедестала в позе — `src/server/Podium/Poses.luau`
Таблица поз: #1 **Trophy** (доска над головой двумя руками графикой к зрителю, взгляд вверх), #2 **Shoulder** (доска на плече, левый кулак вверх), #3 **Lean** (доска стоит рядом, рука на ней, другая показывает на зрителя). Поза = поворот суставов (Motor6D.C0 или Attachment0 у AnimationConstraint — реплицируется всем) + место доски. HRP Anchored, остальное держат суставы; экипировка игрока и его доска ×1.3 с кастомом. Атрибут статуи `Pose`. Play: статуя #1 построена (pose=Trophy, 7 аксессуаров, доска scale 1.3, руки над головой).

## 4. casePity
Zap `PlayerDataSync.casePity[{caseId, left, every}]`, клиент `Store.CasePity(caseId) → left, every` (left = открытий до гарантированного Epic+, 1 = следующее). Play: `Gear=10/10 Style=10/10`.

## 5. Uber чужих райдеров (по просьбе lead)
Zap `UberFx(name)` C→S и `UberFxShow(userId, name)` S→C (unreliable). Клиент `RunClient/UberRelay`: Ride.Event "UberStart" → сервер `FxRelayService` (едет, имя из TrickConfig.Ubers, ≤1/с) → остальные зовут `Fx.Uber(char, name)` (≤400 studs от камеры). Approved=false не трогал. В Play с 1 игроком показ не проверить — нужен тест на 2 клиентах.

## 6. Каталог 3d v3 + Mythic [Решение lead]
- Редкость **Mythic** в типах BoardConfig/CosmeticConfig, `CosmeticConfig.Rarities`, CaseService (считается Epic+), цвет заглушки #FF3B5C. Шансов Mythic в кейсах нет.
- BoardConfig: 18 досок, список отсортирован по Order (магазин по прогрессии), новое поле `Level` — минимум для покупки (сервер: `LevelLow`). Статы — предложение 3d.

| Доска | Редкость | Speed/Stab/Grip | Cash | Level |
|---|---|---|---|---|
| Cloud Nine | Uncommon | 100/1.10/1.10 | 6 000 | 5 |
| Rockstar (Guitar) | Uncommon | 102/1.06/1.14 | 9 000 | 8 |
| Shark Bite | Rare | 108/1.12/1.22 | 18 000 | 12 |
| Rocket | Rare | 116/1.05/1.10 | 22 000 | 15 |
| Amethyst (Crystal) | Rare | 110/1.18/1.24 | 26 000 | 18 |
| Ice Blade | Epic | 118/1.15/1.45 | 50 000 | 25 |
| Katana | Epic | 122/1.18/1.28 | 60 000 | 30 |
| Hoverboard | Legendary | 128/1.40/1.30 | 90 000 | 40 |
| Lava Wing | Legendary | 132/1.25/1.35 | 110 000 | 45 |
| Dragon | **Mythic** | 138/1.40/1.50 | 250 000 | 60 |

- CosmeticConfig +14 вещей: Shop — Beanie_Bunny 1200, Beanie_Cat 3000 (L6, +кейс), Mask_Fox 6000 (L15, +кейс), Scarf_Candy 1200; Level — Scarf_Hero L16, Helmet_Shark L22, Backpack_Rocket L28, Visor_Cyber L45; кейс Gear — Helmet_Horns, Wings_Ice, Cape_Royal (Epic), Crown_Frost, Halo_Gold, Jetpack (Legendary). +12 график (по 2 на Glacier/Sunset/Thunder/Aurora/Phoenix/Comet): Uncommon — Shop 3500–4000 (L8–10) или кейс Style, Rare/Epic — кейс Style, Deck_Thunder_Synthwave — L35. Пулы: Gear 19, Style 15.
- Zap: `ownedBoards`, `boardCustom` до 32.

## Для ui (точно)
- Цвет Mythic: `Theme.RarityOrder` += "Mythic", `Rarity.Mythic = { Color = rgb(255, 59, 92), Name = "Mythic" }` (#FF3B5C) — иначе карточка Dragon без цвета/рамки.
- Окно BOARDS рассчитано на 8 карточек 4×2 — теперь 18 (нужна прокрутка); у досок поле `Level` → кнопка «REACH LEVEL n», ответ BuyBoard `LevelLow`.
- «Epic+ in N»: `Store.CasePity(caseId)`.
- LevelUp: кнопка EQUIP у предмета награды (см. п.1).

## Контракты
`docs/contracts.md` — раздел «v4 систем»: BoardModelScale/StanceHalf, `BoardService.Attach(..., deckOffset?)`, Poses, casePity, UberFx/UberFxShow.

## Риски и долг
- `RunConfig.Podium.StandOffset` больше не используется (доска в руках, ноги на точке).
- `[RunClient] return: no character at LobbyReturn in 3 s` — 1 раз в Play 1, когда DevStart сразу перезапустил заезд после краха (dev-путь); в обычной игре не воспроизводил.
- Предупреждения `No asset content representation` у свежих ассетов 3d (не код).

## zone2 (zone2-wire, 10.11): карта CANYONS из лобби для сравнения с картой C
**Статус: код готов, Play НЕ запускался** — Studio не подключён к MCP (list_roblox_studios пуст). Нужен один Play ≤30 с (см. «Проверить»). Снимков нет (`docs/snapshots/zone2-wire/` пуст).

1. **Пад → перелёт.** `Gates.Start` подключён в `RunClient.Start` (раньше нигде не вызывался). Касание/ProximityPrompt на `Lobby.Zone2Pad.Trigger` (LobbyStart, Zone=2) → `RunClient.TravelToZone(2)` → `Return.Travel`: затемнение → Zap `ZoneTravel{zone}` (C→S, новый, `zap net.zap` перегенерирован) → сервер `RunManager.onZoneTravel` (только из Lobby, участок открыт, жив, не рэгдолл) берёт `TrackService.ZoneArrivalCFrame(zone)` (тег ZoneArrival+Zone, запасной `Mountain.ZoneN.Arrival`; взгляд = LookVector, над Parts на ReturnHeight), `RequestStreamAroundAsync`, `PivotTo` → клиент ждёт перенос >100 studs, камера по взгляду, проявление. Зона 1 (Lift/пад 1) обработчик игнорирует; зона 3 закрыта → `ZoneLocked`. Возврат: как раньше LobbyReturn (лобби C) — не менял.
2. **Зона 2 бесплатна.** `EconomyConfig.Zones[2]` = «CANYONS», Price 0; `EconomyConfig.FreeZones = {[1],[2]}` + `ZoneOpen(zone, unlocked)` используют `RunManager` (RunStartReq), `Store.Unlocked` (клиент) и перелёт. Зона 3 («Ice Canyon», 25000) закрыта. Чтобы вернуть замок: убрать `[2]` из FreeZones и Price 6000 (было «Pine Ridge»). ВРЕМЕННО.
3. **Направление drop-in.** `DropIn.Direction` берёт горизонтальный LookVector самого Part `DropIn` (если |Y| < 0.7), иначе старый путь (от LobbyReturn → LookVector LobbyReturn).
4. **Автотест.** `RideDevAutoStart`: `true` = зона 1, число N = зона N (`DevStart`). `RequestRun(zone>1)`: если DropIn зоны дальше 150 studs — сначала `TravelToZone`, потом `DropIn.StepIn`. Восстановление после краха/финиша (Again → lastZone) идёт тем же путём.

Проверить (один Play ≤30 с): `workspace:SetAttribute("RideDevAutoStart", 2)` → лог `[Ride.Dev] auto start zone 2`, `[Run] ... travel to zone 2`, заезд по Zone 2 без ошибок; затем вернуть атрибут в nil. Отдельно: шаг на пад вручную; вниз по склону на DropIn Zone 2 — старт должен быть вдоль склона.
Риски: ZoneTravel доверяет только проверкам сервера (состояние, открытость) — позицию пада сервер не сверяет (антиэксплойт не нужен: цель всегда фиксирована); `Return.Travel` ждёт до ReturnWait+3 с, при неудаче пишет `[RunClient] travel: no arrival`. Контракт: новый Zap-ивент ZoneTravel, API `TrackService.ZoneArrivalCFrame`, `EconomyConfig.ZoneOpen/FreeZones`.

## hats — шлем поверх аватарных шапок (10.11, gear-fix)
Жалоба Daniil: шлем ломает головной убор аватара. Теперь `Util/Gear.luau` НЕ прячет и НЕ снимает аватарные аксессуары (шапки, волосы, лицо, шея, спина) — наши вещи надеваются поверх (убраны `hideAvatar`, `watch`, таблица `hidden`; `CosmeticConfig.SlotHides` больше не используется Gear). Новая опция игрока «Hide Hats» (`SettingsStore.HideHats`, по умолчанию ВЫКЛ, строка в окне Settings): клиентский `src/client/HatHide.client.luau` при включённой опции и надетом шлеме (атрибут персонажа `Gear_Head`) делает аватарные Hat/Hair невидимыми через `LocalTransparencyModifier = 1` (ничего не удаляется, не реплицируется, только у себя); выключили опцию или сняли шлем — возвращаются; догружаемые позже аксессуары подхватываются по ChildAdded.
**Сохранение (10.11, small-fix): сделано** — `hideHats: boolean` в `net.zap` Settings (Zap пересобран), `DataService` (TEMPLATE false, GetSettings/sendSettings/onSaveSettings; старый профиль без поля = false), `RunClient/Settings` (save + SettingsSync ↔ store `HideHats`, как CamZoom). Снимок: `docs/snapshots/hidehats-save/` (`before/` = до). Пункт (1) ниже устарел.
Не сделано / риск: (1) опция живёт только на сессию — в `net.zap` (struct Settings) нет поля, а `zap` и `luau-compile` в VM недоступны; для сохранения нужно `hideHats: boolean` в Settings → `zap net.zap` → `DataService` (Settings/GetSettings/sendSettings/onSaveSettings) и `RunClient/Settings` (get/save/load). (2) Проверка luau-compile и Play НЕ выполнены: на `docs/.studio_lock` замок занят. Проверить в Play: надеть шлем — шапка/волосы аватара на месте под/сквозь шлем; Settings → Hide Hats вкл — скрылись; выкл — вернулись. Снимок «до»: `docs/snapshots/gear-hats/Gear_before.luau`.
