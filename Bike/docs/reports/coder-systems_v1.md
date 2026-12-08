# coder-systems v1 (Bike, 13.11, 22:30–23:20 мск): 40 велосипедов, ауры, VFX v2, вылет через руль, квесты, позы

Снапшот src до правок: `docs/snapshots/coder-systems-v1/src` (+ `net.zap`). Place не сохранял.

## 1. Велосипеды в экономике (каталог 1:1)
- `BikeConfig.List` = 40 записей `docs/bikes_catalog.md` (Id / Name / тип BMX-MTB (новое поле `Type`) / редкость / MaxSpeed / Stability / Grip / цена / уровень / слот). Order = номер каталога. Старые 31 запись досок удалены, миграций нет (новые профили).
- Слоты: VIP `GoldenAurora`; Robux `NeonViper` 199, `RocketRider` 449, `Phantom` 799, `Celestial` 1499; Secret Case `MechaCore`, `VikingLongride`, `BoneRider`, `StormBringer`, `PrismSeraph` (гарантия `PrismSeraph`, ключ pity `SecretSeraph` без изменений); Weekly `PolarLight` (299 R$), `RetroWave` (450 000 Cash), `TigerClaw` (499 R$); Group `CrewRider`; Daily-7 `GoldenWeek`.
- `EconomyConfig`: VIP.Bike = GoldenAurora; Daily.Bikes[7] = GoldenWeek; StarterPack.BikePool = NeonRush / Mudzilla / Gummy (Epic, Cash 150–230 тыс., как IceBlade/Katana/Phoenix); ExclusiveBike (наследие) → RocketRider, **не создавать**. `GroupConfig.BIKE = "CrewRider"`. LimitedOffer — NeonViper (как было).
- `BundleConfig`: IceRider → **MudRider** «Mud Rider Pack» (Mudzilla — Epic за 200 000, как IceBlade; TrailIce → TrailSmoke); Comet → **Rocket** «Rocket Rider Set» (RocketRider). Viper / Phantom / Celestial — те же.
- UI (минимум, только Id-строки): `Shop/Sections` (запасной VIP-байк, лента POPULAR = RocketRider), `FreeReward` (запасной Id = CrewRider). Сторис `src/ui/stories/*` (22 файла) всё ещё со старыми Id — дело ui.

## 2. Ауры
- `src/shared/BikeAura.luau` переписан: ауры = шаблоны `Assets.Vfx.BikeAura.<BikeId>` (или папка с `ShowOn = BikeId`), ставятся через новый `Shared.FxBike.Mount` на якоря Attachment велосипеда. Нет шаблона → нет ауры (сейчас 10: Phantom, LavaCore, FrostCrystal, Dragon, Hoverbike, RocketRider, Celestial, StormBringer, NeonViper, NeonRush).
- Режимы: Ride (свой и чужие райдеры — тег ставит BikeService / Ride.Bike) — Loop × 0.5 MaxRate, трейлы ауры вкл.; Showcase (витрина, статуи) — 100 %, трейлы выкл.; Preview (VPF) — ничего. Дальше 220 studs — выкл. Flicker света — по атрибуту. API (TAG, IdOf, Get, Apply, Remove, Mark, MarkShowcase, Start/Stop/Step/Count) прежний — клиент `Vfx/BikeAura.client` не менялся.
- Крах: копия велосипеда сохраняет тег — аура летит вместе с ним.

