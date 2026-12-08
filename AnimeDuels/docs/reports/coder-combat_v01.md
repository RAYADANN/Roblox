# coder-combat — v0.1 (18.11.2026)

## Что сделано
**Shared (`src/shared/combat/`)**
- `CombatConfig.luau` — все числа GDD §4.1/§4.3/§4.3-bis: клинок (удар 7 studs, конус 70°, откат 0,6 с, заряд 0,35 с, тап < 0,2 с, бросок 140 studs/s, гравитация 12, радиус 0,8, возврат 1,6 с), пистолет (откат 2 с, хитбокс +0,6 stud, дальность 300), Deflect (окно 0,22 с, ±75°, разброс 2°, лаг ≤ 0,12 с, хит-стоп 0,1, slow-mo 0,25), смена 0,15 с, ощущение (хит-стоп 0,06, kill-cam 1,5 с, тряска), камера (плечо 1,75/0,6, FOV 70, флаг `useFirstPerson`), аим-ассист (конус 6°, замедление ×0,45), стандартные R15-анимации (временно).
- `TechniqueConfig.luau` — `[id] = {...}`: ShadowStep (6 с, 0 гемов, 14 studs), InkVeil (8 с, 2500, ослепление 2,5 с), WindLeap (7 с, 1250, ×2,5 высоты, медленное падение 1 с). Порядок/стартовая — `CombatConfig.TechniqueOrder/DefaultTechnique`.
- `CombatLogic.luau` (pure): `isDeflect`, `rayHit` (капсула + прощение), `segmentDistance`, `bodyCapsule`, `throwStep`/`throwVelocity`, `slashHits`, `spread`, `ricochet`, `ready`/`cooldownFraction`, `isThrowHold`/`chargeReady`, `jumpVelocity`.
- `EventData.luau` — кодек `CombatEvent.data` ("k=v;k=v"). coder-systems уже им пользуется.
- `Ragdoll.luau` — `prepare(hum)` / `apply(character, impulse)` на сервере (идемпотентно). Боты используют; игрокам — по желанию CombatServer.
- Тест: `tests/CombatLogic.test.luau` — 13/13 зелёные (Lune 0.8.9), добавлен в `tests/init.luau`.

**Клиент (`src/client/combat/`, `src/client/input/`)**
- `CombatController.start()` — подключён в `src/client/init.client.luau`.
- `ShoulderCamera` — из-за плеча (CameraOffset + LockCenter, тело поворачивается за камерой), FPV флагом, тряска «травмой» (шум, затухание, ослаблена при reduceMotion), отдача, хит-стоп-заморозка, всплеск FOV, kill-cam 1,5 с на убийцу. Тряска не копится (снимается до камеры Roblox).
- `WeaponActions` — пистолет (выстрел → предсказание: Fx.Muzzle/Tracer/Impact, тряска, отдача, вибрация), клинок (тап = удар + окно отбивания; зажать ≥ 0,35 с → бросок; недозаряд = удар), смена 0,15 с, техники. Отправка `CombatInput`/`TechniqueInput`, каждое действие запоминается по `seq` для отката.
- `CombatEvents` — `Rejected` → откат + «NOT REGISTERED»; чужие Shot/Slash/ThrowStart/ThrowHit/ThrowReturn → Fx и визуал; `Kill` → хит-маркер, «ELIMINATED», хит-стоп 0,06; смерть → тряска + kill-cam; `Deflect` → хит-стоп 0,1, зум FOV 0,25, «DEFLECT!»; `Clash` → «CLASH!»; `Technique` InkVeil Hit по мне → затемнение 2,5 с. Боты — через `actorModel/targetModel`.
- `Techniques` — ShadowStep (рывок с рейкастом, не сквозь стены), WindLeap (импульс + VectorForce медленного падения), InkVeil (только каст, решает сервер).
- `WeaponVisuals` — оружие в правой руке у всех (игроки + `workspace.Bots`), скин из атрибутов `BladeSkin/GunSkin`, иначе `BladeBase/GunBase`; поза держания (R15 toolnone).
- `ThrowVisual` — полёт клинка по той же `throwStep`, вращение, втыкается в стену, `Fx.ThrowTrail`.
- `AimAssist` — только телефон/геймпад, замедление у цели, без автонаводки.
- `CombatFeedback` — временный HUD: точка-прицел, хит-маркер, надписи, затемнение; звуки `combat_*`; хит-стоп анимаций.
- `input/InputRouter` — ПК: ЛКМ (текущее оружие), 1 клинок, 2 пистолет, Q смена, E техника, Space прыжок, Ctrl присед. Геймпад: RT выстрел, RB клинок, Y смена, LB техника, A прыжок, B присед.
- `input/MobileButtons` — изолированный компонент: SHOOT (большая), BLADE (тап/зажатие, обводка заряда), TECH (кольцо 24 точки + секунды), JUMP, SWAP; design px + один UIScale; стандартная кнопка прыжка Roblox скрыта.

