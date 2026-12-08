# Лобби v2.1 — правки Daniil 15:11 (builder-lobby-v21, 11.11)
Place НЕ сохранён. Снимок «до»: `ServerStorage._Snapshots.lobby_v21_before` (теги сняты → атрибут `_Tags`).
**Внимание:** в конце сессии Studio отвалился от MCP (`list_roblox_studios` пуст). Если Studio упал без сохранения — правки v2.1 повторяются скриптами `tools/studio/build_lobby_v21.luau` (PART 1–2) + `tools/studio/build_lobby_v21_huts.luau` (лавки и зоны) на лобби v2.

## 1. Доски витрин меньше
- PREMIUM BOARDS: ×4 → **×2.4**, Secret (Seraph) ×4.4 → **×2.8**; диски ×0.75 (13.8 → 10.4), свет диска Range ×0.8.
- BOARDS (за Cash): ×2.4 → **×2.0**, диски ×0.85.
- Центр bbox доски строго над центром диска (по X/Z), `SpinCenter` = этот центр → вращение вокруг оси диска, без «орбиты». Низ доски на 2.2 (premium) / 1.8 studs над диском.
- Надписи опущены: SignAnchor = верх доски + 4.6 (premium, верх ≈ Y0+21…26) / +3.0 (BOARDS). Шапка BOARDS: Y0+30 → Y0+22. Размер BillboardGui не менял (17×8.5 / 12×5 studs) — читаемость с телефона та же.

## 2. «Всё серое» — причины
1. **Текстуры 4 досок не загружаются вообще** — главная причина. `ContentProvider:GetAssetFetchStatus` = **Failure** и в Edit, и в Play (PreloadAsync не помогает): NeonViper `89248468131229`, Comet `81595765108799`, Glacier `95353248287749`, Phoenix `80886813886438`. Это `TextureID` MeshPart в оригиналах `ReplicatedStorage.Assets.Boards` (не из-за масштаба/клона). Без текстуры MeshPart рисуется своим Color = серый 163,162,165 → серо-белые доски на витрине (и у игрока в заезде/инвентаре). Остальные доски (Seraph, Phantom, Celestial, Thunder, Dragon…) — Success. **Заказ 3d/lead:** перезалить/проверить эти 4 текстуры (модерация/права на Image-ассет), картинки я не загружал.
2. **Заливка Highlight** серила/тонировала доски: в `src/shared/BoardAura.luau` Showcase-край ставил FillTransparency 0.62 (Secret, **чёрная** заливка), 0.82 (Mythic), 0.9 (Legendary). Исправлено: `h.FillTransparency = 1` (только контур) — единственная правка кода. Плюс мой Highlight `Outline` на PREMIUM-досках из v2 (FillTransparency 0.88) → 1.
3. Материалы/прозрачность досок в норме (SmoothPlastic, Transparency 0, SurfaceAppearance нет). Свет лобби не серит: Brightness 2.6, Exposure +0.1, SnowCC Saturation +0.12; Atmosphere Density 0.32 / Haze 1.6 — дымка видна только вдали (горы), площадь не задевает. Свет не трогал.
- Сравнение до/после кадром в Play сделать не удалось (screen_capture в Play/после Play зависает — см. ниже). «До»: `shots/lobby_v2_premium_close.jpg`.

## 3–4. LOCKER / SHOP / DAILY — новый ряд напротив DROP IN
- Ряд за спавном, лавки лицом к DROP IN (−Z): фасады на z 12214, центры x = **+26 LOCKER, 0 SHOP, −26 DAILY**. Забор отодвинут на z 12246, 9 ёлок задней кромки — на +32 по Z.
- Зоны (Part в `workspace.Lobby`, тег `LobbyInteract`, 10×10×10, Transparency 1, CanCollide/CanTouch/CanQuery false), центры z 12208, Y0+5:
  | Part | Opens | Label | x |
  |---|---|---|---|
  | `Zone_Locker` | Locker | LOCKER | 26 |
  | `Zone_Shop` | CashShop | SHOP | 0 |
  | `Zone_Daily` | Daily | DAILY | −26 |
  Промежуток между зонами 16 studs (≥ 8). От края SpawnLocation (z 12195) до зон 8 studs — спавн внутри зоны невозможен.
