# Coder: speed bands in zones 4–5 + money by level (02.11.2026)

Source: lead task (speed bands after builder stop-spot fix). Inputs: `builder-stopspots.md`, `coder-calibration-v2.md`, `calibration_runs_v2.csv`, `balance-v3.md`, contracts §31–§34. No commits.
Checks: `lune run tests` **119/119** (+2 new); stylua + selene on my files 0 errors / 0 warnings; `rojo build` OK.
Play: **2 sessions** (session 1: 18 runs, map/friction experiments; session 2: 37 runs, new code). Both stopped, Studio left in Edit. Raw data: `docs/balance/calibration_runs_speedbands.csv` (55 runs, stop position x/z, speed at checkpoints in the notes of this report).
**Daniil: press Ctrl+S in Studio** (scripts pasted + row attributes changed in Edit).

## Rojo / Studio
Rojo still not syncing. Changed modules were written into Studio Edit by script, exactly as on disk, and checked by byte length + djb2 hash (all identical to disk):
`shared.config.Balance` (49175 B), `shared.logic.BumperLogic`, `shared.logic.EconomyLogic`, `client.flight.ObstacleReactor`, `server.economy.RewardService`, `server.run.RunManager`, `server.world.TunnelPhysics`.
Session 2 ran this code except `WallFrictionMax` and `StopZoneBonus[6]`: the wall cap was applied at runtime with the same values (runs D3/D4); the bonus change is arithmetic only.
Session `workspace.DbgMockData` was set for the runs and removed again.

## Summary (session 2 = new code, Lv1/Lv10 Good 0.62, lanes 2/3, money ÷ money multiplier)
| Rarity × level | Runs | In own zone | Mean stop, depth % of zone (in-zone runs) | Mean stop, path % of zone (z from gate to gate) | Mean $ all runs (ratio to §1.4) | Mean $ in own zone (ratio) | Lv10 / Lv1 money (in-zone) |
|---|---|---|---|---|---|---|---|
| Epic Lv1 (Hot Rod ×4, Muscle Car ×3) | 7 | **7/7 = 100 %** | 90 % (56–98) | 77 % (42–90) | 1813 (0.98) | 1813 (0.98) | — |
| Epic Lv10 (Hot Rod) | 6 | 4/6 = 67 % | 75 % (54–95) | 60 % (37–80) | 1855 (0.66 of 2807) | 2218 (0.79) | **1.22** (runout stops only: 1.27) |
| Legendary Lv1 (Big Red 07 ×6, Bulldozer ×4) | 10 | **3/10 = 30 %** | 96 % (93–98) | 87 % (79–94) | 3618 (0.75) | 5600 (1.17) | — |
| Legendary Lv10 (Big Red 07) | 3 | 3/3 = 100 % | 96 % (90–99) | 86 % (68–96) | 7666 (1.05 of 7267) | 7666 (1.05) | **1.37** |
| Mythic Lv1 (Dragon Truck ×5, Phoenix Bike ×3) | 8 | **2/8 = 25 %** | 98 % | 98 % (gate-7 bounce) | 7532 (0.62) | 17394 (1.44 → ≈1.35 after bonus fix) | — |
| Mythic Lv10 (Dragon Truck) | 3 | 2/3 = 67 % | 99 % | 97 % (gate-7 bounce) | 19449 (1.07 of 18223) | 23617 (1.30) | **1.36** |

Before (builder map, rows stacking to 300): Epic 887–897 (97–99 %, all at the gate-5 bounce), Legendary 1074–1197, Mythic 1547–1548; Epic+ in zone 78 %.

