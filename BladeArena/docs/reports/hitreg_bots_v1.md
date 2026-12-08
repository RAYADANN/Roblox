# Hit-reg + боты слабее + логи — coder-hitreg, 30.11

## 1. «Показал попадание, а враг не умер» — причины и решение

Найденные причины рассинхрона (клиент рисовал хитмаркер/число/звук/кровь по своему лучу `HitPredicted`, сервер отказывал):

| # | Причина | Как проявлялось | Что сделано |
|---|---------|-----------------|-------------|
| 1 | **Бросок на бегу отклонялся `origin`** (CombatServer.validOrigin): своя голова на сервере отстаёт на буфер репликации физики (≈0,1–0,3 с сверх пинга), допуск 5 studs + скорость×пинг этого не учитывал | В Studio 2 из 2 бросков на бегу (22 st/s) — `THROW REJECTED — origin`; клиент уже показал попадание, нож исчезал | допуск `+ скорость × (пинг + OriginReplicationLag 0,3 с) × 1,2`; проверка «не сквозь стену» осталась. После фикса — 3/3 на бегу убиты |
| 2 | **Лаг-компенсация слишком строгая**: одна оценка задержки интерполяции `InterpDelay 0,1 с`, а реальная плавает | край хитбокса по бегущему боту: клиент видел попадание, сервер — промах | окно `CombatConfig.LagCompSlack` (−100…+50 мс, 2 сэмпла), только броски игроков. В тесте окно «спасло» реальное попадание (бег 23 st/s, 65 studs, −100 мс) |
| 3 | **Разная геометрия хитбокса**: клиент бил лучом по реальным мешам (кунаи в руках 3-го лица, торчащие ножи, крупные аватары игроков), сервер — по стандартному R15-боксу | ложные хитмаркеры по краю модели | клиент предсказывает по тому же `StandardHitbox + HitboxPadding`, что сервер |
| 4 | **Щит** (Invulnerable после спавна, ForceField, лобби, фаза не Playing) | клиент рисовал попадание, сервер гасил нож («Shield») | (а) ниже — хитмаркера больше нет |

**(а) Отклик только по серверу.** Хитмаркер (ArenaBridge), числа урона (DamageNumbers), звук `blade_hit`/`blade_hit_confirm` (CombatAudio, id не менялись), кровь/импакт (CombatFx) — только по `Hit(mine)` / `KnifeKill`. `HitPredicted` стал нейтральным: нож просто гаснет в теле. Если сервер всё же промахнулся — нож втыкается туда, где его остановил мир сервера (честная картинка). В игре задержка отклика = пинг (обычно 50–120 мс); в Studio незаметна.

**Dev-лог причин** (только Studio): `workspace:SetAttribute("BA_HitRegLog", true)` на сервере →
`[HitReg][server]` THROW REJECTED / origin далеко X > Y / origin за стеной / SHIELD (атрибуты) / MISS + причина (БЛОК МИРОМ, ЛАГ-КОМП, ХИТБОКС мимо < 1,5 studs, уже мёртв) / «окно лаг-компенсации спасло»; `[HitReg][client]` predicted X → server SHIELD / MISS→world / REJECTED / NO RESULT. Лимит 200 строк.
Studio-хук для проверок: `LocalPlayer.BA_ThrowTest:Invoke(worldPoint)`.

**Проверка в Play** (Depot, 7 ботов, бросок от головы):
- стоя, в центр торса, 25–87 studs: 6/6 убиты;
- край хитбокса (смещение 0,8–1,3 studs вбок), боты бегут 16–21 st/s, 65–89 studs: 9/9 убиты, расхождений клиент/сервер 0;
- на бегу (свой 22 st/s): до фикса 0/2 (оба `origin`), после — 3/3;
- «через край укрытия» (виден только верх): ситуация в тестовом окне не выпала — проверить Daniil’у в игре (лог `BA_HitRegLog` покажет, если сервер блокирует миром).
Ошибок от изменённого кода в Output нет.

## 2. Боты слабее (BotConfig.Normal)

| параметр | было | стало |
|---|---|---|
| ReactionTime | 0,58 | 0,68 |
| ReactionJitter | 0,12 | 0,15 |
| AimErrorDeg | 8 | 10 |
| AimErrorMinDeg | 3,5 | 5 |
| FocusTime | 2,8 | 3,2 |
| MovingTargetErrorDeg | 2,8 | 3,5 |
| LeadFactor | 0,35 | 0,30 |
| LeadJitter | 0,08 | 0,10 |
| BurstPause | 1,1 | 1,25 |

Оценка Монте-Карло (хитбокс тела 2×5,3 + запас, нож 900 st/s): доля попаданий бота ≈ **−38 %** в среднем (20 studs −26…−30 %, 35–70 studs −40 %); плюс бросков в минуту меньше (реакция +17 %, пауза серий +14 %).
Ranked: `RankedConfig.BotStrength` — множители к Normal (все 1,0), поэтому снизились пропорционально автоматически. Замечание: боты пока не читают `workspace.RankedBotStrength` (BotConfig.preset берёт только `BotConfig.Strength`) — когда Daniil задаст коэффициенты ≠ 1, нужно подключить.

## 3. Логи

- `Logger.applyDevFlag`: в Studio по умолчанию уровень **info**, debug — только при `workspace.BA_DevLogs = true` (переключается на лету); вне Studio — warn.
- `[CombatFx] impact …` и `[CombatFx] …` (dbg) — только при dev-флаге; `[INFO][CombatAudio] stick …` → debug; `[DEBUG][CombatAudio] 2D/3D …` (на каждый звук) и `[DEBUG][Combat] throw rejected` теперь скрыты без флага.
- В бою в Output остались только редкие строки (спавн/смерть игрока, уровень).

## Файлы
- новый: `src/shared/combat/HitRegLog.luau`
- клиент: `combat/KnifeFlights.luau`, `combat/CombatClient.luau` (хук BA_ThrowTest, только Studio), `ui/arena/ArenaBridge.luau`, `ui/ra/hud/DamageNumbers.luau`, `vfx/CombatFx.luau`, `audio/CombatAudio.luau`, `init.client.luau`
- сервер: `combat/CombatServer.luau`, `combat/ProjectileSim.luau`, `combat/KillResolver.luau`, `combat/CombatNet.luau`, `init.server.luau`
- shared: `util/Logger.luau`, `config/CombatConfig.luau` (LagCompSlack, OriginReplicationLag), `config/BotConfig.luau`
- net.zap не менялся. Копии до правок — `tools/coder_hitreg/_old_*`. Контракты — `docs/contracts.md` (HitPredicted нейтральный, Hit-reg v1). Place НЕ сохранён.
