# 3D: эталонный риг R15 для экипировки (агент 3d-rig, 15.11.2026)

## Что сделано
- В place «ski» (Edit) создан стандартный R15: `Players:CreateHumanoidModelFromDescription(HumanoidDescription.new(), R15)` во временную `workspace.__RefRig` на высоте y=500 (TestSlope в place нет). После замеров риг удалён, place не сохранялся, в Roblox ничего не загружалось.
- Данные → `assets/ref_rig/r15_ref.json` (0.7 МБ), координаты в системе HumanoidRootPart, Roblox-оси, 1 ед. = 1 stud:
  - 16 частей: Size, CFrame, MeshId/TextureID, MeshSize, `accessoryScale = Size/MeshSize`;
  - 49 Attachment (мировой и локальный CFrame), суставы;
  - **точные меши 14 частей тела** (вершины+треугольники через `AssetService:CreateEditableMeshAsync`), кроме Head — на голову нет прав загрузки;
  - облака точек: Head 9 667 (41×41 × 6 сторон + купол 25×72), UpperTorso 9 068 (41×41 × 6), шея 3 312 (46 уровней y 0.85…1.30 × 72 луча, помечены H/T).
- Лучи били по копиям частей с `CollisionFidelity = PreciseConvexDecomposition`, созданным через `AssetService:CreateMeshPartAsync` (у клона простое присвоение CollisionFidelity из скрипта не срабатывает, остаётся Box). Оригиналы не менялись.
- Blender: `assets/models/ref/ref_r15.blend`, коллекция `REF_R15_20261115`: тело из точных мешей Roblox, Head — сфера 96×64, подогнанная по облаку точек, 49 Empty с именами Attachment (дубли рига — `Имя@Часть`), облака точек скрыты в `_clouds`. Скрипт сборки: `assets/models/ref/ref_r15_build.py`. Правило осей и экспорта: `assets/models/ref/README_axes.md`.

## Точность
| Проверка | Результат |
|---|---|
| Head (меш манекена) ↔ облако Studio, 9 667 точек | среднее 0.0008, p95 0.0021, **макс 0.0047 stud** |
| Зона шеи (часть Head) ↔ меш | p95 0.0032, макс 0.0051 stud |
| UpperTorso: точный меш ↔ облако лучей | макс 0.0002 stud (лучи по Precise-копии совпадают с мешем) |
| Габарит Head: манекен ↔ Size | X 1.1581/1.1590, глубина 1.1633/1.1606, высота 1.1864/1.1820 (коллизия на 0.002–0.004 stud больше рендер-меша) |
| Силуэт Studio ↔ Blender, `docs/reports/shots/ref_rig_compare.jpg` (FOV 5°, 90 stud, 1 px = 0.0139 stud) | спереди и сбоку габариты совпали до 1 px (≤0.014 stud), медиана расхождения краёв 0 px; сверху ±3 px из-за гизмо Attachment в кадре Studio |

Цель «≤0.02 stud» выполнена. Оговорка: облако головы снято с выпуклой декомпозиции, а не с рендер-меша (он недоступен). На голове без вогнутостей это даёт ошибку меньше 0.005 stud, на торсе проверено: 0.0002.

## Ключевые числа (HRP-система, Roblox-оси)
- Head: центр (0, 1.586, 0), Size 1.1590 × 1.1820 × 1.1606. **Размер совпадает с манекеном Snowboard — ошибка там была в форме (цилиндр), а не в размере.**
- HatAttachment = HairAttachment (0, 2.1756, 0) — макушка; FaceFront (0, 1.586, −0.5813); FaceCenter (0, 1.4936, 0).
- NeckAttachment (0, 1.0490, 0); BodyFront (0, −0.0123, −0.502); BodyBack (0, −0.0123, +0.502); Left/RightCollar (∓0.9716, 1.049, 0); Left/RightShoulder (∓1.5, 0.9895, 0); Right/LeftGrip (±1.5, −1.0078, 0); WaistBack/Center/Front (0, −1.0003, +0.502/0/−0.502).
- Суставы рига в Edit — `AnimationConstraint` + `BallSocketConstraint` (Motor6D нет). Для посадки аксессуаров это не важно; коду, который ищет Motor6D у такого рига, учитывать.

## Масштаб AddAccessory (замер на этом риге; Handle 1×1×1)
| Часть | k (Roblox X, Y, Z) |
|---|---|
| Head (Hat, FaceFront) | 0.968866, 0.982608, 0.968866 |
| UpperTorso (Neck, BodyFront/Back, Collar) | 0.971604, 1.061270, 1.004000 |
| LowerTorso (WaistBack) | 0.995706, 1.001400, 1.004000 |
| RightHand (Grip) | 0.984267, 1.052190, 1.028267 |

k = Size/MeshSize части. Проверено: Roblox умножает на k и `Handle.Size`, и `Attachment.Position` (тест 1.2×0.8×1.4, Att (0.1, −0.3, 0.2) → 1.1627×0.7861×1.3564, Att (0.0969, −0.2948, 0.1938)). Значит, вещь масштабируется вокруг точки крепления, и меш нужно заранее делить на k вокруг неё. Урок v3 подтверждён.

## Правило осей
Blender: Z вверх, **перед = +Y**, `Roblox = (x, z, −y)`, `Blender = (x, −z, y)`. Экспорт FBX: `axis_forward="Z", axis_up="Y", apply_scale_options="FBX_SCALE_UNITS"`. Правило совпадает с Bike. С дефолтным `-Z` Roblox разворачивает модель на 180°. Сам я экспорт в Roblox не проверял (загрузка запрещена), правило взято из опыта Snowboard и Bike. Нужна проверка при первом импорте.

## Тестовый шлем (пайплайн)
- `assets/models/ref/test_helmet.fbx` (объект `TestHelmet` в ref_r15.blend). Это купол по форме головы: зазор 0.035 stud, стенка 0.09, срез наклонный (спереди выше), 2 442 треугольника. Меш уже поделён на k головы вокруг HatAttachment. **Не загружен.**
- Как настроить Accessory:
  - `Handle` = MeshPart из FBX, `Handle.Size` = **(1.4545, 0.8278, 1.4482)**: это размер bbox до AddAccessory, он должен совпасть с размером после импорта;
  - внутри Handle `Attachment "HatAttachment"`, `Position` = **(0.0006, 0.2833, −0.0058)**, Orientation (0, 0, 0);
  - после AddAccessory Roblox сам даст Size ≈ (1.4092, 0.8134, 1.4031) и Att ≈ (0.0006, 0.2784, −0.0056). Центр шлема встанет в (0, 1.897, 0.006) HRP.
  - Симуляция в Blender: после масштаба AddAccessory минимальный зазор до головы 0.034 stud, вершин внутри головы 0.
- Общая формула для любой вещи: `Attachment.Position = (Att_world − bbox_center)` в Roblox-осях, где bbox считается по уже поделённому на k мешу.

## Файлы
- `assets/ref_rig/r15_ref.json`, `assets/models/ref/ref_r15.blend`, `ref_r15_build.py`, `README_axes.md`, `test_helmet.fbx`
- `docs/reports/shots/ref_rig_compare.jpg`: лист сравнения (строки спереди/сбоку/сверху, столбцы Studio | Blender | наложение). Исходные кадры лежат рядом: `_ref_studio_*.jpg`, `_ref_blender_*.png`.

## Открыто
- При первом импорте test_helmet.fbx (с разрешения Daniil) проверить, что перед смотрит в −Z, а Size совпадает с (1.4545, 0.8278, 1.4482). После этого правило осей считается подтверждённым.
