# Top-tier + core-only cores (Make a Robot), 2026-11-26

25 core templates, same structure as wave-1 (corebase, kinds Body/Paint2-4/Dark/Accent/Glow/Eyes/Ring1/Ring2), in
`ServerStorage.RobotModels_cores/case/case_<name>` (PrimaryPart `case_<name>_Body` + `Socket` at core socket 0,2.9,0.35).
Extra model attributes: `CoreFit` (display->chest scale), `CoreDisplaySize`, `RarityKey` (top tier only).
Ring1/Ring2 meshes are centred on the core axis (n-fold symmetric): spin them around the core's Z axis about their own centre.

| batch | cores | asset |
|---|---|---|
| top (ranks 26..31) | waffle, beetle (Bootloop), fiber, bigtop (Burnout), toast, hornet (Data Loss), jester, angler (Wipeout), coolant (Shutdown), griffin, mecha, chimera (Flatline) | cores_top_v2 = 86042783117840 |
| mid (core-only) | treat, candy, patch, cipher, boo, clutch, wisp, breach, hash, furnace, omen, bolts, bones | cores_mid_v2 = 72578708798979 |

(v1 uploads 2026-11-26 are unused: all cores overlapped, so the importer could not recover yaw.)

## Pipeline
- `src/coretop.py` - the 25 cores (`CORES`, `TOP`, `MID`); `src/build_cores_top.py top|mid` (env `CORE_VER`) -> `out/<batch>/cores_<batch>_v<N>.fbx/.blend/parts.json`.
  Cores are spread 8 studs apart along X in the FBX (`SPREAD`) so 2 far-apart Body meshes give scale + yaw.
- `src/preview_cores_top.py out.png <yaw> <batch> [names]` - Cycles lineup (env `COLS`).
- `src/studio_cores_lua.py <batch>` - Luau per core: calls `ServerStorage.RobotWave1Tools.Assemble` with import folder
  `ServerStorage.RobotImport_coresTop/theme_cores_<batch>_v<N>`, then subtracts the X spread and re-sets the Socket.

## Coder must wire (not done here)
1. The 12 top crates already point to `modelId = case_<crate>` (`docs/manifest.json` cratesWithoutCaseModel). Reuse that id:
   add 12 items `case_waffle .. case_chimera` to `Items` (category `case`, slot core, rarity = crate rarity:
   bootloop/burnout/dataloss/wipeout/shutdown/flatline; theme = crate name) and a PC/catalog entry so crates can award them.
2. Move/copy templates from `ServerStorage.RobotModels_cores/case/*` to `ReplicatedStorage.RobotModels/case/` when the
   per-item lookup (`robot_mapping_plan.md` §3) is in; the 13 core-only ids already exist as items.
3. Ring spin for `_Ring1/_Ring2` (same as wave-1). Top cores are bigger in the chest (max ~1.85 studs vs 1.42).