- Визуал зоны (отдельно, в `Hut_X.Dressing`): `Doormat` — неон-кольцо Ø10 цвета лавки (LOCKER голубой, SHOP золотой, DAILY розовый — как COLOR в LobbyInteract), светлый круг Ø8.8, мягкий ореол Ø13, надпись имени лавки на полу (LuckiestGuy, читается с площади).
- Лавка (`Huts.Hut_<KEY>`: Structure / Dressing / Goods, ~220–240 деталей): бревенчатый сруб (брёвна-цилиндры, перевязка углов, фронтоны из брёвен), прилавок с цветной планкой, крыша двускатная **цвета лавки** (синяя / красная / малиновая) со снегом на верхних 60 %, снежным коньком, комьями и козырьком, **сосульки** по свесу, **гирлянда** (провод-провис + 15 неон-лампочек), 2 **фонаря** на кронштейнах (PointLight), тёплый свет внутри, **вывеска-доска на коньке** с рамкой цвета лавки, снегом и «объёмными» буквами (лицевой слой с градиентом + тёмная тень-слой на 0.24 studs глубже → параллакс), ящики (3 шт., кластер), лыжи + палки у стены, сугробы на стыках с землёй.
  - SHOP: 3 доски из `Assets.Boards` (Dragon/Thunder/Glacier ×1.6) у задней стены, 7 стопок монет на прилавке, открытый ящик с золотом, большая вращающаяся монета над вывеской (из v2).
  - LOCKER: штанга с 5 куртками на плечиках, 3 шлема из `Assets.Gear.Helmets` на подставках на прилавке, 3 маски/очки на стене.
  - DAILY: подарки (коробки с лентами и бантами) на прилавке, внутри и горкой снаружи, календарь на задней стене (8 дней, 1–3 отмечены ✓).
- Старые лавки LOCKER/SHOP/DAILY и старый `Lobby.Zone_Shop` удалены (в снимке).

## 5. Табло
- `TopSpenders` (50, 12090) → **(54, 12150)**, `MostPlayed` (−56, 12180) → **(−54, 12152)**; оба развёрнуты лицом к спавну/центру площади ((0, 12172)). До спавна ≈ 65 studs вместо 110 / сбоку под 82°.

## Не тронуто
DROP IN (арка, дорожка, LobbyReturn), HALL OF FAME (Podiums, теги Podium), LeaderBoard TOP RIDERS, зоны витрин Opens="Shop" + Section/Product (позиции те же), AuraMode="Showcase", ёлки (кроме 9 сдвинутых назад), SpawnLocation.

## Play (2 захода, суммарно ≈ 3 мин из-за отладки — превысил лимит 30 с)
- Ошибок скриптов нет (шум: Asset permission звуков, DataStore в Studio). `RideDevAutoStart` / `RideDevAutoStartArmed` = nil до и после.
- Все 9 зон получили таблички LobbyInteract (`LobbyHint_Zone_*`, Enabled в фазе Lobby): Shop/Locker/Daily/Boards + 5 витринных.
- **Открытие окон по входу в зону проверить не удалось:** при входе в игру `UiRoot` сам открывает календарь DAILY (награда готова, mock-данные), а LobbyInteract по контракту не открывает окно, пока открыто другое (`WindowStore.isOpen()`). Закрыть его из MCP не вышло (user_mouse_input по кнопке Close завис). Нужен тест coder/tester: закрыть DAILY → телепорт HRP в Zone_Shop/Locker/Daily.
- Текстуры 4 досок в Play тоже Failure (см. п. 2).

## Кадры
- `shots/lobby_v21_huts.jpg` — ряд лавок со стороны спавна (Edit)
- `shots/lobby_v21_huts_close.jpg` — SHOP вблизи + зона-коврик (Edit)
- Спавн / PREMIUM вблизи / сверху — **не сняты**: screen_capture после Play завис 4 раза, затем Studio отключился от MCP. Где смотреть самому: PREMIUM — встать у дорожки (2, 12150) лицом к (30, 12134); сверху — над (0, 12150) на 200 studs.

## Заказы
- 3d/lead: 4 текстуры досок (NeonViper, Comet, Glacier, Phoenix) — Failure при загрузке.
- coder/tester: проверить открытие CashShop/Locker/Daily по входу в зону (после закрытия авто-DAILY); возможно, авто-календарь на входе стоит согласовать с зонами.
- Спавн смотрит на DROP IN, лавки за спиной (по ТЗ «напротив выхода») — со спавна они не видны, пока игрок не развернёт камеру. Решение за Daniil: развернуть спавн или оставить.