## 3. VFX v2 в игре
- Новый `src/shared/FxBike.luau` — движок контракта vfx_v2 §3: якоря (RearAxle/FrontAxle/Wheels/Root/Seat/Head/Tail/Ground/GroundFront/GroundMid; RearWheel = RearAxle) от `BikeRig.FrameOf` + Attachment AxleBack/AxleFront/Seat/TrailPoint (не FootFront/FootBack), Offset в пространстве байка; Mount (Loop MaxRate, Trail A0/A1, Part с Anchor на сварке, PointLight Loop/Flicker) и OneShot (Emit/Delay, Flat по нормали земли, PointLight Brightness/Duration/Delay, Beam Bolt, BillboardGui Pop). Биом: материал Terrain под колесом — Sand/Sandstone/Rock/Slate/Basalt/… = Canyon, остальное = Forest; Grass/LeafyGrass = LeafKick; Water = WaterSplash.
- `src/shared/Fx.luau` переписан под велосипед (имена функций контракта те же; старые сноубордные шаблоны Rider/OneShot в Bike отсутствовали — эффектов не было вовсе):
  - петли на велосипеде (SnowSpray 10 Гц от Ride): DustTrail.<биом> ∝ скорости, TireTrack.<биом>, BrakeSkid.<биом> (атрибут Brake или Skid > 0.2), ManualDust (атрибут Manual, цвет пыли биома), LeafKick, WaterSplash (Spray + Splash при въезде), SpeedLines (только свой), косметический Trail.<Id>;
  - Boost (Kick + 1 с струи), BoostTrail (зажатый Boost), TrickTrail → ComboTrail (цвет Glow/Haze = атрибуты Tier1/2/3/Uber шаблона по множителю), GrindStart/Stop → GrindSparks, Fx.Manual;
  - разовые: Land → LandDust.<биом> (вода — Splash), LandClean → CleanLand (+ косметика Landing), Pop → малая пыль, новый Fx.TrickFlash (Ride.Trick kind Air, цвет тира), ComboBank → крупная золотая TrickFlash, Uber → UberBurst (+ косметика UberFx), BoneBreak → BoneCrack (CRACK!), Crash → CrashImpact.<биом> + CrashFinisher.<Id>, Record → NewRecord, новые Fx.LevelUp, Fx.DropIn.
  - нет шаблона → пустые: Wobble, SpinRing, Grab, LandSloppy, Pickup.
- `src/client/Vfx/Ambient.client.luau` переписан: снег, иней и снежный веер Snowboard убраны (скрипт к тому же висел на `Vfx.Camera`, которого в Bike нет). Теперь: экранные линии скорости (OverlayImage SpeedLines), чужие райдеры 5 Гц (петли + посадка + крах по RideState), Ride "Land" → Fx.Land, Ride.Trick → Fx.TrickFlash, RideActive → Fx.DropIn, Store.LevelUp → Fx.LevelUp.
- Косметика (как в Snowboard: CosmeticConfig + Fx_<Slot>): Trail и CrashFinisher теперь = шаблоны v2. `CosmeticConfig`:
  - Trail: TrailSmoke (Rare, Shop 25 000, Lvl 8, Style-кейс; было TrailIce), TrailFire (Lvl 20), TrailRainbow (Style), TrailLightning (Style), TrailStars (VIP; было TrailGold), TrailNeon (Weekly 149 R$). Убраны TrailSnow / TrailIce / TrailGold / TrailSakura / TrailVoid.
  - CrashFinisher: FinConfetti (Lvl 15), FinDirt «Ground Burst» (Style; было FinSkull), FinExplosion (99 R$), FinLightning (Style), FinGhost «Soul Leave» (Weekly 180 000 Cash; было FinStarburst), FinShockwave (Weekly 199 R$; было FinSnowman).
  - Landing / UberFx — как в Snowboard (FxCosmetic + FxShapes, собираются кодом).
  - Деки/крепления досок (Graphic 24 + Bindings 4) — `Approved = false`: у велосипеда их нет, скрыты из магазина/кейсов/наград/LOCKER до кастомизации байка (GDD §6, этап 4).
- LOCKER-превью: `Fx.PreviewModel` для шаблонов v2 через `FxCosmetic.Snapshot` (атрибуты Slot/Width ставятся на копии); живое `Fx.Preview` — Trail кружит носитель, финишер — OneShot каждые 3 с.

