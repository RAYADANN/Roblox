# Импорт v4 final C: 4 скина Twin Fang + 4 скина Royal Stiletto (import-v4c, 24.11)

Studio: только «Blade Arena». Лок `import-v4c 00:07 мск`, снят в 00:12. Place НЕ сохранялся (**Daniil/lead: сохранить place**).
Существующее не удалял. Создан и сразу удалён только мой временный `ServerStorage._v4c_area_tmp` (замер Area). Сырые импорты в место не клал (GetObjects, вне DataModel).
Процесс — как в import_v3_final.md / sync_import_v2.md. Источник: `assets/models/v4_final_c/`, отчёт 3d: `docs/reports/3d_v4_final_c.md`.

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363, всё Approved)
| Скин | Файл | Model asset | Decal asset | Image id (TextureID) |
|---|---|---|---|---|
| Twin Fang Sun & Moon | TwinFang_SunMoon.fbx | 119252072700213 | 119303391711704 | 113068390232875 |
| Twin Fang Bat Wings | TwinFang_BatWings.fbx | 88905436871979 | 120221899399559 | 131351154337991 |
| Twin Fang Ocean Wave | TwinFang_OceanWave.fbx | 82597217093466 | 109486913839380 | 137223948207422 |
| Twin Fang Plasma Staff | TwinFang_PlasmaStaff.fbx | 71418055492385 | 82310852467878 | 81151039004761 |
| Royal Stiletto Ice Queen | Stiletto_IceQueen.fbx | 134124124637636 | 113776718007180 | 102885861930877 |
| Royal Stiletto Cupid | Stiletto_Cupid.fbx | 95984003029179 | 88063006760965 | 101928571099246 |
| Royal Stiletto Wishing Star | Stiletto_WishingStar.fbx | 135527839406473 | 109807709113908 | 80804007985345 |
| Royal Stiletto Poison Apple | Stiletto_PoisonApple.fbx | 97971973308878 | 123548618851567 | 87665926470098 |
**НЕ загружать повторно.** Image id — через game:GetObjects декали.

## 2. Модели
`ReplicatedStorage.Assets.KnifeSkins.TwinFang.{SunMoon, BatWings, OceanWave, PlasmaStaff}`, `RoyalStiletto.{IceQueen, Cupid, WishingStar, PoisonApple}`.
- Структура как у FireIce/Phoenix: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID) + прямые дети Body без префиксов
  (`Glow`, `Gem`, `Outline`, подвижные части и их `_Glow/_Gem/_Outline`) + Attachment `Grip/Tip/TrailA/TrailB` с базы по мировым CFrame.
  Атрибуты `Source`, `Rarity = "Rare+"`. Все части Anchored, без коллизий/запросов/касаний/теней, Massless. SurfaceAppearance не переносились.
- Кадр F = CFrame(Grip базы) × поворот Body базы; часть = F × raw.Position·s × raw.Rotation, Size·s. PivotOffset Body = Grip, WorldPivot = базе (pivot в (0,0,0)).
- Масштаб s = Grip→Tip базы / Grip→Tip скина (Tip из `_wip/_stats.json`, после сдвига хвата, Grip = 0):
  | Скин | База Grip→Tip | Tip скина | s (studs/см) | Деталей |
  |---|---|---|---|---|
  | SunMoon | TwinFang 0.8079 | 20.2 см | 0.04000 | 7 |
  | BatWings | TwinFang 0.8079 | √(0.6²+20.3²) = 20.31 см | 0.03978 | 11 |
  | OceanWave | TwinFang 0.8079 | 20.4 см | 0.03960 | 8 |
  | PlasmaStaff | TwinFang 0.8079 | 20.2 см | 0.04000 | 6 |
  | IceQueen / Cupid / WishingStar / PoisonApple | RoyalStiletto 1.0150 | 25.0 см | 0.04060 | 8 / 6 / 9 / 6 |
  Проверка: дальний край вдоль Grip→Tip = Tip: Body 0.8079 (SunMoon, Ocean), 1.0150 (все Stiletto); у BatWings остриё — в подвижном WingF (0.8098),
  у PlasmaStaff — в Glow-луче (0.8079). Ориентация верная. У Bat Wings остриё меша смещено на 0.6 см от оси (зеркало → +x), Tip взят с базы (на оси).
- Зеркало X учтено: Blender (x,y,z) → импорт/Body (−x, z, y). Проверка: Cupid WingU (Blender pivot x −1.56 см) → меш на +3.68 см; Rays pivot y 7.7 см = центр меша Rays.
- Neon (первые цвета GLOW_COL из `tools/blender/f4c_tw.py` / `f4c_ss.py`), Outline (18,14,38). Подвижные части без текстуры и без суффикса — Neon по `_stats.json`:
  | Скин | Glow (+ *_Glow) | Gem (+ *_Gem) | Neon-only Anim |
  |---|---|---|---|
  | SunMoon | #FFB41E | #86C4FF | Stars (Gem) |
  | BatWings | #FF1E56 | #FFD81E (Eyes_Gem) | — |
  | OceanWave | #5AF0FF | #FFB8EC (PearlF/R_Gem) | Spray (Glow) |
  | PlasmaStaff | #10D8FF | #FF20C8 | RingF (Glow), RingR (Gem) |
  | IceQueen | #5AE4FF | #FF5AB4 | Flakes (Glow) |
  | Cupid | #FF3A8A | #FF1E3C | Heart (Gem) |
  | WishingStar | #FFCC2E | #8ED4FF | — |
  | PoisonApple | #66FF2A | #B44AFF | Drip (Glow) |

