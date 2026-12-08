# coder-combat v1 — ядро боя метательными ножами
19.11.2026 · coder-combat. Основа: GDD §1, §3, §4.4, §9, §14; контракт — `docs/contracts.md` → «Интерфейсы → Бой».

## Статус
Код написан полностью (Luau strict, стиль шаблона). **Не запускался**: Studio занят другим проектом (Snowboard) — проверка в Studio пропущена по указанию lead; `zap`, `stylua`, `selene`, `lune` в окружении агента нет. Без генерации Zap игра не загрузится (см. «Что сделать lead»).

## Что сделать lead (обязательно перед первым Play)
1. `zap net.zap` — перегенерировать `src/server/net/NetServer.luau` и `src/client/net/NetClient.luau` (раздел `-- combat` добавлен в конец `net.zap`). Сгенерированные файлы руками не правил.
2. `stylua src tests && selene src tests && lune run tests` — форматирование (файлы написаны табами, как остальной src), линт, тесты `KnifeMagazine`, `TimeHistory`.
3. Play ≤ 20 с: в Output должно быть `[INFO][Combat] server started`, 0 ошибок; ЛКМ — нож летит и втыкается в стену.

## Что сделано
- **Бросок:** 8 ножей, темп 0,22 с, руки чередуются (Right/Left отдаются сигналом). Удержание ЛКМ/R2 = броски в темпе, буфер ввода 0,12 с. Разброс по `MoveState` (0 стоя), M2/L2 — прицел (меньше разброс, атрибут `Aiming` для FOV камеры).
- **Перезарядка как в RA:** R / X / кнопка и авто при 0, 1,5 с, не прерывается, броски заблокированы.
- **Снаряд:** 900 studs/s, гравитация 12 studs/s², дальность 650. Свой нож — мгновенно (предсказание), визуально вылетает из руки и за 18 studs сходится к лучу прицела; чужие — по `KnifeThrown`. Вращение (Roll/Tumble/None), след между TrailA/TrailB (шаблон `Assets.Vfx.KnifeTrail`, иначе заглушка). Пул моделей (прогрев 16).
- **Модель ножа:** `Assets.Knives.<Id>` с Grip/Tip/TrailA/TrailB; пока нет — заглушка из кода (рукоять + лезвие). Замена — без правки кода.
- **Сервер авторитетен:** темп (допуск 0,7 на джиттер), обойма, перезарядка, конечность векторов, origin ≤ 5 studs от головы (+ поправка на скорость × задержку) и луч голова→origin без стен, дальность. Лаг-компенсация: история CFrame всех частей тела каждого бойца 1 с / 60 Гц (кольцевой буфер без аллокаций), перемотка = задержка + 0,1 с интерполяции, максимум 0,4 с; нож «догоняется» на задержку сразу и дальше симулируется подшагами 1/60 с против мира (Raycast) и хитбоксов (луч vs OBB, +0,25 studs запас).
- **Попадание = убийство:** серверный рэгдолл (Motor6D → BallSocket, физика на сервере, импульс по направлению ножа), нож торчит в теле (welded, до 6), `Kills/Deaths/Streak`, `KnifeImpact` + `KnifeKill` всем. Защищённых (`Invulnerable` / ForceField) нож не убивает; бросок снимает `Invulnerable`.
- **Втыкание:** по нормали (смесь с направлением полёта 0,55), дрожание с затуханием, жизнь 8 с, плавное исчезновение, лимит 48 (старые первыми). Материал — атрибут `KnifeStick` части или Enum.Material.
- **Телефон/геймпад:** aim assist (притяжение — дельта для камеры + magnetism броска ≤ 1,5°), авто-бросок при прицеле на враге 0,08 с (телефон вкл., геймпад выкл.) — флаги в `CombatConfig.AimAssist/AutoThrow`.
- **Боты:** `CombatServer.Throw(actor, origin, direction)`, `Reload`, `canThrow`, `getKnives`; модели в `workspace.Participants` регистрируются сами.

## Файлы
- `src/shared/config/CombatConfig.luau` — все числа.
- `src/shared/combat/`: `KnifeMagazine` (pure, тест), `TimeHistory` (pure, тест), `KnifeBallistics`, `KnifeModel`, `Participants`, `CombatTypes`.
- `src/server/combat/`: `CombatServer` (API, сигналы), `ActorRegistry`, `HitboxHistory`, `ProjectileSim`, `KillResolver`, `Ragdoll`, `BodyKnives`, `CombatStats`, `CombatNet`.
- `src/client/combat/`: `CombatClient` (API, сигналы), `CombatInput`, `ThrowAim`, `AimAssist`, `KnifeFlights`, `StuckKnives`, `KnifePool`, `CombatNetClient`.
- `net.zap` (раздел `-- combat`), `tests/KnifeMagazine.test.luau`, `tests/TimeHistory.test.luau`, регистрация в `tests/init.luau`.
- Подключение: по 2 строки в `src/server/init.server.luau` и `src/client/init.client.luau`.

## Что не проверено
- Ни одного запуска: загрузка без ошибок, строгая типизация (luau-lsp), stylua/selene, тесты Lune.
- Рэгдолл игроков (передача network ownership серверу), поведение при замене частей тела внешностью (история пересобирается по ChildAdded/Removed).
- Ощущение (темп, скорость, дрожание, aim assist) — оценивает Daniil.
- 2 игрока: чужие ножи, kill-feed, торчащий нож в теле у других.

## Стыки с другими агентами
- **coder-feel:** камера читает `Player:GetAttribute("Aiming")` и `CombatConfig.AimFovScale`; прибавляет `CombatClient.getAimAssistDelta(cf, dt)` к yaw/pitch (без этого притяжение на телефоне не работает, magnetism и авто-бросок работают); вьюмодель — `CombatClient.setHandPointProvider`; ставит `MoveState`. Сейчас бросок идёт из камеры, если она ≤ 2,5 studs от головы, иначе из головы в точку прицела (для дефолтной камеры).
- **ui:** мобильные кнопки броска/прицела/перезарядки → `setTriggerHeld/setAiming/reload`; HUD ножей — `AmmoChanged`; хитмаркер — `Hit(mine)`; kill-feed — `Kill`.
- **coder-systems:** респаун и удаление тел, `Invulnerable` на спавне, `resetStats` в начале матча, боты в `workspace.Participants`.
- **vfx/sound:** `Thrown`, `RemoteThrown`, `Hit`, `Kill`, `Stuck(material)`, `ReloadStart/End`; след — `Assets.Vfx.KnifeTrail`.

## Вопросы Daniil / lead
1. Удержание кнопки = непрерывные броски в темпе (`HoldToThrow = true`) или как в RA — один клик = один бросок? Сверить с RA.
2. Нож в спавн-защищённого: сейчас гаснет на нём без убийства (`material = "Shield"`). Так или пролетать насквозь?
3. Вращение: «Roll» (вокруг оси, как кунай Jett) по умолчанию; есть «Tumble» (кувырком). Выбрать по ощущениям.
4. Хитмаркер: по подтверждению сервера (`Hit`, +RTT) или мгновенно по `HitPredicted` (может изредка соврать)?
5. Воткнутые ножи — визуал на клиентах (лимит 48 на клиента), на сервере их нет. Если нужно, чтобы ножи в стенах были «общими объектами» — скажите.
