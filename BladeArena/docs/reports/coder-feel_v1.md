# coder-feel v1 — паркур, камера 1-го лица, вьюмодель (19.11.2026)

Статус: код написан целиком (Luau strict), **в Studio не запускался** — по указанию lead Studio MCP не использовался (был открыт другой проект). Тайпчекер/selene/stylua/lune в этой сессии недоступны — тоже не прогонялись. Перед показом Daniil: `stylua src tests && selene src tests && lune run tests && rojo build`, затем Play ≤ 20 с (см. «Что проверить»).

## Что сделано
1. **Паркур (GDD §4.1, §14.3)** — общее ядро `shared/movement` (игрок на клиенте и боты на сервере одним кодом):
   - Бег: свой вектор горизонтальной скорости (разгон 150, торможение 170 studs/s²), импульс выше бега гаснет плавно (OverspeedDecel), упёрся в стену — лишний импульс обрезается.
   - Прыжок: coyote time 0,1 с, буфер 0,12 с; прыжок ведёт ядро (Jumping у Humanoid выключен).
   - **Слайд** (Ctrl/C/B/кнопка): +9 studs/s на входе (буст не чаще 1,1 с), трение, разгон под горку, руль 75°/с, конец по скорости/времени, слайд-прыжок сохраняет импульс (+2,5), нажатие в воздухе → слайд при приземлении. Низкий профиль — камера −1,7 studs (опускание HipHeight — флаг `Slide.HipDrop`, по умолчанию 0).
   - **Бег по стене**: из полёта, скорость ≥ 14, угол к стене ≤ 60°, высота над полом ≥ 2,2, ввод «вперёд» вдоль стены; 1,25 с, гравитация ×0,22, вход с подъёмом; прыжок — отталкивание (21 от стены + 25 вверх, взгляд доворачивает на 35%); та же стена — только после земли, до 3 стен за полёт.
   - **Перелаз (vault)**: препятствия 1,1–4,2 studs (с тегом 5,2) толщиной ≤ 4,5 — по Space или **сам на бегу/в слайде** (≤ 3,6, скорость ≥ 12): кривая через верх, выход с импульсом ≥ 18 (×1,05). Связки слайд→перелаз, перелаз→прыжок.
   - **Подъём (climb/mantle)**: уступы до 9,5 (с тегом 12) по Space с земли, в воздухе — сам при вводе вперёд (верх ≤ 6 над ногами). Проверка места (стоять 5 studs, путь корпуса сферой).
   - Поверхности — любые подходящие (лучи), теги `WallRunnable/Vaultable/Climbable` — приоритет, `NoWallRun/NoVault/NoClimb/NoParkour` — исключения.
   - Атрибуты персонажа `MoveState`, `Speed`, `WallSide`.
2. **Камера (§4.2)**: своя Scriptable-камера у глаз (высота меряется по позе спавна), FOV 80 (70–100), FOV-толчок от скорости (+7°) и в слайде (+5°)/на стене (+3°), крен 10° от стены, наклон 3,5° в слайде, лёгкий крен на стрейфе, просадка+кивок при приземлении (пружина), кик на бросок (`kick(strength, hand)`), тряска trauma², чувствительность отдельно мышь/тач/геймпад + множитель при прицеле, кривая и плавный разгон стика, обзор свайпом по свободной части экрана, aim assist боя подмешивается в углы, прицел M2 → FOV × 0,82. При смерти камера остаётся на месте (как в RA). Reduce Motion (SettingsManager) ослабляет эффекты.
3. **Вьюмодель (§4.3)**: риг-заглушка (рукав + манжета + кисть, нож в каждой руке — модель ножа из `KnifeModel` боя), рендер «поверх мира» = модель уменьшена ×0,3 и висит у самых глаз + **компенсация FOV** (руки выглядят как при FOV 74 при любом FOV камеры) + отвод рук назад/вниз у стены (луч вперёд). Bob от скорости, дыхание, sway от угловой скорости взгляда, отставание от скорости, толчки прыжка/приземления, позы слайда/стены/прицела. Цвета: кисти = цвет рук аватара, рукава = цвет торса (BodyColors, обновляется при смене). API `play/stop/isPlaying` по именам; настоящие Animation из `Assets.Anims.Viewmodel` подхватываются сами. **Процедурный бросок «кунай Jett»**: замах 36 мс → хлёст кисти 40 мс → нож исчезает, новый появляется к концу 0,2 с; руки чередуются по `CombatClient.Thrown(hand)`. Также процедурные reload (под `CombatConfig.ReloadTime`), equip (при спавне), inspect (F/D-Pad↑, вращение ножа), vault, climb. Точка вылета своего ножа — кончик ножа в руке (`setHandPointProvider`).
4. **Ввод (§4.4)**: WASD/стик/сенсорный стик — стандартный ControlModule; Space/A — прыжок/стена/перелаз/подъём; Ctrl/C/B — слайд; F/D-Pad↑ — осмотр. Телефон: только логика + API (`setJump`, `setSlide`, `setMoveOverride`, `setInputEnabled`), визуал — ui.
5. **Боты**: ядро работает с любой моделью с Humanoid на сервере. Готов адаптер `server/movement/BotParkour` (хук для навигатора coder-systems + `drive` для ИИ).

