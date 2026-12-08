# 3D v4: 8 досок — Secret Case (5) + Robux (3) (агент 3d v4, 11.11)

Blender → FBX → Open Cloud (все 8 **Approved**) → `ReplicatedStorage.Assets.Boards.<Id>`. **Place НЕ сохранён** (сохраняет Daniil). Play не запускал, временных объектов в place нет.

Превью: `docs/reports/shots/boards_v4_sheet.png` (витрина 3/4 + силуэты сверху), `shots/boards_v4_base.png` (база).
Витринные рендеры: `shots/boards4/<Id>_showcase.jpg` (тёмная студия, bloom), плюс `<Id>_hero.png` (прозрачный фон для UI/магазина), `<Id>_top.png`, `<Id>_base.png`.

## Каталог (для coder-systems)
| Id | Name | Rarity | Источник | assetId | Neon / Neon2 | Анимация |
|---|---|---|---|---|---|---|
| Seraph | Prism Seraph | **Secret** | Case | 79747502688958 | #FFE9A8 (края перьев + кант, **HueCycle 4 с**) / #9FF4FF (ромбы) | `Seraph_Anim1` нимб над носом (Neon #FFE58A), 90°/с; `Seraph_Anim2` радужная призма над хвостом, −120°/с + качание ±0.08, период 2 с |
| GalaxyWhale | Galaxy Whale | Mythic | Case | 108088701184577 | #8FE8FF (созвездие) / #FF7AD9 (фонтан из звёзд) | — (по желанию: пульс Transparency у Neon2) |
| VoidReaper | Void Reaper | Mythic | Case | 120623939081782 | #B04CFF (лезвие, руны) / #7CFF4F (глаза черепа) | — (по желанию: пульс Neon2) |
| Kraken | Abyss Kraken | Legendary | Case | 107745107438049 | #3DFFE0 (биолюминесценция) / #FFE14A (глаза) | — |
| Mecha | Mecha Core | Legendary | Case | 100358407851480 | #4FD8FF (реактор, вентиляция) / #FF8A1F (дюзы) | `Mecha_Anim1` турбина между креплениями, 540°/с (можно ×скорость доски) |
| Celestial | Celestial | Mythic | Robux | 121884206927719 | #FFD86B (звезда-солнце) / #5CF2FF (луна, зодиак) — **обе HueCycle 6 с, Neon2 со сдвигом 0.5** | `Celestial_Anim1` орбита с 4 планетами вокруг носа, 45°/с |
| Phantom | Phantom | Mythic | Robux | 114087915632569 | #7FFFE8 (глаза, души) / #C7A6FF (3D-языки призрачного пламени на хвосте) | — (по желанию: пульс Transparency 0↔0.4 у Neon2) |
| NeonViper | Neon Viper | Epic | Robux | 136546518007638 | #39FF6A (зигзаг по хребту, борта) / #FFE14A (глаза, раздвоенный язык) | — |

