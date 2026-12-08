# coder-systems v3: очки крутости, уровни, кастомизация, монетизация, возрождение, пьедесталы (10.11)
Снимок «до»: `docs/snapshots/coder-systems_v3/` (server, RunClient, net, net.zap, Economy/Board/RunConfig).
Проверка: `luau-compile` всех файлов server/shared/RunClient/net — 0 ошибок. 3 Play в Studio (замок): заезд → крах → итоги (`RECORD Style`, уровень 2 + TrailSnow); крах → возрождение (Studio, id 0) → едем дальше на 119 studs/s с доской → крах → итоги (время 8.4 с = сумма отрезков). Ошибок нашего кода в консоли нет (только SslConnectFail загрузки ассетов — сеть Studio). `[Snowboard] server ready` есть.

## Срочные правки от lead (сделаны первыми)
- **`Invalid enumerator` / `writeu32 got nil` в onRunEnd** — причина: в `RunResult.recordKind` не было значения `Style` (новый рекорд v3), и Rojo синкал файлы, пока я их менял. Добавил `Style` в enum. Кроме того, `RunManager.safeResult`: все u32/f32/bool поля RunResult получают дефолт 0/false, recordKind вне списка → `None`. Итоги после краха проверены в Play. После финиша — не проверено (трасса 13 666 studs, Play ≤ 30 с), путь тот же.
- **`RunConfig.AbsoluteMaxSpeed` = 300** (Ride 265). Вместе с ним: DistanceSlack 60 → 75, BoneFallAllowance 80 → 90.
- **OffTrack [Решение lead]:** порог 120 studs и «ниже ломаной» убраны. Крах `far` = дальше 800 studs (по горизонтали) от любой линии TrackNode дольше 3 с. Крах `below` = ниже самой низкой точки трассы на 150 studs, или под рельефом (луч вверх упирается в Terrain, а вниз опоры нет) дольше 0.6 с. Числа: `RunConfig.OffTrack*`. Сервер считает дистанцию по прогрессу вдоль TrackNode, как раньше.

## 1. Очки крутости (Style Score) — не валюта
- Считает сервер (`RunValidate`) из уже проверенных значений: `Style = Σ(очки комбо × множитель) + CrashStyle`. CrashStyle = кувырки м × 10 + полёт с × 200 + обороты × 100 + кости × 50 (`EconomyConfig.Style`, `CrashStyle()`).
- На что влияют: Cash (формулы v2 не менялись), рекорд `BestStyle` (участок и общий), опыт, пьедесталы, табло. Трат очков в нашей зоне не было и нет.
- Шкала Hype → Boost/Uber в Ride — это механика езды, не покупка. Зона coder-ride, не трогал.
- `RunResult` += `styleScore`, `styleCombos`, `styleCrash`, `recordStyle`, `xp`, `revives`; `recordKind` += `Style` (приоритет выше Time/Cash/Distance).
- Табло сервера (`LeaderboardSync`) сортируется по `bestStyle`, потом Cash, комбо, дистанция.
- leaderstats: **Level, Style, Cash** (колонку Best в метрах убрал).

## 2. Уровни — `src/shared/LevelConfig.luau`, `ProgressionService`
- XP за заезд = 10 + Style/40 + метры/10 + 50 за финиш, не больше 1500. Прерванный (R) — без 10 и 50. x2 и VIP на опыт не действуют.
- До следующего уровня: `round10(80 + 40 × L^1.35)`. Максимум 100.
- Награда уровня: Cash = 100 + 20 × L (+500 на каждом 5-м) + предметы `Source="Level"` из CosmeticConfig.
- Событие `LevelUp {level, cash, items}` — по одному на уровень, приходит после `RunResult`. Награда уже в профиле.

