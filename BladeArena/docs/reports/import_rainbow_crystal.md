# Импорт скинов Twin Fang «Rainbow Crystal» A–D (import-rc, 21.11)

Studio: только «Blade Arena». Лок `import-rc 19:13 мск`, снят. Place НЕ сохранялся (модели есть только в открытом месте Studio — **lead: сохранить место**). Ничего не удалялось, Blender не трогал. Процесс — как в `import_chandelier.md` / `import_ripper.md`.

## 1. Один меш на все четыре
- Body у A–D совпадает: 1204 tris в логе `_wip/rc/_log_final.json`, UV-развёртка совпадает (маски фона четырёх текстур 2048² совпадают попиксельно). При загрузке A и B Roblox выдал **тот же MeshId Body** (136972262973038) и те же Shards/Gem/Outline.
- Отличается только **Glow у B (Rose Opal)**: вместо гранёного камня там сердце (328 tris против 88). Поэтому загружены **2 модели (A и B) и 4 текстуры**. C и D — это меши A, у них меняются только TextureID и цвета Neon.

## 2. Загрузка (Open Cloud, аккаунт Daniil users/7814861363, всё Approved)
| Скин | Model asset (меши) | Decal asset | Image id (TextureID) |
|---|---|---|---|
| A Amethyst Frost | 114558361568966 | 125813932022378 | 110338383334073 |
| B Rose Opal | 120370585837811 | 126591546720289 | 118525182121905 |
| C Aurora | = A | 135515723154310 | 111798955172025 |
| D Black Opal | = A | 121861349668134 | 115713486609911 |
SurfaceAppearance из импорта не переносились: у клонов они сняты, как в v1/v2. Сырые импорты лежат в `ServerStorage._rc_import` (RC_A, RC_B). Удалять их нельзя, папку можно убрать при сохранении.

## 3. Модели `ReplicatedStorage.Assets.KnifeSkins.TwinFang.{AmethystFrost, RoseOpal, Aurora, BlackOpal}` (новая папка `TwinFang`)
- Структура как у Whirlwind/Ripper: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID). Прямые дети Body: `Glow`, `Gem`, `Outline`, `Shards`, `Shards_Outline` и Attachment `Grip/Tip/TrailA/TrailB`. Атрибуты модели: `Source`, `Rarity = "Rare+"`. Все части Anchored, без коллизий, запросов, касаний и теней, Massless.
- Масштаб s = 0,80794 (Grip→Tip базы TwinFang) / 20,20 см (Tip скина: y 0,195 + сдвиг Grip 0,007 м = переднее острие меша) = **0,039997 studs/см**. Поворот = Body базы. Grip импорта (0,0,0) совпадает с Grip базы. WorldPivot модели = базе (identity в Grip).
- Attachment скопированы с базы по мировым CFrame. Grip→Tip = 0,8079 у всех четырёх. Tip базы лежит на оси (x=0) и совпадает с острием меша.
- Зеркало X (import x = −Blender x) учтено. Блендер→импорт: (x,y,z) → (−x, z, y), Grip в начале координат. Pivot подвижной части (0, YC, 0) после сдвига Grip становится (0,0,0), поэтому зеркало на него не влияет.
- Neon (первые цвета палитр `tools/blender/tw1_rc.py`), Outline (18,14,38):

| Скин | Glow (центральный камень / сердце) | Gem (ледяные шипы у корней) |
|---|---|---|
| Amethyst Frost | #A060FF | #8A3AFF |
| Rose Opal | #FF3AA8 | #2AE8C0 |
| Aurora | #2AF0D0 | #8A40FF |
| Black Opal | #FF4AC8 | #22C8FF |

## 4. Подвижная часть (оси Blender→Body: Y→Z, Z→Y)
| Деталь (+ дети) | Anim | Параметры |
|---|---|---|
| Shards (+Shards_Outline) | Spin | AnimAxis (0,0,1) (ось рукояти/клинка), AnimSpeed 90°/с, PivotOffset = Grip |
Код KnifeSkinAnim не менялся.

## 5. Конфиги (синк в Studio проверен: байты = диск)
- `src/shared/config/LoadoutConfig.luau`: новый блок `SkinModels.TwinFang`, в нём AmethystFrost, RoseOpal, Aurora, BlackOpal — **Epic (4 000 / 40)**, помечено «ВРЕМЕННО».
- `src/shared/config/CameraConfig.luau` → `Viewmodel.KnifeVisual.Area`: `TwinFang@AmethystFrost / RoseOpal / Aurora / BlackOpal = 0.179` (замер по методике `tools/viewmodel/knife_visual_mass.luau`, сетка 0,015; база TwinFang 0,143 — совпадает с конфигом). GripSink — default.

## 6. Проверка (1 Play ~25 с; скин выставлен атрибутами Player/Character KnifeId=TwinFang, KnifeSkin=BlackOpal)
- Вьюмодель: в камере 2 модели BlackOpal, TextureID = 115713486609911, в Body по 9 детей.
- Shards крутятся: 46,6° за 0,5 с (≈ 93°/с).
- Консоль: **0 ошибок скриптов**. Остальное — прежние сообщения: «Failed to upload TexturePack», «203785492 Asset type does not match» и «Asset content representation is being generated» для свежей текстуры D (обработка нового ассета).
- Кадр FP: `docs/reports/img/rc_fp1.jpg`. Текстура на кадре уже видна. Ножи на кадре в позе G3 Blade Storm (парящие), поэтому хват в кулаке на этом кадре не виден.
- A, B и C в Play отдельно не смотрел. У них та же сборка, отличаются только TextureID и цвета.

## 7. Замечания
1. Редкость и цена (Epic) временные, ждут решения Daniil.
2. Место не сохранено — **нужно сохранить place**.
3. Медальон и камень стоят на рукояти (зона ладони). В обычной позе хвата в кулаке не проверял. Экран Loadout (B → SKINS → Twin Fang) глазами не проверял.
