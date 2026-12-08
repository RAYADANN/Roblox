# Make a Robot: per-item robot model mapping plan

Status: plan only. Nothing in the place was changed. Data: `docs/manifest.json`, `docs/manifest_summary.md` (exported 2026-11-26).

## 1. What has to be built

| group | count | how to author |
|---|---|---|
| Theme sets (117 themes × 8 slots: legs, torso, head, arms, shoulders, reactor, wings, core) | 936 | one Blender file and one FBX per theme (8 parts) |
| Core-only themes (7 Tower rewards + 6 Halloween exclusives) | 13 | one FBX per 5 cores |
| Generic components (13 per slot, 14 shoulders) | 92 | one FBX per slot (about 13 parts) |
| Generic cores (textured PC cases) | 22 | 1–2 FBX |
| **Total** | **1063** | about 130 FBX |

Caveats the builder must know:
- Inside a theme, the 7 component pieces share rarity, level and odds. The core usually has its **own** rarity, often lower (for example mochi: pieces are Cracked, the core is Legendary). Accent tint comes from the item's own rarity, so it can differ between core and pieces.
- Slim themes `hexa`, `ruby` and `volt` have thinner PC models, and their cases have no topper.
- 12 crates (waffle, beetle, fiber, bigtop, toast, hornet, jester, angler, coolant, griffin, mecha, chimera; Bootloop to Flatline) point to `case_<id>` models that **do not exist** as items or PC models. Today they cannot award a case. Decide whether to add 12 cores or drop the crates. Not counted above.

## 2. Naming and location (keep the item id as the key)

```
ReplicatedStorage.RobotModels/<category>/<itemId>      -- e.g. RobotModels/cooling/cooling_mochi, RobotModels/case/case_kunai
ReplicatedStorage.RobotModels/<category>/robot_<slot>_<A|B>   -- existing pilot models, kept as fallback
```
- The folder is the PC **category** (gpu, motherboard, cpu, ram, storage, psu, cooling, case), same as now. Model.Name = itemId, exactly as in `Models/<FR>/<itemId>`.
- The A/B models stay forever as the fallback, so a missing per-item model never breaks a robot. `RobotGabarits.Complet()` keeps checking only A/B.

## 3. Code changes (coder, after approval)

1. `Shared.Data.RobotBuild.ModeleDe(id, cat, level)`: return `cat, id` when `RobotModels/<cat>/<id>` exists, otherwise `cat, robot_<slot>_<Jeu(level)>`. The `/robot A|B` Studio override still forces A/B, which is useful for comparing.
2. `Shared.Modules.RobotGabarits.Trouver(cat, level, id?)`: look up by id first, then fall back to A/B. Cache lookups in a table keyed by id, cleared on `RobotModels.DescendantAdded/Removing` in Studio. Warn once per id when an id model has no PrimaryPart/Socket, then fall back. Never return nil if the fallback exists.
3. Pass the id through. `Catalog.versRobot(modele, category, rarity)` gets `id` (line 53). `RobotVisual` gets `item.id` at lines 33 and 59.
4. Add a coverage check: Studio command `/robot coverage` plus a `[RobotCoverage]` log at boot that prints `n/1063 per-item models, missing per slot`.
5. Add a validator script (Studio only), run after every import batch. It checks:
   - every model's `ItemId` is in `Items.ALL` and its `Category` matches its folder;
   - PrimaryPart exists and carries a `Socket` attachment; pair slots have `PivotL`/`PivotR`;
   - the size is within the slot budget (§4);
   - no scripts; `Model.Scale == 1`;
   - part names use the allowed suffixes.

## 4. What the builder must put on each model

Attributes (on the Model):

| attribute | value |
|---|---|
| `ItemId` | the item id (= Model.Name) |
| `Slot` | the category (gpu…case), as on today's A/B models |
| `RobotSlot` | legs / torso / head / arms / shoulders / reactor / wings / core |
| `Theme` | theme name, or `generic` |
| `RobotPart` | true |
| `ModelVersion` | integer, for re-imports |

- Do not copy gameplay attributes (Rarity, Odds, Weight, Level…). Gameplay reads them from `Items` data, and `versRobot` copies the PC attributes at runtime.

Structure. This is the existing convention, see the `RobotGabarits` header:
- PrimaryPart `<itemId>_Body` with an Attachment named `Socket` at the slot socket (RobotBuild.SOCKETS: legs/torso at Hip y=1.8, core 2.9/z0.35, head Neck 3.7, arms 3.45, shoulders 3.6, reactor Back 2.7/z-0.65, wings WingRoot 3.5/z-0.7).
- Pair slots (legs, arms, shoulders, wings) have an invisible anchor `_Body` as PrimaryPart, plus `PivotL`/`PivotR` attachments. Meshes are named `<itemId>_ArmL_Body`, `_ArmR_Accent`, and so on.
- Part suffixes: `_Body` (theme colour, never retinted), `_Dark` (fixed graphite), `_Accent` (gets the rarity tint), `_Glow` and `_Eyes` (get the core energy colour). The core also has `_Ring1`/`_Ring2` (they spin).
- Scale is baked into the geometry. Model.Scale = 1, all parts anchored, CanCollide false, CastShadow only on large parts.
- Origin and orientation: +Y up, +Z facing forward, the same frame as the A/B pilots.

