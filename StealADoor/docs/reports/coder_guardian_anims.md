# coder: анимации хранителя — темп бега и отклик по маркерам
17.11.2026 · coder · только код (Studio не трогал, Play не запускал). luau-lsp (strict): 0 ошибок по всему `src`.

## Что сделано
1. **Run-темп** (`src/server/Run/Guardian.luau`): `AdjustSpeed(WalkSpeed / RunAnimSpeed)` при старте Run и на `GetPropertyChangedSignal("WalkSpeed")`. Константа `WorldConfig.Guardian.RunAnimSpeed = 40`.
2. **Проверено:** Sleep/Idle/Wake/Run/Hit играет сервер через `Animator` (AnimationController или Humanoid), Cutscene — клиент через Animator модели. Было: `Fx.GuardianWake`, `Fx.Caught`, рык и Growl — в начале состояния, шаги — по таймеру/скорости. **Перевешено на маркеры.**
3. **Hit синхронизирован с сервером:** рэгдолл, отброс и пакет `Caught` (UI «CAUGHT!», звук Caught, CaughtCrack) теперь на маркере `Impact` (0.30 с), до него хранитель тянется к игроку (`Lunge`), чтобы лапа попала. Лутбокс возвращается сразу (логика без задержки). Страховка `HitImpactMax = 0.45`.
4. **Новый клиентский модуль** `src/client/Run/GuardianMarkers.luau` + сигналы `Run.GuardianRoar / GuardianImpact / GuardianStep`. Wake: Roar → Fx.GuardianWake + рёв; Impact(Slam) → пыль/тряска + топот. Hit: Impact → Fx.Caught + Growl. Run: Step → Fx.GuardianStep + звук шага. Cutscene: те же Roar/Impact.
5. **Чужие файлы — точечно:** `Audio/Events.luau` (рёв/Growl/шаги на новые сигналы), `Audio/Guardian3D.luau` (+`Step`, таймер шагов молчит при `AnimSteps`), `Vfx/Main.client.luau` (таймер шагов молчит при `AnimSteps`), `Run/Cutscene.luau` (Hook маркеров). Контракт — `docs/contracts.md` «coder guardian-anims».

## Риски / решения для Daniil и lead
- **Решение Daniil:** удар теперь прилетает через 0.3 с после касания (замах), хранитель в это время тянется к игроку. Если ощущается «запоздало» — вернуть мгновенный рэгдолл (передать `nil` в `Guardian:Hit`) или укоротить замах в клипе.
- `Fx.GuardianWake` внутри ждёт ещё 0.25 с (vfx) → визуал рёва ≈ 0.67 с, почти на ударе лап 0.72. Для vfx: убрать внутреннюю задержку, раз вызов уже на маркере Roar.
- Не проверено в Play: приходят ли маркеры реплицированных серверных треков на клиенте. Если нет — отклик всё равно сработает по страховкам (Wake 0.6 с, Hit 0.45 с), шаги — по старым таймерам (AnimSteps не встанет).
- Не смог удалить `tools/_tmp/src.tgz` (временный архив для luau-lsp; удаление в папке запрещено) — удалить вручную.