## 4. Вылет через руль (GDD §5) — `src/client/Crash/*`
- `CrashConfig.Launch`: OverNose = через руль вперёд-вверх (Keep 1, Hop 13, Spin 8.5 ≈ сальто за полёт, Throw 14 вперёд по ходу); OnBack = назад с велосипеда на спину (Keep 0.75, Hop 7, Spin 5 ≈ пол-оборота назад, Throw 6 назад). `Launch`: бросок OverNose = +ход, OnBack = −ход.
- Велосипед: локальная физическая копия (Unanchored, масса Density 0.7, CanCollide, группа Rider — тело её не задевает и перелетает руль, CanQuery off), исчезает через `CrashConfig.BikeLifetime` = 6 с; вращение по `CrashConfig.BikeBy`: OverNose — «эндо» через переднее колесо (Keep 0.45, Up 14, Flip 9), OnBack — уезжает из-под райдера, задрав перёд (Keep 0.8, Flip −6), Washout — на бок юзом (Roll 7); прочие — случайный кувырок как раньше. Оси — от `BikeRig.FrameOf` (не от деки). У чужих: `RunConfig.BikeLifetime` 8 → 6 с.
- Проверка в Studio: атрибут игрока `DevForceCrash = "OverNose"` / `"OnBack"` (уже был).

## 5. Квесты
- `QuestConfig.Grabs` = Superman, Barspin, Tailwhip, No-Hander, Can-Can, Tabletop, Turndown (ключи `TrickConfig.Grabs`). «Superman Seat Grab» исключён: клиент режет имя до 16 символов (QuestRunStats) — сервер бы его не засчитал. Тексты: «Land {n} {p}{s}» (Land 3 Barspins), «Land {n} bike trick{s}». QuestLogic: запасное имя Superman.

## 6. Позы
- Чужие райдеры (`RunClient/Others`) и призрак (`Ride/Ghost`, минимальная правка — замена Rider на BikeRider): поза `Ride/BikeRider` (таз на седле / встал над рамой на скорости > 70 и в полёте, ступни на педалях, руки на руле, руль по повороту), колёса и шатун крутятся по скорости (`BikeRig.Drive`). Модули coder-ride не менялись (кроме 1 блока в Ghost).
- Статуи пьедестала (`server/Podium/Poses`, `PodiumService`): сидят на велосипеде — #1 Champion (кулак вверх, рука на руле), #2 Rider (обе руки на руле), #3 NoHander (руки в стороны); статуя повёрнута на ±28–35° (3/4 к зрителю); HRP опускается на высоту седла модели, точка Seat под HRP, колёса на пьедестале (`Poses.Seated`). Углы суставов — на глаз, без проверки глазами (лобби/пьедесталы сейчас у builder).

## Решения (Daniil ушёл, по GDD)
1. Mud Rider Pack вместо Ice Rider Pack (льдистого Epic за Cash в каталоге нет; Mudzilla = та же цена/редкость).
2. VIP-след = TrailStars «VIP Star Trail»; Weekly-следы — только TrailNeon.
3. Финишеры v2 разложены по слотам Snowboard по редкости (см. §3).
4. Деки/крепления досок скрыты (Approved = false), а не удалены — вернуть одной строкой, когда будет кастомизация байка.
5. Статуи сидят на велосипеде (а не держат его над головой): сервер не может взять клиентский BikeRider, позы — Motor6D.C0.
6. Ambient: снег и иней удалены целиком (в Bike нет снега, GDD §3).

## Для lead (контракт)
- Новые Fx: `TrickFlash(rider, mult?)`, `LevelUp(rider)`, `DropIn(rider)`, `Manual(rider, on)`; `Fx.TrailLook(mult)` → "Tier1|Tier2|Tier3|Uber".
- Новый модуль `Shared.FxBike` (Mount / OneShot / Anchors / Biome) — для vfx: шаблоны проигрываются им, менять атрибуты по контракту vfx_v2 §3.
- `BikeConfig.Type` ("BMX"/"MTB"). `CrashConfig.BikeBy`, `BikeLifetime`.
- `Poses`: поля `Seated`, `Yaw`, функция `Poses.Seated(seat)`.