Robux-линейка вместе с Comet (Legendary): Neon Viper (Epic) → Comet (Legendary) → Phantom / Celestial (Mythic).
**Secret** — новая редкость (выше Mythic): добавить в `BoardConfig.Rarity`; цвет на превью — радужный бейдж (предложение: переливающийся градиент, база #FFFFFF).

Предложение статов (MaxSpeed/Stability/Grip, решает coder-systems/lead): NeonViper 124/1.20/1.32, Kraken 132/1.38/1.40, Mecha 134/1.42/1.30, GalaxyWhale 138/1.45/1.45, VoidReaper 142/1.30/1.50, Phantom 140/1.40/1.48, Celestial 140/1.45/1.45, Seraph 146/1.50/1.55.

## Устройство модели (как у v3)
Model `<Id>`: PrimaryPart `<Id>_Board` (SmoothPlastic, текстура 1024 встроена), `<Id>_Neon`, `<Id>_Neon2` (Material Neon, CastShadow=false), `<Id>_Anim1/2` (у Mecha, Celestial, Seraph). Anchored, CanCollide/Query/Touch=false, Massless. Нос = +Z модели, pivot (0,0,0) = центр низа, без поворота; PivotOffset исправлен (у Board = `CFrame.new(-Position)`, у остальных identity; проверено `PivotTo` с поворотом — доска лежит ровно).
Attachments в `<Id>_Board` (мировые от pivot): `FootFront` (0, 0.168, +0.95), `FootBack` (0, 0.168, −0.95), `TrailPoint` (0, хвост+0.02, хвост) — как у v1/v3, код посадки не меняется.
Атрибуты модели: `AssetId`, `Rarity`, `DisplayName`, `BoardVersion=4`.
Атрибуты анимации (на частях, код читает их, имена фиксированы):
- `<Id>_AnimN`: `Spin=true`, `SpinSpeed` (°/с), `SpinAxis=Vector3(0,1,0)` (вверх модели), у Seraph_Anim2 ещё `BobAmp=0.08`, `BobPeriod=2`.
- `<Id>_Neon/Neon2`: `HueCycle=true`, `HuePeriod` (с), `HueOffset` (0..1) — перелив цвета по кругу HSV (S/V брать из исходного цвета, S≥0.6).
Центр каждой Anim-части = её Position (меш симметричен вокруг оси), поэтому вращение «на месте»:
```lua
-- один раз: local base = board.PrimaryPart.CFrame:ToObjectSpace(part.CFrame)
-- если доска приварена: заменить WeldConstraint Anim-части на Weld (Part0=PrimaryPart, Part1=part, C0=base) и на клиенте:
weld.C0 = CFrame.new(base.Position + Vector3.new(0, bob, 0)) * CFrame.Angles(0, math.rad(speed) * t, 0) * base.Rotation
-- в превью/лобби (Anchored): part.CFrame = board.PrimaryPart.CFrame * <то же выражение>
-- hue: part.Color = Color3.fromHSV((h0 + t / period + offset) % 1, s0, v0)
```
Анимацию крутить только на клиенте (RenderStepped), для досок в кадре/ближе ~150 stud.

## Бюджет
Треуг. (доска+неон+anim): NeonViper 3.5k, Kraken 4.7k, Mecha 2.7k, GalaxyWhale 3.6k, VoidReaper 3.5k, Phantom 4.2k, Celestial 4.1k, Seraph 4.1k. 4–6 MeshPart на доску, 1 текстура 1024. Выше v3 (≤3.2k) — платные/кейсовые доски, 1 на игрока; в бюджете 5k.
Габариты: ширина ≤ ±1.12 (крылья Seraph ±1.38, крюк Reaper −1.40 по X), высота 3D ≤ 0.98 (языки Phantom, перья Seraph) — ноги не задевают, всё за пределами креплений.

## Сравнение с v1/v3 → 3 слабых места исправлено
1. **Void Reaper не читался как коса** (на первом проходе крюк на носу был коротким, доска выглядела обычной): крюк удлинён и загнут назад (−1.40 по X), светлая стальная кромка лезвия, неон идёт по режущей кромке до острия; череп выше и объёмнее, глаза-неон вынесены вперёд, рога.
2. **Seraph (Secret) выглядел серым** рядом с тёмными Mythic: перламутровые переливы сделаны насыщеннее (розовый/голубой/золотой/фиолетовый), перья чередуются белое/золотое, призма увеличена (0.42×0.64) — теперь самая яркая и «дорогая» доска сета + анимация нимба/призмы + перелив неона.
3. **Щупальца Kraken терялись** (тёмно-фиолетовые на тёмном): цвет светлее (#D24A96), толще на 25%, присоски по внутренней стороне.
Против v3 в целом: у v3 почти все детали — плоская графика, 3D только у части досок, неона один слой. В v4 у каждой доски 3D-силуэт сверху (крылья, щупальца, череп, языки пламени, турбина, орбита), два неон-слоя, светящиеся ореолы под неоном нарисованы в текстуре (читается и без bloom), база с эмблемой, витринные рендеры на тёмном фоне (v3-лист был блёклым на светлом).

## Честно: что слабее
- Референсы: новых кадров из топ-игр 2026 с фантазийными досками не собирал; сравнение с v1/v3 и `docs/references/boards_3d`.
- Кадров из Studio нет (screen_capture в прошлых сессиях вешал Studio) — проверка данными: части, материалы, PivotTo, точки ног. Посмотреть: `Assets.Boards.Seraph` → вставить в workspace.
- Анимации и перелив — только атрибуты; код вращения/hue пишет coder-systems по сниппету выше.
- Celestial: неон-звезда и солнце в одном меше `Celestial_Neon` (перелив красит оба).
- Асимметричный Reaper в Roblox зеркален по X (крюк на +X): правило импорта из 3d_import, на игру не влияет.

## Файлы
- `assets/models/boards4/<Id>.fbx`, `<Id>_color.png`, `boards4.blend`, `asset_ids.json`.
- Скрипты `tools/blender/`: `boards4_spec.py` (формы, цвета, неон, ANIM/HUE), `boards4_textures.py` (VM: `python3 tools/blender/boards4_textures.py assets/models/boards4`), `boards4_build.py` (Blender: `build_all(); export_all(); save_blend()`; витрина `setup_showcase(); render_v4(Id)`), `boards4_sheet.py` (VM: `python3 tools/blender/boards4_sheet.py docs/reports/shots`).
- Сборка в Studio: `InsertService:LoadAsset(assetId)` → MeshParts в новую Model, свойства/атрибуты как выше, Attachments по мировым точкам минус `Board.Position`.
