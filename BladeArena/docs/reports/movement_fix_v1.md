# movement-fix v1 — «герой постоянно сам прыгает» (20.11.2026, coder-feel)

Studio: только «Blade Arena», Play-прогоны ≤ 20 с под `docs/.studio_lock`. Place не сохранялся. Файлы `src/client/viewmodel/*` и `src/shared/anims/*` не трогал.

## Причина (найдена инструментированием в Play)
**Главная — вьюмодель рук толкала своего персонажа.** У рига рук (`Workspace.Camera.Viewmodel`) есть Humanoid (для Animator) и якорная часть с R15-именем `UpperTorso` у самых глаз. Движок, когда такая модель попадает в workspace, включает этой части `CanCollide = true` (хотя `ViewmodelRig.prepareParts` ставит false). Якорный кубик сидит внутри головы → физика выталкивает персонажа → камера (пружина высоты глаз) и руки едут за ним → новый толчок. Итог — персонаж сам «подпрыгивает» каждые 0,6–1 с **даже стоя на месте**.
Замер (Play, PlusYard, игрок стоит): Y корня скачет **0,70…5,26** (норма 2,70), Humanoid Running→Freefall→Landed, ядро Run→Air→Run с «приземлениями» 20–43 studs/s (камера и руки играют приземление). В том же сеансе выключил `CanCollide` у этой части → Y корня **2,70…2,70**, переходов 0.

**Вторичные (из кода, тоже давали «сам прыгнул/залез»):**
1. Авто-перелаз на бегу при любой скорости ≥ 12 (бег 22 — всегда) и вводе ±60° к препятствию: пробежал мимо перил/джерси — перемахнул.
2. Авто-подъём в воздухе с вводом «вперёд» без прыжка: любой «отрыв» (в т.ч. ложный из п. «главная», сход с кромки) + уступ рядом → Climb.
3. Space у любого широкого уступа ≥ 1,1 (цоколь, ступень) → анимация Climb вместо прыжка; Space без ввода — тоже (направление брал по взгляду).
4. Бег по стене цеплялся без прыжка (сошёл с края вдоль стены) и даже при движении чуть ОТ стены (−11°).
5. Ядро уходило в Air от одного кадра «нет пола» у Humanoid (швы, ступенька вниз) → слабое управление в воздухе + авто-хваты.
6. Прыжок читался из `Humanoid.Jump` (его может выставить движок/чужой скрипт).
Карты проверены: на PlusYard 75 коллизий, на Bay03 32 — все декор/швы/канты/цоколи уже `CanCollide = false`, лучи их не видят (RespectCanCollide), так что карты не виноваты. AntiCheat не срабатывал.

## Что исправлено
- `src/client/camera/CameraModelGuard.luau` (новый) + 3 строки в `FeelBoot.client.luau`: всё в `CurrentCamera` (руки, ножи у глаз) — `CanCollide/CanTouch = false`, и возвращает false, если движок снова включит. Запускается до вьюмодели, переживает пересборку рук и респаун. **Правильный фикс у владельца вьюмодели (для lead → arms):** заменить Humanoid на `AnimationController` или переименовать якорь (не R15-имя) — тогда страж просто ничего не делает.
- Земля: `Ground.LeaveGrace / SnapDistance` — микроперепады не переводят в Air.
- Перелаз: `Vault.AutoOnRun = false` — **с бега только по Space** (решение по качеству: в шутере укрытия не должны «перепрыгиваться» сами, как в RA). Из слайда — авто остаётся (`AutoInSlide`, слайд — явное действие), но только почти прямо (`AutoMinInputDot 0,9`), выше 2 studs, на скорости ≥ 18. `Vault.MinHeight` 1,1 → 1,5.
- Подъём: `Climb.MinHeight = 3` (ниже — обычный прыжок; тег Climbable — от 1,5), `RequireMoveInput` (Space на месте у укрытия = прыжок), авто-хват в воздухе только в своём прыжке (`AutoInAirNeedsJump`) и если верх выше ног ≥ 0,6 (`AirMinHeight`).
- Стена: `WallRun.RequireJump` (только в своём прыжке/от стены), `MinApproachDeg = 3` (скорость хоть немного в стену).
- Лучи паркура: препятствие уже 1,6 studs (столбик/декор с коллизией) не берётся (`Probe.MinFaceWidth`), теги Vaultable/Climbable — без проверки; NoParkour/NoVault/NoClimb — как раньше.
- Прыжок читается из ControlModule (`GetIsJumping`), `Humanoid.Jump` — только запасной путь.
- Отладка: переходы пишут причину и деталь (`setState(m, state, reason)`); лог `[MoveDbg]` включается атрибутом `workspace.BA_MoveDebug = true`. В Studio ввод можно подменить `workspace.BA_DebugMove` (Vector3) / `BA_DebugJump` (bool) — в опубликованной игре не читаются.
- Тест `ParkourMath`: +1 кейс (`climbMin`).

