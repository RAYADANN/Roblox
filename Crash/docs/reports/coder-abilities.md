# Coder: vehicle abilities + gate launch scaling + Ice Caves (02.11.2026)

Sources: GDD-core-v3 §6 (24 abilities; first three approved), contracts §26, §30, §31.
No commits. stylua was run only on coder folders. Rojo `default.project.json` now includes `src/client/ability`.

## 1. Ability framework

**Config.** `Balance.Abilities[id]` holds `trigger` (Auto | Tap | Passive), `uses` per run, `cooldown`, `readyDelay`, `minFlight`, `duration`, `maxSpeed`, `fx` and `params`. Each vehicle's `Balance.Vehicles[id].ability` (already in the roster) points to it. An ability that is not configured yet (the other 21) does nothing, and its vehicle runs as before.

**Rules.** `src/shared/logic/AbilityLogic.luau` is pure (client, server and lune use it):
- `arm`: the moment the ability becomes armed. That is separation, or entering the SeparationZone for Couch Rocket.
- `check` / `use`: covers not armed, ready delay, uses left, and cooldown. The cooldown is max(cooldown, duration), so an ability can't be re-fired while its effect is still running.
- `ui`: the state for the UI.
- `serverValidate`: the server-side checks.
- Effect maths: `flingDir`, `pushTarget`, `rocketTarget`.

**Client.** All in `src/client/ability/`:
- `AbilityRunner`: one per run. Holds the state, Tap input, the `Net.AbilityUse` claim, Feedback calls and `flight.ability`.
- Effects: `CouchRocket`, `SecondChance`, `WaterCannon`.
- `Chute`: finds the downhill direction of the chute floor and the gates ahead.

Wiring:
- `RunController`: creates the runner, runs the couch ride, arms the ability after separation, restores the world after results, and adds `useAbility()`.
- `FlightController`: calls `step` every frame. While an ability is holding or pushing the body, stop detection is paused.

**Input.** PC: Space or E. Gamepad: Y. Mobile: the UI's big button calls `ClientActions.useAbility()`. The input is bound only from separation until the body stops.

**Server.** `src/server/run/AbilityGuard.luau` is wired from `RunManager`. Net event `AbilityUse {runId, ability}` is a new client-to-server event in `net.zap` (Zap code regenerated). A claim is accepted only if all of these hold:
- the run's vehicle has this ability;
- it has uses left (a second claim is false);
- the flight time is at least `minFlight` on the server clock;
- separation happened (Couch Rocket: before separation);
- Second Chance only: the server's samples show the body nearly stopped (max speed in the last 0.3 s ≤ 14 × 2.5 + 10).

A false claim caps the run's depth at the body's depth on the server at that moment plus DepthMargin, so an ability can't add depth.

Unchanged guards:
- `reachZone` / gate depth cut and money by zone (abilities never change rank or gates).
- Depth validation by time: every ability's `maxSpeed` ≤ Body.MaxSpeed 300 ≤ MaxVerticalSpeed 320, enforced by a test.
- Bones are still paid only after separation.

Server fallback separation is delayed by `duration + 1` for Couch Rocket, so the player isn't ragdolled on the couch.

## 2. The three abilities (Balance.Abilities — [coder's proposal], tester calibrates)

| Vehicle | Ability | Type | What happens | Numbers |
|---|---|---|---|---|
| Rocket Couch | **Couch Rocket** | AUTO at SeparationZone | The player stays on the couch for 3 s. A rocket pushes it along the chute floor (downhill), it hovers low (gravity −45 % under 14 studs) and side drift is damped (it steers along the chute). Then it catapults. Gates the rank allows are smashed by the couch (`gate_break`, launch §31). Before a locked gate it catapults at once and the body meets the gate (bounce). No floor under the couch: catapult at once. Breakables are smashed locally and restored after results. | Accel 140, target = launch × 1.25 (≤ 280), eject +38 up / +22 forward, lookahead 0.35 s |
| Kraken Car | **Second Chance** | AUTO, once | When the body is below 14 studs/s for 0.35 s (not in the first 1.5 s after separation, not at a locked gate or in a trap), the tentacle holds it for 0.3 s and flings it forward along the chute with a slight arc. | Fling 135 studs/s, up 0.35 |
| Fire Truck | **Water Cannon** | TAP, once | The button is ready 0.6 s after separation. A jet pushes the body along the chute: +40 studs/s spread over 0.8 s (smooth, so no bone is broken by it), at least up to 60. During slow-mo it waits for slow-mo to end. | Push 40, min 60, duration 0.8 |