## FREE kiosk (builder-free-kiosk, 11.11 ~20:25 мск)
Place НЕ сохранён, без Play, ничего не загружено. Снимок «до»: `ServerStorage._Snapshots.lobby_free_before` (только `Drift_B` — единственный сдвинутый объект; киоск новый). Скрипт повтора: `tools/studio/build_lobby_free_kiosk.luau` (Edit, один вызов; пересобирает `Lobby.FreeKiosk`).
- **Где:** `workspace.Lobby.FreeKiosk`, торец ряда лавок со стороны LOCKER (+X): центр (52, Y0, 12212), развёрнут лицом к площади/спавну (на точку (30, 12170), ≈28° от ряда). Ряд лавок, зоны и декор, кроме сугроба, не трогал. До `Zone_Locker` ≈ 12.5 studs (край настила → край зоны), до лавки LOCKER ≈ 6 studs просвета. Сугроб `Decor.Drifts.Drift_B` пересекал настил — сдвинут за киоск на (68, 12226), ни с чем не пересекается.
  - Почему не впритык к SHOP: SHOP стоит в центре ряда, между лавками 6 studs, туда киоск не помещается. Ближайшее место «сбоку от ряда» — этот торец. Перенос к торцу DAILY (−X): поменять `P`/`K` в скрипте.
- **Стенд:** настил 14×10 (WoodPlanks) + ступень, бревно-кант, сугробы по стыкам. **`Structure.KioskStand`**: круглый деревянный пьедестал Ø8.6, h 2.8, Anchored, CanCollide, видимый, **тег `FreeRewardKiosk`** (ProximityPrompt и окно делает coder). На нём светящийся диск как у витрин BOARDS (DiscBase / DiscRing / DiscTop / Pool) **цвета Rare (56,152,255)**, PointLight (голубой, R14).
- **Доска:** `FreeKiosk.Board_Community` — клон `Assets.Boards.Community`, **×2.0**, стоит вертикально (нос вверх, верх деки к площади), центр ровно над диском, низ на 1.8 выше диска. Атрибуты: **`BoardId="Community"`**, **`ModelStreamingMode=Atomic`**, `ShowcaseSpin=true`, `SpinCenter`, `SpinSpeed=35`, `BobAmp=0.4`. Вращает клон `ShowcaseSpin` (Client Script в FreeKiosk), сердце Anim1 крутит BoardAnim. Тег BoardAura / AuraMode я не ставил (это делает coder, как у витрин).
- **Рама:** 2 бревенчатых столба, балка на высоте ~24.4, снег на балке и шапки на столбах, сосульки, гирлянды (провис по балке + спирали по обоим столбам, лампочки зелёные/золотые/красные/синие/белые).
- **Надписи:** `FreeSign` над балкой: «FREE» LuckiestGuy 15×6.8 studs, градиент зелёный → золотой, тёмно-зелёная обводка 9 px, объём из 3 слоёв «экструзии» + теневой слой (0.15–0.62 studs глубже, со смещением вниз), зелёный PointLight `Glow`. Под балкой на цепях деревянная табличка `SubSign` «JOIN GROUP = / FREE BOARD» (два ряда, бело-золотой текст, тёмная обводка, зелёная рамка, снег сверху).
- **Анимация:** `KioskFx` (Client Script, только внутри 260 studs от камеры): FREE качается на балке (±2.5°, 1.3 рад/с) и пульсирует (UIScale 1→1.06, свечение 0.9→1.7). Ничего не реплицирует.
- **Антураж:** кластер из 3 подарков (зелёный с золотой лентой, красный, синий сверху) слева на настиле; справа мини-снеговик (клон `Decor.Snowman` ×0.55) — отсылка к «Snow Crew».
- Бюджет: ~195 инстансов, 3 PointLight, 0 частиц.
- **Кадр `shots/lobby_free_kiosk.jpg` НЕ снят:** screen_capture 2 раза завис по таймауту 80 с (известная проблема, см. лок). Как посмотреть: камера в (8, 4893, 12160), смотреть на (14, 4892, 12214) — видно ряд лавок и киоск справа. Вблизи: (40, 4890, 12190) → (52, 4895, 12212).
- **Заказы:** vfx — блёстки/искры вокруг FREE и диска, по желанию. coder — ProximityPrompt и окно на `KioskStand` (тег), по желанию аура витрины на `Board_Community`.

