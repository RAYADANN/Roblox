# Coder: calibration fixes (02.11.2026)

Source: `docs/reports/tester-balance-calibration.md` (lead approved fixes 1, 2, 3, 5 + gate 3 launch speed). No commits.
Checks: `lune run tests` 114/114 (+2 new); stylua on my files; selene 0 new errors (2 old errors are in UI files `ui/v2/DevImageLoader`, `ui/v2/Images`, not mine); `rojo build` OK.
Play: 1 verification session (6 runs) + 1 aborted run, see "Rojo" below. Studio left in Edit.

## Values before / after
| Key | Before | After |
|---|---|---|
| Bumper physics | velocity = tangent + n × BumperForce (armor ignored) | + armor returns part of the lost speed: `exit = after + (before − after) × armor` (`BumperLogic.exitSpeed`) |
| `Obstacles.BumperForce` | 45 | **70** |
| `Obstacles.BumperSlideMin` (new) | — | 5 (head-on hit: the kept speed goes down along the dome surface instead of backward) |
| `Slide.ZoneFriction[3]` Old Mine | 0.22 | **0.12** |
| `Slide.ZoneFriction[4]` Crystal Caves | 0.30 | **0.20** |
| `Slide.ZoneFriction[6]` Ice Caves | 0.02 | **0.06** |
| `Zone_3.RarityGate.GateLaunchSpeed` (map attribute) | 90 | **110** |
| `CarParts.CoinsPerPart` | 4 | **8** |
| `Rewards.CoinsPerStud` | 0.1 | **0.25** |
| `Bones.Types` Ribs / Arm / Leg | 3 / 4 / 5 | **4.5 / 6 / 7.5** (×1.5; price is rounded after the zone/impact multiplier) |
| `Bones.ZoneMult`, `Gates.LaunchSpeedK` | unchanged | unchanged |

Armor per rarity was already in `Balance.Rarity` (Common 0, Uncommon .08, Rare .15, Epic .30, Legendary .42, Mythic .52) + `ArmorPerWeight × (W − 3)`, the same `hooks.armor` that Breakables use. Mythic head-on at 303 now exits at ≈ 70 + 233 × .52 ≈ 191 (was 45). Common/armor 0 is unchanged apart from the stronger push (70).

**Gates still enforce rank.** Bumper speed does not touch the gate check: `ObstacleReactor` RarityGate checks `GateRank <= reachZone`, the server clamps depth/money to the allowed zone (`RunManager` gate clamp + `payZone`). Test `bumper: armor does not open gates` (Rare rank 3 → reach 3, zone 4 blocked). In Play every run stopped in or before its allowed zone.

## Files
- `src/shared/logic/BumperLogic.luau` (new, pure) — `exitSpeed(before, after, armor)`.
- `src/client/flight/ObstacleReactor.luau` — Bumper branch uses `_bumperExit` (armor, slide-down direction, capped at max(MaxSpeed, speed before)).
- `src/shared/config/Balance.luau` — values above.
- `tests/Ability.test.luau` — bumper armor test, gate-rank test; ice test changed: Ice Caves is now slipperier than zones 3–8 (not "lowest of all": Junkyard 0.03 < 0.06). **Contract §31 wording "Ice Caves — slipperiest floor of all" is no longer true — lead please update.**
- `tests/Bones.test.luau` — Ribs limit total uses the rounded price (4.5 → 5 per bone in zone 1).
- Map (Studio Edit): `Workspace.Map.Tunnel.Zone_3.RarityGate` attribute `GateLaunchSpeed` 90 → 110 (attribute only). **Builder: keep 110 in your map; lead/Daniil: save the place.**

## Rojo
Rojo was not syncing (Studio still had the old Balance/ObstacleReactor, no BumperLogic; UI files synced at 23:11 were fine). The first Play run used old code (HotRod 425 m, Slow) and was discarded. I copied my 3 changes into Studio Edit by script (BumperLogic module + the same edits in Balance and ObstacleReactor, without the long comments). **Reconnect Rojo** — the disk files are the source of truth and will overwrite these copies.

