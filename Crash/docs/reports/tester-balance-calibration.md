# Tester: balance calibration series (02.11.2026)

One Play session (of 4 allowed), 46 runs. Raw data: `docs/balance/calibration_runs.csv` (42 rows + 4 early test runs not in CSV).
Nothing in code, map or config was changed. I only added runtime-only helper scripts in Play (TesterHarness server script, TesterClient LocalScript), gone after Play stopped. Play is stopped, Studio is in Edit.

## Method
- Vehicle added with SessionStore.addVehicle (level 1/10, mutation), Index reset to x1 (moneyMult = 1, no rebirth), timing forced Good (DbgAutoTiming 0.62), ragdoll Soft (default), lanes 2 and 3. `coins` = result.coins (bones + parts + depth + hits).
- Targets: balance-v3 §1.4 (Good timing, Allrounder, no Index).

## Result: measured vs target (mean of 2 runs)
| Case | Stop depth (m) | Zone | Stop reason | Bones | Bone $ | Parts $ | Total $ | Target $ | Ratio |
|---|---|---|---|---|---|---|---|---|---|
| Common Cart Lv1 | 239 | 1 (cut by gate 2) | Gate | 3-10 | 63 | 14 | 108 | 114 | 0.95 |
| Common Cart Lv10 | 239 | 1 | Gate | 6-8 | 81 | 16 | 130 | 172 | 0.76 |
| Uncommon Golf Lv1 | 404 | 2 | Gate (3) | 6-9 | 109 | 28 | 188 | 286 | 0.66 |
| Uncommon Golf Lv10 | 404 | 2 | Gate (3) | 7-10 | 104 | 28 | 186 | 433 | 0.43 |
| Rare Taxi Lv1 (4 runs) | 417-465 | 3 | Slow x3, Stuck x1 | 0-27 | 83 | 40 | 188 | 740 | 0.26 |
| Rare Taxi Lv10 | 267 / 464 | 2 / 3 | Stuck / Slow | 7-9 | 211 | 57 | 312 | 1119 | 0.28 |
| Epic Hot Rod Lv1 | 428-441 | 3 | Slow | 10-13 | 281 | 68 | 406 | 1856 | 0.22 |
| Epic Hot Rod Lv10 | 455-463 | 3 | Slow | 14-17 | 184 | 58 | 309 | 2807 | 0.11 |
| Legendary Big Red Lv1 | 453-460 | 3 | Slow | 7-16 | 244 | 183 | 487 | 4805 | 0.10 |
| Legendary Big Red Lv10 | 442-469 | 3 | Slow | 10-12 | 577 | 167 | 808 | 7267 | 0.11 |
| Mythic Dragon Truck Lv1 | 428-483 | 3 | Slow | 6-8 | 364 | 138 | 556 | 12051 | 0.05 |
| Mythic Dragon Truck Lv10 | 468-484 | 3 | Slow | 9-14 | 506 | 121 | 687 | 18223 | 0.04 |
| Gold Mythic Lv1 (rank 7) | 429-454 | 3 | Slow | 5-11 | 561 | 214 | 826 | ~26000 | 0.03 |
| Gold Mythic Lv10 | 454-456 | 3 | Slow | 8-12 | 436 | 296 | 787 | ~40000 | 0.02 |
| Rainbow Mythic Lv1 (rank 8) | 444 / 1512 | 3 / 6 | Slow / Timeout 90 s | 13 / 208 | 6847 | 161 | 8412 (16329 on the deep run) | ~57000 | 0.15 |
| Rainbow Mythic Lv10 | 428-477 | 3 | Slow | 6 | 490 | 128 | 670 | ~86000 | 0.01 |
Per-run numbers (stop reason, flight time, gate breaks, FPS) are in the CSV.