## billboards v2 (builder-billboards-v2, 12.11 ~15:00 мск, правки Daniil 14:54)
Place НЕ сохранён, без Play, ничего не загружено, `ReplicatedStorage.Shared` не трогал (BoardConfig только читал). Снимок «до»: `ServerStorage._Snapshots.lobby_billboards_v2_before` (клоны FreeKiosk, Showcase, PremiumBoards, Hut_LOCKER.Dressing; теги → атрибут `_Tags`, скрипты выключены). Скрипт повтора: `tools/studio/build_lobby_billboards_v2.luau` (Edit, один вызов, повторный запуск безопасен).
- **Единый стиль = PREMIUM `PriceSign`** (клон шаблона `PremiumBoards.Item_Phantom.SignAnchor.PriceSign`): имя LuckiestGuy с градиентом цвета редкости (светлый верх → цвет → ×0.8), обводка 3 px INK + теневой слой; редкость FredokaOne цветом редкости; строка цены. Цвета редкостей = `Theme.Rarity`.
- **PREMIUM BOARDS** (5 досок): билборды уже были (ONLY  199/449/799/1499, Secret Case 99) — не менял, только `MaxDistance` 48 → **80** (как у новых, видно со спавна до NeonViper). **Заголовок секции `PREMIUM BOARDS` возвращён** (в v2 пропал вместе с аркой): `PremiumBoards.Header_PREMIUM_BOARDS` (38, 4917, 12134), билборд 30×5.5, золотой градиент, MaxD 220 — над вывеской Secret Case.
- **BOARDS** (Cash): клоны из `billboards_before` были без строки цены и 12×5 — сделал новые по шаблону PREMIUM, **10.5×5.25** (меньше, чтобы соседние не перекрывались в проекции с площади), на прежних `SignAnchor`: GLACIER / UNCOMMON / **8,000 CASH**; THUNDER / RARE / **30,000 CASH**; PHOENIX / EPIC / **150,000 CASH**; DRAGON / MYTHIC / **2,000,000 CASH** (цены из `BoardConfig.Price`; цена — зелёный градиент Cash из `Theme.Green`). **Заголовок `BOARDS` возвращён один раз** (`Showcase.SignAnchor.SectionSign`, 18×4.5, голубой градиент как в снимке), поднят 4902.9 → 4905.5, чтобы не касаться билбордов досок.
- **Snow Crew (стойка FREE)**: над доской не было места (табличка JOIN GROUP висела сразу над доской) → **верх киоска поднят на +5**: балка, снег, сосульки, гирлянда балки, табличка JOIN GROUP с цепями, большая FREE; столбы удлинены на 5, спирали лампочек по столбам растянуты. Новый `FreeKiosk.SignAnchor` (y 4903.6; доска верх ≈4900, табличка JOIN GROUP низ ≈4906.1) → билборд **SNOW CREW / RARE / FREE** (FREE — зелёный → золотой, как большая вывеска), 10.5×5.25. Атрибут `BbV2Raised` на FreeKiosk защищает от двойного подъёма. Тег `FreeRewardKiosk`, доска и скрипты не тронуты.
- **LOCKER → INVENTORY**: вывеска на коньке (`SignLetters` + `SignShadow`, те же объёмные буквы) — текст INVENTORY; доска-вывеска, планки рамки и снег расширены на 4 studs (14 → 18; лавка 24.7 шириной, в соседей не залезает); коврик `MatLabel` на полу — INVENTORY, ширина 8 → 9.4. Атрибут `Zone_Locker.Label` (LOCKER) — контракт coder/ui, не менял.
- Не трогал: надписи TAP TO BUY (делает UI-агент в коде), доски-декор внутри лавки SHOP (3 шт. у задней стены — реквизит, не товар; билборды им не ставил, чтобы не засорять ряд лавок — если надо, скажи).
- **Кадр `shots/lobby_billboards_v2.jpg` НЕ снят**: screen_capture — «Target is not reachable», затем таймаут 80 с. Как посмотреть: камера (0, 4890, 12200) → смотреть на (0, 4893, 12140) — обе витрины; на лавки и киоск: (10, 4892, 12160) → (30, 4895, 12215).

