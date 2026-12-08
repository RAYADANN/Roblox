# Импорт v3 final: Twin Fang «Fire & Ice», Royal Stiletto «Phoenix Feather», Royal Stiletto «Gargoyle» (import-v3final, 23.11)

Studio: только «Blade Arena». Лок `import-v3final 22:01 мск`, снят в 22:07. Place НЕ сохранялся (**Daniil/lead: сохранить place**).
Существующее не удалял; создан и сразу удалён только мой временный `ServerStorage._v3f_area_tmp` (замер Area). Сырые импорты в место не клал (держал вне DataModel).
Процесс — как в sync_import_v2.md / assemble_v2.md / import_hunter_tree.md / import_rainbow_crystal.md.

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363, всё Approved)
| Скин | Файл | Model asset | Decal asset | Image id (TextureID) |
|---|---|---|---|---|
| Twin Fang Fire & Ice | v3_final/TwinFang_FireIce.fbx | 111786851878045 | 84846235422494 | 87308151759668 |
| Royal Stiletto Phoenix Feather | Stiletto_Phoenix.fbx | 125700540790606 | 104123785258088 | 122613371821233 |
| Royal Stiletto Gargoyle | Stiletto_Gargoyle.fbx | 74186031773467 | 93452572717688 | 84197403322171 |
**НЕ загружать повторно.** Image id — через game:GetObjects декали; GetProductInfo: все три Image, создатель MuraMitchiRAYA.

## 2. Модели
`ReplicatedStorage.Assets.KnifeSkins.TwinFang.FireIce`, `RoyalStiletto.Phoenix`, `RoyalStiletto.Gargoyle`.
- Структура как у Rainbow Crystal / Unicorn / Hunter v2: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID) + прямые дети Body без префиксов
  (`Glow`, `Gem`, `Outline`, подвижные части и их `_Glow/_Gem/_Outline`) + Attachment `Grip/Tip/TrailA/TrailB` с базы по мировым CFrame.
  Атрибуты `Source`, `Rarity = "Rare+"`. Все части Anchored, без коллизий/запросов/касаний/теней, Massless. SurfaceAppearance не переносились.
- Кадр F = CFrame(Grip базы) × поворот Body базы; часть = F × raw.Position·s × raw.Rotation, Size·s. PivotOffset Body = Grip, WorldPivot = базе.
- Масштаб s = Grip→Tip базы / Grip→Tip скина:
  | Скин | База Grip→Tip | Tip скина | s (studs/см) | Деталей |
  |---|---|---|---|---|
  | FireIce | TwinFang 0.8079 | 20.6 см (переднее, огненное острие) | 0.03922 | 13 |
  | Phoenix | RoyalStiletto 1.0150 | √(0.3²+26.0²) = 26.0 см | 0.03904 | 10 |
  | Gargoyle | RoyalStiletto 1.0150 | 26.4 см | 0.03845 | 10 |
  Проверка: дальний край Body вдоль Grip→Tip = Tip (0.8079 / 1.0149 / 1.0150) → остриё совпадает, ориентация верная.
  **Twin Fang:** Tip — на переднем (огненном) острие, на оси, как у Rainbow Crystal; ледяное заднее острие — в сторону навершия.
- Зеркало X учтено: Blender (x,y,z) → импорт/Body (−x, z, y), см. Пример: WingU (Blender pivot x −0.015) → +1.5 см, меш WingU лежит на +x (4.65) — сходится.
- Neon (первые цвета GLOW_COL из `tools/blender/v3f_skins.py`), Outline (18,14,38):
  | Скин | Glow (+ *_Glow) | Gem (+ *_Gem, Neon-only Anim) |
  |---|---|---|
  | FireIce | #FF6A12 (огонь) | #2ED8FF (лёд) |
  | Phoenix | #FF7A14 | #5A4CFF (ядро Core, жила, глаз) |
  | Gargoyle | #FF2A3C (сердце, трещины) | #FF1A1A (глаза Eyes; отдельного меша Gem у горгульи нет) |