## Main finding: Old Mine (zone 3) is a wall for everything
- 19 of 20 Epic-to-Rainbow runs stopped at 428-485 m, inside the first 80 m of Old Mine, "Slow", regardless of rank, level or launch speed 152-320 studs/s. The only Mythic-class run that went deeper (#35, Rainbow) was luck: 1512 m, $16.3k.
- So the balance-v3 speed bands (35-95 % of the zone) do not hold. Stop depth is set by the first bumper after the gate, not by speed.
- Probe of a Mythic Lv10 run (303 studs/s): bumper "Log" at 318 m cut speed 267 -> 45. Gate 3 launched it to 252 studs/s, then "Bumper Ramp" 252 -> 39 and "Bumper Rock" -> 0 at 433 m. Cause: ObstacleReactor Bumper sets velocity = tangent + normal x BumperForce(45); a head-on hit leaves about 45 studs/s whatever the speed. `Balance.Armor` is only applied to Breakables, not Bumpers.
- Because money = ZoneMult[stop zone] x ..., Epic+ pay Old Mine rates (x5) instead of x11-x120. Hence ratios 0.01-0.2.
- Zone 3 is only 102 m long (405-507). Bodies with rank >= 4 have to cross it plus a bumper field before the gate-4 launch helps.

## Proposed changes (not applied)
Do in this order, then re-run this series; money keys below are provisional, because bone/part counts will change once runs go deeper.
1. Speed through bumpers (code + Balance): apply Armor to Bumpers like Breakables, or add `Obstacles.BumperKeep`. Proposal: after the bumper, add `speedLostAlongFlight x Armor` (Armor: Rare .15, Epic .30, Legendary .42, Mythic .52) plus `Obstacles.BumperForce` 45 -> 70. Mythic 303 would leave a bumper at about 180 instead of 45. Alternative (builder): fewer head-on bumpers in zone 3 right after gate 3.
2. `Slide.ZoneFriction[3]` 0.22 -> 0.12 and [4] 0.30 -> 0.20 so that fast bodies can slide through the short zone 3. Re-check zones 4-5 after (nobody reached them).
3. `Gates.LaunchSpeedK` 0.95 -> 1.0 and add a minimum: gate 3 launch 90 -> 110 (measured gate-3 launch 252 for Mythic was killed anyway; fix 1 matters more).
4. Money, provisional (Common is already on target 0.95, so leave zone 1 unchanged and raise only what scales by zone/rarity): `CarParts.CoinsPerPart` 4 -> 8 (parts were 14-38 % of money for Rare+); `Rewards.CoinsPerStud` 0.1 -> 0.25; `Bones.Types` Arm/Leg/Ribs coins x1.5 (Uncommon needs x1.5-2.3: ratio 0.66/0.43). Do not touch ZoneMult until fix 1 is in.
5. Ice Caves: the one run that reached zone 6 slid until the 90 s timeout at 1512 m (rank 8, friction 0.02), i.e. it does not stop. Suggest `ZoneFriction[6]` 0.02 -> 0.06 (coder-abilities already suggests 0.05-0.08). Rank-6 behaviour at gate 7 could not be tested: no rank-6 body gets there (see main finding).
6. Chute/launch speeds: Lv10 boost is small (+20 % launch, ratio Lv10/Lv1 money 0.8-1.4 across rarities); no change needed until the bumper issue is fixed.

## Other checks
- Rocket Couch (rank 8 override), 5 runs: gate breaks 1, 2, 2, 2, 4 (max 4, never 10) so the 10-break perf sanity was not reached. FPS avg 60; worst frames 23-35 FPS during those runs. Runs: 274 (out of map), 421, 437, 438, 1063 m ($2055 on the deep run).
- Hitches: 5 of 38 normal runs (ids 8, 9, 11, 14, 15, early in the session, Rare/Epic/Legendary Lv1) had one 200-250 ms frame (about 4-5 FPS). Other runs min 30-45 FPS (single frames). Probably first-time effect/asset load; re-check on a fresh session.
- Out of map: 1 of 46 runs (Couch Lv1, #42): server log "depth 2420 -> 274 (last in tunnel)", paid at 274 as designed (§32). No other run ended outside.
- Stuck anomalies (3 s without leaving a 4 stud radius, 0-10 hits): #6 Old Taxi Lv1 at 417 m (5 s flight, 0 bones, right after gate 3) and #23 Rare Lv10 at 268 m (zone 2). Possible wedge spots; builder to check near those depths.
- gate_block: fires correctly on a real blocked run (Common Cart at gate 2: gate_block, stop_catch, "Gate"). Padlock bodies turned red within 0.14 s and stayed red for the 1 s sampled. Workspace.VfxLocal descendant count did not rise during the block (6988 flat), so I cannot confirm the ripple/spark objects were spawned there; needs a visual check (no usable screenshot in Play). gate_break: 13 events, VfxLocal grew +0-5 per event, but the baseline rose 6988 -> 7961 over the session (possible leak of effect parts; worth a look).
- gate_break/gate_block feedback fire in all expected places: Cart blocked at gate 2 (1 block); Golf blocked at gate 3 after breaking gate 2; Epic+ break gates 2 and 3.
- Timing: Good gave launch 57/75/101/127/164/222/266 studs/s for Cart/Golf/Taxi/HotRod/BigRed/Dragon Lv1 (x1.05 on baseSpeed).

## Not done (needs another Play session, after the UI agent finishes)
- SKIP button check in the case cutscene (UiSkipClicks): not run; coordinator asked me to leave Studio in Edit and wait 25 min. Plan: `DbgCaseCutscene:Fire({vehicleId="HotRod", rarity="Epic", caseTier="NitroEngine", forceFull=false})`, wait 1 s, click SKIP >> with user_mouse_input, read `UiSkipClicks`.
- Perfect-timing and Real-ragdoll comparison runs; rank-6 ice runs (blocked by the finding above); 10-break couch run.
- Re-run the whole series after fixes 1-2.