## BOARDS hut (builder-boards-hut, 12.11 ~15:55 мск, правка Daniil 15:51)
Place НЕ сохранён, `ReplicatedStorage.Shared` не трогал, ничего не загружено. Снимок «до»: `ServerStorage._Snapshots.lobby_boardshut_before` (Hut_DAILY, Zone_Daily, Showcase; теги → атрибут `_Tags`, скрипты выключены). Скрипт повтора: `tools/studio/build_lobby_boards_hut.luau` (Edit, один вызов).
- **Лавка DAILY → `Huts.Hut_BOARDS`** (x −26, тот же сруб, малиновая крыша оставлена). Вывеска на коньке, тень-слой и надпись на коврике → **BOARDS** (тот же стиль LuckiestGuy + градиент + тень). `Goods` пересобран: подарки и календарь убраны; у задней стены деревянная стойка (2 столба, 2 рейки, основание) и **3 доски за Cash ×1.6 с наклоном к стене, как в SHOP: Shark / Phoenix / Katana** (атрибут `BoardId`), плюс Glacier ×1.2 плашмя на прилавке. Доски SHOP (Dragon/Thunder/Glacier) не повторяются.
- **Зона:** `Lobby.Zone_Daily` → **`Lobby.Zone_Boards`**, `Opens="Boards"` (как было у старой зоны витрины; Section не было), `Label="BOARDS"`, тег `LobbyInteract`. Коврик (розовое кольцо) на месте, надпись BOARDS.
- **Витрина BOARDS за Cash (`Lobby.Showcase`) удалена целиком:** 4 доски Glacier/Thunder/Phoenix/Dragon, билборды, заголовок BOARDS, настил, старая `Zone_Boards`, скрипт ShowcaseSpin этой витрины. Рядом с PREMIUM BOARDS остались только Robux-доски.
- **Место витрины закрыто декором** `Decor.ShowcaseFill`: кластер ёлок L/M/S (−31,12150 / −24,12160 / −19,12148), 3 сугроба, фонарь (−15,12158). Путь от спавна к пьедесталам и вид на MOST PLAYED открыты.
- **DAILY в мире больше нет** (зоны `Opens="Daily"` нет; окно — только из HUD).
- **Play 1 (~20 с, SkipLoading=true → nil):** зон LobbyInteract 8 (было 9), телепорт в `Zone_Boards` → открылось окно досок (карточки досок с ценами). SkipLoading/RideDevAutoStart/Armed = nil.
- **Кадры:** `shots/lobby_boardshut.jpg` (со спавна на место бывшей витрины), `shots/lobby_boardshut_hut.jpg` (лавка BOARDS). На edit-кадре буквы вывесок на коньках всех трёх лавок не прорисовались (SurfaceGui на месте, Face=Front, у LOCKER/SHOP так же) — особенность screen_capture, не правки.