## 3. Anim (оси Blender→Body: X→(−1,0,0), Y→(0,0,1), Z→(0,1,0); pivot = (−x, z, y)·100·s → PivotOffset; у детей те же атрибуты)
| Скин | Деталь (+ дети) | Anim | Параметры |
|---|---|---|---|
| FireIce | Medallion (+Gem, Glow, Outline) | Spin | AnimAxis (0,1,0), 90°/с, pivot = Grip |
| FireIce | Embers (+Glow, Outline) | Orbit | AnimAxis (0,0,1), 110°/с, AnimCenter = pivot (0; 12.5 см) |
| FireIce | Frost (+Outline) | Orbit | AnimAxis (0,0,1), **−80**°/с, AnimCenter = pivot (0; −10.5 см) |
| Phoenix | Core (Neon) | Pulse | 1.4 Гц, AnimAmp 0.15, pivot (0; 4.8 см) |
| Phoenix | Embers (+Glow, Outline) | Orbit | AnimAxis (0,0,1), 100°/с, AnimCenter (0; 17 см) |
| Phoenix | Flare (+Outline) | Sway | AnimAxis (0,1,0), 1.2 Гц, ±6°, pivot (0; 4.8 см) |
| Gargoyle | Eyes (Neon) | Pulse | 0.8 Гц, AnimAmp 0.1, pivot (1.28; 8.0 см) |
| Gargoyle | WingU (+Glow, Outline) | Sway | AnimAxis (0,0,1), 0.7 Гц, **+16**°, pivot плеча (+1.5; 4.8 см) |
| Gargoyle | WingD (+Glow, Outline) | Sway | AnimAxis (0,0,1), 0.7 Гц, **−16**°, pivot плеча (−1.5; 4.8 см) |
Код KnifeSkinAnim не менялся (отрицательные Speed/Amp уже поддерживаются). «×2.5/×3 в полёте» и «яркость Neon глаз» — нет в KnifeSkinAnim (как и раньше).

## 4. Конфиги (синк в Studio проверен: байты = диск, loadstring — ок)
- `src/shared/config/LoadoutConfig.luau`: `SkinModels.TwinFang` + `FireIce` «Fire & Ice»; `SkinModels.RoyalStiletto` + `Phoenix` «Phoenix Feather», `Gargoyle`. Все **Epic, «ВРЕМЕННО»**.
- `src/shared/config/CameraConfig.luau` → `KnifeVisual.Area` (методика knife_visual_mass, сетка 0.015; базы совпали 0.143/0.128, AmethystFrost 0.179 = конфиг):
  `TwinFang@FireIce 0.243`, `RoyalStiletto@Phoenix 0.169`, `RoyalStiletto@Gargoyle 0.178`.

## 5. Фикс VFX: NoJump лентам Grave (v5)
- Как устроено (tools/vfx/knife_fx_v6r/v6r2_section.luau, vfx_knife_v6.md): `ribbonT` ставит Trail атрибут `NoJump`; в run() Trail с NoJump индексируется по
  Attachment0; когда спиральная точка (атрибут `O_HZ0`) перескакивает острие→навершие (u уменьшился), Trail выключается на 0.1 с, затем `Clear()` и включается — прямой линии нет.
- `src/shared/vfx/KnifeFxV5.luau`, `R.Grave`: ленты `L5_Soul1/2` (ribbon с hz0 — те же спиральные аттачи) получили `tr:SetAttribute("NoJump", true)`. Других изменений нет.
  Копию `tools/vfx/knife_fx_v5/KnifeFxV5.luau` не трогал (lead: синхронизировать при желании). Глазами эффект не проверял.

## 6. Проверка
- Play (1 раз, ~20 с): скин выставлен атрибутами Player/Character KnifeId=TwinFang, KnifeSkin=FireIce → в `Camera.Viewmodel` 2 модели `FireIce`, TextureID 87308151759668.
  Output: **0 ошибок скриптов**; сервер и клиент `boot complete`. Только старое: «Failed to upload TexturePack (Referenced Asset 3)», DataStore StudioAccessToApisNotAllowed.
- **PreloadAsync — не определено (не Failure):** вызовы в Edit и в Play-клиенте не вернули статус вообще — ни для новых картинок, ни для заведомо рабочей
  текстуры Unicorn 95591566577252. Похоже, экран ПК заблокирован / окно не рисуется, и загрузка контента стоит. Модерация не показала ошибок (ассеты Approved, GetProductInfo читается).
  **Lead/Daniil: при открытом экране** проверить, что текстуры видны (B → SKINS → Twin Fang / Royal Stiletto).
- Кадров нет (screen_capture не вызывал — экран, вероятно, заблокирован). Анимацию в Play не проверял (RenderStepped не идёт без фокуса).

## Нужно от Daniil/lead
1. Сохранить place (3 новые модели).
2. Глянуть текстуры и FP: пальцы у вспышки Phoenix и крыльев Gargoyle, медальон Fire & Ice в ладони (риски из 3d_v3_final.md).
3. Редкость/цена Epic — временные.
