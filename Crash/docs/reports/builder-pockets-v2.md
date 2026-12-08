# Builder: pockets v2 (02.11.2026)

Source: lead task after `tester-calibration-v3.md`; inputs `builder-pockets-02-11.md`, `coder-speedbands.md`, contracts §34b.
Only `Workspace.Map.Tunnel` changed, Studio **Edit** only (each step = one ChangeHistory waypoint named `builder-pockets-v2: ...`). No Play, no scripts touched, no src/ changes, no commits, no disk files deleted.
**Not saved: Daniil / lead, press Ctrl+S in Studio.** Screenshots: none (`screen_capture` timed out again, skipped as agreed).
No invisible colliders were added (§34b `EscapeBlocker_*` rule not triggered).

## 1. Zone-4 runout (Legendary/Mythic stops z −2160…−2265)
Diagnosis: floor and left wall are clean — raycasts every 2 studs at x −44…+40, z −2120…−2300 show a smooth 8°→6° floor, continuous fillets, no lip, no wall slope change. The left-wall stops (x −37…−41) were plain friction stops (ZoneFriction 0.30 > tan 8°). `MinerCamp` there is fully non-colliding. The right-side pocket was the 9-stud gap between `GlassPane_2` (x 6…34) and the fillet toe (x 43).

| Change | Old | New |
|---|---|---|
| `Zone_4.Obstacles.GlassPane_2` | pivot (20, −274.6, −2156.4), pane x 6…34, 9 from the fillet toe | (0, …) → pane x −14…14, 29 from both toes |
| `Zone_4.Obstacles.CrystalCluster_8` | (17.7, −276.7, −2179.1), hull x 12…23 | (9.7, …) → hull x 4…16, ≥27 from the toe |
| `Zone_4.Obstacles.CrystalBouncer_4` | x 26 (7.3 from the new DeflectorFillet_3 wedge) | x 19 → x 11…27, 14 from the wedge |

**New pass-only rows** (clones of `GateRunBooster_6`; attributes on `BoostPad`: `BoostSpeed 0`, `BoostLaunchFrac 0`, `BoostPassSpeed 200`, `Note`):
| Row | Pad centre | Purpose |
|---|---|---|
| `Zone_4.Obstacles.GateRunBooster_Pass2` | (0, −278.80, −2142.0), pitch −8°, 86 × 12, on Floor_18 | runout: carries Legendary/Mythic the last 180 studs to gate 5. 12 studs upstream of the moved GlassPane_2. |
| `Zone_4.Obstacles.GateRunBooster_Pass1` | (0, −64.67, −1516.0), pitch −12° (re-pitched to the floor), on Floor_2 | zone-4 entry: the Legendary Lv10 stop at (−29, −1512) is 17 studs after the gate-4 drop on a clean 12° floor with no prop — a body that lost its speed on landing never restarts at 0.30 friction. Pass-only, so Epic is not affected. |
Epic gets delta 0 on both rows (frac 0, pass only for reachZone > 4). Visuals made subtle: chevrons removed, pad Transparency 0.85, edges 0.75.
**Coder note:** `ObstacleReactor` still calls `Feedback.play("boost")` and gives helper combo points on every Booster touch, even when `delta == 0`. For Epic bodies these two rows will flash the boost feedback without boosting. Suggest skipping feedback/combo when `delta <= 0` (code change, not mine).

