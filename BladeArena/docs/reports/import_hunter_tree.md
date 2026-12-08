# Импорт: Tanto «Christmas Tree» + 5 скинов Hunter (import-hunter, 23.11) — ЧАСТИЧНО (заблокировано локом)

Studio: только «Blade Arena». В Studio ничего не записано, Play не запускался. Place не сохранялся, ничего не удалялось, Blender не трогал.

## 0. Инцидент с локом (моя ошибка)
В 11:36 лок был пуст. В 11:40 я записал в него свою строку, не проверив его заново, и затёр строку `ui-fix4 11:38 мск active`.
Сразу вернул строку ui-fix4 с пометкой: «строку восстановил import-hunter: он по ошибке перезаписал лок в 11:40; import-hunter НЕ работает в Studio, ждёт».
После этого ждал освобождения лока до 12:33 (55 мин). Лок не освободился, хотя последние правки ui-fix4 в `src/` были около 12:06.
Возможно, ui-fix4 не снимает лок, потому что текст в нём отличается от записанного им. **Lead: проверить у ui-fix4 и очистить `docs/.studio_lock`.**

## 1. Загрузка — СДЕЛАНО (Open Cloud, аккаунт Daniil users/7814861363, всё Approved)
| Скин | Файл | Model asset | Decal asset | Image id (TextureID) |
|---|---|---|---|---|
| Tanto Christmas Tree | masterpiece/tree/Tree.fbx | 139849701072108 | 123324208002480 | 84360838568157 |
| Hunter Outlaw | hunter_skins/Hunter_Outlaw.fbx | 116529505472433 | 135923607482118 | 107530418472083 |
| Hunter Corsair | Hunter_Corsair.fbx | 99942724207399 | 104181245084405 | 93522371828383 |
| Hunter Mammoth | Hunter_Mammoth.fbx | 88990137233838 | 88771730276663 | 74522632881520 |
| Hunter Antler | Hunter_Antler.fbx | 81013382672829 | 123504911823228 | 128322976392033 |
| Hunter Honeyhunter | Hunter_Honeyhunter.fbx | 132648266458584 | 131017522058329 | 117523254822225 |
Image id получены через game:GetObjects (только чтение, в место ничего не добавлено).

## 2. Проверено чтением сырых импортов (GetObjects, в место не добавлялись)
- Имена мешей: `Tree_Body`, `Tree_Glow`/`Gem`/`Outline`, `Tree_Anim_{Core,Star}(+_Glow/_Gem/_Outline)`, `Tree_Anim_GarlandA/B` (без детей);
  `Hunter_<Skin>_Body/Glow/Gem/Outline`, `Hunter_<Skin>_Anim_<Part>(+_Glow/_Outline)`. Всё вложено в Body (как раньше).
- Оси импорта = оси Body: Blender (x,y,z) → импорт (−x, z, y), см, Grip в (0,0,0). Зеркало X подтверждено: Charm (Blender x +1,5 см) лежит при x −3,0; Doubloons при −5,5; Drop при −3,5.
- Tree: звезда до z ≈ 26,8 см (Tip 0,2675 м — сходится), Body до 24,0.

## 3. План сборки (готов, не выполнен)
- Масштаб s = Grip→Tip базы / Tip скина: Tanto 1,0483 / 26,75 см = **0,03919**; Hunter 0,9584 / 23,605 см (Tip (−0,005; 0,236)) = **0,04060**.
- Кадр F = CFrame(Grip базы, мир) × поворот Body базы; часть: F × CFrame(raw.Position·s) × raw.Rotation, Size·s. PivotOffset Body = Grip, WorldPivot = базе, Attachment — с базы по мировым CFrame.
  У базы Tanto Tip смещён по x на −0,041 studs, у Hunter на −0,020 (у меша Hunter остриё из-за зеркала на +0,020). Как и у прошлых импортов, на след и хитбокс не влияет.
- Neon: Tree Glow #FFC83A, Gem #FF2440 (GarlandA — золото, GarlandB — красный). Hunter Glow/Gem: Outlaw #2EE8D2/#FF7A2A, Corsair #22F08A/#FFC81E,
  Mammoth #FF4A1E/#FFD24A, Antler #4A9CFF/#B8FF3C, Honeyhunter #FFB41E/#FF5A8C. Outline (18,14,38).
- Anim (оси Body: Blender Y → (0,0,1), Z → (0,1,0); pivot = (−x, z, y)·100·s):
  Tree Star Spin (0,0,1) 90°/с; Core Spin (0,1,0) 45°/с; Outlaw Cylinder Spin (0,0,1) 180; Corsair Needle Spin (0,1,0) 120, Doubloons Sway (0,1,0) 1,3 Гц ±14°;
  Mammoth Charm Sway (0,1,0) 1,2 Гц ±16°; Antler Fireflies Orbit (0,0,1) 75°/с, AnimCenter = pivot; Honeyhunter Bees Orbit (0,0,1) 110°/с, Drop Pulse 0,7 Гц amp 0,12.
- **GarlandA/B: нужен новый тип `Blink`** (яркость Neon 1,0↔0,35, 2 Гц, B в противофазе AnimPhase 0,5). Pulse не подходит: гирлянда — один меш с огоньками по всей ёлке, масштаб вокруг одной точки сдвинет огоньки с веток.
  План: в `KnifeSkinAnim` Defaults `Blink = {speed = 2, amp = 0.65}`, деталь не двигается, Color = исходный × (1 − amp·(0,5+0,5·sin)).
- LoadoutConfig: `Tanto = {ChristmasTree «Christmas Tree» Legendary}`, `Hunter = {Outlaw, Corsair, Mammoth, Antler, Honeyhunter — Epic}`, всё с пометкой «ВРЕМЕННО». CameraConfig Area — замер по `tools/viewmodel/knife_visual_mass.luau`.

## 4. Не сделано
Сборка моделей в ReplicatedStorage, Anim-атрибуты, Blink в KnifeSkinAnim, LoadoutConfig, Area, Play и FP-кадр. Причина — лок Studio занят (п. 0).