## Проверка (Play)
Ядро общее (игрок = боты), маршруты прогнаны тест-манекеном R15 с тем же `ParkourMotor` по фиксированным точкам:
| Карта | Маршрут | Результат |
|---|---|---|
| PlusYard | бег по полу 75 studs | 0 переходов, Y ±0,00 |
| PlusYard | вдоль стены W (впритирку, 52 studs) | 0 переходов (нет WallRun/Air) |
| PlusYard | бег в перила Rail3 / в «плюс» (Climbable, 3,5) | упёрся, 0 переходов; Space → Vault / Climb |
| PlusYard | прыжок у стены | WallRun (WallW_Body) → Run |
| Bay03 | бег по асфальту 75 studs, вдоль стены N 52 studs | 0 переходов |
| Bay03 | бег в джерси / ящик CRT_2 | упёрся, 0 переходов; Space → Vault / Climb |
Игрок: подпрыгивание на месте устранено (см. «Причина»). Ошибок в Output 0 (DataStore в Studio и `ContentId 203785492` — чужие, как раньше).
Не прогнан игрок по маршрутам: в Play сервер убивает игрока в первые ~1–3 с (на сервере hp = 0, рэгдолл, в нём StuckKnives; ботов к этому моменту уже несколько бросков) — похоже, спавн-защита не спасает от ботов. **Для lead → coder-systems/combat**, к движению не относится.

## Какие числа крутить (`src/shared/config/MovementConfig.luau`)
- `Ground.LeaveGrace` 0,12 с, `Ground.SnapDistance` 1,25 — терпимость к швам/ступенькам вниз.
- `Vault.AutoOnRun` (false) — включить авто-перелаз с бега; тогда пороги `AutoMinSpeed` 18, `AutoMinInputDot` 0,9, `AutoMinHeight` 2, `AutoMaxHeight` 3,6. `Vault.AutoInSlide` (true). `Vault.MinHeight` 1,5.
- `Climb.MinHeight` 3, `Climb.RequireMoveInput`, `Climb.AutoInAir` / `AutoInAirNeedsJump` / `AirMinHeight` 0,6.
- `WallRun.RequireJump`, `WallRun.MinApproachDeg` 3 (`MaxApproachDeg` 60, `MinHeight` 2,2).
- `Probe.MinFaceWidth` 1,6.

## Файлы
Новый: `src/client/camera/CameraModelGuard.luau`. Правки: `src/client/FeelBoot.client.luau`, `src/client/movement/MovementInput.luau`, `src/shared/config/MovementConfig.luau`, `src/shared/movement/{MotorCore,LocomotionState,ParkourProbe,ParkourMath,ParkourMotor,SlideState,TraverseState,WallRunState}.luau`, `tests/ParkourMath.test.luau`.
Не прогонялись: stylua/selene/luau-lsp/lune (нет в окружении); модули грузятся в Studio без ошибок. Ощущение — оценивает Daniil.
