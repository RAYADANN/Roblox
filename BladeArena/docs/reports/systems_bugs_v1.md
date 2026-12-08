# systems_bugs_v1 (проверка)
Код (по состоянию репо): BotConfig (WalkSpeed, теперь 24), PlayerSpawner (защита `MatchConfig.PlayerInvulnerableTime`, лог `spawn … protected Xs`, `died after X.Xs alive`), SpawnLogic/BotBrain/BotAim/BotPerception — не менялись мной; UI: KeyHints использует `Atoms.KeyCap` с `cap = hint.key/pad`, текст берётся из prop cap, а не «Label».
Проверка Play ≤ 20 с:
- Output: 0 ошибок от нашего кода (только DataStore/ProfileStore/Analytics Studio-штатные).
- Есть `[Match] spawn MuraMitchiRAYA at 76, 3, -12, protected 2.5s`.
- Игрок жив > 11 с (hp=100), строки `died after` нет.
- KeyHints: C / RMB / R / F (h1..h4), «Label» как текст нет.
- Эффект на ноже в руке: 39 экземпляров fx во Workspace.CurrentCamera.Viewmodel.
Не проверялось: поведение ботов по скорости 24 в бою (только значение конфига).
