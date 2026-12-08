# Импорт v4 final A: 5 скинов Kunai + 3 скина Dragon, новый тип Chase (import-v4a, 24.11)

Studio: только «Blade Arena». Лок `import-v4a 00:20 мск`, снят ~00:28. Place НЕ сохранялся (**Daniil/lead: сохранить place**).
Существующее не удалял. Создавал и сразу удалял только свои временные `ServerStorage._v4a_area_tmp` (замер Area) и `ReplicatedStorage._v4a_test` (в Play-клиенте).
Сырые импорты в место не клал (GetObjects, вне DataModel). Процесс — как в import_v4c.md. Источник: `assets/models/v4_final_a/`, отчёт 3d: `docs/reports/3d_v4_final_a.md`.
Скрипт сборки: `tools/import/import_v4a.luau` (пропускает уже существующие модели).

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363, всё Approved)
| Скин | Файл | Model asset | Decal asset | Image id (TextureID) |
|---|---|---|---|---|
| Kunai Gingerbread | Kunai_Gingerbread.fbx | 109554183734829 | 106082857177152 | 91874065782895 |
| Kunai Kitsune | Kunai_Kitsune.fbx | 76096584833556 | 122259806975725 | 93549709513402 |
| Kunai Void | Kunai_Void.fbx | 116918939339925 | 112644400053884 | 118482525150482 |
| Kunai Cotton Candy | Kunai_CottonCandy.fbx | 138978644787865 | 83218088134198 | 84459468229980 |
| Kunai Holiday Lights | Kunai_HolidayLights.fbx | 98626245143831 | 76668788924097 | 111620786411879 |
| Dragon Sakura | Dragon_Sakura.fbx | 96322781801827 | 111435499627502 | 91558875324209 |
| Dragon Firework | Dragon_Firework.fbx | 117957894944420 | 105029639403654 | 118305439443039 |
| Dragon Zombie Hand | Dragon_ZombieHand.fbx | 134789907998799 | 133811468119906 | 115275932044299 |
**НЕ загружать повторно.**

## 2. Модели
`ReplicatedStorage.Assets.KnifeSkins.Kunai.{Gingerbread, Kitsune, Void, CottonCandy, HolidayLights}`, `Dragon.{Sakura, Firework, ZombieHand}`.
- Структура как у v4c: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID) + прямые дети Body без префиксов `<Tag>_` и `Anim_`
  + Attachment `Grip/Tip/TrailA/TrailB` с базы по мировым CFrame. Атрибуты `Source`, `Rarity = "Rare+"`. Всё Anchored, без коллизий/запросов/касаний/теней, Massless. SurfaceAppearance не переносились.
- Кадр F = CFrame(Grip базы) × поворот Body базы; часть = F × raw.Position·s × raw.Rotation, Size·s. PivotOffset Body = pivot Body базы, WorldPivot = базе.
- Масштаб s = Grip→Tip базы / Tip скина (`_stats.json`, Grip = 0, все Tip на оси):
  | Скин | База Grip→Tip | Tip | s (studs/см) | Деталей |
  |---|---|---|---|---|
  | Gingerbread / Void / CottonCandy / HolidayLights | Kunai 0.8968 | 22.7 см | 0.03951 | 7 / 10 / 10 / 11 |
  | Kitsune | Kunai 0.8968 | 22.9 см | 0.03916 | 9 |
  | Sakura | Dragon 0.9338 | 23.2 см | 0.04025 | 9 |
  | Firework / ZombieHand | Dragon 0.9338 | 23.4 см | 0.03991 | 15 / 7 |
  Проверка: дальний край bbox вдоль Grip→Tip = 0.899 (Kunai) / 0.936 (Dragon) ≈ Tip + обводка → ориентация верная (у Void 0.9015 — обводка осколка).
