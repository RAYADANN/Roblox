# 3D: доска сообщества Community — «Snow Crew» (агент 3d community, 11.11)

Blender → FBX → Open Cloud (**Approved**) → `ReplicatedStorage.Assets.Boards.Community`. **Place НЕ сохранён** (сохраняет Daniil). Play не запускал, временных объектов нет.
`BoardConfig`: добавлена строка (после Weekly) + в комментарий типа `Source` добавлен `"Group"`:
```lua
{ Id = "Community", Name = "Snow Crew", Rarity = "Rare", MaxSpeed = 110, Stability = 1.12, Grip = 1.20, Price = 0, RobuxOnly = true, Source = "Group", Order = 30 },
```
Статы: между Thunder (112/1.12/1.18) и Shark (108/1.12/1.22).

Кадр-лист: `docs/reports/shots/board_community_sheet.png` (3/4, крупно «команда» снежков, сверху, база). Рендеры: `shots/boardsC/Community_hero.png` (прозрачный фон, для UI награды), `_showcase.jpg`, `_top.png`, `_base.png`, `_crew.png`.

## Ассеты
| Что | id |
|---|---|
| Модель (FBX, Open Cloud) | **124396283313568** (атрибут `AssetId`) |
| Текстура (TextureID у Board) | rbxassetid://137872728109839 |
| Меши | Board 95378991522877 · Neon 114405474484037 · Neon2 135565838087651 · Anim1 72427449336361 |

## Дизайн
- **Силуэт**: нос — сердце (две круглые доли с вырезом по центру); хвост — три круглых «снежка». Сверху не похожа ни на одну доску.
- **Топшит** (белый → ледяной голубой, 60/30/10: белый / синий / золото): синие канты по бортам под голубым неоном (неон читается на белом), фон из снежинок-сердечек (лучи заканчиваются сердечками), у носа синее сердце со снежинкой, за передней ногой две варежки «дай пять» со вспышкой, по центру SNOW CREW (тёмно-синий, белая обводка — между креплениями, не перекрывается), у хвоста золотая звезда в синем значке, снежный сугроб.
- **3D**: на трёх долях хвоста — «команда» из трёх снежков-человечков (шапки-бини с помпоном, глаза, улыбка, нос-морковка; лица смотрят назад — их видит игровая камера за спиной); над носом парящее ледяное сердце (Anim1); золотой ободок значка-звезды.
- **База**: синий градиент, большая снежинка-сердечко в кольце, SNOW CREW, звезда.
- Брендов и логотипа Roblox нет.

## Устройство модели (как Weekly/v4, код не меняется)
Model `Community`: PrimaryPart `Community_Board` (SmoothPlastic, текстура 1024), `Community_Neon` #5FD8FF (канты + контур сердца на носу), `Community_Neon2` #FFD54A (звезда значка), `Community_Anim1` (Neon #4FCBFF, сердце). Anchored, CanCollide/Query/Touch=false, Massless, неон CastShadow=false.
Нос = +Z, pivot (0,0,0) = центр низа; PivotOffset у Board = `CFrame.new(-Position)`, у остальных identity — проверено `PivotTo` с поворотом (ошибка 0.0000, FootFront ровно (0, 0.168, 0.95)).
Attachments (мировые от pivot): `FootFront` (0, 0.168, +0.95), `FootBack` (0, 0.168, −0.95), `TrailPoint` (0, 0.271, −2.96).
Атрибуты модели: `AssetId`, `Rarity=Rare`, `DisplayName=Snow Crew`, `BoardVersion=4`. Anim1: `Spin=true`, `SpinSpeed=70`, `SpinAxis=(0,1,0)`, `BobAmp=0.05`, `BobPeriod=2.2` (читает BoardAnim). HueCycle нет.

## Бюджет
4.9k треуг. (доска+снежки 4.1k, неон 0.7k, сердце 0.16k), 4 MeshPart, 1 текстура 1024. Габариты: ширина ±0.70, длина ±3.02, высота ≤ 0.86 (помпон / сердце). Всё 3D вне креплений (|y| ≥ 1.5).

## Что поправил после первого прохода
1. Надпись SNOW CREW перекрывалась передним креплением — уменьшена и уложена между креплениями.
2. Варежки «дай пять» залезали под крепление — сдвинуты к носу, уменьшены.
3. Синие канты были слишком широкие (белая дека превращалась в узкую полосу) — сужены, к носу/хвосту плавно расходятся.
4. Снежки были мелкие и терялись — крупнее на 20%, лица на внешней стороне.
5. Бюджет 5.6k → 4.9k (меньше сегментов у снежков, реже точки неон-кантов).

## Честно: что слабее
- Референсы из топ-игр 2026 не собирал — планка = Weekly-доски (`boards_weekly_sheet.png`).
- Кадров из Studio нет — проверка данными (части, материалы, PivotTo, точки ног).
- Снежки на рендере сероватые (тень от студийного света) и низкополигональные с гранями — в стиле остальных досок.
- Логику выдачи за группу + лайк (Source = "Group": проверка членства, кнопка/UI) не делал — это coder-systems/ui. Пока доска есть в конфиге, но выдать её нечем.

## Файлы
- `assets/models/boardsC/Community.fbx`, `Community_color.png`, `boardsC.blend`, `asset_ids.json`.
- `tools/blender/boardsC_spec.py` (форма, цвета, неон, ANIM), `boardsC_textures.py` (VM: `python3 tools/blender/boardsC_textures.py assets/models/boardsC`), `boardsC_build.py` (Blender: `build_all(); export_all(); save_blend()`; рендер `setup_showcase(); render_v4("Community")`), `boardsC_sheet.py` (VM: `python3 tools/blender/boardsC_sheet.py docs/reports/shots`).