| Уровень | XP до него (накоплено) | Заездов* | Минут* |
|---|---|---|---|
| 2 | 120 | 1 | ~1.5 |
| 5 | 900 | 4 | ~6 |
| 10 | 4 090 | 16 | ~24 |
| 20 | 19 830 | 77 | ~2 ч |
| 30 | 50 760 | 196 | ~5 ч |
| 50 | 167 370 | 644 | ~16 ч |

\* при ~260 XP за заезд (4000 очков, ~1000 м, финиш), заезд ≈ 1.5 мин. Тюнится в `LevelConfig.Curve` / `Xp`.

## 3. Инвентарь и кастомизация — `src/shared/CosmeticConfig.luau`, `CosmeticService`, `Util/Gear`, `Util/BoardCustom`
- Слоты. Райдер: Head/Face/Back/Hands/Neck. Эффекты: Trail/Landing/UberFx/CrashFinisher. Доска (отдельно на каждую доску): Graphic/EdgeColor/Bindings/Sticker.
- Поля предмета: `{Id, Slot, Name, Rarity, Source = Shop|Level|Case|VIP|Robux, Cash, Level, Case, RobuxId, PriceR, Color, Asset}`. Новый предмет добавляется одной строкой. В каталоге 52 черновых предмета.
- Id экипировки/креплений/график — реальные (см. «sync gear» ниже).
- Сервер (видно всем):
  - экипировка: Accessory из `ReplicatedStorage.Assets.Gear.<Asset>` ставится при спавне и при каждой смене (`Humanoid:AddAccessory`, помечена `SnowGear`). Аватарные аксессуары того же типа прячутся (Head прячет Hat и Hair) и возвращаются, когда слот снят;
  - кастом доски: применяется в `BoardService.Attach(char, board, custom)` на старте заезда и при возрождении;
  - эффекты: атрибуты игрока `Fx_Trail`, `Fx_Landing`, `Fx_UberFx`, `Fx_CrashFinisher` = Id или "".
- Валидация на сервере: предмет существует, он во владении, слот совпадает, доска своя, уровень хватает, есть Cash; анти-спам 0.25 с.

## 4. Монетизация (`MonetizationService`, `EconomyConfig`, `CosmeticConfig`; все Id = 0 — «заполнит Daniil»)
- Game passes:
  - **VIP**: +25 % Cash (`VipMultiplier` 1.2 → 1.25), доска Aurora, тег `[VIP]` в чате (`RunClient/ChatTag`), предметы `Source="VIP"` (HelmetGold, TrailGold);
  - **x2 Cash**;
  - ExclusiveBoard (Comet) — оставил как было.
- Developer products:
  - **Revive**: 9 / 19 / 29 Robux за 1-е / 2-е / 3-е возрождение в одном заезде (`EconomyConfig.Revive.Products`, `MaxPerRun = 3`; поставить 1 → одно возрождение на заезд);
  - наборы Cash (как было);
  - **кейсы** Gear и Style: x1/x3/x10 за Cash или Robux, как в Kart. Шансы 50/30/14/5/1. Гарантированный Epic+ на каждом 10-м открытии без Epic+. Дубль за Cash возвращает 30 % цены x1, дубль из Robux-кейса — 400/500 Cash;
  - отдельные Robux-предметы (`RobuxId`).
- ProcessReceipt — один на проект, по образцу Kart: PurchaseId в истории, PurchaseGranted только после сохранения.
- **Возрождение (сервер).** Условия: окно 6 с после краха, на покупку ещё 45 с. Новый персонаж ставится на TrackNode в начале отрезка, где был крах (`NodesBack = 1`): высота по земле + 4, взгляд вдоль трассы, скорость 45 studs/s. Доска с кастомом ставится заново.
  - Сохраняется: банки комбо, пикапы, прогресс дистанции. Комбо, сгоревшее при крахе, банкуется заново (`RestoreLostCombo`).
  - Кости и трюки первого краха не платятся: платит только последний крах.
  - Время краха вычитается из проверки финиша.
  - Если оплата прошла, а заезд уже кончился, возрождение не сгорает: становится жетоном `ReviveTokens`, и следующее возрождение бесплатно.

