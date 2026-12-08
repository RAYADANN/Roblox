# Импорт v4 final B: 6 скинов Fang + 2 скина Dragon, Void AnimAmp (import-v4b, 24.11)

Studio: только «Blade Arena». Лок `import-v4b 00:41 мск`, снят 00:49. Place НЕ сохранялся (**Daniil/lead: сохранить place**).
Существующее не удалял. Создавал и сразу удалял только свой временный `ServerStorage._v4b_area_tmp` (замер Area и проверка Tip). Сырые импорты в место не клал (GetObjects, вне DataModel).
Процесс — как в import_v4a.md. Источник: `assets/models/v4_final_b/`, отчёт 3d: `docs/reports/3d_v4_final_b.md`.
Скрипт сборки: `tools/import/import_v4b.luau` (пропускает уже существующие модели). Операции загрузки: `tools/import/import_v4b_ops.txt`.

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363, всё Approved)
| Скин | Файл | Model asset | Decal asset | Image id (TextureID) |
|---|---|---|---|---|
| Fang Candy Cane | Fang_CandyCane.fbx | 108506015770724 | 119330951976127 | 74858002733798 |
| Fang Medusa | Fang_Medusa.fbx | 118017858558142 | 83563003573469 | 101769138917355 |
| Fang Sunset | Fang_Sunset.fbx | 86865982494890 | 101144295855248 | 107222469602806 |
| Fang Spider Queen | Fang_SpiderQueen.fbx | 108756574483506 | 134578679761024 | 136649095894057 |
| Fang Sweet Teddy | Fang_SweetTeddy.fbx | 137645052804481 | 89639043978715 | 139812814438172 |
| Fang Pumpkin King | Fang_PumpkinKing.fbx | 137054235730062 | 125936661937852 | 95691442780226 |
| Dragon Neon Jellyfish | Dragon_NeonJellyfish.fbx | 126307932187617 | 134239160814226 | 108580735519858 |
| Dragon Jingle Bells | Dragon_JingleBells.fbx | 85708603013315 | 112980784531172 | 90159338838885 |
**НЕ загружать повторно.**

## 2. Модели
`ReplicatedStorage.Assets.KnifeSkins.Fang.{CandyCane, Medusa, Sunset, SpiderQueen, SweetTeddy, PumpkinKing}`, `Dragon.{NeonJellyfish, JingleBells}`.
- Структура как у v4a: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID) + прямые дети Body без префиксов + Attachment `Grip/Tip/TrailA/TrailB`.
  Атрибуты `Source`, `Rarity = "Rare+"`. Всё Anchored, без коллизий/запросов/касаний/теней, Massless. SurfaceAppearance не переносились.
- Кадр F = CFrame(Grip базы) × поворот Body базы; часть = F × raw.Position·s × raw.Rotation, Size·s. Зеркало X: Blender (x,y,z) → Body (−x, z, y).
- **Отличие от v4a — Tip на реальном острие скина:** Grip/TrailA/TrailB — с базы; Tip = F·(−x, 0, y)·100·s по Tip из `_wip/_stats.json` (поворот как у Tip базы).
  Масштаб s = |Grip→Tip базы| / |Tip скина| (так |Grip→Tip| = как у базы, остриё скина = где Tip).
  | Скин | База Grip→Tip | Tip скина (x, y), м | s (studs/см) | Сдвиг Tip от Tip базы | Деталей |
  |---|---|---|---|---|---|
  | CandyCane | Fang 0.9995 | (0.003, 0.252) | 0.03966 | 0.051 | 7 |
  | Medusa | Fang 0.9995 | (−0.0049, 0.250) | 0.03997 | 0.019 | 11 |
  | Sunset | Fang 0.9995 | (0, 0.264) | 0.03786 | 0.039 | 7 |
  | SpiderQueen | Fang 0.9995 | (0.016, 0.248) | 0.04022 | 0.103 | 12 |
  | SweetTeddy | Fang 0.9995 | (0.001, 0.252) | 0.03966 | 0.043 | 8 |
  | PumpkinKing | Fang 0.9995 | (−0.030, 0.239) | 0.04149 | 0.086 | 7 |
  | NeonJellyfish / JingleBells | Dragon 0.9338 | (0, 0.244) | 0.03827 | 0.000 | 9 / 10 |
  (Tip базы Fang сам смещён от оси на 0.0386, поэтому даже у Sunset с остриём на оси сдвиг 0.039.)
  **Проверка Tip:** луч из точки за остриём назад по Grip→Tip попадает в меш на 0.0000–0.0019 studs от Tip у всех 8 (у баз: Fang — мимо, Dragon 0.004).
  Дальний край bbox вдоль Grip→Tip: Fang 1.000–1.002, Dragon 0.936 (≈ Tip + обводка).