**Боты (`src/server/bots/`)**
- `Bots.spawn(match, team, difficulty) -> Model` (difficulty 1/2/3 или "Easy"/"Normal"/"Hard"), `despawn(model)`, `despawnMatch`, `handle(model)`. Совместимо с `match/BotBridge` и `Match` coder-systems.
- `BotBrain` — видит только по лучу (дальность по сложности), «слышит» в 30 studs, реакция, ошибка прицела, 4–8 решений/с, ходит по `BotNodes`, стреляет/бьёт/бросает/«отбивает»/Shadow Step через `CombatServer.handleBot` (pcall, предупреждение один раз, если модуля нет). В отсчёте (WalkSpeed 0) не действует.
- `BotConfig` — Easy/Normal/Hard. `BotAnim` — стойка/ходьба/поза на сервере.

**Studio:** `ReplicatedStorage.Assets.Weapons.Blades.BladeBase` и `...Guns.GunBase` — серые заглушки с точками `Grip`, `BladeTip`, `TrailA`, `TrailB` / `Grip`, `Muzzle` (вперёд — −Z от Grip), атрибут `Stub`. **Place не сохранён — заглушки пропадут, если Daniil не нажмёт Ctrl+S.**

**Fx:** `src/shared/vfx/Fx.luau` не было — создал ПУСТЫЕ заглушки по contracts §5. Дальше его забирает vfx.

## Проверка
- Play ×2 (≤ 20 с): `CombatController started`, оружие в руке, CameraOffset применён; выстрел/смена/удар/бросок/техника вызваны вручную — без ошибок; бот спавнится (19 частей) и удаляется.
- Rojo синхронизирует (длины Source совпадают).
- Чужие ошибки в консоли: `server/core/EconomyManager:12` (синтаксис) и `client/ui/components/ResourceChip` (нет `theme`) — не мои, ломают boot сервера/UI.
- `lune run tests` целиком падает на старых тестах starter (`RebirthLogic` и др.: `script.Parent` в Lune). Мой тест гонял отдельным раннером. StyLua и luau-lsp в VM нет — strict-типы не проверены анализатором.

## Не успел / ограничения
- Звуков нет: `combat_*` id не в SoundDatabase (стартовые `vfx_*` id не грузятся в Studio — «Asset type does not match»).
- Хит-стоп — заморозка камеры + анимаций (настоящую паузу времени в Roblox не сделать); slow-mo отбивания — имитация зумом FOV.
- Присед (Ctrl/B) — просто медленный шаг ×0,55, без смены позы/хитбокса.
- Анимаций своих нет (стандартные R15), рэгдолл игроков — на стороне CombatServer.
- Мобильная раскладка не настраивается (в v0.1 так и задумано).

## Вопросы для Daniil
1. Клинок: отпустил раньше полного заряда (0,2–0,35 с) — сейчас это **удар**. Или отменять бросок?
2. Удар клинком срабатывает на **отпускание** (иначе нельзя отличить тап от зажатия) — для отбивания это +~0,1 с задержки. Ок, или удар на нажатие, а бросок — отдельным зажатием после удара?
3. На телефоне/геймпаде SHOOT при клинке в руке сам меняет оружие и стреляет через 0,15 с. Ок?
4. ПК: 1 = клинок, 2 = пистолет. Не наоборот?

## Что жду от других
- **coder-systems:** ставить атрибут персонажа `Weapon` ("Blade"/"Gun") на Swap — иначе другие видят смену только при выстреле/ударе. ThrowStart: `to = origin + dir` (так и есть, спасибо). Рэгдолл игроков: `Ragdoll.prepare/apply` из `shared/combat`. Починить `EconomyManager:12`.
- **vfx:** реализовать `Fx.*`; нужен вызов для заряда броска (в API нет) — клиент готов звать.
- **ui:** финальный HUD (прицел, хит-маркер, надписи) и кнопки вместо `CombatFeedback`/`MobileButtons`; API: `MobileButtons.setCooldown/setCharge/setWeapon`, `WeaponActions.chargeFraction/techniqueCooldown/gunCooldown`, `CombatController.setHudEnabled/setFirstPerson`. Починить `ResourceChip` (`theme`).
- **sound:** id `combat_shot, combat_slash, combat_throw, combat_charge, combat_hit, combat_kill, combat_deflect, combat_clash, combat_swap, combat_technique, combat_rejected, combat_reload`.
- **3d:** модели клинка/пистолета: forward = −Z от `Grip`.
