# Builder: pockets, ledges, map escapes (02.11.2026)

Source: lead task after `coder-speedbands.md` (stop spots + builder rows), contracts §30, §34, §34b, `builder-stopspots.md`.
Only `Workspace.Map.Tunnel` changed (Studio Edit, each step is one ChangeHistory waypoint). No code, no commits, no files deleted. **Not saved: Daniil / lead, press Ctrl+S in Studio.**
Play: **none** (no documented one-command dev run harness; next calibration run verifies). Screenshots: **none** — `screen_capture` timed out again (known issue) and computer-use access had expired (needs the user's re-approval). Camera views to check are listed at the end.

## 1. Boost rows
Deleted: Zone_4 `GateRunBooster_7` (z −2165), `GateRunBooster_8` (z −2250); Zone_5 `GateRunBooster_9` (z −3025), `GateRunBooster_10` (z −3132).
Verified remaining `BoostPad` attributes: Zone_4 rows 1–6 (z −1755, −1803, −1845, −1955, −2032, −2089) BoostSpeed 0 / BoostLaunchFrac 0.75 / BoostPassSpeed 200; Zone_5 rows 1–8 (z −2420 … −2945) 0 / 0.68 / 190. Matches the report table.

## 2. Pockets (rule: no 3–12 stud gap between a prop and the wall/fillet)
Tunnel cross-section: wall inner face x = ±48, fillet toe x = ±43. Gap measured from the prop's colliding part to the fillet toe. Props moved along X only (Y/Z unchanged, floors are flat across X).

### Listed by coder
| Prop | Old pivot | New pivot | Gap before → after |
|---|---|---|---|
| Z4 `CrystalCluster_5` | (29.7, −125.4, −1857.3) | (22.7, …) | 7.7 → 14.7 |
| Z4 `CrystalCluster_4` | (−34.0, −116.8, −1808.4) | (−22.0, …) | 2.6 → 14.6 |
| Z4 `Geode_2` | (29.7, −121.5, −1789.4) | (21.7, …) | 6.5 → 14.5 |
| Z4 `CrystalPillar_1` | unchanged (wall-flush column) | + `DeflectorFillet_1` (below) | — |
| Z4 `Geode_6` (runout) | (−30.0, −277.5, −2125.0) | (−50.5, …), now **decor** in the wall, moved to `Zone_4.Decor` | removed from line |
| Z4 `Geode_5` (runout) | (29.3, −278.6, −2135.5) | (50.5, …), now **decor**, `Zone_4.Decor` | removed from line |
| Z5 `Pots_6` | (28.0, −567.5, −2901.2) | (10.0, …) — centre | 9.5 → 27.5 |
| Z5 `Column_4` | unchanged | + `DeflectorFillet_8` | — |
Geode_5/6: all parts CanCollide/CanTouch/CanQuery off, `Bumper` tag removed. Zone-4 runout now has no Bumper props near the walls (rows 7–8 are gone too), so the free roll after row 6 is clean.

### Sweep, zones 4–7 (same rule, found by script)
| Prop | Old X → new X | Gap after |
|---|---|---|
| Z4 CrystalCluster_1 / _2 / _6 / _7 | 30.5→22.5 / −27.5→−22.5 / 25.5→21.5 / −30.5→−24.0 | ≥14.5 |
| Z5 Pots_2 / _4 / _5 / _8 | −30.0→−23.5 / 31.5→22.5 / −26.3→−23.3 / 24.5→23.0 | ≥14.5 |
| Z5 TreasureChest_2 / _3 | 36.0→24.5 / 30.0→25.0 | ≥14.5 |
| Z5 AwningBouncer_1 | 28.0→22.0 (was 3.3 from the new Column_2 deflector) | 9 under-awning, see risks |
| Z6 Snowman_1 / _2 / _3 | 30.0→25.0 / −32.0→−25.5 / 28.0→25.0 | ≥14.5 |
| Z6 Snowdrift_1 / _2 / _4 / _5 (round mounds) | −23.6→−31.4 / 30.4→33.5 / −27.6→−31.4 / 30.4→33.5 | **0 (flush with the fillet toe)** |
| Z7 Obsidian_2 / _3 / _4 / _5 / _7 | −29.9→−24.3 / 25.7→23.2 / 27.4→22.9 / −36.6→−24.1 / 30.1→24.5 | ≥14.5 |
| Z7 BasaltColumns_5 | −32.1→−36.5 (flush) + deflector | 0 |
Prop-to-prop check after the moves: no new 3–12 gaps between solid props (only low bouncer pads, see risks).

### Wall-column deflectors (`DeflectorFillet_1..18`, in `Zone_N.Geometry`)
Every wall-flush column had a flat upstream face against the wall that stops a body sliding along the wall. Each now has a sloped deflector in front of it: a 2.5 × 14 × ~23 slab laid on the floor slope, from the wall face (x ±48.5) 20 studs upstream to 2.5 studs inside the column's inner edge (≈18° to the wall), so wall-sliders are pushed toward the centre. Same material/colour as the column. Name contains `Fillet`, so `TunnelPhysics` gives it wall friction (≤ 0.12) at server start; the same values are also baked (friction min(zone, 0.12), elasticity 0.15, weight 20). Attribute `DeflectsFor` = column name.
Columns: Z4 CrystalPillar_1–4; Z5 Column_1–5; Z6 IceSpikes_1–4; Z7 BasaltColumns_1–5.

## 3. Ledge DropFaces (zones 4–8, all 10)
Each `DropFace` top was +1.04–1.05 above the floor lip it sits under. Each lowered by 1.54–1.55 studs → top now 0.50 below the lip:
Z4 z −1495 (89.61→88.05), z −1887 (−138.08→−139.63); Z5 z −2339, −2693; Z6 z −3185, −3579; Z7 z −4111, −4505; Z8 z −5036, −5471.

## 4. Out-of-map escapes
Scan: rays from the tunnel centre (x 0 and ±30) sideways at heights 3–250 above the floor, every 2 studs of z from −270 to −6150.
Found:
- **Wedge-shaped windows right after every drop and at zone joints**: the upstream wall ends at the DropFace, the downstream wall leans away (pitched), leaving an opening that starts 6–21 studs above the lower floor and grows with height (≈20 studs wide at 100 up). 14 such slots: z −1500 (gate 4, matches the escape at −1505), −1892 (zone-4 ledge, matches −1937/−1954), −2320, −2344, −2698, −3166, −3190, −3584, −4092, −4116, −4510, −5018, −5042, −5476; plus gate joints z −947 and −1455 (open from 63–69 up).
- Side walls are only 46–95 above the floor in zones 1–3 (Forest 46–50, Old Mine ≈ 92) and 65–90 at zone ends below: fast bodies fly over (Old Mine −1171/−1353, zone 1/2 −512).
Added (`EscapeBlocker_1..346`, 344 parts, in `Zone_N.Geometry`, Transparency 1, CanCollide on, CanTouch off, CastShadow off, Locked, friction min(zone, 0.12) / elasticity 0.15 / weight 20, attribute `Note`):
- 30 slot blockers (both sides of each of the 16 slots above): 8-wide boxes at x ±52 (inner face = wall face ±48), from the lower floor to the top of the nearby walls + 160.
- 312 caps: a vertical box on top of every `WallL_/WallR_` and `FunnelWall*_2` in zones 1–8, inner face ±48, from the wall's lower top corner to its top + 170.
- Not capped: the yawed `FunnelWallL/R` at the launch entry (z −150…−290) — the entry stays open for launched cars.
Result: from z −270 to the bottom, no open path to the side lower than **219 studs above the floor** (Forest), ≥ 250 elsewhere. Nothing protrudes inside |x| < 48. No ceiling added (camera).

## Remaining risks / for lead
1. Not verified in Play. Tester: next calibration (6+ runs per cell, Epic/Legendary/Mythic) — watch for wall-pocket stops and `вылет из карты`.
2. Zone 6 snowdrifts are now flush mounds (round, Ice 0.06) — should deflect; check.
3. Low bouncer pads 5–9 studs from wall columns (Z4 CrystalBouncer_4 vs CrystalPillar_3; Z5 AwningBouncer_1 under-awning gap; Z6 Icicles_5 vs IceJellyBouncer_2 4 studs) and Z4 `GlassPane_3` (breakable pane from the right wall to x 21, 7.5 from CrystalCluster_3) were left as they were.
4. Zones 1–3 still have props 3–12 studs from the wall (barrels, stumps, logs, crates — list in the sweep script output); not touched (Common–Rare zones, not in this task).
5. Invisible caps above visible walls: a body flying very high bounces off "air" above the wall; rare. Camera: caps are CanQuery (required with CanCollide) — if the camera raycasts for occlusion it could pop when it swings outside the walls.
6. Coder: payout for out-of-map bodies (§34b) unchanged.

## Camera views to check (Edit)
- Zone 4 chute A + CrystalPillar_1 deflector: (0, −70, −1690) → (−10, −125, −1830).
- Zone 4 runout (geodes gone, rows 7–8 gone): (0, −250, −2100) → (0, −295, −2290).
- Zone 5 Pots_6 / Column_4 deflector: (0, −545, −2860) → (40, −575, −2920).