- Neon (первые цвета GLOW_COL из `tools/blender/f4b_skins.py`), Outline (18,14,38). Neon-детали без текстуры и без суффикса: по `_stats.json` (`Anim_X_Glow/Gem`).
  | Скин | Glow | Gem | Neon-only Anim |
  |---|---|---|---|
  | CandyCane | #22FFC0 | #FF1E3C | Flakes (Glow) |
  | Medusa | #2EFF8A | #FFE01E | Eyes (Gem) |
  | Sunset | #FFB02E | #FFE45A | Moon (Gem) |
  | SpiderQueen | #B4FF1E | #FF1E3C | — |
  | SweetTeddy | #FF4ACB | #FF2E7A | Heart (Gem) |
  | PumpkinKing | #FFB41E | #C040FF | Face (Glow) |
  | NeonJellyfish | #2EF0FF | #FF4AE0 | Baby (Gem), Tentacles (Glow) |
  | JingleBells | #FF2448 | #FFD21E | — |
- **Chase не применён:** многоцветного Neon в наборе нет (у всех 8 только один Glow-цвет и один Gem-цвет, мешей `Glow_<цвет>` нет).
  Кромка Neon Jellyfish «циан → сирень» из отчёта 3d в Roblox — один цвет #2EF0FF (Neon-меш одноцветный).

## 3. Anim (оси Blender→Body: X→(−1,0,0), Y→(0,0,1), Z→(0,1,0); pivot = (−x, z, y)·100·s → PivotOffset; у детей те же атрибуты)
| Скин | Деталь (+ дети) | Anim | Параметры |
|---|---|---|---|
| CandyCane | Bell (+Outline) | Sway | (0,1,0), 1.2 Гц, ±16° |
| CandyCane | Flakes | Orbit | (0,0,1), 90°/с, AnimCenter (0; 11.8 см) |
| Medusa | Eyes | Pulse | 0.7 Гц, 0.15 |
| Medusa | SnakesUp / SnakesDown (+Gem, Outline) | Sway | (0,1,0), 0.9 / 1.1 Гц, ±8°; SnakesDown AnimPhase 0.5 |
| Sunset | Rays (+Outline) | Spin | (0,1,0), 35°/с |
| Sunset | Moon | Float | (−1,0,0), 0.6 Гц, ±1.8 мм → 0.0068 studs |
| SpiderQueen | LegsUp / LegsDown (+Outline) | Sway | (0,1,0), 1.6 / 1.9 Гц, ±6°; LegsDown AnimPhase 0.5 |
| SpiderQueen | Web (+Gem, Glow, Outline) | Spin | (0,1,0), 30°/с |
| SweetTeddy | Head (+Gem, Outline) | Sway | (0,1,0), 0.8 Гц, ±7° |
| SweetTeddy | Heart | Pulse | 1.2 Гц, 0.12 |
| PumpkinKing | Face | Pulse | 3 Гц, 0.08 (мерцания свечи нет в коде) |
| PumpkinKing | Crown (+Gem, Outline) | Float | (−1,0,0), 1 Гц, ±1.2 мм → 0.0050 studs |
| NeonJellyfish | Bell (+Gem, Outline) | Pulse | 0.8 Гц, 0.06 |
| NeonJellyfish | Tentacles | Sway | (0,0,1) — вокруг оси ножа, 0.6 Гц, ±7° |
| NeonJellyfish | Baby | Pulse | 1.1 Гц, 0.08 |
| JingleBells | BellUp / BellDown (+Outline) | Sway | (0,1,0), 1.4 / 1.6 Гц, ±12°; BellDown AnimPhase 0.5 |
| JingleBells | Pommel (+Outline) | Sway | (0,1,0), 1.8 Гц, ±10° |
Код KnifeSkinAnim не менялся. Нет в коде (как и раньше): вспышки/«×3» на килл и бросок, мерцание яркости Neon (Pumpkin Face, Medusa Eyes), звук бубенцов.
Float у Moon/Crown — по json (±1.2–1.8 мм), в FP это почти незаметно, как было у Void.