## premium small (builder-premium-small, 17.11 ~22:00 мск, правка Daniil 17.11)
Place НЕ сохранён, `ReplicatedStorage.Shared` не трогал, ничего не загружено. Снимок «до»: `ServerStorage._Snapshots.premium_small_before` (клоны `PremiumBoards` и `FreeKiosk`; теги → атрибут `_Tags`, скрипты выключены). Пол витрины (Terrain) Y ≈ 4880.9, верх дисков ≈ 4881.8.
- **PREMIUM BOARDS:** доски ×2.4 → **×1.6** (NeonViper/Comet/Phantom/Celestial), Secret Seraph ×2.8 → **×1.9** (`Model:ScaleTo`). Центр AABB доски строго над центром диска, низ на 1.0 над диском (было 2.2) → доски занимают пол+1.9…12 (Seraph …14.4). `SpinCenter` пересчитан → вращение вокруг оси диска, SpinSpeed/BobAmp не менял. Тег `BoardAura`, `AuraMode=Showcase`, `BoardId`, `Rarity`, `ShowcaseSpin` на месте.
- **Билборды** (`SignAnchor.PriceSign`): 17×8.5 → **10.5×5.25 studs** (как у BOARDS/Snow Crew), низ на 0.9 над верхом доски (запас на покачивание 0.6). Верх билборда ≈ **пол+17…18** (Seraph ≈ пол+20.6); было ≈ пол+26…29. MaxDistance 80 не менял.
- **Заголовок `Header_PREMIUM_BOARDS`**: 4917 → **4904.8** (на 0.6 выше самого высокого билборда Seraph), верх ≈ пол+27 (было ≈ пол+39).
- **Snow Crew (FreeKiosk):** доска ×2.0 → **×1.6**, низ на месте (стойка), центр над диском, `SpinCenter` пересчитан; билборд SNOW CREW опущен вслед (низ +0.9 над доской). Верх киоска/табличка JOIN GROUP не трогал (подняты в billboards v2 — теперь над доской есть свободное место, можно опустить по желанию).
- **Не выполнено «верх билборда ≤ 9–10 studs над полом»:** физически не помещается — доска ×1.6 сама стоит до пол+11…12 (Seraph ×1.9 — до 14.4), билборд над ней ещё 5.25. Варианты, если нужно ниже: (а) билборд сбоку/перед диском на высоте ~пол+4…9; (б) доски ×1.2; (в) доски с наклоном. Решение — Daniil.
- **Перекрытие со спавна:** ряд уходит от спавна вглубь, поэтому ближний билборд Celestial в проекции частично перекрывает Phantom/Secret Case и заголовок (было и до правки). С площади ближе к витрине читаются все.
- **Play 1 (~20 с, SkipLoading=true → nil):** `LobbyBuyPrompt` на DiscTop у 4 досок (Phantom/NeonViper/Comet/Celestial, Enabled, MaxActivationDistance 12) на месте; у Seraph промпта нет и не было (зона `Zone_Seraph` → CASES); у FreeKiosk промпт есть. Ауры на клиенте: Phantom 3, Seraph 6, Comet 2, Celestial 3 эмиттера; у NeonViper частиц нет — у неё только Highlight `Outline`, в `BoardAura.luau` нет записи NeonViper (не связано с масштабом, заказ coder/vfx при желании). SkipLoading/RideDevAutoStart/Armed = nil.
- **Кадр:** `shots/premium_small.jpg` — со спавна, высота глаз (камера (2, 4887, 12186) → (26, 4890, 12134)).

## premium low signs (builder-premium-lowsigns, 17.11 ~22:25–23:05 мск)
Place НЕ сохранён, `ReplicatedStorage.Shared` не трогал, ничего не загружено. Снимок «до»: `ServerStorage._Snapshots.premium_lowsigns_before` (клоны `PremiumBoards` + `FreeKiosk`, теги → `_Tags`, скрипты выключены). Пол витрины ≈ 4880.9.
- **Таблички PREMIUM (5 шт.)** сняты сверху досок и поставлены на низкие стойки `Item_*/SignStand` (Base + неоновое кольцо цвета диска, тонкий Post, неоновый Collar; CanCollide/CanQuery = false — игрок не цепляется). Билборд `SignAnchor.PriceSign` 10.5×5.25 → **8.4×4.2**, низ на пол+3.0, верх пол+7.2, LightInfluence 0. Место — передний угол диска со стороны дорожки (центр дуги витрины (0, 12134)): 6.5 studs от центра диска к дорожке + 5.5 вбок, чтобы табличка не закрывала доску. **Celestial** (ближний к спавну) — табличка со стороны спавна (+Z), иначе со спавна она ложилась на Phantom.
- **MaxDistance 80 → 36** у табличек досок: со спавна видна только ближняя Celestial (остальные проявляются при подходе), с площади перед витриной видны все 4 ближние. Наложений табличка-на-табличку нет ни со спавна, ни с середины дорожки, ни перед витриной (кадры ниже, проверены). С диагонали (середина дорожки) табличка Phantom/Secret частично заходит на низ своей доски — небольшая, доска читается.
- **Заголовок PREMIUM BOARDS** не трогал (4904.8, пол+24) — теперь он один наверху, ничем не перекрыт.
- **Celestial «без доски»:** модель есть и видна (Edit и клиент Play: Board_Celestial, 4 части, Transparency 0, `ModelStreamingMode=Atomic`, PremiumBoards Atomic, Lobby Persistent). Причина на кадре — оптический обман: доска висела на 0.86 над диском + покачивание 0.6, с высоты глаз её низ проецируется на дальний край диска, и она выглядит стоящей на диске Phantom. Исправление: все 5 досок опущены — зазор до диска **0.3**, `BobAmp` 0.6 → **0.3**, `SpinCenter` пересчитан. На новом кадре со спавна доска читается над своим диском.
- **FREE (Snow Crew):** табличка 8.4×4.2 парит перед стойкой над ступенькой (6 studs вперёд от центра диска, центр = настил+3.9), доска над ней видна целиком; MaxDistance 60. **Баг исправлен:** у `FreeKiosk.SignAnchor.PriceSign` был атрибут `ProductKey=Board.Phantom` — клиентский ShowcaseSpin заменял бы «FREE» на цену Phantom; атрибут снят, в Play надпись = FREE.
- Сохранено: теги `BoardAura`, `AuraMode/BoardId/Rarity/ShowcaseSpin`, `LobbyBuyPrompt` на DiscTop, зоны `Zone_*` (LobbyInteract = 8), `FreeRewardKiosk`.
- **Play 1 (~25 с, SkipLoading=true → nil):** 5 досок на месте, промпты Phantom/NeonViper/Comet/Celestial включены, у Seraph промпта нет (зона CASES, как было), FreeKiosk — промпт есть, цена FREE; ауры: Phantom 3, Seraph 4, Comet 2, Celestial 3 эмиттера, NeonViper 0 (как и раньше — нет записи в BoardAura). В Play со спавна кадр закрыл попап DAILY, поэтому кадры сняты в Edit с той же геометрией. SkipLoading/RideDevAutoStart/Armed = nil.
- **Кадры:** `shots/premium_lowsigns_spawn.jpg` (со спавна, камера (2, 4887, 12186)), `shots/premium_lowsigns_front.jpg` (перед витриной на уровне глаз, (0, 4888, 12140)), доп. `shots/premium_lowsigns_kiosk.jpg` (стойка FREE).
- Заметка: заголовок PREMIUM BOARDS с площади перед витриной слегка касается вывески TOP SPENDERS (табло за витриной) — не моё, при желании сдвинуть табло.