**Honest result:**
- Epic: in-zone 100 % at Lv1, and stops left the gate: Lv1 stops spread over the zone-4 runout (z −2123…−2240, path 76–90 %) plus one chute-A stop. No more gate-5 bounces in 13 Epic runs.
- Lv10 stops deeper **in clean physics only**: free-roll distance after the last row matches v² (Lv1 floor 95 studs/s → predicted stop z ≈ −2202, measured −2126…−2240, mean −2186). Measured Lv10 runout stops (−2143, −2154) are **not** deeper, because both hit `Geode_5` (29, −2136) on the right. With 3 runs per cell and bumpers in every runout, Lv1 vs Lv10 stop position is not separated yet. Money is separated (below).
- **Legendary/Mythic reach rate dropped below the 70 % target (30 % / 25 %).** The new rows do not stack speed, so bodies are no longer at 300 studs/s in chute A, and the wall pockets (which stacked boosts used to fly over) now catch them. 10 of the 13 Lv1 misses are wall pockets or out-of-map flights (list below); the other 3 were zone-4 runout stops with `BoostPassSpeed` 160, raised to 200 afterwards (no such stop in the 3 runs after). This needs builder fixes before the next calibration.
- Mythic always stops at the gate-7 bounce in zone 6 (Ice, friction 0.06): no speed band in zone 6 (not in this task; lead decision, see open questions).

## 1. Fillets follow ZoneFriction
`TunnelPhysics.isSurface`: prefixes `Floor_ / WallL_ / WallR_ / FunnelWall` + any name containing `Fillet` (SandFillet, MossFillet, RubbleFillet, Fillet). Server log in Play: 735 surfaces (+294 fillets of zones 2–8). The builder's baked fillet values are now overwritten at server start, so they do not need to be kept in sync.
New: walls and fillets get `min(ZoneFriction, Slide.WallFrictionMax = 0.12)`, the floor keeps the zone value (`TunnelPhysics.surfaceFriction`). A body sliding along a wall in a high-friction zone (4, 5, 7, 8) slides down onto the floor instead of sticking (same idea as the builder's obstacles ≤ 0.10).

## 2. Speed bands: what was measured and what changed
### Why the old levers could not do it (session 1, 18 runs, speed at z checkpoints)
- **Stacked rows**: `Booster` adds `BoostSpeed` per touch. 3–8 rows × 75/110 put every rarity at the 300 cap (Legendary 64 → 286 studs/s over chute-A rows), so everything bounces at the next gate. Turning off rows 5–8 did not help (Epic still at the gate 2/3).
- **Zone 4 friction 0.20 is too low for the runout**: a rolling ragdoll on 6–8° accelerated (42 → 64 studs/s between z −2165 and −2250). Stops in the runout came only from pockets, never from speed. Lowering friction (the suggested lever) makes this worse: every body reaches the gate.
- **The crash pads after the drops scramble speed** (Epic 47–207, Legendary 41–301 studs/s at the same spot), so vehicle speed is lost before the runout. Only something after the pads can restore it.
- Zone 5 at 0.38 decelerates evenly (measured 37–51 studs/s²), so stop distance ∝ v² there.
### Fix: "speed floor" rows (code) + zone 4 friction 0.30
- `Booster` with attribute `BoostLaunchFrac` > 0: the body's speed along the pad is raised to at least **vehicle launch speed × frac** (launch = level × mutation × timing × profile), then `BoostSpeed` is added (0 on these rows). Rows no longer stack: a fast body is not touched, a slow one is lifted to its own vehicle's speed. After the last row the body rolls freely, and stop distance ∝ launch² → Lv10 / Perfect / mutation roll further.
- `BoostPassSpeed`: if the vehicle's rank opens the gate after this zone (reachZone > `ZoneIndex` of the row's zone), the floor is at least this value. Legendary/Mythic in zone 4 and Mythic in zone 5 are carried to their gate without affecting the bands of the zone's own rarity.
- `ZoneFriction[4]` 0.20 → **0.30** (measured decel 35–45 studs/s² in the runout). `[5]` stays 0.38.
- Gate launch k (0.95) and bumper armor: not changed (no lever left there: speed is scrambled by the pads after every gate).
- Mutated low rarity (Gold Epic, rank 5) gets the pass floor in zone 4 and its own launch floor in zone 5, so it stops early in zone 5 (balance-v3 "slower than lo — right after the gate").

