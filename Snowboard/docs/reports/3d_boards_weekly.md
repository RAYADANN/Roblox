# 3D: 3 доски витрины недели — WeeklyAurora / WeeklyCandy / WeeklyTiger (агент 3d weekly, 11.11)

Blender → FBX → Open Cloud (все 3 **Approved**) → `ReplicatedStorage.Assets.Boards.<Id>`. **Place НЕ сохранён** (сохраняет Daniil). Play не запускал, временных объектов нет.
`BoardConfig`: у трёх Weekly-досок снят `Placeholder = true` (плюс обновлён комментарий-заголовок над ними). Имена/редкости/статы не трогал.

Превью: `docs/reports/shots/boards_weekly_sheet.png` (3/4 + сверху + база). Рендеры: `shots/boardsW/<Id>_showcase.jpg` (тёмная студия), `<Id>_hero.png` (прозрачный фон — для UI витрины), `<Id>_top.png`, `<Id>_base.png`.

## Каталог
| Id | Name (BoardConfig) | Rarity | assetId | Neon / Neon2 | Анимация (атрибуты) |
|---|---|---|---|---|---|
| WeeklyAurora | Polar Light | Epic | 88097902063212 | #3DFFB0 — 3D-«занавесы» сияния за задней ногой + волны по бортам, **HueCycle 8 с** / #D8F6FF — звёзды, полярная звезда на носу | `WeeklyAurora_Anim1` ледяная снежинка над носом (Neon #BDF4FF): Spin 60°/с, BobAmp 0.06, BobPeriod 2.5 |
| WeeklyCandy | Candy Rush | Epic | 104342353909392 | #FF4FD8 — кант по бортам / #6BFFE1 — светящиеся посыпки, **HueCycle 3 с** | `WeeklyCandy_Anim1` мятный леденец-«свирл» на носу, 120°/с; `WeeklyCandy_Anim2` такой же на хвосте, −120°/с |
| WeeklyTiger | Tiger Claw | Legendary | 119307229300573 | #FF5A1F — три следа когтей поперёк деки + «клыки» по бортам хвоста / #FFD23B — глаза | — (Legendary-«вес» за счёт 3D: уши, 6 когтей, клыки) |

Имена в концепте лида («Aurora Borealis», «Tiger Strike») не совпадают с `BoardConfig.Name` («Polar Light», «Tiger Claw») — на деке и в атрибуте `DisplayName` стоят имена из BoardConfig. Переименовать — решение lead/Daniil (надпись на топшите/базе тогда перерисовать, 5 мин).

## Дизайн (силуэт сверху + топшит + база)
- **Polar Light**: хвост-«ласточкин хвост» (концы занавеса), волнистые борта, на носу ледяные шипы-кристаллы (3D-кластеры). Топшит: ночное небо, 4 переливающиеся ленты сияния (зелёный → бирюза → фиолет), звёзды, заснеженный хребет с елями у хвоста. База: градиент сияния + снежинка-эмблема.
- **Candy Rush**: конфета в фантике — круглое тело, перетяжки-узлы (3D), веерные фантики с зубчатым краем и 3D-складками. Топшит: красно-бело-розовые полосы карамели, посыпка, розовая лента с надписью. 3D: 6 мармеладок по бортам, 2 вращающихся мятных леденца. База: мятно-розовый градиент, большой леденец.
- **Tiger Claw**: нос — голова тигра с поднятыми 3D-ушами (розовая внутренняя часть), бровями, носом, клыками; хвост — зубцы-когти; из бортов у хвоста торчат 3 + 3 загнутых когтя. Топшит: оранжевый мех с чёрными полосами, белая морда, жёлтые глаза, тёмные рваные борозды под неоновыми следами когтей. База: чёрная с оранжевыми полосами, эмблема «три когтя».

## Устройство модели (как v4, код не меняется)
Model `<Id>`: PrimaryPart `<Id>_Board` (SmoothPlastic, текстура 1024 встроена), `<Id>_Neon`, `<Id>_Neon2` (Neon, CastShadow=false), `<Id>_AnimN`. Anchored, CanCollide/Query/Touch=false, Massless. Нос = +Z, pivot (0,0,0) = центр низа; PivotOffset у Board = `CFrame.new(-Position)`, у остальных identity — проверено `PivotTo` с поворотом (ошибка 0.0000).
Attachments в `<Id>_Board` (мировые от pivot): `FootFront` (0, 0.168, +0.95), `FootBack` (0, 0.168, −0.95), `TrailPoint` (0, хвост+0.02, −2.96).
Атрибуты модели: `AssetId`, `Rarity`, `DisplayName`, `BoardVersion=4`. Атрибуты анимации — те же имена, что читает `BoardAnim.client.luau` (Spin/SpinSpeed/SpinAxis/BobAmp/BobPeriod, HueCycle/HuePeriod/HueOffset). Центр Anim-частей = их Position (меши симметричны вокруг оси).

## Бюджет
Треуг.: Aurora 3.9k (доска 2.3k + неон 1.2k + снежинка 0.3k), Candy 4.3k, Tiger 4.3k — в пределах 5k (как v4). 3–5 MeshPart, 1 текстура 1024.
Габариты: ширина ±0.92 (Aurora), ±0.86 (Candy), ±1.02 (когти Tiger); высота ≤ 0.69 (снежинка). Всё 3D — вне креплений (|y| ≥ 1.5) или у бортов (мармеладки на ±0.55) — ноги не задевают.

## Что поправил после первого прохода
1. Tiger: полосы рисовались от края текстурного окна (±1.5) — на узкой деке были видны только хвостики; полосы перенесены к бортам (±0.8 → внутрь), теперь мех читается.
2. Aurora: ленты сияния на тёмном фоне в рендере почти пропадали — ленты в 2 раза шире, ярче, фон светлее.
3. Candy: ореолы под неон-посыпкой заливали полосы молочной дымкой — ореол оставлен только под кантом, надпись перенесена на контрастную розовую ленту.

## Честно: что слабее
- Референсы из топ-игр 2026 не собирал — планка = v4 (`boards_v4_sheet.png`).
- Кадров из Studio нет (screen_capture вешал Studio) — проверка данными: части, материалы, цвета, PivotTo, точки ног.
- HueCycle у Aurora — полный круг HSV (в какой-то момент занавесы станут оранжево-красными). Если нужно только зелёный→фиолет, это правка кода BoardAnim (диапазон hue), не модели.
- Tiger без анимации; при желании coder может пульсировать Transparency у Neon (атрибута для этого в коде нет).

## Файлы
- `assets/models/boardsW/<Id>.fbx`, `<Id>_color.png`, `boardsW.blend`, `asset_ids.json`.
- `tools/blender/boardsW_spec.py` (формы, цвета, неон, ANIM/HUE), `boardsW_textures.py` (VM: `python3 tools/blender/boardsW_textures.py assets/models/boardsW`), `boardsW_build.py` (Blender: `build_all(); export_all(); save_blend()`; рендер `setup_showcase(); render_v4(Id)`; перед экспортом после рендера — `G4["_only"](None)`), `boardsW_sheet.py` (VM: `python3 tools/blender/boardsW_sheet.py docs/reports/shots`).
- `docs/reports/shots/boardsW/_tex_check.png` — служебный кадр проверки, удалить нельзя (нет прав на удаление), можно игнорировать.
