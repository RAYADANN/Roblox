# Coder: calibration v2 — pinball fix + money by zone (02.11.2026)

Source: lead task (pinball fix a, calibration batch, money retune, re-verify). Inputs: `coder-calibration-fixes.md`, `tester-balance-calibration.md`, `balance-v3.md` §1.4, contracts §34. No commits.
Checks: `lune run tests` **117/117** (+3 new); stylua on my files; selene on my files 0 errors / 0 warnings; `rojo build` OK.
Play: **2 sessions** (session 1: 20-run batch + 3 in-session physics experiments, 20 runs; session 2: 12-run verification). Studio left in Edit. Raw data: `docs/balance/calibration_runs_v2.csv` (52 runs).

## Rojo / Studio
Rojo still not syncing. I wrote my changed modules into Studio Edit by script **exactly as on disk** and checked each one by byte length and a hash (identical to the disk file):
`ReplicatedStorage.shared.config.Balance`, `shared.logic.BumperLogic`, `shared.logic.EconomyLogic`, `StarterPlayerScripts.client.flight.ObstacleReactor`, `ServerScriptService.server.economy.RewardService`, `server.run.RunManager`.
(Balance in Studio is now the full disk file, including the long comments the previous coder had left out.) Disk is still the source of truth — **reconnect Rojo**.

Studio note for agents: while nobody is at the PC, the Studio Play session only advances while an MCP call is running (game time stood still between calls). Long series must keep a call open (`task.wait(55)` loops), otherwise runs hit `ride_timeout`.

## 1. Pinball fix (lead decision a)
`BumperLogic.pushSpeed(force, incoming, minPush, gain) = min(force, max(minPush, incoming × gain))`, new keys `Obstacles.BumperMinPush = 20`, `Obstacles.BumperPushGain = 1.2`. Used in `ObstacleReactor._bumperExit` before the armor step (§34 armor logic unchanged).

**`incoming` = full body speed, not the normal component** (deviation from the literal formula, measured):
| Variant (session 1) | Epic in allowed zone | Legendary | Mythic | Max hits / run |
|---|---|---|---|---|
| incoming = normal speed `|v·n|` (literal) | 0 / 4 | 0 / 4 | 1 / 4 | 53 |
| incoming = body speed `|v|` (shipped) | 2 / 3 | 1 / 3 | 0 / 2 | 59 |
With the normal component, fast bodies on glancing hits lost the 70 push they had in §34 and stopped in Old Mine (Epic 4/4 at 426–439 m). With body speed, fast bodies get the full BumperForce exactly as in §34, and only slow bodies (< 17 studs/s) get the soft 20 push — which is the pinball case (5–10 studs/s).

Pinball result: in 32 runs with the shipped variant no run had 100+ hits (max 59 hits in normal physics; one 94-hit / 74 s run happened only in the low-friction experiment C, not shipped). Crystal Caves runs now end at 714–893 m in 22–42 s instead of 65–90 s loops. Fast-body behaviour of §34 is unchanged (same push 70 + armor).

## 2. Batch before retune (session 1, batch 1, Lv1, Good 0.62, lanes 2/3, money normalised to ×1)
| Rarity | Runs | Mean $ | Target | Ratio | In allowed zone | Mean flight s |
|---|---|---|---|---|---|---|
| Common Shopping Cart | 2 | 166 | 114 | 1.45 | 2/2 | 7.5 |
| Uncommon Golf Cart | 2 | 321 | 286 | 1.12 | 2/2 | 15.1 |
| Rare Old Taxi | 4 | 464 | 740 | 0.63 | 4/4 | 20.5 |
| Epic Hot Rod | 4 | 506 | 1856 | 0.27 | 0/4 | 14.4 |
| Legendary Big Red 07 | 4 | 1013 | 4805 | 0.21 | 0/4 | 32.0 |
| Mythic Dragon Truck | 4 | 2279 | 12051 | 0.19 | 1/4 | 28.9 |
Common was already +45 % (CoinsPerPart 8 + CoinsPerStud 0.25 from the previous pass), so it was retuned too.
Even runs that stopped in their own zone paid far below target (Legendary in zone 5: 0.29, Mythic in zone 6: 0.38): bones mostly break in the first zones and hit their per-run limits there, so `ZoneMult` of the stop zone barely touches them.