## 2. Remaining pocket stops
### Deflectors were the pocket (Column_1, Column_4, CrystalPillar_1, GateRunBooster_8 edge)
The old `DeflectorFillet_N` was a 2.5-wide vertical slab running at 20° from the wall to the column. Behind it (wall side) was an open triangle **0 → 5.5 studs wide**, i.e. a 3–12 pocket that a body could drop into (the tester's Column_1 stop at x −44 is 2.4 studs on the *wall side* of the slab line).
All 14 column deflectors were replaced by a **sloped WedgePart** with the same name, material, colour, physical properties, attributes (`DeflectsFor`) and tags:
- front edge on the floor along the old deflector's face line (from the wall face 2 studs upstream to 2.5 studs inside the column's inner edge, +1 stud into the column);
- slope face rises 34 studs over 12 (≈70°) toward the wall, back buried in the wall → no gap behind it, no flat top a body could rest on;
- at the column it covers the column's upstream face up to ≈20 studs above the floor (old slab: 14).
| Zone | Deflectors | Columns |
|---|---|---|
| 4 | DeflectorFillet_1–4 | CrystalPillar_1–4 |
| 5 | DeflectorFillet_5–9 | Column_1–5 |
| 7 | DeflectorFillet_14–18 | BasaltColumns_1–5 (18 is the flush one, yaw −32°) |
Verified by raycasts at Column_1 and Column_4: sideways rays at 0.5–30 studs above the floor hit the wedge or the column, never a gap; down rays behind the face line hit the wedge slope (normal 0.80 / 0.57), not the floor.
Names still contain `Fillet`, so `TunnelPhysics` keeps giving them wall friction (≤ 0.12). The wedge back pokes up to ~3 studs past the outer wall face (outside, hidden by the shelves).
Zone-5 `GateRunBooster_8` pad-edge stop (42, −2935): no prop within 14 studs except Column_4 (14 upstream) — covered by the new Column_4 wedge. Row 8 itself not moved (coder's placement).

### Other spots
| Spot | Old | New |
|---|---|---|
| Z4 `Geode_2` (chute A, 37, −1784) | pivot (21.7, −121.5, −1789.4). Real pocket: box between `GlassPane_3` (wall-flush, x 21…43, z −1770) and the geode (z gap 10.6) and the wall | (4.0, −122.5, −1795.0), dome x −2.5…10.5. Gaps: CrystalCluster_3 15, CrystalCluster_4 13, GlassPane_3 19 (diag). |
| Z4 entry ledge (−29, −1512) | no geometry fault (DropFace already 0.5 below the lip) | `GateRunBooster_Pass1` (above) |
| Z3 `PlankRamp.Ramp` (Old Mine, 10, −1260) | WedgePart height 2: ramp surface only ≈6° downhill (tan 0.105) < zone-3 friction 0.12 → slow bodies park on it | height **0.6** (bottom kept on the floor, pos (10, 127.68, −1276.3)) → surface ≈8.5° (tan 0.15) > 0.12, still a small kicker lip |
| Z6 `IceSpikes_1–4` | wall bumpers (one colliding `Spike` each, `Bumper` tag) + thin deflectors | **decor**: moved 5 studs into the wall (x ±46.4/49.4 → ±51.4/54.4), all parts CanCollide/CanTouch/CanQuery off, tags removed, moved to `Zone_6.Decor`. `DeflectorFillet_10–13` (their slabs) **deleted** — nothing left to deflect, and they were the same pocket shape. Zone 6 now has no wall prop in the line. |
| Z5 `Gong_2` | x −26.2 (11.3 from the fillet) | x −24.7 |
| Z5 `AwningBouncer_1` | x 22.0 (11.9 from the new DeflectorFillet_6 wedge) | x 20.5 |

## 3. Zones 1–3 sweep (non-breakable props 3–12 studs from the wall/fillet)
Rule: moved inward to ≥14 studs, or flush (0) to the fillet when moving inward would create a new 3–12 prop-to-prop gap. Flush props are ramps/logs/rocks whose upstream end is sloped or round. X only (floors are flat across X).
| Zone | Prop | Old X → new X | Gap before → after |
|---|---|---|---|
| 1 | CarStack_R | 34.0 → 38.0 | 4.3 → flush (meets GuardRail_R) |
| 1 | CarStack_L | −34.0 → −38.2 | 4.4 → flush |
| 1 | TirePile_Mid | 22.0 → 18.9 | 11.4 → 14.5 |
| 2 | FallenLog_2 | 30.0 → 36.8 | 7.3 → flush |
| 2 | FallenLog_3 | −30.0 → −38.3 | 8.8 → flush |
| 2 | FallenLog_1 | −26.0 → −23.6 | 12.1 → 14.5 |
| 2 | Stump_4 / Stump_3 / Stump_1 | −34.0 → −27.1 / 34.0 → 26.1 / −30.0 → −26.5 | 7.6 / 6.6 / 11.0 → 14.5 |
| 2 | Boulder_4 (+ Beehive_2 on it) | 24.0 → 21.1 (hive 34.0 → 31.1) | 11.6 → 14.5 |
| 2 | Boulder_5 | −33.0 → −37.3 | 4.5 → flush |
| 3 | OverturnedCart_1 / _2 | 28.0 → 38.3 / −28.0 → −38.3 | 10.6 → flush |
| 3 | X_OverturnedCart_3 / _4 | 32.0 → 38.3 | 6.6 → flush |
| 3 | X_RailFork_1 | −32.0 → −36.7 | 5.0 → flush |
| 3 | OrePile | −30.0 → −23.1 | 7.6 → 14.5 |
| 3 | Boulder_3 | 24.0 → 21.1 | 11.6 → 14.5 |
| 3 | X_Rockfall_1 / _3 | 27.1 → 21.2 / 26.1 → 21.2 | 8.6 / 9.6 → 14.5 |
Re-run of the sweep (zones 1–8, Obstacles + Decor, colliding parts): **no non-breakable prop is 3–12 studs from a wall/fillet/deflector**, except below.

## Left as is / risks
1. **Breakables near walls** (they break on the first hit, so the gap opens): Zone 1 Barrel_1/3/4/5/6/7/8 (barrel clusters at the launch exit, 4.5–12 from the fillet; right cluster within 1.4–1.9 of GuardRail_R2), Zone 2 Beehive_2 (12.0), Bush_4, PlankStack_1/2, Zone 3 X_Barrel_3_3, X_Barrel_1_2, X_DynamiteCrate_5, FallenBeam_2. Say if they must move too.
2. Zone 1 `Trampoline` (bouncer, 12.3) and Zone 8 `EnergyOrb_2/4` (9.7, not in this task) untouched.
3. Other Old Mine kickers (OverturnedCart_1/2, X_OverturnedCart_3/4, X_RailFork_1/2) have the same 2-stud ramp as PlankRamp (≈6° surface < 0.12 friction); not lowered because their cart bodies sit on the ramps. If the tester sees stops on them, lower the ramp and the cart together.
4. Pass rows are untested in Play. Possible side effect: Pass1 keeps Legendary/Mythic at ≥200 through chute A; watch for escapes at the zone-4 ledge (z −1892, slot blockers in place).
5. Column upstream faces are still flat above ≈20 studs over the floor (wedge top line) — only flying bodies reach that.

## Camera views to check (Edit)
- Zone 4 runout, Pass2 row + centred GlassPane_2: (0, −255, −2095) → (10, −285, −2200).
- Zone 5 Column_1 wedge: (−10, −425, −2460) → (−45, −440, −2495).
- Zone 4 entry, Pass1 row: (0, −40, −1490) → (0, −66, −1530).
- Zone 6 ice spikes now in the wall: (0, −760, −3420) → (−50, −775, −3450).