## premium above (откат low signs, решение Daniil 17.11 ~23:10 мск)
Place НЕ сохранён, Shared не трогал. Низкие стойки отклонены → **откат**: `SignStand` (основание/кольцо/стойка/колечко) удалены у всех 5 досок. Билборды `SignAnchor.PriceSign` снова прямо над доской по центру диска; размер **10.5×5.25**, `MaxDistance 80`, коллизии/LightInfluence — как в снимке `premium_lowsigns_before`. Низ билборда = верх доски + BobAmp + 0.6 → зазор ≥0.3 даже в верхней точке покачивания; так как доски ниже, билборды на ~0.56 ниже, чем в premium_small (Seraph верх ≈ пол+20). FREE (Snow Crew): билборд снова над доской (4900.87), размер 10.5×5.25, MaxDistance 80.
- **Оставлено:** доски опущены (зазор 0.3, BobAmp 0.3, SpinCenter пересчитан), снята привязка `ProductKey=Board.Phantom` у FREE (в Play = FREE), ауры/теги/промпты/зоны.
- **Заголовок PREMIUM BOARDS:** 4904.8 → **4907.3** (+2.5) — с площади перед витриной больше не касается вывески TOP SPENDERS.
- **Со спавна наложение вернулось** (как в premium_small): ближний билборд Celestial перекрывает заголовок и билборды Phantom/Secret Case. Небольшим сдвигом это не убрать: заголовок пришлось бы поднять примерно на +10 (обратно к ≈4917). Как убрать, если нужно: (а) MaxDistance дальних табличек ~36–40 (проявляются при подходе), (б) поднять заголовок высоко, (в) таблички сбоку. Решение — Daniil.
- **Play 1 (~15 с, SkipLoading=true → nil):** 5 досок на месте, промпты 4 досок включены (у Seraph промпта нет — зона CASES), стоек нет, FREE = FREE. SkipLoading/RideDevAutoStart/Armed = nil.
- **Кадры:** `shots/premium_above_spawn.jpg` (со спавна), `shots/premium_above_front.jpg` (перед витриной, уровень глаз).

## premium no header (решение Daniil 17.11 ~23:20 мск)
`Lobby.PremiumBoards.Header_PREMIUM_BOARDS` (невидимая Part + BillboardGui SectionSign; опор не было) удалён. script_grep `Header_PREMIUM` / `SectionSign` — ссылок нет, Play не нужен. Больше ничего не менял; Shared не трогал; SkipLoading/RideDevAutoStart/Armed = nil; Place не сохранён. Кадр: `shots/premium_noheader_spawn.jpg`.