## 3. Anim (19 частей; оси Blender→Body: X→(−1,0,0), Y→(0,0,1), Z→(0,1,0); pivot = (−x, z, y)·100·s → PivotOffset; у детей те же атрибуты)
| Скин | Деталь (+ дети) | Anim | Параметры |
|---|---|---|---|
| SunMoon | Rays (+Outline) | Spin | (0,1,0), 35°/с, pivot (0; 7.7 см) |
| SunMoon | Stars | Spin | (0,1,0), 45°/с, pivot (0; −6.8 см) |
| BatWings | Eyes (+Gem) | Pulse | 0.5 Гц, amp 0.15 |
| BatWings | WingF (+Glow, Outline) | Sway | (0,0,1), 1.6 Гц, **+7**° |
| BatWings | WingR (+Glow, Outline) | Sway | (0,0,1), 1.6 Гц, **−7**° (противофаза) |
| OceanWave | PearlF / PearlR (+Gem) | Pulse | 1 Гц, amp 0.1; PearlR AnimPhase 0.5 («полпериода») |
| OceanWave | Spray | Float | (−1,0,0), 1.4 Гц, ±2.2 мм → AnimAmp 0.0087 studs |
| PlasmaStaff | RingF / RingR | Float | (0,0,1), 0.8 Гц, ±7 мм → AnimAmp ±0.028 studs (RingR отриц. = противофаза) |
| IceQueen | Flakes | Orbit | (0,0,1), 70°/с, AnimCenter = pivot (0; 13.5 см) |
| IceQueen | Snowflake (+Glow, Outline) | Spin | (0,1,0), 20°/с |
| Cupid | Heart | Pulse | 1.2 Гц, amp 0.14 |
| Cupid | WingU / WingD (+Outline) | Sway | (0,0,1), 1.5 Гц, +10° / −10° (зеркально) |
| WishingStar | Star (+Outline) | Spin | (0,1,0), 25°/с |
| WishingStar | Tails (+Glow, Outline) | Sway | (0,0,1), 0.9 Гц, ±6° |
| PoisonApple | Drip | Float | (−1,0,0), 0.6 Гц, ±2 мм → 0.0081 studs |
| PoisonApple | Skull (+Glow) | Pulse | 0.7 Гц, amp 0.08 |
Код KnifeSkinAnim не менялся. Нет в KnifeSkinAnim (как и раньше): «×3/×4 при броске», «двойной удар» сердца, мерцание яркости Neon у Star/Skull, «моргание» глаз как squash до 0.2 (сделано обычным Pulse).

## 4. Конфиги (синк в Studio проверен: длины = диск, loadstring — ок)
- `src/shared/config/LoadoutConfig.luau`: `SkinModels.TwinFang` + SunMoon «Sun & Moon», BatWings «Bat Wings», OceanWave «Ocean Wave», PlasmaStaff «Plasma Staff»;
  `SkinModels.RoyalStiletto` + IceQueen «Ice Queen», Cupid «Cupid», WishingStar «Wishing Star», PoisonApple «Poison Apple». Все **Epic, «ВРЕМЕННО»**.
- `src/shared/config/CameraConfig.luau` → `KnifeVisual.Area` (методика knife_visual_mass, сетка 0.015; базы совпали 0.143/0.128, FireIce 0.243 = конфиг):
  SunMoon 0.173, BatWings 0.198, OceanWave 0.181, PlasmaStaff 0.165, IceQueen 0.150, Cupid 0.182, WishingStar 0.128, PoisonApple 0.133.

## 5. Проверка
- Play (1 раз, ~20 с): атрибуты Player/Character KnifeId=TwinFang, KnifeSkin=BatWings → в `Camera.Viewmodel` 2 модели `BatWings`, TextureID 131351154337991, 14 детей Body.
- KnifeSkinAnim.register на клонах всех 8 (клиент): треков 3 / 8 / 5 / 2 / 4 / 5 / 5 / 3 — все Anim-атрибуты распознаны, предупреждений «неизвестный Anim» нет.
- Output: **0 ошибок скриптов**; сервер и клиент `boot complete`. Только старое: «Failed to upload TexturePack (Referenced Asset 3)», DataStore StudioAccessToApisNotAllowed.
- Движение анимаций глазами не проверял: мой вызов step() из execute_luau работает со своей копией модуля, а кадров нет (экран не снимал). Остальные 7 скинов в Play отдельно не выставлял — сборка та же.

## Нужно от Daniil/lead
1. Сохранить place (8 новых моделей).
2. Глянуть текстуры и FP (B → SKINS): хвосты Wishing Star и крылья Cupid у руки, корона Sun & Moon у рукояти (риски из 3d_v4_final_c.md); что крылья Bat Wings и анимации двигаются.
3. Редкость/цена Epic — временные. Открытые вопросы 3d (Plasma Staff ≈ Photon, Ice Queen бледная) — без изменений.
