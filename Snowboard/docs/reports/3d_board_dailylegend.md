# 3D: награда 7-го дня DAILY — DailyLegend «Golden Week» (агент 3d dailylegend, 12.11)

Blender → FBX → Open Cloud (**Approved**) → `ReplicatedStorage.Assets.Boards.DailyLegend`. **Place НЕ сохранён** (сохраняет Daniil). Play не запускал, временных объектов нет, `ReplicatedStorage.Shared` не трогал (Rojo синкнул сам: BoardConfig и BoardAura в Studio = диск, DailyLegend есть).

`BoardConfig` (после Community, + в комментарий типа `Source` добавлен `"Daily"`):
```lua
{ Id = "DailyLegend", Name = "Golden Week", Rarity = "Legendary", MaxSpeed = 128, Stability = 1.40, Grip = 1.30, Price = 0, RobuxOnly = true, Source = "Daily", Order = 31 },
```
Статы = Hover (≤ Dragon 138/1.40/1.50).

`BoardAura.DailyLegend` (Legendary, Approved = true): 1 слой — фонтан золотых искр-звёздочек (Sparkle) вверх с деки, падают обратно (acc −5), + свет #FFC846 (Range 7, Brightness 1.3) + звёздные блики Glint 0.8 (чуть чаще остальных Legendary — «наградная»). Только существующие текстуры.

Кадр-лист: `docs/reports/shots/board_dailylegend_sheet.png` (3/4, вид сзади (сторона игровой камеры), сверху, база). Рендеры: `shots/boardsD/DailyLegend_hero.png` (прозрачный фон — для UI награды DAILY), `_close.png`, `_top.png`, `_base.png`.

## Ассеты
| Что | id |
|---|---|
| Модель (FBX, Open Cloud) | **127801252291597** (атрибут `AssetId`) |
| Текстура (TextureID у Board) | rbxassetid://113585074065025 |
| Меши | Board 114003911164964 · Neon 82858545443152 · Neon2 92581486061962 · Anim1 74254997795869 |
Все 4 меша и текстура — `GetAssetFetchStatus = Success` (Edit, PreloadAsync).

## Дизайн
- **Силуэт**: нос — «солнечная корона» (круглая арка с 7 лучами-зубцами); хвост — веер из 5 лучей-«крыльев». Не похожа ни на одну доску.
- **Топшит** (золото 60 / королевский фиолетовый 30 / белый 10): золотой градиент с лучами солнца от носа по всей деке, фиолетовые полосы по бортам (на них читается золотой неон-кант), 6 фиолетовых «ячеек календаря» под звёздами, у носа нарисованное солнце, на хвосте фиолетовый медальон с лавровыми ветками и веер лучей, по центру GOLDEN WEEK (фиолетовый, белая обводка, между креплениями).
- **3D**: над носом **солнечный диск** (12 лучей, неон #FFB52A) в золотом кольце на стойке — **крутится в своей плоскости** (ось = нос, игрок сзади видит вращающееся солнце); **7 золотых звёзд**: 6 «дней» по бортам (двухтонные, с бликовой гранью) + большая 7-я на фиолетовом постаменте с белым камнем; **5 золотых лучей-крыльев** веером из 7-й звезды на хвосте (с неоновыми прожилками).
- **Неон**: Neon #FFC23A — светящийся золотой кант по всему контуру (вкл. корону и веер); Neon2 #FFF2B8 — ореолы вокруг 7 звёзд + камень.
- **База**: золото → фиолет, большое солнце, дуга из 7 звёзд (7-я белая, крупнее), GOLDEN WEEK.
- Брендов и логотипов нет.

## Устройство модели (как Community/Weekly v4, код не меняется)
Model `DailyLegend`: PrimaryPart `DailyLegend_Board` (SmoothPlastic, текстура 1024), `DailyLegend_Neon`, `DailyLegend_Neon2`, `DailyLegend_Anim1` (Neon). Anchored, CanCollide/Query/Touch=false, Massless, неон CastShadow=false.
Нос = +Z, pivot (0,0,0) = центр низа; PivotOffset у Board = `CFrame.new(-Position)`, у остальных identity — проверено `PivotTo` с поворотом (ошибка 0.00000).
Attachments (мировые от pivot): `FootFront` (0, 0.168, +0.95), `FootBack` (0, 0.168, −0.95), `TrailPoint` (0, 0.289, −2.96).
Атрибуты модели: `AssetId=127801252291597`, `Rarity=Legendary`, `DisplayName=Golden Week`, `BoardVersion=4`. Anim1: `Spin=true`, `SpinSpeed=60`, **`SpinAxis=(0,0,1)`** (вращение в плоскости диска), `BobAmp=0.04`, `BobPeriod=2.6`. HueCycle нет (золото не должно переливаться).

## Бюджет
5.5k треуг. (доска + 3D 4.0k, неон 0.8k, звёзды-ореолы 0.5k, солнце 0.2k), 4 MeshPart, 1 текстура 1024. Чуть выше ориентира 5k (Tiger 4.3k) — из-за 7 звёзд и кольца; урезано с 6.3k (меньше сегментов кольца/постамента, 4 бусины вместо 8).
Габариты: ширина ±0.85 (лучи хвоста), длина −3.18…+3.06, высота ≤ 1.16 (верх кольца солнца — выше Community 0.86; стоит на носу, ноги не задевает). Всё 3D вне креплений; звёзды «дней» у бортов (x ±0.44) на y = ±1.55 и 0.

## Что поправил после первого прохода
1. Бюджет 6.3k → 5.5k.
2. Неон солнца был бледно-кремовым (#FFD045 выбеливается) — насыщеннее #FFB52A.
3. Звёзды на базе налезали на надпись — перенесены дугой под солнце.
4. Вставка: LoadAsset ставит модель не в origin — первый сдвиг по bbox ушёл не туда (низ на 2.54), исправлено вторым шагом по низу частей; скрипт `tools/studio/insert_board_dailylegend.luau` уже с правильной логикой.

## Честно: что слабее
- Референсы из топ-игр 2026 не собирал — планка = Legendary/Mythic доски проекта (Comet/Hover, Celestial, Seraph).
- Кадров из Studio нет (screen_capture у всех агентов висит) — проверка данными: части, материалы, PivotTo, точки ног, статус загрузки.
- Солнце-неон — плоская заливка без рисунка лица/граней (Neon не берёт текстуру); объём даёт золотое кольцо.
- Студия ~15 мин была в чужом Play — ждал, ничего в Play не трогал.
- Логику выдачи на 7-й день (DailyConfig/DailyService: выдать DailyLegend, UI карточки дня 7 с `_hero.png`) не делал — это coder-systems/ui. Доска в конфиге и в Assets, выдать её пока нечем.

## Файлы
- `assets/models/boardsD/DailyLegend.fbx`, `DailyLegend_color.png`, `boardsD.blend`, `asset_ids.json`.
- `tools/blender/boardsD_spec.py` (форма, цвета, неон, ANIM), `boardsD_textures.py` (VM: `python3 tools/blender/boardsD_textures.py assets/models/boardsD`), `boardsD_build.py` (Blender: `build_all(); export_all(); save_blend()`; рендер `setup_showcase(); render_v4("DailyLegend"); render_close()`; перед экспортом после рендера — `G4["_only"](None)`), `boardsD_sheet.py` (VM: `python3 tools/blender/boardsD_sheet.py docs/reports/shots`).
- `tools/studio/insert_board_dailylegend.luau` — вставка/пересборка модели в Assets.Boards (Edit).