## 4. Kunai Void — заметнее осколки
- `ShardMid` (+Outline) AnimAmp 0.0040 → **0.0198** studs (ampCm 0.1 → 0.5), `ShardTip` (+Outline) 0.0079 → **0.0237** (0.2 → 0.6). Ось — по-прежнему вдоль клинка, частота 0.7 Гц.
- Остриё (ShardTip) уходит максимум на ±0.024 studs — в пределах ±0.015–0.03.
- Правлено в модели (Edit) и в `tools/import/import_v4a.luau` (комментарий у строк ShardMid/ShardTip).

## 5. Конфиги (синк в Studio проверен: длины = диск, loadstring — ок)
- `LoadoutConfig.SkinModels.Fang` + CandyCane «Candy Cane», Medusa, Sunset, SpiderQueen «Spider Queen», SweetTeddy «Sweet Teddy», PumpkinKing «Pumpkin King»;
  `Dragon` + NeonJellyfish «Neon Jellyfish», JingleBells «Jingle Bells». Все **Epic, «ВРЕМЕННО»**.
- `CameraConfig.KnifeVisual.Area` (методика knife_visual_mass, сетка 0.015; контроль: Fang 0.135, Dragon 0.182, Void 0.196 = конфиг):
  CandyCane 0.179, Medusa 0.176, Sunset 0.137, SpiderQueen 0.175, SweetTeddy 0.158, PumpkinKing 0.155, NeonJellyfish 0.149, JingleBells 0.151.

## 6. Проверка (Play 1 раз, ~20 с)
- KnifeId=Fang, KnifeSkin=PumpkinKing → в `Camera.Viewmodel` 2 модели `PumpkinKing`, TextureID 95691442780226, 10 детей Body.
- KnifeSkinAnim.register на клонах (клиент): CandyCane 3, Medusa 7, Sunset 3, SpiderQueen 8, SweetTeddy 4, PumpkinKing 4, NeonJellyfish 5, JingleBells 6, Void 7 — предупреждений нет.
- Output: **0 ошибок скриптов**, сервер и клиент `boot complete`. Только старое: «Failed to upload TexturePack (Referenced Asset 3)», DataStore StudioAccessToApisNotAllowed.
- Глазами не смотрел (кадров не снимал).

## Нужно от Daniil/lead
1. Сохранить place (8 новых моделей + Void AnimAmp).
2. Глянуть в FP (B → SKINS): текстуры, пальцы у гарды, Tip/след у загнутых клинков (Spider Queen, Pumpkin King — Tip сдвинут на 0.09–0.10 от базы).
3. Void: осколки теперь ±5–6 мм модели (±0.020–0.024 studs) — проверить, что заметно и не «отрывается».
4. Редкость/цена Epic — временные. Вопросы 3d (Spider Queen / Neon Jellyfish — оставлять ли; Jingle Bells v2) — без изменений.
