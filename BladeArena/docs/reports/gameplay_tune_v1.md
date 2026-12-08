# gameplay_tune_v1 — размер аватаров, скорость, боты

Проверка: Play ~25 с, 0 ошибок скриптов (в консоли только старые TexturePack/DataStore Studio и `rbxassetid://203785492 type mismatch` — предмет аватара, не код). Place не сохранялся.

## 1. Единый размер аватаров
| Что | Было | Стало |
|---|---|---|
| Масштабы игрока | с сайта (любые) | Height/Width/Depth/Head = 1, BodyType = 0, Proportion = 0 (`AvatarConfig.Scales`) |
| Тело (торс/руки/ноги) | пакет аватара | 0 = стандартное R15 (`AvatarConfig.ResetBodyParts`); голова, лицо, цвета, одежда, аксессуары сохраняются |
| Загрузка игрока | `LoadCharacter()` | `AvatarNormalizer.loadCharacter` → `LoadCharacterWithHumanoidDescription` (кэш внешности 300 с) |
| Боты | BodyType 0.3, Proportion 1 (по умолчанию) | те же масштабы, что у игроков |
| Хитбокс сервера | `part.Size` (зависел от аватара) | `CombatConfig.StandardHitbox` по имени части (замер стандартного R15); аксессуары не участвуют (как и раньше) |
| Клиентский хитмаркер | луч ловил аксессуары (ложный хит по шляпе) | аксессуары пропускаются |

Замер в Play: игрок и боты — UpperTorso 2×1,6×1, HeightScale 1, BodyTypeScale 0. Вьюмодель рук и BodyAnimator от масштаба не зависят (строят руки сами / играют анимации по ригу) — ошибок нет; глазами пусть посмотрит Daniil.

## 2. Скорость (−13,5 %, соотношения сохранены)
| Параметр | Было | Стало |
|---|---|---|
| RunSpeed | 26 | 22,5 |
| GroundAccel / Decel | 260 / 210 | 225 / 182 (время разгона то же 0,1 с) |
| OverspeedDecel / Slack | 18 / 4 | 15,5 / 3,5 |
| AirAccel | 85 | 74 |
| BHop MinSpeed / Boost / MaxSpeed | 24 / 1,5 / 36 | 21 / 1,3 / 31 |
| Slide MinStart / EntryBoost / Max / Friction / End / JumpBoost | 14 / 12 / 44 / 20 / 18 / 5 | 12 / 10,5 / 38 / 17,5 / 15,5 / 4,3 (вход в слайд 38 → 33) |
| WallRun MinSpeed / SpeedDecay / JumpOut | 14 / 3 / 21 | 12 / 2,6 / 18 (вертикаль JumpUp/EntryLift не трогал — высоты паркура те же) |
| Vault ExitSpeedMin / AutoMinSpeed | 18 / 18 | 15,5 / 15,5 |
| Climb ExitSpeed | 12 | 10,5 |
| Камера SpeedFov Start / Full | 27 / 40 | 23,5 / 35 |
| Боты WalkSpeed | 24 | 21 |
| SpeedGuard | — | лимиты выводятся из MovementConfig автоматически: HorizontalMax √((44+5)²+21²)=53,3 → √((38+4,3)²+18²)=46,0 studs/s |

## 3. Боты слабее (одна сложность Normal + коэффициент Strength)
Пресеты Easy/Medium/Hard и `Difficulty` убраны (решение Daniil). `BotConfig.Normal` — все числа; `BotConfig.Strength = 1` — задел под ранги (делит ошибки/реакцию/паузы, умножает упреждение), без UI.

| Параметр | Было (Medium) | Стало (Normal) |
|---|---|---|
| ReactionTime ± Jitter | 0,55 ± 0,15 | 0,58 ± 0,12 (0,46–0,70 с) |
| AimErrorDeg → AimErrorMinDeg | 6 → 2,2 | 8 → 3,5 |
| FocusTime | 2,2 | 2,8 |
| MovingTargetErrorDeg | 2,5 | 2,8 |
| LeadFactor | 0,5 | 0,35 |
| LeadJitter (новое) | — | ±0,08 с ошибки упреждения |
| Серия | 1–3 броска с темпом обоймы 0,22 с | 1–2 броска, ShotGap 0,35 с (новое) |
| BurstPause | 0,85 | 1,1 |
| BehindDelay / FreshSpawnDelay | 0,45 / 0,8 | 0,5 / 0,9 |
| ForgetChance | 0,25 | 0,3 |
| HuntChance | 0,55 (общий) | 0,45 (в пресете) |
| ChaseNoise (новое) | — | потеряв цель, идёт к точке ±10 studs («не туда») |

Заодно: в `BotAim.luau` функция `direction` была склеена с копией `reactionDelay` (рабочая, но битая разметка) — переписана чисто.

### Замер: доля попаданий бота по бегущей (20 studs/s) цели, стандартный хитбокс
Реальный `BotAim.direction` + `segmentVsBox`, Studio Edit. f0 — первый бросок, f1 — после полного фокуса.

| Дистанция | 20 бросков new f0 / f1 | 20 бросков old f0 / f1 | n=500 new f0 / f1 | n=500 old f0 / f1 |
|---|---|---|---|---|
| 20 studs | 8 / 16 | 14 / 20 | 45 % / 78 % | 68 % / 99 % |
| 30 studs | 6 / 9 | 8 / 19 | 22 % / 52 % | 33 % / 82 % |
| 45 studs | 0 / 5 | 0 / 8 | 9 % / 26 % | 16 % / 48 % |

Оценка дуэли (модель: реакция игрока 0,45–0,75 с, его попадание 55/42/30 % на 15/25/40 studs): игрок выигрывает 46 / 64 / 82 % (было 23 / 46 / 66 %). Средняя ~60 % на типичных 20–35 studs. Вблизи (<15) бот всё ещё опасен — если Daniil скажет «сильно», крутить `AimErrorMinDeg` или `Strength` (0,85).

## Изменённые файлы
- `src/shared/config/AvatarConfig.luau` (новый), `src/server/match/AvatarNormalizer.luau` (новый)
- `src/server/match/PlayerSpawner.luau`, `src/server/match/bots/BotFactory.luau`
- `src/server/combat/HitboxHistory.luau`, `src/shared/config/CombatConfig.luau` (`StandardHitbox`)
- `src/client/combat/KnifeFlights.luau` (аксессуары в предсказании хита)
- `src/shared/config/MovementConfig.luau`, `src/shared/config/CameraConfig.luau`
- `src/shared/config/BotConfig.luau`, `src/server/match/bots/BotAim.luau`, `src/server/match/bots/BotBrain.luau`
- `docs/contracts.md` (BotConfig, раздел «Единый размер бойцов и хитбокс»)

## Урок
Новое поле конфига, которое читает код, добавлять в конфиг в том же шаге, что и код (иначе Rojo синкает код раньше и сервер падает — так и случилось со `StandardHitbox`, заглушку поставил gameplay-v2).
