# Builder: map stop spots for Epic+ (02.11.2026)

Source: lead task (stop-spot fix). Inputs: `coder-calibration-v2.md`, `calibration_runs_v2.csv`, `tester-balance-calibration.md`, `builder-zones-4-8.md`, contracts §12, §27, §34.
Only `Workspace.Map` changed (Studio Edit). No code, no commits. Zone lengths and `TopDepth`/`BottomDepth`/`GateRank`/`GateLaunchSpeed` attributes are unchanged. **Daniil: press Ctrl+S in Studio.**
Play: 2 sessions (both stopped, Studio left in Edit). Screenshots: `screen_capture` timed out again (known issue), so no images.

## Result (Lv1, Good timing 0.62, dev rank = own rank, lanes 2/3)
Final batch = session 2, map as shipped except the two last moves below (Pendulum_4, Geode_6), 9 runs:

| Vehicle | Allowed zone | Run 1 (m / zone) | Run 2 | Run 3 | In allowed zone |
|---|---|---|---|---|---|
| Epic Hot Rod | 4 (507–900) | 887 / 4 | 891 / 4 | 897 / 4 | **3/3** |
| Legendary Big Red 07 | 5 (900–1200) | 1197 / 5 | 1074 / 5 | 885 / 4 | **2/3** |
| Mythic Dragon Truck | 6 (1200–1550) | 1548 / 6 | 1547 / 6 | 1191 / 5 | **2/3** |
| **Epic+ total** | | | | | **7/9 = 78 %** (v2 verification: 2/6 = 33 %; v2 25-run sample: Epic 44 %, Legendary 22 %, Mythic 0 %) |

- Stop depth inside the allowed zone: Epic 887–897 (97–99 % of zone 4, bounce at gate 5), Legendary 1074–1197 (58–99 %), Mythic 1547–1548 (99 %, bounce at gate 7).
- The 2 misses: Legendary 885 (lost speed between boost rows 7 and 8, 15 m before gate 5); Mythic 1191 (hit `Pendulum_4` at 300 studs/s, 70 studs before gate 6). **Pendulum_4 was moved after this batch (below), not re-verified.**
- Session 1 (map before zone 4 chute-A rows, boost 60), 9 runs: Epic 737 / 724 / 714 (3/3, zone 4 at 53–59 %), Legendary 1198 / 726 / 1198 (2/3), Mythic 1544 / 1545 / 1064 (2/3) = 7/9 too.
- **Old Mine: 0 Epic+ stops in zone 3 in all 27 Epic+ runs of both sessions** (v2: 11 of 25 Epic+ stopped at 426–480 m). The 426 / 438–443 / 464–480 m spots did not reappear.
- Sanity (session 2): Rare Old Taxi 501 / 501 (gate-4 bounce, zone 3); Uncommon Golf Cart 404 (gate 3) = same as before. Common not run (zone 1 untouched).
- Flight times 25–59 s (longest session-1 Legendary 59 s). Console: no script errors; one `вылет из карты 896 → 891` warning on an Epic hitting the locked gate 5 at ~290 studs/s (paid correctly at 891). One Epic run in session 1 (before the tracer) left the map near 430 m and was paid at 201 m; cause not found, not reproduced in the next 25 runs.