## 3. Gate launch (§31)
`GateLogic.launchSpeed`: body speed after a gate = max(current, GateLaunchSpeed, launchSpeed × **k = 0.95**). The cap is Body.MaxSpeed, and a gate never slows the body.
- `launchSpeed` is the run's vehicle launch speed (SPEED × level × mutation × timing).
- Why 0.95: the base vehicle of each gate's rarity at Lv1 with a Miss gets about that gate's launch speed (Epic 121 × 0.95 = 115 = gate 4; Legendary 149 ≈ 150; Mythic 194 ≈ 190/200).
- Upgrades, Perfect timing and mutations shoot noticeably harder (Mythic Lv10 Perfect: 266).

It is used by `ObstacleReactor` (the body) and by Couch Rocket (the couch). `Balance.Gates.LaunchSpeedK`.

## 4. Ice Caves (zone 6)
`Balance.Slide.ZoneFriction[6] = 0.02`. This is the lowest of all zones (Junkyard 0.03); it was 0.45. Play log: `zone 6: 61 (friction 0.02)`.
- Boosters stay meaningful: on ice almost no speed is lost to friction, so a pad's +55 carries further down the zone.
- Speed is far from the 300 cap: a server test with sliding blocks at 150/190/260 studs/s reached a max of 163/200/268.
- Even on ice, bodies still stop in the zone on obstacles (bumpers/breakables). Blocks launched faster stopped deeper (z −3489 / −3494 / −3816 of −3175…−4074).
- Booster numbers were not changed. Tester: check that rank-6 runs don't always reach the gate-7 bounce. If they do, raise zone 6 to 0.05–0.08.

## 5. Bug found and fixed (affects every run, not only abilities)
`Zone_N.RarityGate.CatchNet` (StopCatch) and `SoftBumper` sit inside the gate volume. A body that is **allowed** through could touch the net in the same frame as the gate, and the run ended with "Catch" right after `gate_break` (seen with Couch Rocket). `ObstacleReactor` now ignores any tagged part inside a gate whose `GateRank` ≤ reachZone. Locked gates still use net + bumper as before.

## 6. Checks
- `lune run tests`: **106 passed, 0 failed**. New `tests/Ability.test.luau` has 12 tests: config/vehicle mapping, speed bounds vs anti-cheat, not armed / ready delay / once per run / multi-use cooldown / passive, all server rejections (wrong/no ability, too early, not separated, couch after separation, Second Chance while fast, repeated claim), effect maths, gate launch k (scales, never slows, cap), Ice Caves the lowest friction.
- selene: 0 errors in coder files. The 2 errors are in `src/client/ui/v2/DevImageLoader.luau` and `Images.luau`, owned by UI.
- luau-lsp: 0 errors in the files I changed.
- `rojo build`: OK.
- Play: Studio was restarted several times to re-check fixes; each session was 1–2 runs:
  - Fire Truck, Perfect: button ready → E → `ability_water_cannon_start/hit/end`, server "WaterCannon accepted". Further presses were refused with `no_uses`. Depth 475.
  - Kraken Car: body nearly stopped → `ability_second_chance_start/hit/end`, server accepted. Depth 459.
    - The Mythic still stopped in Old Mine. That is speed/zone balance, for the tester.
  - Rocket Couch, first version: the couch flew sideways out of the open-top chute. Lift was in the air and the direction followed the drifting velocity. The server cut the result, but zone money was still paid (see §8).
    - Fixed: thrust along the floor tangent only, lift only low over the floor, side damping, catapult when there is no floor.
  - Rocket Couch, final: full 3 s ride, couch smashed gate 2. The body passed gates 3–6 (`gate_break`), was **blocked at gate 7** (`gate_block`, rank 6), stopped in the net, depth 1548, bones $7191. With dev rank 2, gate 3 bounced the body back (cut to 404).
  - Console: 0 errors from code. The remaining messages were there before: DataStore in Studio, EditableImage UI, `[Audio] no sound for …`.

## 7. Contracts for other agents

### UI (`src/client/ui`): ability button
`state.flight.ability` (nil means the vehicle has no ability). Type `ClientStore.AbilityUi`:
```
id: string            -- "CouchRocket" | "SecondChance" | "WaterCannon" (later: the other GDD §6 ids)
name: string          -- English name: "Couch Rocket" / "Second Chance" / "Water Cannon"
trigger: string       -- "Auto" | "Tap" | "Passive"
ready: boolean        -- the button can be pressed now (Tap)
active: boolean       -- effect running now
usedAt: number?       -- os.clock() of use (nil = not used)
usesLeft: number
```
- Show the **ABILITY button only when `trigger == "Tap"`**, in phase Flying (it appears after separation; `ready` turns true 0.6 s later).
- Mobile: one big button on the right (GDD §6). PC: show the key hint "Space / E".
- Press calls `ClientActions.useAbility()` (does nothing if not ready).
- Visual states:
  - not ready: dim;
  - ready: pulsing;
  - active: filled;
  - used (`usesLeft == 0` and not active): hidden or "used".
