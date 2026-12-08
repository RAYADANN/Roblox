# coder_slice_fixes (17.11.2026)
coder · код + 1 короткий Play (~1.5 мин, замок docs/.studio_lock взят и снят). Place не сохранял. luau-lsp strict по всему `src`: **0 ошибок**.

## 1. Срез: только Forest
- `WorldConfig.EnabledWorlds = { "Forest" }` + `WorldConfig.IsEnabled(id)`. `nil` = все миры из пулов DoorConfig.
- `DoorConfig.PickWorld` берёт только включённые миры из пула редкости; если в пуле нет ни одного — первый включённый по `WorldConfig.List` (так Epic/Legendary/Mythic сейчас тоже ведут в Forest).
- Включить всё обратно: `WorldConfig.EnabledWorlds = nil` (или дописать миры в список).

## 2. Тест-хук (только Studio)
- `src/server/TestHook.luau`, стартует из `Boot.server.luau` только при `RunService:IsStudio()`; в проде ничего не создаёт.
- Доступ: `game.ServerStorage.__SAD_TEST:Invoke(cmd, opts)` (BindableFunction — работает из execute_luau Server) и `_G.__SAD_TEST(cmd, opts)`. Ответ `(ok, info)`. `opts.player` — Player/имя, по умолчанию первый игрок.
- Команды: `help`; `cash {amount}`; `tp {to}` (Vector3/CFrame или "Door"/"Entry"/"Pedestal"/"Exit"/"SafeZone"/"GuardianSpawn" мира своей двери; AntiCheat в белом списке 1 с — `AntiCheat.Allow`); `world {world?}` (все следующие двери игрока в этот мир, мимо EnabledWorlds; без world — снять); `door {rarity?, world?}` (бесплатно поставить дверь у базы); `skip` (пропуск таймера распаковки всех лутбоксов); `state` (State, Cash, мир, состояние хранителя, дистанция до него).
- Вход/Grab тест-хук не делает (это действия клиента): из execute_luau **Client** — `require(game.Players.LocalPlayer.PlayerScripts.Client.net.NetClient).EnterDoor.Fire({base = LocalPlayer:GetAttribute("Base")})` и `.GrabLootbox.Fire()`. `ProximityPrompt:InputHoldBegin()` в скрытом окне не срабатывает.
- Новые API: `AntiCheat.Allow(player, seconds)`, `Doors.ForceWorld(player, worldId?)`.

## 3. Pedestal (Model, PrimaryPart Top)
- Подозрение не подтвердилось: `WorldCopy.findParts` уже подменяет Model на её PrimaryPart, так что `Parts.Pedestal` = `Top` (BasePart), и `Parts.Pedestal.Position` в Run/Loot корректен. Укрепил: Model без PrimaryPart → `Top` → первая BasePart (с варнингом), а не тихий откат на мир-заглушку.
- На заметку 3d/builder: у Forest `Top` (верх 303.1) ниже bounding box `Body` (304.1) и `Body_Neon2` (304.6). Лутбокс ставится на верх `Top`; если меш Body визуально выше плиты — лутбокс утонет, поправить в модели.

## 4. Хранитель стоял после Grab — баг, исправлен
- Причина: погоня — прямой `Humanoid:MoveTo` к игроку, а пьедестал (anchored, CanCollide, 3–4 studs) стоит между GuardianSpawn и игроком. В заглушке Ice спавн ровно за пьедесталом на оси маршрута → хранитель упирался в него (дистанция 10.3 = полпьедестала + полхранителя + игрок у края). State=Carrying у игрока подтверждает: погоня шла, но движения не было.
- Фикс (`Run/Guardian.luau`): части пьедестала (Part или вся Model «Pedestal») — в группу коллизий `GuardianPass`, она не сталкивается с `Guardian` (игроки по-прежнему стоят на пьедестале). Плюс «антизастревание»: в Chase/Return, если за `StuckCheck` 0.5 с сдвиг < `StuckMove` 1.5 studs и до цели > CatchRange → прыжок. Числа в `WorldConfig.Guardian`.
- Проверено в Play (Forest): Wake 1.0 с → Chase → дистанция 14.4 → 10 → 6 → Hit → Return → Idle на спавне. Поимка, возврат лутбокса, рэгдолл работают.
- Наблюдение (не баг кода, тюнинг): после удара игрок улетел ~115 studs от хранителя за 2 с (HitImpulse 70 + HitUp 45 при рэгдолле). Если это слишком — уменьшить в `WorldConfig.Guardian`.

## 5. Infinite yield PlayerModule (client Run/Cutscene)
- Больше нет бесконечного `WaitForChild`: PlayerModule ищется фоном с таймаутом 10 с (кэш контролов), в кат-сцене — только мгновенный поиск, кат-сцену не задерживает. Нет модуля — один варнинг `[Cutscene] PlayerModule not found — controls are not locked during cutscenes`.
- В Play этот варнинг появился: PlayerModule в PlayerScripts реально нет (по крайней мере в скрытом окне Studio). Стоит проверить с окном в фокусе; если и там нет — значит дефолтные PlayerScripts чем-то перекрыты (проверить StarterPlayerScripts в Rojo-проекте), тогда управление в кат-сцене не блокируется.

## 6. Fx.GuardianWake
- Удалена задержка `task.delay(0.25)` в `src/shared/Fx/init.luau` — эффект рыка теперь срабатывает сразу на маркере Roar.

## Изменённые файлы
- `src/shared/WorldConfig.luau` (EnabledWorlds, IsEnabled, Guardian.PassGroup/StuckCheck/StuckMove)
- `src/shared/DoorConfig.luau` (PickWorld по EnabledWorlds)
- `src/server/Doors/init.luau` (ForceWorld), `src/server/Doors/WorldCopy.luau` (Pedestal без PrimaryPart)
- `src/server/Run/Guardian.luau` (PassGroup, антизастревание), `src/server/Run/AntiCheat.luau` (Allow)
- `src/server/TestHook.luau` (новый), `src/server/Boot.server.luau` (старт хука только в Studio)
- `src/client/Run/Cutscene.luau`, `src/shared/Fx/init.luau`

## Для lead: что внести в contracts.md
- `WorldConfig.EnabledWorlds` (срез: Forest); группа коллизий `GuardianPass` (пьедестал); тест-хук `ServerStorage.__SAD_TEST` (Studio); `AntiCheat.Allow`, `Doors.ForceWorld`.

## Мусор (удалить вручную, удаление мне запрещено)
- `tools/_tmp/src.tgz`, `tools/_tmp/AntiCheat.luau`, `tools/_tmp/init.luau`, `tools/_tmp/TestHook.luau` — временные копии для luau-lsp.
