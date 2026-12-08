# coder-core v1.2 — конвейер наоборот, лутбокс по редкости, табличка по высоте, створки, Fx-хуки, 3d-хранитель
17.11.2026 · coder-core. Play не запускался, в Studio через MCP не писал. Проверка: `luau-lsp analyze` (strict, Roblox-типы, rojo sourcemap) по всему `src` — **0 ошибок** (проверено, что чекер ловит ошибки). Перед заливкой сверил md5: мои файлы на диске после v1.1 никто не менял. Снапшоты: `docs/snapshots/coder-core_v1_2/before.tgz`, `after.tgz`; `sync_tmp.tgz` там же — служебная копия, удалить (удалять я не могу).

## 1. Конвейер (GDD §20)
- `DoorConfig.Conveyor.ConveyorReverse = true` — двери едут от последнего `ConveyorNode` к первому (справа налево). Учтено и на сервере (`PositionOf` — проверка дистанции покупки), и на клиенте — общая функция `DoorConfig.ConveyorAlpha`.
- `ConveyorYawDeg = 90` — поворот вокруг вертикали поверх старого (v1 смотрел на базы). Разворот считается от направления пути узел1→узелN, поэтому Reverse дверь не крутит: 90 → фасад смотрит к узлу 1, то есть по ходу движения. **Daniil крутит одной цифрой:** -90 — фасадом назад, 0 — как было.
- Порталы на концах ленты код не трогает (их нет в коде). Если у builder/vfx они подписаны «вход/выход», поменять местами им.

## 2. Лутбокс по редкости двери
- `DoorConfig.LootboxSource(world, doorRarity)`: `Assets.LootboxVariants.<World>.<Rarity>` → `Assets.Lootboxes.<World>` → nil (заглушка).
- `Run/Loot` берёт модель через него. Одна и та же модель стоит на пьедестале и над головой при переноске (Attach), поэтому редкость везде. Офсет над головой считается по bounding box, так что Mythic 5.6 сам встанет выше.
- **Для coder-systems (BaseVisuals.MakeModel):** заменить `src = asset("Lootboxes", item.World)` на `src = DoorConfig.LootboxSource(item.World, item.Door)`. Поле редкости уже хранится: `item.Door` (его пишет `LootboxService.GiveLootbox`). Нужно добавить require `Shared.DoorConfig`.

## 3. Табличка и промпт над дверью
- `DoorConfig.MakeModel` добавляет в каждую дверь (на ленте и на базе) два маркера:
  - `SignAnchor` — невидимая часть 0.2³ на верху bounding box (14.5–16 studs). Табличка встаёт на `SignHeight` = 3 над ней.
  - `PrimaryPart.PromptPoint` — Attachment на `Door.PromptHeight` = 6 studs над низом. `BuyPrompt` и `EnterPrompt` висят на нём, на уровне глаз и не под табличкой.
- **Для ui (DoorSign):** `Make` уже получает `SignAnchor` как adornee: формула `adornee.Size.Y/2 + SignHeight + 1.2` работает без правок. Но цикл «перерисовать старые таблички» в `DoorSign.Start` ищет `door.PrimaryPart:FindFirstChild("DoorSign")`. Надо искать в `DoorConfig.SignAnchor(door)` (или `door:FindFirstChild("DoorSign", true)`), иначе двери, созданные до старта ui, останутся с табличкой core.

## 4. Створки и Fx-хуки
- **Новый `src/client/Run/DoorAnim.luau`.** Дверь появилась у базы: сразу `Fx.DoorOpen(model)`, через 0.15 с `Leaf_L`/`Leaf_R` распахиваются наружу (к LookVector) на 100° за 0.7 с (Back Out, лёгкий перехлёст).
  - Вращение вокруг вертикали модели через позицию `Hinge_*`. Сторона распахивания определяется автоматически.
  - `Closing=true`: `Fx.DoorClose(model)`, закрытие за 0.35 с.
  - Двигается через `.CFrame`, поэтому Glow-створки едут следом.
  - У заглушки створок нет — только Fx. Числа: `DoorConfig.Door.Leaf*`.
- **Имена для vfx** (`src/shared/Fx`, клиентский модуль; вызов через pcall, нет функции → no-op):

| Функция | Когда | Кто видит |
|---|---|---|
| `DoorOpen(doorModel)` / `DoorClose(doorModel)` | дверь встала у базы / закрывается | все, у кого дверь застримилась |
| `PortalEnter(player)` / `PortalExit(player)` | я вошёл в мир / вышел (как в v1) | я |
| `GuardianWake(guardianModel?)` | хранитель → Wake | все в копии мира |
| `LootboxGrab(carrier: Player?, box: Model?)` | Idle → Wake (взяли лутбокс) | все в копии мира |
| `Caught(player: Player?)` | хранитель → Hit (поймал владельца) | все в копии мира |
| `Safe(player)` | я добежал до сейф-зоны | только несущий |

  Аргументы могут быть nil (модель не застримилась) — Fx должен это переживать. Сигналы `Run.*` не менялись.

## 5. Хранитель 3d (заранее)
- `Assets.Guardians.<World>`: Model + `HumanoidRootPart` + Humanoid **или** AnimationController.
  - Без Humanoid код добавит его сам (HipHeight = от низа root до низа модели), чтобы работал MoveTo. Animator берётся у AnimationController.
  - Модели без root или без контроллера — warn и заглушка.
- Модель ставится низом bounding box на `GuardianSpawn` (+0.5, `Guardian.SpawnLift`), pivot не важен.
- Анимации `Assets.Anims.Forest<…>`:
  - Idle у пьедестала = **Sleep** (фолбэк Idle);
  - взятие → **Wake** (фолбэк Idle), через `WakeDelay` (поднял 0.8 → **1.0 с** по брифу) → **Run**;
  - поимка → **Hit**; возврат → Run; сейф-зона → Idle;
  - кат-сцена — **Cutscene** (клиент, теперь и через Animator AnimationController).
- **Для 3d:** Wake лучше сделать не looped, длиной ~1 с; Sleep/Idle/Run — looped. Нужны объекты Animation с AnimationId (не KeyframeSequence).

## 6. vip
`vip = false` в ConveyorSync — без изменений.

## Файлы
`src/shared/DoorConfig.luau`, `src/shared/WorldConfig.luau`, `src/server/Doors/Conveyor.luau`, `src/server/Run/{init,Loot,Guardian}.luau`, `src/client/Run/{init,Conveyor,Prompts,Cutscene}.luau`, `src/client/Run/DoorAnim.luau` (новый). Контракты: `docs/contracts.md` → «coder-core v1.2».

## Проверить в Play (tester / Daniil, ~1 мин)
1. Двери на ленте едут справа налево, фасадом по ходу. Если не так — `ConveyorYawDeg` = -90.
2. Купить дверь: створки распахиваются наружу, табличка над верхом, промпт Enter на уровне глаз.
3. Лутбокс на пьедестале и в руках — цвета редкости двери.

## Открытое
- `WakeDelay` 1.0 вместо 0.8 даёт игроку на 0.2 с больше форы — баланс, Daniil может вернуть.
- Если в FBX петли окажутся не на краю створки (вращение «вокруг центра»), это видно на п.2 — исправляет 3d (позиция `Hinge_*`).