- Зеркало X учтено: Blender (x,y,z) → импорт/Body (−x, z, y). Проверка: Gingerbread Arm (Blender pivot x −1.02 см) — меш на +1.79 см.
- Neon (первые цвета GLOW_COL из `tools/blender/f4a_skins_k.py` / `f4a_skins_d.py`), Outline (18,14,38). Neon-детали без суффикса (по `_stats.json`):
  Kitsune Wisps → Glow, Void Core → Gem, CottonCandy Sparkles → Gem, Firework Burst/Fuse → Glow, Firework Sparks → fw1, ZombieHand Drip → Gem.
  | Скин | Glow | Gem | Многоцветный Neon |
  |---|---|---|---|
  | Gingerbread | (#FFD27A, меша нет) | #FF1E3C | gumred #FF1E3C, gumgreen #2EFF5A, gumyellow #FFD21E |
  | Kitsune | #2ED8FF | #FFC21E | — |
  | Void | #FF2EE0 | #F0DCFF | — |
  | CottonCandy | #FF5AC8 | #BEEFFF | rb1 #FF4A8A, rb2 #FFD24A, rb3 #3AFFB0, rb4 #4AB4FF |
  | HolidayLights | #7AD8FF | #FFC21E | lred #FF2A3A, lyellow #FFC81E, lgreen #2EFF6A, lblue #2E8CFF, lpink #FF3CC8 |
  | Sakura | #FF5AB0 | #FFD23A | — |
  | Firework | #FFC83A | #FFF0B0 | fw1 #FF2A4A, fw2 #FF8A1E, fw3 #FFE01E, fw4 #3AFF5A, fw5 #2EE0FF, fw6 #FF3CE0 |
  | ZombieHand | #7CFF1E | #B8FF3A | — |

## 3. Anim (оси Blender→Body: X→(−1,0,0), Y→(0,0,1), Z→(0,1,0); pivot = (−x, z, y)·100·s → PivotOffset; у детей те же атрибуты)
| Скин | Деталь (+ дети) | Anim | Параметры |
|---|---|---|---|
| Gingerbread | Arm (+Outline) | Sway | (0,1,0), 1.6 Гц, ±14° |
| Kitsune | Eyes (+Gem) | Pulse | 0.8 Гц, 0.15 |
| Kitsune | Tails (+Glow, Outline) | Sway | (0,1,0), 0.6 Гц, ±7° |
| Kitsune | Wisps | Orbit | (0,0,1), 110°/с, AnimCenter = pivot (0; 14.7 см) |
| Void | Core | Pulse | 1.1 Гц, 0.16 |
| Void | ShardMid / ShardTip (+Outline) | Float | **вдоль оси клинка (0,0,1)**, 0.7 Гц, ±1 / ±2 мм → AnimAmp 0.0040 / 0.0079 studs |
| Void | Splinters (+Outline) | Orbit | (0,0,1), 70°/с, AnimCenter (0; 10.7 см) |
| CottonCandy | Cloud (+Glow_rb1..4, Outline) | Pulse | 0.8 Гц, 0.05 |
| CottonCandy | Sparkles | Orbit | (0,0,1), 90°/с, AnimCenter (0; 15.7 см) |
| HolidayLights | Star (+Gem, Outline) | Pulse | 1.2 Гц, 0.10 |
| Sakura | Flower (+Gem, Outline) | Pulse | 0.6 Гц, 0.07 |
| Sakura | Petals (+Outline) | Orbit | (0,0,1), 60°/с, AnimCenter (0; 14 см) |
| Firework | Burst (+Glow_fw1..6) | Pulse | 1.4 Гц, 0.10 |
| Firework | Fuse | Pulse | 3 Гц, 0.3 (без «рандома») |
| Firework | Sparks (+Glow_fw3/5) | Orbit | (0,0,1), 150°/с, AnimCenter (0; 15 см) |
| ZombieHand | Drip (+Glow) | Float | (−1,0,0), 0.5 Гц, ±3 мм → 0.0120 studs (синус, не пила) |
| ZombieHand | Fingers (+Outline) | Sway | (0,1,0), 0.9 Гц, ±5° |
AnimCenter теперь считается в осях Body от центра Body (как читает KnifeSkinAnim). Нет в коде (как и раньше): «×N при броске», вспышки на килл, мерцание блёсток.

## 4. Новый тип Chase (бегущие огни) — `src/shared/combat/KnifeSkinAnim.luau`
- Деталь — участник, если `Anim = "Chase"` (статичная) **или** есть атрибут `ChaseGroup` (тогда она ещё и двигается своим Anim — нужно для rb/fw под Pulse/Orbit).
- Атрибуты: `ChaseGroup` (string; без него — имя без цифр в конце), `ChaseIndex` (1..N; без него — число в конце имени), `ChaseSpeed` (Гц, 1.2), `ChaseDepth` (0.65).
- Цвет = исходный × (1 − 0.65·(0.5 − 0.5·sin(2π(ChaseSpeed·t − (i−1)/N)))) → яркость 0.35 ↔ 1.0, плавный синус, волна идёт 1 → N. N = макс. индекс в группе модели.
- Применено (**имена мешей отличаются от брифа**: у Holiday Lights и Gingerbread меши названы цветом, не номером — порядок задан ChaseIndex по GLOW_COL):
  | Скин | Группа | Меши (ChaseIndex) | ChaseSpeed |
  |---|---|---|---|
  | HolidayLights | Lights | Glow_lred 1, lyellow 2, lgreen 3, lblue 4, lpink 5 (Anim=Chase) | 0.8 |
  | Gingerbread | Gum | Glow_gumred 1, gumgreen 2, gumyellow 3 (Anim=Chase) | 0.7 |
  | CottonCandy | Rainbow | Cloud_Glow_rb1..4 (Anim=Pulse + ChaseGroup) | 0.6 |
  | Firework | Burst | Burst_Glow_fw1..6; искры Sparks (fw1) 1, Sparks_Glow_fw3 3, fw5 5 — в такт своим лучам | 1.4 |
  Скорости — мои, на глаз не проверены (Daniil: поменять атрибутом ChaseSpeed).

## 5. Конфиги (синк в Studio проверен: байты = диск, loadstring — ок)
- `LoadoutConfig.SkinModels.Kunai` + Gingerbread, Kitsune, Void, CottonCandy «Cotton Candy», HolidayLights «Holiday Lights»; `Dragon` + Sakura, Firework, ZombieHand «Zombie Hand». Все **Epic, «ВРЕМЕННО»**.
- `CameraConfig.KnifeVisual.Area` (методика knife_visual_mass, сетка 0.015; контроль: Kunai 0.218, Dragon 0.182, Galaxy 0.155, Boo 0.156 = конфиг):
  Gingerbread 0.206, Kitsune 0.237, Void 0.196, CottonCandy 0.200, HolidayLights 0.198, Sakura 0.171, Firework 0.148, ZombieHand 0.151.

## 6. Проверка (Play 1 раз, ~20 с)
- KnifeId=Kunai, KnifeSkin=HolidayLights → в `Camera.Viewmodel` 2 модели `HolidayLights`, TextureID 111620786411879, 14 детей Body.
- KnifeSkinAnim.register на клонах всех 8: треков 5 / 6 / 7 / 11 / 8 / 5 / 20 / 4, предупреждений нет.
- Chase работает: яркость лампочек (max канала) t0 `0.46 0.84 0.99 0.71 0.38` → +0.3 с `0.42 0.40 0.76 1.00 0.79` — пик плавно ушёл с lgreen на lblue.
- Void ShardTip за 0.4 с сместился на 0.0100 studs, проекция на ось клинка 0.0100 — строго вдоль оси.
- Output: **0 ошибок скриптов**, сервер и клиент `boot complete`. Только старое: «Failed to upload TexturePack (Referenced Asset 3)», DataStore StudioAccessToApisNotAllowed.
- Глазами не смотрел (кадров не снимал).

## Нужно от Daniil/lead
1. Сохранить place (8 новых моделей).
2. Глянуть в FP (B → SKINS): текстуры, пальцы у гарды (риски из 3d_v4_final_a.md), скорость бегущих огней и что они читаются.
3. Void: осколки по json двигаются на ±1/±2 мм — это почти незаметно; если нужно заметнее — поднять AnimAmp у ShardMid/ShardTip (напр. ×3).
4. Редкость/цена Epic — временные. Вопросы 3d (Kitsune хвосты, Zombie Hand бинты) — без изменений.