## 3. Money retune (per-zone lever, ZoneMult unchanged)
`Rewards.CoinsPerStud` (0.25 per metre everywhere) is replaced by two per-zone tables (`EconomyLogic.zoneCoins`, paid in `RewardService.finishRun`, × money multiplier):
| Zone | 1 Junkyard | 2 Forest | 3 Old Mine | 4 Crystal | 5 Lost City | 6 Ice | 7 Magma | 8 Core |
|---|---|---|---|---|---|---|---|---|
| `DepthPayPerZone` ($ per metre inside the zone) | 0.05 | 0.5 | 1 | 1 | 3 | 6 | 12* | 25* |
| `StopZoneBonus` ($ for stopping in the zone) | 0 | 0 | 240 | 350 | 2600 | 5100 | 11000* | 24000* |
\* extrapolated (no run reached zones 7–8) — [Proposal], check with rank 7/8 runs.
- Stop zone = `RunManager.payZone` (server position, never deeper than the allowed zone), so gates still cap money. `finishRun` got a new last argument `stopZone`.
- Bones, parts, hits, `ZoneMult`, `Bones.Types`, `CoinsPerPart` unchanged.
- Fitted so a run that stops in its own zone pays the balance-v3 target: Junkyard 1.03, Forest 1.10, Old Mine 1.00, Crystal 1.00, Lost City 1.00, Ice 1.05 (re-priced batch-1 data).
- Friction / gate k: tested in session 1 and **not changed** — Old Mine friction 0.06 + Crystal 0.12 (experiment C) and stronger bumper armor ×1.7 (experiment D) did not move stop depths (Epic 1/2, Legendary 0/2, Mythic 0/2 each); the stops are at fixed map spots (below). ZoneFriction stays { 0.03, 0.10, 0.12, 0.20, 0.38, 0.06, 0.50, 0.55 }, LaunchSpeedK 0.95.

## 4. Verification (session 2, 2 runs per rarity, new code in Studio)
| Rarity | Run 1 (m / zone / $) | Run 2 | Mean $ | Target | Ratio before → after | In allowed zone | Mean flight s (cycle) |
|---|---|---|---|---|---|---|---|
| Common | 239 / 1 / 89 | 239 / 1 / 135 | 112 | 114 | 1.45 → **0.98** | 2/2 | 5.8 (13) |
| Uncommon | 404 / 2 / 317 | 404 / 2 / 288 | 302 | 286 | 1.12 → **1.06** | 2/2 | 14.3 (22) |
| Rare | 501 / 3 / 735 | 438 / 3 / 750 | 742 | 740 | 0.63 → **1.00** | 2/2 | 25.6 (33) |
| Epic | 713 / 4 / 1686 | 463 / 3 / 1079 | 1382 | 1856 | 0.27 → **0.74** | 1/2 | 31.4 (38) |
| Legendary | 876 / 4 / 3146 | 1063 / 5 / 5239 | 4192 | 4805 | 0.21 → **0.87** | 1/2 | 36.6 (43) |
| Mythic | 1069 / 5 / 6159 | 1170 / 5 / 5388 | 5774 | 12051 | 0.19 → **0.48** | 0/2 | 34.4 (40) |
Overall 8/12 runs (67 %) in the allowed zone; Epic+ 2/6. In-zone runs pay on target: Epic in zone 4 $1686 (0.91), Legendary in zone 5 $5239 (1.09). Longest flight 42.5 s, longest cycle 48.8 s (none > 75 s). Console: 0 script errors (only known DataStore/EditableImage Studio messages).

