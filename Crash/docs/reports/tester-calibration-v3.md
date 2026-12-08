# Tester: calibration v3 after the pocket/escape fix (02.11.2026)

Nothing in code or map changed. 1 Play session (of 2), 70 attempts, 37 valid runs (CSV `docs/balance/calibration_runs_v3.csv`). Play stopped, Studio in Edit, `workspace.DbgMockData` set for the session and removed again. No save.

## Method
Runtime-only server Script `TesterHarness` (gone with Play): adds the vehicle with `SessionStore.addVehicle`, sets level, selects it, `RunManager.debugStart` on lanes 2/3 alternately, client `DbgAutoTiming 0.62` (Good), `DbgAutoClose`, Soft ragdoll. Vehicles: Epic Hot Rod, Legendary Big Red 07, Mythic Dragon Truck (Lv1 / Lv10). Money = `+$N` in the server Reward log, divided by `runMult` (1.04-1.08: Index grows as vehicles are added; Index was not reset). Position = ragdoll root when the result arrives; zone / path % from the gate z (gate 2..8 = -540, -1010, -1481.5, -2325.3, -3171.7, -4097.2, -5022.7). Stop reason = nearest non-floor parts within 14 studs + position. Targets = balance-v3 §1.4 (Epic 1856/2807, Legendary 4805/7267, Mythic 12051/18223; Dragon Truck is a Star profile, so its real target is x1.2).
Caveat: 33 of 70 attempts timed out (160 s without a result, mostly because Play stalls between MCP calls) and are not in the data; they are not counted. Out-of-map among them cannot be excluded (see below).

## Summary
| Cell | Runs | In own zone | Mean stop path % (all) | Mean depth m | Mean $/mult (vs target) | In-zone $ (vs target) |
|---|---|---|---|---|---|---|
| Epic Lv1 | 6 | **6/6 = 100 %** | 84 | 885 | 1616 (0.87) | 1616 (0.87) |
| Epic Lv10 | 6 | **6/6 = 100 %** | 89 | 889 | 2210 (0.79) | 2210 (0.79) |
| Legendary Lv1 | 6 | **2/6 = 33 %** | 58 | 906 | 3634 (0.76) | 5243 (1.09) |
| Legendary Lv10 | 6 | **3/6 = 50 %** | 71 (in-zone 86) | 998 | 5750 (0.79) | 8503 (1.17) |
| Mythic Lv1 | 7 | **4/7 = 57 %** | 80 | 1196 | 7843 (0.65; 0.54 of x1.2) | 11331 (0.94) |
| Mythic Lv10 | 6 | **3/6 = 50 %** | 73 | 1331 | 13552 (0.74) | 16459 (0.90) |

- Target >= 70 % in own zone: Epic passes; **Legendary 42 % (5/12), Mythic 54 % (7/13) fail**. Epic+ overall 24/37 = 65 %. Compared with the speed-band run (30 % / 25 %) Legendary/Mythic improved, still far from target.
- Lv10 deeper than Lv1? Mean depth: Epic +4 m (path 84 -> 89 %, equal within noise), Legendary +92 m (path 58 -> 71 %), Mythic +135 m but path 80 -> 73 % (Lv10 pockets in Ice: 2 of 3 zone-6 Lv10 stops are mid-zone at IceSpikes). Epic: no real separation (stops spread 80-96 % at both levels).
- Lv10 / Lv1 money (money/mult): Epic **1.37**, Legendary **1.58** (in-zone 1.62), Mythic **1.73** (in-zone 1.45). Target 1.3-1.6: Epic and Legendary in range, Mythic all-runs above (driven by Lv1 misses), in-zone in range.
- Money vs balance-v3 at Lv1 (+-30 %): Epic 0.87 OK, Legendary in-zone 1.09 OK (all runs 0.76 OK), Mythic in-zone 0.94 OK (all runs 0.65 / x1.2 Star = 0.54 outside, caused by stops below the own zone). Lv10: Epic 0.79 OK, Legendary in-zone 1.17, all runs 0.79; Mythic in-zone 0.90, all runs 0.74 (OK). Stops outside the own zone pay 0.17-0.6 of target (worst: Mythic Lv1 at 469 m = 0.17, Legendary Lv10 in zone 4 = 0.36-0.48).
- Out of map: **0** in the 37 valid runs (all stops `insideTunnel`, no `вылет` log line). The 33 timed-out attempts are unexplained; if they hide out-of-map bodies it was not visible (no pay line, no result).

