# Coder: silent booster touch (02.11.2026)

Source: contracts §34b last line (lead): a booster touch that adds 0 speed plays NO boost effect and gives NO combo points.
Checks: `lune run tests` **121/121** (+1 new); stylua + selene on changed files 0 errors / 0 warnings; `rojo build` OK.
No Play run (code-only task). No commits.

## Paths found
- Only one path plays booster feedback / gives booster combo: `src/client/flight/ObstacleReactor.luau`, branch `tag == "Booster"`.
- Server: no booster handling (grep `Booster`/`boostDelta` in `src/server` = none). Combo is client-side (`FlightController.onCombo` → `ComboTracker`); server money uses bone combo only, so nothing to change there.
- Audio `handlers.boost` / VFX `handlers.boost` (`Impacts.boost`) run only from `Feedback.play("boost")` — silenced by not calling it.

## Change
- `BumperLogic.boostFires(delta, minDelta)`: true only if `delta >= max(minDelta, 1e-6)`.
- `Balance.Obstacles.BoostSilentBelow = 0.5` (studs/s): touches that add less than this are silent (covers float noise at the floor).
- `ObstacleReactor` Booster: `onHelper()` (pad touch is not trauma) is still called; then if `boostFires` is false → return: no `addVelocity`, no `Feedback.play("boost")`, no `onCombo`, no `onVelocityChanged` (velocity unchanged). Otherwise behaviour is exactly as before.
- Covers: Epic (own zone) on pass-only rows `GateRunBooster_Pass1/_Pass2` (BoostSpeed 0, Frac 0, Pass 200 → delta 0), and any body already faster than a row's floor on zone 4–5 floor rows. Old-style boosters (BoostSpeed > 0) always fire.

## Studio
Rojo still not syncing. Studio was in Edit; the 3 modules were patched in Edit and verified against disk (byte length + h=(h*31+byte)%2147483647):
| Module | Bytes | Hash |
|---|---|---|
| ReplicatedStorage.shared.config.Balance | 49496 | 1117246009 |
| ReplicatedStorage.shared.logic.BumperLogic | 4243 | 1124861197 |
| StarterPlayerScripts.client.flight.ObstacleReactor | 17711 | 1267033430 |
**Daniil: press Ctrl+S in Studio.**

## Files
- `src/shared/logic/BumperLogic.luau` — `boostFires`.
- `src/shared/config/Balance.luau` — `Obstacles.BoostSilentBelow`.
- `src/client/flight/ObstacleReactor.luau` — silent branch.
- `tests/Ability.test.luau` — "booster: touch that adds no speed is silent (§34b, 02.11)".

## Contract changes (for lead)
- §34b: new `Balance.Obstacles.BoostSilentBelow` (0.5 studs/s). The rule is now in code; mark §34b last line DONE.

## For tester
- Epic body over GateRunBooster_Pass1 (z −1516) / _Pass2 (z −2142): no boost sound/VFX, combo counter unchanged. Legendary/Mythic there: boost plays as before.