## What changed where
### Old Mine (Zone_3)
- `X_SupportProp_1..4` (426 m left, 438–443 m right, 457–469 m): moved flush against the wall (post at x = ±46.6, inside the rubble fillet) and made **decor**: CanCollide/CanTouch/CanQuery off, `Bumper` tag and `BumperForce` removed, models moved to `Zone_3.Decor`. They stay visible as wall supports.
- All plank ramps (`PlankRamp`, `OverturnedCart_1/2`, `X_OverturnedCart_3/4`, `X_RailFork_1/2`, `Bumper`): height 4–6 → 2 studs (bottom kept on the floor). Before, the ramp top was about level in world space (floor 10–11° vs ramp +10–14°), so slow bodies parked on it; now it is a gentle kicker that still slopes downhill. Cart bodies/wheels lowered 3.2 to sit on the lower ramps.
- 3 `Geometry.RailKicker` wedges (untagged 2-stud lips, incl. the 417 m spot right after gate 3): decor (no collision).
- `X_OreHeap_2` (480 m): heap moved to x = −46.5 (against the left wall), so every contact pushes toward the chute centre; no pocket between heap and wall.
- `X_Rockfall_1`: rock cluster 5 studs toward the centre (gap to the fillet 7.5 instead of 2.5).
### Forest (Zone_2), 268 m wedge
- `FallenLog_1` lay along the slope 2.5 studs from the fillet toe: a long V-channel. Moved 8 studs toward the centre (gap 10.5).
### Wall pockets in zones 4–7 (same pattern as the Old Mine props)
Obstacles 1–3 studs from the fillet toe moved flush into the wall (collider edge at |x| ≈ 43, still `Bumper`, centre inside the fillet so contacts deflect to the centre) or further from it:
- Crystal Caves: `CrystalPillar_1..4` (x ±47); `Geode_2` x 36 → 30, `Geode_5` x 34 → 29.
- Lost City: `Column_1..5` (x ±46.5).
- Ice Caves: `IceSpikes_1..4` (x ±47.9); `Snowdrift_1` x −30 → −24.
- Magma: `BasaltColumns_1..4` (outer column x ±45.6).
### Sticky fillets and obstacles (all zones 2–8)
Floor/wall fillets (`RubbleFillet`, `MossFillet`, `Fillet`) were plain Plastic (friction 0.3, weight 1) because `TunnelPhysics` only handles `Floor_ / WallL_ / WallR_ / FunnelWall / SandFillet`. Bodies sliding along a wall sat on them. Set in the map:
- Fillets (zones 2–8, 294 parts): `CustomPhysicalProperties` friction = the zone's `ZoneFriction` value {0.10, 0.12, 0.20, 0.38, 0.06, 0.50, 0.55}, elasticity 0.15, FrictionWeight 20 (same as the floor). Attribute `SlipFriction` marks them.
- Colliding obstacle parts in zones 3–8 except CrashPads and Bouncers (169 parts): friction min(zone friction, 0.10), elasticity 0.15, FrictionWeight 20 (§12: obstacles deflect, do not grip).
### Gate approaches (zones 4 and 5): boost rows + no bumpers
Measured cause: zone friction 0.20 (zone 4) and 0.38 (zone 5) is above the chute slope (8–12°, tan 0.14–0.21), and the crash pads after each drop take about half the speed per hit. So every body decelerates in these zones, and Legendary/Mythic stopped 70–290 studs before gates 5/6 (v2: 868–893, 1170 m). Steepening the last 40 m is not possible without moving the gate depths, so the map now carries bodies to the gate with **full-width boost rows**:
- New `Obstacles.GateRunBooster_N` (Model; `BoostPad` Part 86 × 0.6 × 12, CanCollide off, CanTouch on, tag `Booster`, `BoostSpeed`, `Material`), plus neon chevrons and edge rails (decor) in the zone's style (Crystal: violet pad, cyan chevrons; Lost City: teal pad, gold chevrons, metal edges). They read as a lit runway that leads to the gate.
  - Zone 4: 8 rows, `BoostSpeed` 75, at z −1755 / −1803 / −1845 (chute A), −1955 / −2032 / −2089 (crash pads after the ledge), −2165 / −2250 (runout). `CrystalBooster_2` removed (row 5 replaces it at the same spot).
  - Zone 5: 10 rows, `BoostSpeed` 110 (friction 0.38 needs about 80–100 studs per boost), at z −2420 / −2500 / −2580 / −2620 / −2660 (chute A), −2775 / −2868 / −2945 / −3025 / −3132 (chute B, last row 20 studs before gate 6).
- After the batch: `Pendulum_4` (Lost City) moved from 70 studs before gate 6 to chute A (z −2460; `SwingPivot` attribute moved with it). `Geode_6` (Crystal) moved from 76 studs before gate 5 to (−30, −2125). Check: no Bumper is within 80 studs before gates 5/6 except the wall-flush `Column_5`.
- Gate rule from §27 kept: no blocking obstacle within 40 studs before any gate; boost pads are non-colliding.

## Side effects / for lead and coder
1. **Stop depth now clusters at the bottom of the allowed zone** (Epic at gate-5 bounce 887–897; Legendary often at 1197; Mythic at 1547). The balance-v3 within-zone speed bands are mostly replaced by "boost to the gate, bounce if locked". Money per run rises with depth (`DepthPayPerZone`): Epic about +170 m vs v2 (≈ +$170), Legendary up to +130 m in zone 5 (≈ +$400). Coder: re-check `StopZoneBonus` / `DepthPayPerZone` with this map.
2. Cleaner alternative (lead decision): lower `Slide.ZoneFriction[4]`/`[5]` below the chute slope and I remove some rows. The rows are separate models, so they can be deleted or have `BoostSpeed` changed without touching anything else.
3. Bodies reach gates fast (290–300 studs/s with stacked boosts, capped by MaxSpeed). A locked gate handles it (bounce + catch), with one harmless `вылет из карты 896 → 891` warning.
4. Rare now reaches the gate-4 bounce in both test runs (501 m; v2 438–501): ≈ +$40–60 depth pay, within noise of its 1.00 ratio.
5. Old Mine is still slow (bodies spend 15–20 s in zone 3 at 10–60 studs/s), but no longer stops them.
6. **Coder:** add `Fillet` (covers RubbleFillet / MossFillet / Fillet) to `TunnelPhysics` PREFIXES so fillets follow `ZoneFriction` automatically; until then the friction values are baked in the map (change both together).
7. Remaining stop pattern: Epic/Legendary landing near the right wall after zone 4's entry drop (x ≈ 37–41) and creeping on the pads. Chute-A rows fixed most cases; one Legendary still stopped between rows 7 and 8.
8. Visual check needed (no screenshots): Crystal rows partly under `CrystalCluster_3/4` and `CrystalBouncer_2`; lowered cart ramps with carts on top. Camera: Edit (0, −250, −2120) → (0, −295, −2290) for the zone 4 runway, (0, −560, −2900) → (0, −600, −3150) for the zone 5 runway.

**Daniil: press Ctrl+S in Studio to save the place.**