Size budget. Stay within about ±25% of the current A/B pilot boxes, at raw scale before ROBOT_SCALE 1.6:

| slot | A box | B box |
|---|---|---|
| legs | 1.8×1.9×1.5 | 1.9×1.9×1.8 |
| torso | 1.9×1.2×2.0 | 2.0×1.2×2.2 |
| head | 1.4×1.0×1.3 | 1.5×1.1×1.4 |
| arms | 3.5×2.5×0.9 | 3.7×2.6×1.0 |
| shoulders | 3.7×0.9×0.9 | 3.8×1.3×1.1 |
| reactor | 1.4×0.5×1.6 | 1.3×0.5×1.6 |
| wings | 3.1×1.2×0.6 | 3.7×2.1×0.6 |
| core | 0.8×0.3×0.8 | 0.7×0.4×0.8 |

- The robot height limit is measured. A Huge (×1.8) robot at 1.6 is about 13.8 studs, against about 16 studs of floor space. Heads and wings must not grow taller.

Performance: about 3k triangles per piece (5k max for a core). Use at most one shared texture atlas per theme. Colour comes from part Color and the suffix tints, not from unique textures.

## 5. Import batching (Open Cloud)

- Limits: FBX ≤ 20 MB each, ≤ 5 files per Open Cloud call. One FBX per theme (8 parts) is about 1–3 MB.
- Round: **5 themes per call → 117 themes = 24 calls**, plus generic components 7 FBX (2 calls), plus generic and core-only cores about 4 FBX (1 call). That is **about 27 calls** for all 1063 models.
- Pipeline per batch:
  1. Blender export (FBX names `theme_<name>.fbx`, objects named `<itemId>_<Part>_<Suffix>`).
  2. Open Cloud asset upload.
  3. `insert_asset` into a staging folder `ServerStorage.RobotImport`.
  4. A post-process script splits the parts by itemId into Models, sets PrimaryPart, Socket and pivots (from `models/v2/sockets.json`), attributes, Anchored and CanCollide.
  5. Move the Models to `RobotModels/<cat>/<itemId>`.
  6. Run the validator.
  7. Save the place.
- Under Daniil's rule, our own Blender meshes and textures can be uploaded without asking, as long as nothing in them is forbidden. UI icons still come only from Daniil.
- Order by visibility: Common to Epic generic pieces first (every new player sees them), then themes in crate order (step 23 onward), then core-only themes.

## 6. Removing the PC models from the shipped game (later, safely)

The PC models are **not just visuals**. `Catalog.construire()` builds the whole item catalogue by iterating `ReplicatedStorage.Models` and reading the attributes on each model (ItemId, Category, Rarity, Weight, FormatWeight, Level…). Deleting the folder today would empty the catalogue and break rolls.

Other readers of `Models`:
- `ReplicatedFirst.Chargement` (preload)
- `SanteModeles` / `SanteModelesController`
- `Part_Icles.TypeRegistry.TypeDataModel`
- `PCDisplayService`
- `DevCommandService`
- the `ServerStorage.BYPC_*Backup*` script copies

Steps:
1. **Data source switch.** Make `Catalog.construire()` iterate `Items.ALL` (which already holds every field). Read the visual model from `RobotModels`, with the A/B fallback. Keep `modelePC` nil. Check that the 1063 items produce identical weights and odds before and after (diff script).
2. **Full coverage.** 1063/1063 per-item models must pass the validator. Then set `RobotBuild.FORCE = true` so the robots are no longer Studio-only.
3. **Grep and fix every `Models` reference** listed above (preload list, health check, particles registry, PC display, dev commands). Save data stores only item ids; verify this before removal, so no migration is needed if ids are unchanged.
4. **Soft removal, one release.** Move `ReplicatedStorage.Models` to `ServerStorage.PCModelsArchive`. It is no longer replicated, so the client loads less, and rollback is a single move. Play-test the full loop: roll, assemble, stands, index, trade, wheel, merchant, dungeon or tower, and the offline view.
5. **Hard removal.** After one stable release, export the archive as `.rbxm` to `C:\Projects\Roblox\RollPC\archive\` and delete it. Delete the `BYPC_*Backup*` folders in ServerStorage too: they hold old copies of Catalog and RobotBuild.
6. Keep the A/B pilot models permanently as the fallback.