## 5. Пьедесталы — `PodiumService`
- Точки: Parts с тегом `Podium`, атрибут `Rank` 1–3, атрибут `Board` = `"AllTime"` (по умолчанию) или `"Server"`. Тегов нет — сервис тихо ждёт их.
- Статуя: R15 из HumanoidDescription игрока + наша экипировка + доска с кастомом. Ставится на верх точки лицом по LookVector точки, всё Anchored. Лежит в `workspace.PodiumStatues`, атрибуты `UserId/PlayerName/Rank/Style`, тег `PodiumStatue`. Перестраивается только при смене игрока, экипировки или доски.
- Топ всех времён:
  - OrderedDataStore `StyleBest_v1` (запись раз в 30 с через UpdateAsync max, кэш топа 120 с);
  - DataStore `PodiumCard_v1` — экипировка оффлайн-игроков;
  - без доступа к API (Studio) пьедестал всех времён показывает топ сервера (проверено: тихо, одна строка в логе).

## 6. Сохранение — ProfileStore DataVersion 3
- Новые поля: `Level, Xp, BestStyle, ReviveTokens, Cosmetics{Owned, Equipped}, BoardCustom{[board]}, CasePity, Records[].BestStyle`.
- Миграция: битые таблицы → по умолчанию, числа обрезаются; недостающие поля заполняет Reconcile. Data.Reset в Studio чистит и новые поля.

## API для ui (RunClient)
- **Сигналы:**
  - `ReviveOffered({runId, price, seconds, expiresAt, revives, token})` — показать кнопку на экране краха (~6 с). price — Robux, 0 = жетон.
  - `ReviveEnded(reason)` — спрятать кнопку (`Revived` / `Expired` / `Declined` / `Failed` / `Cancelled`).
  - `Revived(n)`.
  - `LevelUp({level, cash, items})`.
  - `CaseOpened(CaseResult)` — `{caseId, source, ok, error?, spent, refund, items[{id, rarity, isNew, refund}]}`.
  - `PodiumChanged(kind, entries)`.
- **Функции:**
  - возрождение: `Revive()` → false, если окно закрыто; `DeclineRevive()` — итоги сразу;
  - кастомизация: `BuyItem(id)`, `EquipItem(id)`, `UnequipSlot(slot)`, `SetBoardCustom(boardId, part, id|"")`;
  - кейсы: `OpenCase(caseId, 1|3|10)` за Cash, `BuyCaseRobux(caseId, n)`;
  - Robux: `BuyPass("VIP"|"CashX2"|"ExclusiveBoard")`, `BuyCashPack(1..3)`. При Id 0 в Studio — бесплатно через Dev;
  - `Podium(kind)`.
- **Store:**
  - `Data` += `level, xp, xpNext, bestStyle, reviveTokens, items, equipped[{slot,id}], boardCustom[{board,graphic,edgeColor,bindings,sticker}]`;
  - `OwnsItem(id)`, `EquippedIn(slot)`, `BoardCustom(boardId)`;
  - `ShopReply.action` += `BuyItem / EquipItem / Customize / Revive`; `error` += `LevelLow / NotForSale / Expired / Limit`.
- `Result`: строки итогов **Style Score** = `styleScore` (мелко: combos `styleCombos`, crash `styleCrash`) и **Cash** = `total`, плюс `+xp`.
- Пока окно возрождения открыто, итоги краха не отправляются: экран итогов приходит после `ReviveEnded`, то есть не позже чем через 6 с (или сразу после `DeclineRevive()`).
- Dev-ключи: `Xp.Add`, `Items.All`, `Revive.Token`, `Case.<Id>.<n>`.