Larger sample (all 25 Epic+ runs with the shipped bumper, re-priced with the new money): Epic 0.72 (44 % in zone), Legendary 0.57 (22 %), Mythic 0.25 (0 %). So 2-run means are noisy; the real remaining gap is depth for Legendary/Mythic.

## Remaining gaps (need lead / builder)
1. **Depth for rank ≥ 4 is set by the map, not by speed.** Stops cluster at the same spots regardless of rarity, friction or armor (positions from a server sampler, `CSV note` column):
   - **426 m, x ≈ −42, z ≈ −1038** — wedge between `Zone_3.Obstacles.X_SupportProp_1` (Bumper post by the left wall) and the wall, 30 m after gate 3. 7 runs stopped exactly here (Epic, Legendary, Mythic). Same as tester's "417 m" spot.
   - **438–443 m, x ≈ +42, z ≈ −1121** — same pocket on the right: `X_SupportProp_2`. 4 runs.
   - 464–480 m — `PlankRamp`, `X_OverturnedCart_4`, `X_OreHeap_2` (Old Mine runout).
   - 714–730 m — Crystal Caves `CrystalBouncer_2` / `CrystalPillar_1` / `Geode_2` near the walls.
   - **868–893 m — 7–30 m before gate 5** (`CrashPad_16`, `CrystalCluster_7`, `CrystalPillar_3`): Legendary/Mythic slow down on the run-out and stop before touching gate 5, so they never get the gate launch. Same at **1170 m, 30 m before gate 6** (Mythic).
   **Builder:** remove/move the two SupportProp posts by the walls in Old Mine, and make the last 40 m before gates 5 and 6 steeper (or no Bumpers there) so bodies reach the gate. This is the main lever for the 70 % target; physics/money keys cannot fix wedge pockets.
2. **Mythic money (0.48 / 0.25)** is low only because no Mythic reached zone 6 in Play with the new code; the one zone-6 run (batch 1, 1514 m) re-prices to ≈ $12.6k (1.05). If lead wants realised means on target before the map fix, the alternative is a per-rank pay multiplier — **not applied**: it would over-pay once runs reach their zones.
3. Zones 7–8 money values are extrapolated (no data).
4. Wedge in Forest: one Mythic run stopped at 321 m (zone 2) — not reproduced.

## Files
- `src/shared/logic/BumperLogic.luau` — `pushSpeed` (new).
- `src/client/flight/ObstacleReactor.luau` — `_bumperExit` uses `pushSpeed(force, |v|, BumperMinPush, BumperPushGain)`.
- `src/shared/config/Balance.luau` — `Obstacles.BumperMinPush`, `Obstacles.BumperPushGain`; `Rewards.DepthPayPerZone`, `Rewards.StopZoneBonus` (replace `Rewards.CoinsPerStud`).
- `src/shared/logic/EconomyLogic.luau` — `zoneCoins(depth, zones, perMeter, bonus, stopZone)`, type `ZoneSpan`.
- `src/server/economy/RewardService.luau` — `finishRun(..., moneyMult, stopZone)`; depth money from `zoneCoins`.
- `src/server/run/RunManager.luau` — passes `stopZone` to `finishRun`.
- `tests/Ability.test.luau` — pinball push test. `tests/Economy.test.luau` — zoneCoins tests (per-metre + bonus, zone order, table length = zone count).
- `docs/balance/calibration_runs_v2.csv` — all 52 runs (batch, bumper mode, depth, stop zone, $, hits, flight, cycle, stop spot).

## Contract changes (for lead, §34 follow-up)
- `Balance.Obstacles.BumperMinPush = 20`, `BumperPushGain = 1.2`: bumper push = min(BumperForce, max(BumperMinPush, body speed × BumperPushGain)).
- `Balance.Rewards.CoinsPerStud` removed → `DepthPayPerZone` + `StopZoneBonus` (money for depth is per zone, stop zone = server pay zone).
- `RewardService.finishRun` signature: new last argument `stopZone`.
