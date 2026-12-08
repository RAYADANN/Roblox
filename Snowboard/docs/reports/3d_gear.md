# 3D: экипировка райдера + детали доски (агент 3d-gear, 10.11)

Всё сделано в Blender, загружено в Roblox (Open Cloud, всё Approved) и собрано в Studio в `ReplicatedStorage.Assets`. **Place НЕ сохранён**: Daniil сохраняет сам, иначе папки `Gear`/`BoardParts` пропадут (пересборка — `tools/blender/gear_assemble` ниже, по assetId без повторной загрузки).

Превью: `docs/reports/shots/gear/gear_sheet.png` (все вещи на нейтральном R15 + крепления + 12 график), по вещи — `shots/gear/<Id>.png`. Посадка в Studio: `shots/gear_fit_1.jpg` (спереди: сет Rookie и сет Comet, доска Pine Galaxy с креплениями Hyper), `shots/gear_fit_2.jpg` (сзади: рюкзаки, крылья Phoenix, хвост шарфа). Зелёные шарики на кадрах — отображение констрейнтов в Studio, не модели.
Референсы: `docs/references/gear/` (01–11 + `sheet.jpg`): шлемы Anon Merak / Smith Vantage / Glade Boundary, маски Smith 4D MAG (зеркальная линза), Sweet Durden и Scott React на райдерах, варежки Hestra Fall Line, рюкзак Burton W26, райдеры SSX 3 (Moby, Mac).

## Как устроено в Studio (контракт для coder-systems)
- `Assets.Gear.<Category>.<Id>` — **Accessory**, `Handle` (MeshPart, SmoothPlastic, текстура-палитра 256²) с Attachment R15 по имени, у Rare+ дочерняя часть `Neon` (Material Neon, без теней, приварена WeldConstraint к Handle). Надеть: `humanoid:AddAccessory(acc:Clone())`. Атрибуты: `Id, DisplayName, Category, Rarity, Set, AssetId`.
- **Gloves** — исключение: `Assets.Gear.Gloves.<Id>` это **Folder** (атрибуты те же) с двумя Accessory: `Left` (LeftGripAttachment) и `Right` (RightGripAttachment). Надевать обе.
- AccessoryType: Helmets=Hat, Goggles=Face, Backpacks=Back, Neck=Neck, Gloves=Unknown. Шлем + маска + бафф совместимы (проверено на одном риге).
- `Assets.BoardParts.<Id>` — **Model**, pivot = начало доски (центр низа), перёд (нос) = +Z, как у `Assets.Boards.<Id>`. Поставить на доску: `part:PivotTo(board:GetPivot())`.
  - `Deck_<Board>_<Graphic>`: доска БЕЗ креплений, PrimaryPart `Deck` с Attachments `FootFront/FootBack/TrailPoint` (как у Boards). Атрибуты `Kind="Graphic", Board, Graphic, Rarity, TextureId, AssetId`. Конструктор: либо брать Model целиком, либо `TextureId` → `MeshPart.TextureID` у Deck той же доски.
  - `Binding_<Id>`: пара креплений (перед +15°, зад −6°, как на досках), часть `Binding` (+ `Neon` у Hyper). Атрибуты `Kind="Binding", DisplayName, Rarity, AssetId`. Ставятся на Deck_* (геометрия по Rookie, у Pine разница ≤0.005 stud). У `Assets.Boards.*` крепления вшиты в меш — поэтому конструктор строится на Deck_*.
- Anchored: Gear — false (Massless, без коллизий), BoardParts — true (CanCollide/CanQuery/CanTouch = false, как доски).

## Каталог экипировки
Источник (assetId модели-набора): Helmets 110895706932229, Goggles 70937445528878, Backpacks 88176651401853, Gloves 116332170262193, Neck 133086739143953.

