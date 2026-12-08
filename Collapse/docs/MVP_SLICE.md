# MVP Slice — Collapse

## В первом релизе

1. Зоны-биомы (Meadow / Frost / Canyon / Inferno / Void) + 3 nest/зону + soft RecommendedSpeedPower
2. Collapse chase + warn: Highlight на Env, SelectionBox на Floor/Walls; `CollapseSpeed` from power
2b. Steal → nest пустой до shared Zones refresh (5 мин, HUD таймер справа внизу); на refresh — teleport на Respawn + ZoneLock 3с → nests refill; safe zone → яйцо в Backpack Tool; смерть с яйцом (Baseplate) → респавн в том же nest; остальные яйца падают с collapse
3. Client FX (shake, dust, audio) через Zap
4. Brainrots: 2/зону, wander, alert `!`, flee to Respawn, fall without floor
5. Speed Power → WalkSpeed (treadmill); deeper zones recommend higher power, steal always allowed

## Вне MVP → BACKLOG

- ProfileStore / прогресс / монеты
- React HUD
- Zap StealEgg как client intent (сейчас steal через ProximityPrompt на сервере)
- Полный VFX engine из starter