## Нужно от других
- **builder:** 3 Parts тег `Podium` (Rank 1/2/3, Anchored, верх = место статуи, LookVector = куда смотрит), при желании вторая тройка с `Board="Server"`. Таблички — по атрибутам статуи.
- **3d-gear:**
  - `ReplicatedStorage.Assets.Gear.<Id>` — Accessory с Handle и стандартным Attachment (HatAttachment / FaceFrontAttachment / BodyBackAttachment / NeckAttachment, перчатки — Folder из 2 Accessory);
  - `Assets.BoardParts.Graphic|Bindings|Sticker.<Id>`;
  - на моделях досок атрибут `BoardSlot` = `Graphic` / `Edge` / `Bindings` / `Sticker` у нужных деталей;
  - Id сверить с CosmeticConfig.
- **vfx:** эффекты по атрибутам игрока `Fx_<Slot>` (Id из CosmeticConfig).
- **ui:**
  - экран кастомизации (райдер / доска / эффекты);
  - кейсы x1/x3/x10;
  - кнопка REVIVE на экране краха;
  - LevelUp-попап;
  - полоска XP (`xp/xpNext`);
  - строки итогов Style/Cash.
- **coder-ride:** `Ride/DevStart` (при `RideDevAutoStart`) через 3 с после краха зовёт `RunClient.Again()` → это прерывает предложение возрождения. В обычной игре не мешает. Для тестов возрождения ставить атрибут false.
- **lead (контракт):** новые события Zap: `LevelUp, ReviveReq, ReviveGo, BuyItem, EquipItem, SetBoardCustom, OpenCase, CaseResult, PodiumSync`; поля выше; теги `Podium` / `PodiumStatue`; атрибуты `Fx_*`, `Gear_*`, `Level`, `BoardSlot`. Zap пересобран.

## Риски и долг
- `RunClient/init.luau` 651 строка, `RunManager` 680 — долг: вынести возрождение и комбо в модули.
- Не проверено вживую: реальные покупки (Id = 0), OrderedDataStore с API, статуи (нет тегов), надевание аксессуаров (нет ассетов), финиш после возрождения.

## sync gear (10.11, cosmetics-sync)
- `CosmeticConfig`: 22 вещи + 4 крепления (`Binding_*`) + 12 график (`Deck_<Board>_<Graphic>`, поле `Board` = только для своей доски), поле `Set` = сет 3d (пометка). Редкости из каталога 3d; цены/уровни по редкости (комментарий над `List`: Common Level 3–12 / Shop 1200–2000, Uncommon Shop 3000–4000 или Level 18, Rare Level 20–30 / Shop 6000 / Case, Epic Level 40–60 / Case, Legendary только Case). Награды уровней (`LevelConfig` берёт из каталога): L3 Helmet_Rookie, L5 Goggles_Rookie, L10 Buff_Pine+Deck_Rookie_Stripes, L12 Mitts_Rookie, L14 Deck_Pine_Stripes, L18 Binding_Pro, L20 Helmet_Thunder, L30 Backpack_Thunder, L40 Deck_Rookie_Galaxy, L50 Backpack_Phoenix, L60 Deck_Pine_Galaxy. VIP: Scarf_Aurora (+TrailGold). Кейс Gear: 11 предметов (U5/R1/E2/L3), Style: 16. Drafted-слоты EdgeColor/Sticker оставлены в коде, предметов нет (у Deck_* нет деталей Edge/Sticker) — старые Edge*/Sticker* удалены.
- `Util/Gear`: ассет `Assets.Gear.<Helmets|Goggles|Backpacks|Gloves|Neck>.<Id>`; Gloves (Folder) → обе Accessory (Left/Right). Нет ассета — слот пропущен, один warn на Id.
- `Util/BoardCustom` (+ `BoardService.Attach` берёт PrimaryPart ПОСЛЕ Apply): графика/крепления = «конструктор» на `Deck_*`: модель доски заменяется на месте на Deck_<Board>_<Graphic> (pivot к доске), крепления `Binding_*` ставятся отдельно парой в pivot; без выбранных креплений ставятся `Binding_Classic`; выбраны только крепления — деку берём `Deck_<Board>_Stripes` (`CosmeticConfig.DefaultGraphic`). Нет Deck_* для доски (Glacier, Sunset… пока только Rookie и Pine) — тихий фолбэк: штатная доска (+крепления поверх), один warn. Графика чужой доски отбрасывается (сервер: `Customize` с чужой доской → BadId; `DataService.BoardCustom` тоже фильтрует).
- Миграция (`DataService.migrateCosmeticIds`, DataVersion НЕ повышен, идемпотентна): `CosmeticConfig.LegacyIds` (черновой Id → реальный, напр. HelmetPro→Helmet_Thunder), `Gfx*` → Deck_Rookie_* и Deck_Pine_* (в Owned) / Deck_<доска>_* (в BoardCustom); Equipped/BoardCustom переносятся; Edge*/Sticker*/неизвестные Id удаляются.
- Проверка: `luau-compile` всех затронутых файлов — 0 ошибок; офлайн-тест каталога (дубликатов нет, все Case/Legacy ссылки валидны); Studio Edit (без Play): Gear.Apply на временном R15 — 6 Accessory (Left+Right у Mitts_Comet), снятие слотов, неизвестный Id тихо; BoardCustom на клонах досок — Rookie/Pine: Deck + Binding_Neon, PrimaryPart=Deck, pivot не сдвинут; Glacier фолбэк; чужая графика отброшена.
- **Play не делался**: замок `docs/.studio_lock` занят (builder-lobby-c «В РАБОТЕ», 1 Play после 3d-gear). Не проверено: визуальная посадка на ходу и сварка Deck+Binding в `BoardService.Attach` в Play — нужен 1 Play (Items.All → надеть комплект / BoardCustom Deck_Rookie_Flames + Binding_Neon).
- Решение за lead/Daniil: дефолтная графика при выборе только креплений (`Stripes`); доски кроме Rookie/Pine без своих Deck_*; UI-имена график одинаковые у двух досок («Stripes») — показывать с названием доски.