## Файлы (все новые, чужие не трогал)
- `src/shared/config/MovementConfig.luau`, `src/shared/config/CameraConfig.luau`
- `src/shared/movement/`: `ParkourMotor` (класс, ≈300 строк), `MotorCore` (общая запись состояния + помощники), `LocomotionState` (бег/полёт/переходы), `SlideState`, `WallRunState`, `TraverseState` (vault/climb), `ParkourProbe` (лучи и теги), `ParkourMath` (чистая математика), `ParkourTypes`
- `src/client/movement/`: `MovementController`, `MovementInput`
- `src/client/camera/`: `FirstPersonCamera`, `CameraEffects`, `LookInput`, `Spring`
- `src/client/viewmodel/`: `Viewmodel`, `ViewmodelRig`, `ViewmodelAnimator`, `ProceduralAnims`, `ViewmodelMotion`, `ViewmodelKnives`
- `src/client/FeelBoot.client.luau` — отдельный LocalScript-запуск (общий `init.client.luau` не правил)
- `src/server/movement/BotParkour.luau`
- `tests/ParkourMath.test.luau` (+1 строка регистрации в `tests/init.luau`)
- `docs/contracts.md` — раздел «Движение / камера / вьюмодель» в «Интерфейсы»

## API — см. `docs/contracts.md` → «Движение / камера / вьюмодель». Кратко
- Ядро: `ParkourMotor.new(character)`, `motor:step(dt, {move, look, jump, slide})`, сигналы `StateChanged/Jumped/Landed`.
- Клиент: `MovementController` (сигналы + `setJump/setSlide/setMoveOverride/setInputEnabled`), `FirstPersonCamera` (`kick`, `addTrauma`, `setFov`, `setSensitivity`, `setMouseLocked`, `Updated`), `Viewmodel` (`play/stop/isPlaying`, `getKnifePoint`, `setVisible`).
- Боты: `BotParkour.traversalHook`, `BotParkour.drive(bot, inputFn, maxTime, onDone?)`.

## Что тюнить (только по ощущениям Daniil)
- Скорость и вес: `MovementConfig.RunSpeed` (22), `GroundAccel/Decel`, `AirAccel`, `JumpHeight` (7,5).
- Слайд: `Slide.EntryBoost`, `Friction`, `MaxDuration`, `SteerRateDeg`, `CancelOnRelease`.
- Стена: `WallRun.Duration`, `GravityScale`, `MinSpeed`, `MaxApproachDeg`, `JumpOut/JumpUp`, `RequireForwardInput`.
- Перелаз/подъём: `Vault.Auto`, `AutoMaxHeight`, `Duration`, `Climb.MaxHeight`, `Climb.Duration`, `Climb.AutoInAir`.
- Камера: `CameraConfig.Fov`, `SpeedFov`, `SlideFovAdd`, `WallRunRollDeg`, `SlideDrop`, `Land.*`, `Kick.*`, `Shake.*`, `MouseDegPerPixel`, `Gamepad.*`.
- Руки: `Viewmodel.Scale`, `OwnFov`, `Offset` (раскладка), `Bob*`, `Sway*`, позы, `ThrowDuration`; форма броска — ключи в `ProceduralAnims.luau` (`THROW_*`).

## Что не проверено / риски
- **Ничего не запускалось** (Studio занят другим проектом, тулчейн недоступен). Возможны опечатки типов strict, которые покажет luau-lsp/selene.
- Поведение Humanoid при ручном управлении (Jumping выключен, свой прыжок через скорость + `ChangeState(Freefall)`, перелаз/подъём в состоянии Physics с ведением CFrame) — стандартный приём, но ощущение и «залипания» на краях проверить игрой.
- `MoveState/Speed/WallSide` игрока ставятся на клиенте → сервер (анти-чит, 3-е лицо у других) их **не видит**. Нужно: Zap-ивент C→S `MoveState { state: u8 }` (надёжный, по смене) + серверная проверка и `SetAttribute` на персонаже — запрос lead → coder-systems (владелец net.zap). Анти-чит скорости на сервере не сделан (вне задачи; учитывать импульс до ~44 studs/s в слайде).
- На телефоне до кнопок ui **нет прыжка**: стандартная кнопка Roblox скрывается, когда Jumping выключен. Сенсорный стик Roblox работает.
- Низкий профиль слайда — только камера; хитбокс в слайде меняет анимация 3-го лица (animator) или флаг `Slide.HipDrop`.
- Рукава красятся цветом торса из BodyColors: текстуру рубашки прочитать нельзя (ограничение Roblox на чужие ассеты), у аватаров с рубашкой рукав будет цветом кожи торса, если торс не покрашен.
- «Поверх мира» сделано уменьшенной моделью у глаз, а не отдельным слоем (в Roblox его нет); при упоре лицом в стену руки отводятся, но вплотную к углам возможен лёгкий клип — проверить.
- Боты: `BotParkour.traversalHook` не подключён — подключает coder-systems (`BotNavigator.setTraversalHook(BotParkour.traversalHook)`); путь Pathfinding строится только по проходимым маршрутам, поэтому подъёмы на высокие уступы и бег по стене у ботов — через `drive` из ИИ (BotBrain).
- RA-разбор не дал чисел мувмента (`docs/references/ra/README.md` §3: «не видно»), все числа — стартовые по ощущению жанра, сверить с видео RA.

## Что проверить в Studio (tester / lead, ≤ 20 с)
1. Play: в Output нет ошибок `[Movement]`/`[Viewmodel]`, есть `[INFO][Feel] movement / camera / viewmodel started`.
2. Камера от 1-го лица, курсор захвачен, руки с ножами видны, при спавне — анимация equip.
3. ЛКМ — руки чередуют щелчок кистью, камера даёт кик.
4. Space у стенки высотой ~3 — перелаз; C на бегу — слайд с толчком FOV.
