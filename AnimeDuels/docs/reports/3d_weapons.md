# 3d-weapons — BladeBase + GunBase, серия «Kageboshi» (18.11)

Blender 5.1 → запекание PBR → FBX → Open Cloud (всё **Approved**) → `ReplicatedStorage.Assets.Weapons`. Серые заглушки coder-combat заменены (имена, PrimaryPart `Handle` и точки сохранены, точки перенесены по геометрии). **Place не сохранён** — сохраняет Daniil/lead.

## Показать Daniil (превью, Blender EEVEE + bloom)
- `docs/reports/3d_weapons_preview_1_hero.png` — пара целиком
- `docs/reports/3d_weapons_preview_2_blade.png` — цуба, дол со свечением, руны
- `docs/reports/3d_weapons_preview_3_gun.png` — револьвер 3/4: дуло-кольцо, барабан, руны, рукоять

## Дизайн серии (общий мотив клинка и пистолета)
- Тёмная воронёная сталь + приглушённая латунь (отделка) + **один акцент — циан #2EDCFF** (Neon).
- Мотив серии — **полумесяц** (неон на цубе клинка и на щёчках рукояти пистолета, латунные менуки) + гравировка «сэйгайха» (волны) + **вымышленные руны** золотой инкрустацией (на клинке у основания, на стволе). Ни реальных иероглифов/надписей, ни чужих логотипов; на конкретный аниме-персонаж не похоже (архетип «ночной мечник»).
- **BladeBase** — кодати (короткий меч ~3.4 stud): удобно вращается в броске, читается силуэтом. Хамон-волна со светлой кромкой (циановая линия ниои), дол с **неоновой полосой** с обеих сторон, цуба-«мокко» с латунным кантом и неон-полумесяцем, обмотка цуки (ито + саме ромбами), латунные фути/хабаки, навершие с неоновым кольцом.
- **GunBase** — аниме-револьвер: плита-ствол с подствольным приливом и **неоновой линией** с двух сторон, вентилируемая планка, мушка с неон-вставкой, **неоновое кольцо дула**, барабан с 6 долами и **неоном в долах**, рама с гравировкой, курок, латунный спуск, лакированные щёчки с золотой «волной» и неон-полумесяцем, латунный затыльник с антабкой.

## Бюджет
| Модель | Handle (тр.) | Glow (тр.) | Всего | Габарит (stud, X×Y×Z) |
|---|---|---|---|---|
| BladeBase | 5 634 | 1 204 | **6 838** | 0.42 × 0.49 × 3.39 |
| GunBase | 4 456 | 836 | **5 292** | 0.29 × 1.18 × 1.57 |
По 2 MeshPart на оружие, 1 атлас 1024² (4 карты) на оружие.

## Ассеты (user 7814861363, все Approved)
| | BladeBase | GunBase |
|---|---|---|
| Model (FBX) | 123591015838837 | 126765033722026 |
| MeshId Handle / Glow | 104991542656465 / 111555284640482 | 77588409756660 / 90715626272053 |
| ColorMap | 91833866808254 | 122638818183515 |
| NormalMap | 130971192350324 | 130301491661710 |
| RoughnessMap | 110126592100559 | 73539835572878 |
| MetalnessMap | 133380987254247 | 101522709499898 |
Проверка: меши `GetAssetFetchStatus` = Success; все 8 картинок открываются (`CreateEditableImageAsync` 1024², пиксели верные).

## Устройство в Studio
`Assets.Weapons.Blades.BladeBase` и `Assets.Weapons.Guns.GunBase` — Model, PrimaryPart `Handle`:
- `Handle` — MeshPart, SmoothPlastic + `SurfaceAppearance` (Color/Normal/Roughness/Metalness). Unanchored, CanCollide/Query/Touch = false, Massless, CollisionFidelity Box (как у заглушек).
- `Glow` — MeshPart, **Neon**, Color #2EDCFF, CastShadow off; `WeldConstraint` в `Handle` (Handle↔Glow).
- Атрибуты модели: `AssetId`, `Series`="Kageboshi", `Rarity`="Base", `AccentColor`, `Tris`. Атрибут `Stub` убран.
- Оси: вперёд = −Z (остриё/ствол), верх = +Y; лезвие клинка смотрит вниз (−Y), обух вверх. Все точки с единичной ориентацией (как у заглушек).