## 3. Money by level
- `DepthPayPerZone` unchanged. `StopZoneBonus[6]` 5100 → **4000** (3 Mythic runs in zone 6 averaged 1.31 of target now that Mythic reaches the bottom of Ice Caves).
- New `Rewards.BandPay = { Lo 0.96, Hi 1.37, Base 0.5, Slope 1 }`, `EconomyLogic.bandPayMult`: zone money (depth pay + stop bonus) × (0.5 + f) / (0.5 + f_Lv1Good), where f = (launch / BaseSpeed of the stop zone's rarity − 0.96) / (1.37 − 0.96), 0…1 — the balance-v3 §1.3 band. Lv1 Good = ×1.00 (targets unchanged), Lv10 Good ×1.70, Lv1 Miss ×0.69, Lv10 Perfect / mutations up to ×2.08. Bones and parts are not touched (they already scale with launch^0.5).
- Result (in-zone runs): Lv10 / Lv1 = Epic 1.22 (runout only 1.27), Legendary 1.37, Mythic 1.36. Lv1 vs target: Epic 0.98, Legendary 1.17, Mythic ≈1.35 after the bonus fix (Dragon Truck is a Star profile, target × 1.2 → 1.12). All within ±30 % except Mythic, which is at the edge with 2 runs.
- Realised means including misses are low for Legendary/Mythic (0.75 / 0.62) only because of the reach rate above.
- The multiplier is inside the result's `coins`; `boneCoins` / `carCoins` are unchanged. The server log shows it: `[Reward] … полоса ×1.70`. No net change.

## Builder: row values (attributes on `GateRunBooster_N.BoostPad`; already set in Studio Edit to these values)
| Zone | Rows | BoostSpeed | BoostLaunchFrac | BoostPassSpeed | Action |
|---|---|---|---|---|---|
| 4 Crystal Caves | 1–6 (z −1755, −1803, −1845, −1955, −2032, −2089) | **0** | **0.75** | **200** | keep, set attributes |
| 4 | 7, 8 (z −2165, −2250) | 0 | 0 | 0 | **delete** (they would move the free-roll start to the gate) |
| 5 Lost City | 1–8 (z −2420 … −2945) | **0** | **0.68** | **190** | keep, set attributes |
| 5 | 9, 10 (z −3025, −3132) | 0 | 0 | 0 | **delete** |
Rows 7–8 / 9–10 are inert now (all 0) but still fire the `boost` feedback. Last row in zone 5 is row 8 (−2945), not 7, because `Pendulum_2` (z −2882) right after row 7 stopped Mythic.
Option if the pockets below cannot be fixed soon (**untested**): zone 4 rows 1–3 `BoostPassSpeed` 260 (only Legendary+ bodies; Epic bands unchanged). Risk: more bodies leave the map at the zone-4 ledge (see bugs).

## Builder: stop spots found (all `Workspace.Map`)
| Spot | Runs stopped | Cause | Suggested fix |
|---|---|---|---|
| Zone 4 chute A right, x 34–37, z −1849…−1887 | 6 (Epic, Legendary ×4, Mythic) | `CrystalCluster_5` (30, −1857) 6.5 studs from the fillet; body lands right behind row 3 | move to x ≤ 20 or flush into the wall |
| Zone 4 chute A left, x −36…−39, z −1744…−1834 | 2 | `CrystalCluster_4` (−34, −1808) ~3 studs from the fillet; `CrystalPillar_1` (−47, −1756) | same |
| Zone 4 chute A right, x 41, z −1790 | 1 | `Geode_2` (30, −1789) 5.5 studs from the fillet | same |
| Zone 4 runout left, x −34…−41, z −2087…−2165 | 4 (session 1) | `Geode_6` moved by the builder to (−30, −2125): pocket with the wall | move to x −15 or flush |
| Zone 4 runout right, z −2136 | Lv10 Epic ×2 cut short | `Geode_5` (29, −2136) | fewer bumpers on the runout = clearer bands |
| **All ledges, zones 4–8** | 3 (Epic ×2 + Mythic at z −1885) | every `DropFace` top is 1.0–1.1 studs above the floor lip it sits under (zone 4: face top −138.1, lip −139.1) — a small step at the edge that catches slow bodies | lower each `DropFace` by ≥ 1.5 studs |
| Zone 5 runout right, x 34–39, z −2897…−2914 | 2 Mythic | `Pots_6` (28, −2901) + `Column_4` (46, −2917): 8-stud gap | move Pots_6 to the centre |
| Zone 5 runout centre, z −2882 / −3019 | 1 Mythic | `Pendulum_2`, `Pendulum_3` in the runout | keep, but not right after the last row |

## Bugs / for lead
1. **Out of map — 6 of 55 runs (5 Mythic, 1 Legendary)**: escapes at Old Mine z −1171 / −1353 (x −472 / −546), gate 4 z −1505 (x 331), zone-4 ledge z −1937 / −1954 (x −262 / 429), zone 1 z −512 (x −614). Builder: walls/ceiling let fast bodies out (Old Mine kicker ramps, zone-4 ledge). Coder (follow-up): the payout depth is wrong — 231–315 m for bodies that left at 440–740 m (expected last in-tunnel depth, §32/§33). Not fixed here (no Play budget left to verify).
2. Old Mine still stops Epic Lv10 sometimes: 421 m (z −1012) and 465 m (z −1239), 2 of 6.
3. Zone 6 (Ice 0.06): every Mythic slides to the gate-7 bounce (Lv1 and Lv10 alike). The same floor-row + friction approach would give bands there, but Ice is meant to be slippery (§31/§34) — lead decision.
4. With 3 runs per cell and this many bumpers, the stop-position difference Lv1 vs Lv10 cannot be shown yet; re-run 6+ runs per cell after the pocket fixes.

## Files
- `src/server/world/TunnelPhysics.luau` — `isSurface` (+ `*Fillet*`), `surfaceFriction` (wall cap).
- `src/shared/logic/BumperLogic.luau` — `boostDelta(along, launch, frac, pass, boost, maxSpeed)`.
- `src/client/flight/ObstacleReactor.luau` — Booster uses `boostDelta` with `BoostLaunchFrac` / `BoostPassSpeed`; `attrAbove` helper (row's `ZoneIndex`).
- `src/shared/logic/EconomyLogic.luau` — `bandPayMult(B, speed, zoneIndex)`.
- `src/server/economy/RewardService.luau` — `finishRun(..., stopZone, launchSpeed)`, zone money × band.
- `src/server/run/RunManager.luau` — passes `run.launchSpeed`.
- `src/shared/config/Balance.luau` — `Slide.ZoneFriction[4]` 0.30, `Slide.WallFrictionMax` 0.12, `Obstacles.BoostLaunchFrac` / `BoostPassSpeed` (defaults 0), `Rewards.BandPay`, `Rewards.StopZoneBonus[6]` 4000.
- `tests/Ability.test.luau` (booster floor), `tests/Economy.test.luau` (band pay).
- `docs/balance/calibration_runs_speedbands.csv` — 55 runs.

## Contract changes (for lead, §34 follow-up)
- Booster attributes (builder): `BoostLaunchFrac` (floor = vehicle launch × frac), `BoostPassSpeed` (floor for bodies whose rank opens the next gate). Defaults 0 = old behaviour.
- `TunnelPhysics`: every part whose name contains `Fillet` is a tunnel surface; walls and fillets ≤ `Slide.WallFrictionMax`.
- `Slide.ZoneFriction[4]` 0.20 → 0.30. `Rewards.StopZoneBonus[6]` 5100 → 4000. New `Rewards.BandPay`.
- `RewardService.finishRun` signature: new last argument `launchSpeed`.