## Проверка
- Edit: все 21 изменённых модуля компилируются (loadstring); require копий конфигов: 40 велосипедов, 33 Robux-ключа ProductConfig без дублей, все ссылки (наборы, витрина, Starter, VIP, Daily, Group, оффер, кейс) — на существующие Id; у всех 40 велосипедов есть модели `Assets.Bikes` (3d доимпортировал); у всех Trail/CrashFinisher косметики есть шаблоны v2.
- FxBike в Edit на копии Gravity: якоря верные (оси 1.25 над землёй, Seat 2.79), все 12 групп шаблонов ставятся (DustTrail, TireTrack, BrakeSkid, ManualDust, LeafKick, Boost, ComboTrail, GrindSparks, WaterSplash, SpeedLines, Trail.TrailFire, BikeAura.Phantom).
- 2 Play (автостарт зоны 1, ~20 с каждый): заезд стартует, на велосипеде 52 объекта VFX; вызваны все Fx (Boost, TrickTrail, TrickFlash, LevelUp, DropIn, Land, LandClean, Uber, ComboBank, Grind, Record, SnowSpray 60, Manual) — 0 ошибок, 9 разовых эффектов в мире, 14 эмиттеров и 10 трейлов на велосипеде; аура Phantom ставится (6 эмиттеров); DevForceCrash OverNose и OnBack — тип краха верный, CrashBike создаётся и исчезает через 6 с; физика копии (тест): эндо 9 рад/с держится, падает и катится. `[Vfx] ready (bike v2 templates)`.
- Консоль: ошибок наших скриптов нет. Остальное — сеть Studio (SslConnectFail / could not fetch на ассетах и анимациях), DataStore в Studio, GROUP_ID = 0, нет TrackNode у зоны 1 (builder).
- Не проверено глазами (скриншотов нет): вид эффектов в движении, позы статуй (лидерборд пуст → статуй нет), поза чужих/призрака. Ввод с клавиатуры MCP не доставляет — заезд стоял на месте (BikeHoldUntilPedal), пыль/трейлы на скорости вживую не видны; это смотрит Daniil.
- После Stop атрибуты workspace сброшены (SkipLoading, RideDevAutoStart, Armed), place не сохранял.

## Создать в Creator Hub (Daniil) — все Id сейчас 0
Game passes: VIP 249 · x2 Cash 2 · x2 XP 2 (EconomyConfig.Robux.Passes; ExclusiveBike НЕ создавать).
Developer products:
- Велосипеды (BikeConfig.RobuxId): Neon Viper 199 · Rocket Rider 449 · Phantom 799 · Celestial 1499.
- Наборы (BundleConfig.RobuxId): Mud Rider Pack 199 · Neon Viper Pack 249 · Rocket Rider Set 599 · Phantom Pack 999 · Celestial Pack 1799.
- Starter Pack 99 · Limited Offer (Neon Viper −50 %) 99 (EconomyConfig).
- Cash: 49 · 199 · 499 · 999 (EconomyConfig.Robux.CashPacks).
- Витрина недели (WeeklyConfig.RobuxId): Polar Light 299 · Tiger Claw 499 · Neon Trail 149 · Shockwave 199.
- Кейсы: Gear x1/x3/x10 49/129/399 · Style x1/x3/x10 49/129/399 (CosmeticConfig.Cases) · Secret x1/x3/x10 99/279/849 (CaseConfig.Secret).
- Big Boom (финишер) 99 (CosmeticConfig FinExplosion.RobuxId).
- Revive 9 (EconomyConfig.Revive.Products[1]).
Итого 3 пропуска + 30 продуктов.