### Attachment-точки (в `Handle`, локальные позиции)
| Модель | Точка | Позиция | Где |
|---|---|---|---|
| BladeBase | `Grip` | (0, 0.012, 0.916) | цука, у цубы (место ладони) |
| | `BladeTip` | (0, 0.134, −1.694) | остриё |
| | `TrailA` | (0, −0.013, 0.418) | клинок у хабаки (12%) |
| | `TrailB` | (0, 0.086, −1.574) | клинок у кончика (95%) |
| GunBase | `Grip` | (0, −0.157, 0.645) | центр рукояти |
| | `Muzzle` | (0, 0.384, −0.790) | срез дула по оси канала |
`Handle.PivotOffset`: клинок — центр масс (0, 0.012, 0.126), чтобы в броске (`ThrowVisual`: PivotTo × Angles(spin)) он вращался вокруг середины, а не вокруг рукояти; пистолет — точка `Grip`. На `WeaponVisuals.attach` смещение пивота не влияет (формула через `handle.CFrame`).

## Файлы
- Исходники: `assets/models/BladeBase.blend`, `assets/models/GunBase.blend`, общий `assets/models/weapons/weapons_master.blend`.
- Экспорт: `assets/models/weapons/BladeBase.fbx`, `GunBase.fbx`.
- Текстуры: `assets/models/weapons/textures/<Id>_{Color,Normal,Roughness,Metalness}.png` (+ `_AO`, `_ColorRaw` без AO); маски-исходники `assets/models/weapons/src/` (сэйгайха, руны, обмотка). Черновые рендеры — `assets/models/weapons/wip/`.
- Скрипты `tools/blender/`: `weapons_src_textures.py` (VM, маски), `weapons_common.py` (лофт/профили/материалы/запекание/экспорт), `blade_build.py`, `gun_build.py`, `weapons_build_all.py`, `weapons_bake.py` (`bake_one`, `ao_combine`, `finalize`), `weapons_preview.py` (витрина).
- Порядок пересборки: `weapons_build_all.py` → `bake_one('BladeBase')`/`('GunBase')` → `ao_combine` → `finalize` → `export_fbx`.

## Опыт (для следующих 3d-задач)
- FBX из Blender приходит в Roblox в **сантиметрах** (размер ×100) — при сборке делить Size/позиции на 100. Оси: Blender −Y → Roblox −Z, Blender +Z → Roblox +Y (при `axis_forward='-Z', axis_up='Y'`).
- Запекание цвета металла через DIFFUSE даёт чёрный — цвет и металличность печь через Emission (сделано в `bake_all`).
- `screen_capture` Studio снова завис (2 раза по 80 с) — кадра из Studio нет; текстуры проверены через EditableImage.

## Что не сделано / риски
- Кадра в руках персонажа нет (без Play, по правилу «без длинных тестов»). Ориентация «лезвие вниз, остриё вперёд» — по оси заглушек; если в руке смотрится не так — поправить только `Grip` (поворот Attachment), модель не трогать.
- LOD для лобби-стендов не делал (у нас 2 MeshPart, ~6K тр.; при стенде на 10+ копий — сделать LOD).
- Свечение в Roblox даёт Neon (ярче к белому при bloom) — тон проверить в игре; при желании оттенок меняется одним `Glow.Color`.
- Ассеты от user 7814861363 (place тоже user). Если игру перенесут в группу J-inx Games — перезалить от группы (см. Snowboard 3d_tex_fix3).
- Place не сохранён: без Ctrl+S модели пропадут; пересобрать можно по таблице assetId без новой загрузки.