| Id | Name | Category | Rarity | Set | Attachment | Neon | Треуг. |
|---|---|---|---|---|---|---|---|
| Helmet_Rookie | Rookie Helmet | Helmets | Common | Rookie | HatAttachment | — | 432 |
| Helmet_Pine | Pine Helmet | Helmets | Common | Pine | HatAttachment | — | 468 (козырёк) |
| Helmet_Glacier | Glacier Helmet | Helmets | Uncommon | Glacier | HatAttachment | — | 160 (гранёный) |
| Helmet_Thunder | Thunder Helmet | Helmets | Rare | Thunder | HatAttachment | #FFE14A | 480+88 (гребень, молнии) |
| Helmet_Phoenix | Phoenix Helmet | Helmets | Epic | Phoenix | HatAttachment | #FF9A1F | 532+120 (огненный гребень, шевроны) |
| Helmet_Comet | Comet Helmet | Helmets | Legendary | Comet | HatAttachment | #5CF2FF | 448+268 (плавники, неон-кант) |
| Goggles_Rookie | Rookie Goggles | Goggles | Common | Rookie | FaceFrontAttachment | — | 620 (голубая линза) |
| Goggles_Pine | Pine Goggles | Goggles | Common | Pine | FaceFrontAttachment | — | 620 (янтарь) |
| Goggles_Sunset | Sunset Goggles | Goggles | Uncommon | Sunset | FaceFrontAttachment | — | 620 (закат-градиент, цилиндр) |
| Goggles_Aurora | Aurora Goggles | Goggles | Rare | Aurora | FaceFrontAttachment | #5CFFC8 | 620+68 (сфера, зеркало) |
| Goggles_Phoenix | Phoenix Goggles | Goggles | Epic | Phoenix | FaceFrontAttachment | #FF9A1F | 620+40 (безрамочные, золото-красное зеркало) |
| Goggles_Comet | Comet Goggles | Goggles | Legendary | Comet | FaceFrontAttachment | #5CF2FF | 620+336 (большая сфера, неон-контур) |
| Backpack_Rookie | Rookie Pack | Backpacks | Common | Rookie | BodyBackAttachment | — | 512 |
| Backpack_Glacier | Glacier Pack | Backpacks | Uncommon | Glacier | BodyBackAttachment | — | 512 |
| Backpack_Thunder | Thunder Pack | Backpacks | Rare | Thunder | BodyBackAttachment | #FFE14A | 512+24 (молния) |
| Backpack_Phoenix | Phoenix Wings | Backpacks | Epic | Phoenix | BodyBackAttachment | #FF9A1F | 584+40 (крылья) |
| Mitts_Rookie | Rookie Mitts | Gloves | Common | Rookie | Left/RightGripAttachment | — | 2×336 |
| Mitts_Sunset | Sunset Mitts | Gloves | Uncommon | Sunset | Left/RightGripAttachment | — | 2×336 |
| Mitts_Comet | Comet Mitts | Gloves | Legendary | Comet | Left/RightGripAttachment | #5CF2FF | 2×(336+128) |
| Buff_Pine | Pine Buff | Neck | Common | Pine | NeckAttachment | — | 360 |
| Buff_Glacier | Glacier Buff | Neck | Uncommon | Glacier | NeckAttachment | — | 360 |
| Scarf_Aurora | Aurora Scarf | Neck | Rare | Aurora | NeckAttachment | #5CFFC8 | 424+144 (хвост по спине) |

Сеты (под доски): **Rookie** (шлем, маска, рюкзак, варежки), **Pine** (шлем, маска, бафф), **Glacier** (шлем, рюкзак, бафф), **Sunset** (маска, варежки), **Thunder** (шлем, рюкзак), **Aurora** (маска, шарф), **Phoenix** (шлем, маска, крылья), **Comet** (шлем, маска, варежки).

## Детали доски (конструктор)
Источник: BoardParts_Rookie 138468040169890 (6 Deck_Rookie_* + 4 крепления), BoardParts_Pine 93290493680766 (6 Deck_Pine_*).