- Auto abilities: an optional small badge with `name`, flashing when `active` (the Couch ride, the Second Chance fling).
- During the Couch Rocket ride, `flight` is already set (depth/zone/ability) before separation.

### VFX and audio (Feedback ids)
All carry `data.ability` (id) and `data.rarity`. `strength` = 1.

| id | When | data |
|---|---|---|
| `ability_ready` | Tap ability became usable (once per run) | ability |
| `ability_couch_rocket_start` | Rocket ignites at SeparationZone, start of the 3 s ride | position, velocity, speed, source = couch Model, target = torso, duration = 3 |
| `ability_couch_rocket_end` | Thrust off (end of ride) | position, source, target |
| `ability_couch_rocket_hit` | Catapult off the couch (right after separation) | position, direction (eject), source, target |
| `ability_second_chance_start` | Tentacle grabs the body (body held 0.3 s) | position, target = torso, source = Kraken Car model (can be nil), duration = 0.3 |
| `ability_second_chance_hit` | Fling | position, direction, speed (135), target, source |
| `ability_second_chance_end` | ~0.6 s after the fling | position, target |
| `ability_water_cannon_start` | Button pressed, jet starts | position, source = Fire Truck model (may be nil or far behind), target = torso, duration = 0.8 |
| `ability_water_cannon_hit` | Jet reaches the body (push begins) | position, direction, velocity, speed, source, target, duration |
| `ability_water_cannon_end` | Push finished | position, source, target |

Also, while the couch flies, `gate_break` (center = gate) and `break` events fire.
- Continuous effects (rocket flame/smoke for 3 s, water jet for 0.8 s): attach to `source` / `target` between `_start` and `_end`.
- Couch Rocket needs: flame + smoke trail on the couch, a big ignition puff, and a catapult "pop".
- Second Chance needs: a tentacle from below/behind wrapping the torso, then a whip.
- Water Cannon needs: a jet from the truck (or from behind the body if the truck is gone) plus a splash on the body.
- Coder side already: camera shake (`Feel.Trauma`) and an FOV kick (start +5, hit +9, light flash).
- Effects are local only: other players see the bodies move but not these effects.

Audio: currently "no sound" for all ids above (and still `gate_break`, `gate_block`).

## 8. Notes and open questions
- **Already there before this work:** if a body leaves the map (falls outside the tunnel), the server cuts depth to the bottom of `reachZone` and pays that zone's multiplier (flag `below_map`). Proposal: with `below_map`, pay by the last depth inside the tunnel from FlightTracker. Lead decides.
- The other 21 abilities: framework is ready. Adding one = a `Balance.Abilities` entry + an effect module in `src/client/ability/<Id>.luau` (`onUse` / `step` / `blocksStop`) + extra server rules if it has a condition.
- Kraken Car Mythic (launch 234) stopped in Old Mine (459) in one run, while the Couch went to 1548. Run variance is large; tester series needed. Second Chance helps exactly here.

## Files
New:
- `src/shared/logic/AbilityLogic.luau`
- `src/client/ability/AbilityRunner.luau`, `Chute.luau`, `CouchRocket.luau`, `SecondChance.luau`, `WaterCannon.luau`
- `src/server/run/AbilityGuard.luau`
- `tests/Ability.test.luau`

Changed:
- `Balance.luau` (Abilities, Gates.LaunchSpeedK, ZoneFriction[6])
- `Feel.luau` (Trauma for ability ids)
- `GateLogic.luau` (launchSpeed)
- `net.zap` (+ generated NetServer/NetClient)
- `default.project.json` (ability folder)
- `RunTypes`, `RunController`, `LaunchSequence` (separate(ctx, extra))
- `FlightController`, `ObstacleReactor`
- `Feedback.luau` (Data: ability, direction, source, target; FOV kicks)
- `ClientStore` (Flight.ability, AbilityUi), `ClientActions` (useAbility)
- `RunManager`
- `tests/init.luau`

## Contract changes (lead to add to contracts.md)
- UI: `flight.ability`, `ClientActions.useAbility()`.
- VFX/audio: the 10 ids above.
- Net: `AbilityUse`.
- `Balance.Abilities`, `Gates.LaunchSpeedK = 0.95`, Ice Caves friction 0.02.
- Builder note: anything tagged inside a `RarityGate` part (CatchNet, SoftBumper) now applies only to bodies whose rank is too low for that gate.
