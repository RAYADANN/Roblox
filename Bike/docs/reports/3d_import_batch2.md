# 3D-импорт партии 2 байков (агент 3d-import, 13.11) — ОСТАНОВЛЕН

## Блокер
Open Cloud upload отклонён: `C:\Projects\Roblox\Bike\assets\models\bikes\...` не в списке разрешённых папок
(Assistant Settings → MCP Permissions). Нужно, чтобы Daniil добавил `C:\Projects\Roblox\Bike\assets\models`
(в Snowboard так же: 10.11 он разрешил `...\Snowboard\assets\models`). Копировать файлы в другую папку в обход нельзя.
В place ничего не менялось, Play не запускался, place не сохранялся.

## Сделано
- Dusty пропущен: `docs/.blender_lock` = «3d-batch3 14:04–… РАБОТАЮ».
- Проверены карты 9 байков: все 1024², не пустые. Emissive пустой (чёрный) у Parkline, Mossback, Frostbite, Gummy,
  GraffitiKing — свечения нет. Есть у NeonViper (~1% площади), SkyGlider (~8%), LavaCore (~10%), GoldenAurora (~9%).
- Для них сделаны маски `assets/models/bikes/<Id>/<Id>_EmissiveMask.png` (ч/б, max-канал emissive, норм. до 255):
  план — `SurfaceAppearance.EmissiveMaskContent` + `EmissiveStrength` = emissive_strength из меты (Neon-деталей нет — свечение в той же текстуре).

## План импорта (после разрешения)
FBX → Model (Open Cloud, user 7814861363) + 4 карты как Image → сборка Model `Assets.Bikes.<Id>`: 8 MeshPart, SurfaceAppearance
(Color/Metalness/Roughness/EmissiveMask), Attachments из points_roblox, PrimaryPart=Frame, Motor6D Frame→WheelFront/WheelBack/Fork/Crank,
Fork→Handlebar, Crank→PedalL/R (C0/C1 по pivots_roblox). Оси меты: roblox=(x,z,−y)_blender, перёд = −Z (проверить на первом импорте —
в Snowboard FBX пришёл повёрнутым на 180°).

## Несовпадения с кодом (src не менял) — для coder
1. `BikeService.Attach` и `Ride/Bike.Attach` до сих пор «доскные»: ищут `FootFront`/`FootBack` и ставят нос = −X HRP.
   У байков точки `FootL/FootR/HandL/HandR/Seat`, перёд = LookVector (−Z). Без FootFront/FootBack код возьмёт `GetPivot()` → байк встанет
   центром в ноги на высоте HipHeight, ориентация HRP (не сиденье в таз).
2. Оба Attach вешают `WeldConstraint` каждой части к PrimaryPart → вместе с Motor6D (колёса/руль/шатун) части станут жёсткими,
   вращение Motor6D работать не будет. Нужно пропускать части, у которых уже есть Motor6D (или не варить, если есть атрибут).
3. `ScaleTo(RideConfig.BikeModelScale)` — для досок был 1.3; для байков, сделанных в масштабе R15, должен быть 1.0.
4. `BikeConfig.List` — id досок Snowboard (Rookie, Pine, Glacier…). Из партии 2 есть только `NeonViper`; Parkline, Mossback, Frostbite,
   Gummy, GraffitiKing, SkyGlider, LavaCore, GoldenAurora, Dusty в конфиге нет → магазин/экипировка их не увидят.
5. Заглушки `placeholder` — доска, а не байк.
