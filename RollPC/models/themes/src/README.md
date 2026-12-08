# Theme robot generator (Make a Robot)

Builds the per-item robot parts of one PC theme (7 components + core = 8 models) in the approved v6 brick style
(1-stud grid, studs SurfaceAppearance, Neon glow) and turns them into Studio templates that follow
`docs/robot_mapping_plan.md`. One theme = one small Python module in `themes/`.

## Files

| file | role |
|---|---|
| `lib2.py`, `lib6.py` | v6 geometry core (convex-hull bricks, stud UVs, `realize`). Copied unchanged from `models/crf/src`. |
| `cores7.py` | the 5 approved core concepts (unchanged copy from `models/cores/src`). |
| `tlib.py` | toolkit: `Rar` (rarity tier), `TB` builder (+ `ob`, `vsphere`, `vcone`, `taper`, `spike`, `plate`, `chain`, `teeth`, `ring_xy`, `neon`), `make`, `xform`. |
| `base.py` | shared chassis per slot with the FIXED joints (hip block, collar, neck, shoulder ball, back plate, wing root). Every theme calls it, so any theme mixes with any other. |
| `corebase.py` | the 5 core concepts with hooks (`heart`, `body`, `skip`) + ring builders. |
| `themes/<name>.py` | one theme: `THEME` (palette, core concept) + `legs/torso/head/arms/shoulders/reactor/wings/core(p, g, R)`. |
| `build.py` | `python build.py <theme> ...` → `../out/<theme>/theme_<theme>.fbx`, `.blend`, `parts.json` (reads `../data/manifest.json`). |
| `preview.py` | `python preview.py out.png <yaw> <theme> ...` Cycles render with studs, for quick critique before uploading. |
| `studio_lua.py` | `python -c "import studio_lua as S; print(S.call('<theme>', ver=N))"` → short Luau that calls the Studio module `ServerStorage.RobotWave1Tools.Assemble`. |
| `../studio/AssembleModule.lua` | source of that module (already installed in the place, plus `RobotWave1Tools.Preview`). |

Run with Python that has `bpy` (pip `bpy`, Blender 4.2+/5.x), or Blender: `blender -b -P build.py -- shark`.

## Conventions (do not break)

- Coordinates: GAME studs (robot at ROBOT_SCALE 1.6), origin between the feet, +Y up, +Z = face. Paired parts are
  authored for the LEFT side at +X only; the right side is mirrored automatically. Never use `sym=True` in a paired part.
- Kinds → Studio suffix: `Body` → `_Body`, `Body2/3/4` → `_Paint2_Body/_Paint3_Body/_Paint4_Body` (extra theme paints,
  never retinted), `Dark` → `_Dark` (theme graphite), `Accent` → `_Accent` (rarity tint at runtime), `Glow`/`Eyes` →
  core energy colour at runtime (Neon), `Ring1/Ring2` (core only, spin at runtime around the core's Z axis).
- Each model MUST have a `Body` mesh (per side for pairs) — `build.py` asserts it (it hosts Socket / PivotL / PivotR).
- Theme identity comes from SHAPE + Body paints; Accent and Glow colours are decided by rarity at runtime.
- Rarity scaling: `R = Rar(rank)`, tiers `R.t` 0..3 (rank <6, <12, <19, ≥19). Base adds neon from T1, energy cells,
  knee/elbow spikes from T2, gauntlet flare + pad crest + thigh armour at T3. A theme adds its own tiered extras with
  `R.at(n)` / `R.pick(a, b, c, d)`.
- Envelopes (see `base.py` header): head top ≤ 8.2, wings top ≤ 7.9 and |x| ≤ 3.6, reactor y 3.5..6.8, z ≥ -2.0,
  shoulders top ≤ 7.6. Core is authored at display size (~2.7 studs, `corebase`) and shrunk ×0.5 into the chest socket.
- Budget: ~3k triangles per item (5k core). `build.py` prints tris per item.

## Add a theme (≈150–250 lines)

1. Look the theme up in `docs/manifest_summary.md` (component rarity, core rarity, core topper name for inspiration).
2. Copy the closest existing theme (`bunny` = tier 0 simple, `shroom`/`shark` = tier 1, `kraken` = tier 2,
   `sushi`/`ronin` = tier 3) to `themes/<name>.py`; set `THEME['name']`, palette (`Body`..`Body4`, `Dark`, `Ring1/2`)
   and `THEME['core']` (`cell`, `reactor`, `gyro`, `crystal`, `cube`).
3. In every slot function call the `base.<slot>(...)` chassis first, then add 3–6 signature shapes that make the
   object obvious from 20 studs away (silhouette first: head, shoulders, wings), then detail.
4. `python build.py <name>` then `python preview.py /tmp/p.png 30 <name>` (and yaw 205 for the back). Iterate.
5. Studio import (per theme or 5 per batch): copy `out/<name>/theme_<name>.fbx` to the PC under
   `models/themes/out/<name>/` (use a NEW file name for each re-upload — cached copies were seen otherwise), upload with
   Open Cloud (`assetType Model`), `insert_asset` into `ServerStorage.RobotImport_w1`, rename the inserted model
   `theme_<name>`, then run the Luau from `studio_lua.call('<name>', dest, import, version)`. It builds
   `ServerStorage.<dest>/<category>/<itemId>` with PrimaryPart, Socket, PivotL/R, attributes (ItemId, Slot,
   RobotSlot, Theme, RobotPart, ModelVersion), colours, Neon glow and stud SurfaceAppearance.
6. Preview: `require(ServerStorage.RobotWave1Tools.Preview:Clone())(ENTRIES, centre, spacing, groundY, dest)`.

## Wave 1 (2026-11-26)

bunny (Legendary 4 / core Rare, Power Cell), shroom (Hacked 7 / core Supercharged, Crystal), shark (Zero-Day 11 / core
Encrypted, Fusion Reactor), kraken (Firmware 18 / core Blackhat, Gyro), sushi (Meltdown 23 / core Meltdown, Cube Vault),
ronin (Blackout 25 / core Blackout, Crystal).