## Pocket / wall stops (position x, z; nearest parts with distance)
| Run | x, z | Zone | Nearest parts |
|---|---|---|---|
| Legendary Lv1 | -44, -2493 | 5 (path 20 %) | Column_1 shaft @16, GateRunBooster_2 @45 (left wall column; its deflector did not save it) |
| Legendary Lv1 | 37, -1784 | 4 chute A | Geode_2 dome @16 (the moved Geode_2: still a stop), CrashPad_8 @48 |
| Legendary Lv1 | -40, -1744 | 4 chute A | CrystalPillar_1 column @20 (deflector area), CrashPad_8 @42 |
| Legendary Lv10 | -29, -1512 | 4 entry, 30 studs after gate 4 | only DropFace (z -1495) far; ledge lip below gate 4 |
| Legendary Lv10 | 38, -2917 | 5 (70 %) | Column_4 shaft @19, AwningBouncer_2 @22 |
| Mythic Lv1 | 10, -1260 | 3 Old Mine | PlankRamp @16 (known spot, 469 m) |
| Mythic Lv1 | 37, -3630 | 6 (50 %) | IceSpikes_2 @15, CrashPad_13 @40 |
| Mythic Lv10 | -39, -3441 | 6 (29 %) | IceSpikes_1 @17, CrashPad_8 @40 |
| Mythic Lv10 | -41, -3782 | 6 (66 %) | IceSpikes_3 @17, CrashPad_16/17 @45 |
| Mythic Lv10 | 42, -2935 | 5 (72 %) | GateRunBooster_8 pad @43 (right wall) |
So the wall-column deflectors (zones 4, 5) and the zone-6 IceSpikes still stop bodies; Ice spikes are the main Mythic pocket (3 of 3 mid-zone zone-6 stops).

## Biggest remaining problem: zone-4 runout stops of Legendary/Mythic (8 runs)
Legendary Lv1 x2, Legendary Lv10 x2, Mythic Lv1 x2, Mythic Lv10 x0 (zone 5 stops: 2) stopped at z -2160 .. -2265 in the same band as Epic. Positions repeat: x +25..+32, z -2155..-2175 (GlassPane_2 + CrystalCluster_8, 7 runs incl. Epic) and x -37..-41, z -2160..-2190 (left wall, no prop within 14 studs, 5 runs). The runout has 60-165 studs left to gate 5 (z -2325). `BoostPassSpeed 200` does not carry them there. Also Mythic Lv10 stopped twice just before gate 6 (z -2935 .. -3132, zone 5), Legendary/Mythic gate bounces are fine.
Epic bands: stops at 80-96 % of zone 4, three on the gate-5 net (z -2286..-2294) - no longer a single gate-5 bounce, as intended.

## Camera
Client monitor (camera-to-body offset change > 12 studs per frame while Flying) ran only for the last 4 runs (2 Epic Lv10, 2 Legendary Lv10, all in zone 4/5): **0 events**. No camera jumps near EscapeBlocker walls were observed, but that sample did not include zone 1-3 caps or Mythic flights. Screenshots: none taken (edit-time `screen_capture` is not usable during Play).

## Notes for lead / builder / coder
1. Builder: GlassPane_2 / CrystalCluster_8 at ~(28, -2160) and the left wall band x -40, z -2160..-2190 (no prop - wall/fillet contact with DeflectorFillet?) stop most zone-4 runout rolls; Column_1 (zone 5 left), Column_4 (zone 5 right), CrystalPillar_1, Geode_2 (chute A), zone-6 IceSpikes_1/2/3, PlankRamp (Old Mine) are the remaining pockets.
2. Coder: Lv10/Lv1 money is in range; Mythic/Legendary Lv10 stops outside the own zone pay 0.36-0.54 of target.
3. Harness: Play needs back-to-back MCP calls; ~47 % of attempts timed out. A server-side `DbgPhase` is not visible (client attribute).