## Verification (Play, Good timing via DbgAutoTiming 0.62, Lv1, no mutation, money mult forced ×1 as in the tester series, lanes 2/3)
Money = the server's run total (`[Reward] +$…`, bones + parts + depth + hits), zone unlock bonuses excluded.

| Case | Allowed zone (depth) | Run | Depth m | Zone | Money $ | Mean $ | Target $ | Ratio now | Ratio before |
|---|---|---|---|---|---|---|---|---|---|
| Epic Hot Rod Lv1 | 4 (507–900) | 1 | 866 | 4 (91 %) | 1331 | 1081 | 1856 | **0.58** | 0.22 |
| | | 2 | 442 | 3 | 831 | | | | |
| Legendary Big Red 07 Lv1 | 5 (900–1200) | 1 | 1070 | 5 (57 %) | 1348 | 1586 | 4805 | **0.33** | 0.10 |
| | | 2 | 731 | 4 | 1823 | | | | |
| Mythic Dragon Truck Lv1 | 6 (1200–1550) | 1 | 874 | 4 | 1784 | 4465 | 12051 | **0.37** | 0.05 |
| | | 2 | 1544 | 6 (98 %, at gate 7) | 7145 | | | | |

- Zone 3 wall is gone: 5 of 6 runs passed Old Mine (before: 1 of 20 Epic+ runs). 3 of 6 reached their allowed zone and stopped deep in it (57–98 %); 2 stopped one zone short (in Crystal Caves), 1 still stopped at 442 m in Old Mine.
- Console: no script errors (only the known DataStore/EditableImage Studio messages).

## Not within ±30 % yet
Ratios 0.58 / 0.33 / 0.37 (was 0.22 / 0.10 / 0.05). Two causes:
1. Spread of stop depth: half of the runs still stop one zone above the allowed one, and money = ZoneMult of the stop zone (Crystal Caves ×11 vs Lost City ×25 / Ice ×55).
2. Even in the right zone the run pays less than the formula: Legendary in zone 5 $1348 (target 4805, 0.28), Mythic in zone 6 $7145 (0.59).
Next step (not applied, needs lead): re-run the full tester series with these physics (2 runs is too noisy), then raise money keys for rank ≥ 4 (e.g. bone prices in deep zones or `ZoneMult[5..6]`) using the new per-zone means.

## New issue found: bumper "pinball" in Crystal Caves (proposal, not applied)
Two runs bounced dozens of times between `CrashPad_5..8` / `CrashPad_14..16` in zone 4 at low speed: Hot Rod 114 hits in 65 s, Big Red 132 hits (best combo 68) in a ~90 s run. A bumper pushes 70 studs/s along the normal even when the body arrives at 5–10 studs/s, so two facing pads juggle the body until the timeout. This makes runs long (cycle target 30–65 s) and money noisy.
Options for lead/Daniil:
- (a) Code: bumper normal push = min(BumperForce, max(BumperMinPush ≈ 20, incoming normal speed × 1.2)) — slow bodies get a soft push and settle. Recommended.
- (b) Builder: fewer facing CrashPads in zone 4, or tag some as `StopSurface` instead of `Bumper`.
- (c) Lower `BumperForce` back to 45–55 (but this weakens fix 1 for fast bodies).

## Wedge spots for the builder (from tester)
Stuck detector (`Balance.Stop.StuckTime` 3 s / `StuckRadius` 4) already ends these runs cleanly (stop reason `Stuck`, paid at that depth). Builder please check:
- **417 m** (Old Mine, right after gate 3) — Old Taxi Lv1, 0 hits, 5 s flight.
- **268 m** (Forest) — Old Taxi Lv10.

## Contract changes
- `Balance.Obstacles.BumperSlideMin` (new key). Bumper now uses body armor like Breakable (contracts §12 bumper text: "pushes along the normal, keeps tangent speed; heavy/rare bodies keep part of the lost speed").
- §31: Ice Caves no longer the slipperiest floor of all (0.06; Junkyard 0.03).