| Id | Name | Kind | Rarity | TextureId |
|---|---|---|---|---|
| Binding_Classic | Classic | Binding | Common | — |
| Binding_Pro | Pro | Binding | Uncommon | — |
| Binding_Carbon | Carbon | Binding | Rare | — |
| Binding_Neon | Hyper | Binding (Neon #5CF2FF) | Legendary | — |
| Deck_Rookie_Stripes | Stripes | Graphic | Common | 96836361284977 |
| Deck_Rookie_Camo | Camo | Graphic | Common | 107296810752439 |
| Deck_Rookie_Checker | Checker | Graphic | Uncommon | 123484421816075 |
| Deck_Rookie_Retro | Retro | Graphic | Uncommon | 113725368246965 |
| Deck_Rookie_Flames | Flames | Graphic | Rare | 137541849345970 |
| Deck_Rookie_Galaxy | Galaxy | Graphic | Epic | 87928209936641 |
| Deck_Pine_Stripes | Stripes | Graphic | Common | 129078340469022 |
| Deck_Pine_Camo | Camo | Graphic | Common | 92606888672390 |
| Deck_Pine_Checker | Checker | Graphic | Uncommon | 131766995353562 |
| Deck_Pine_Retro | Retro | Graphic | Uncommon | 120250065002910 |
| Deck_Pine_Flames | Flames | Graphic | Rare | 140158551440415 |
| Deck_Pine_Galaxy | Galaxy | Graphic | Epic | 85477659638819 |

Дека 572 треуг., крепления 620–760 (+152 неон). Редкость график и креплений — предложение 3d, итог за lead.

## Файлы
- `assets/models/gear/Gear_<Category>.fbx` (меши в мировых координатах манекена, перёд −Y Blender = −Z Roblox), палитры `<Id>_pal.png` (256², ячейки 4×4 с градиентом), `gear.blend`, `gear_meta.json` / `gear_meta_min.json` (центр и размер каждого меша от точки Attachment, оси Roblox).
- `assets/models/gear/boardparts/BoardParts_Rookie.fbx`, `BoardParts_Pine.fbx`, текстуры `Deck_<Board>_<Graphic>.png` (1024², раскладка как у досок), палитры креплений.
- Скрипты `tools/blender/`: `gear_spec.py` (каталог, цвета), `gear_textures.py` (палитры + графики, VM: `python3 tools/blender/gear_textures.py`), `gear_build.py` (Blender: `build_all(); export_all(); save_blend()`), `gear_render.py` (превью), `gear_sheet.py` (лист).
- Сборка в Studio (повторить при потере): LoadAsset каждого набора → Handle = клон меша, `Attachment.CFrame = CFrame.new(точка_R15 − Handle.Position) [* CFrame.Angles(−π/2,0,0) для Grip]`; точки R15 от HRP: Hat (0,2.176,0), FaceFront (0,1.586,−0.581), Neck (0,1.049,0), BodyBack (0,−0.012,0.502), Left/RightGrip (∓1.5,−1.008,0). Импорт Open Cloud сохраняет мировые позиции мешей из FBX (проверено: Helmet_Rookie (0,1.821,0.053) = расчёт).

## Сравнение с референсами: 3 слабых места → исправлено
1. Шлемы: голова манекена (цилиндр Roblox) пробивала купол сверху, а тёмный кант был толщиной в ряд полигонов — шлем читался как шапка. Купол сделан суперэллипсоидом (плотнее к цилиндру головы), кант — тонкая полоса у края, как у Smith/Anon.
2. Варежки читались как браслеты: по Hestra — крупнее, длиннее вниз, отдельный большой палец, контрастная ладонь и манжета.
3. Графики досок: Flames была почти пустой (тёмное поле), а у Galaxy у Rookie и Pine верх совпадал. Flames — высокое пламя от хвоста и встречное от носа; Pine Galaxy — северное сияние над лесом.

## Честно: что слабее
- Крупный план: рендер Blender, а не стоп-кадры игры; маленькие неоновые детали (шевроны Phoenix, контур маски Comet) на 100 px-иконке почти не видны.
- Ремешки рюкзаков на нестандартных телах (широкие/узкие аватары) могут висеть над торсом или уходить внутрь: Roblox масштабирует жёсткий аксессуар не по форме тела. На стандартном R15 проверено.
- Ремень маски поверх шлема скрыт внутри шлема (так задумано); без шлема ремень виден на затылке.
- Гребень Phoenix и плавники Comet увеличивают силуэт головы — для камеры сзади это плюс, но в лобби на пьедестале проверить.
- Сеты Thunder/Glacier/Sunset неполные (2–3 вещи) — можно добить позже по той же схеме.