## zoom save (10.11, small-fix) — сохранение зума камеры + тач-HUD гасит щипок
Снимок «до»: `docs/snapshots/small-fix-zoom/` (Settings, DataService, SettingsStore, TouchControls, net.zap).
- **Сохранение `CamZoom`** (по умолчанию 8.2, clamp 6..24): `net.zap` Settings + `camZoom: f32` (Zap пересобран); `DataService` — поле `Settings.CamZoom` (TEMPLATE 8.2, `GetSettings` нормализует/clamp, нет поля в старом профиле = 8.2, DataVersion не менял), `sendSettings`/`onSaveSettings` передают его; клиент `RunClient/Settings.luau` — `camZoom` в `save()` и в `SettingsSync` (при входе ставит атрибут `Setting_CamZoom`, откуда его читает Ride/CamZoom). `SettingsStore.Defaults.CamZoom = 8.2`.
- **Мост атрибут → store:** CamZoom пишет только атрибут, поэтому Settings слушает `Setting_CamZoom` и делает `store.set` → `changed` → сохранение.
- **Дебаунс:** задержка после последнего изменения 1.5 с и не чаще одного SaveSettings в 2 с (`Settings.MinSaveInterval`); до загрузки профиля не шлёт.
- **Тач-HUD:** `Active = true` у `StickZone` и кнопок `Hit` (оба TextButton — гасят касание). Прозрачные кольца стика (Frame) намеренно без Active: иначе они перехватят касание у зоны стика.
- **CamZoom и GUI-касания:** проверка есть — колесо/D-pad по `processed`, щипок по `processed` на Begin/Change. Для coder-ride (одной строкой): если один палец на стике, второй вне GUI, `TouchPinch.processed` может быть false — при желании в Begin/Change также игнорировать щипок, пока активен стик.
- Проверка: `luau-compile` Settings, DataService, SettingsStore, TouchControls, NetServer, NetClient — 0 ошибок. Play не делал (Studio не трогал).
