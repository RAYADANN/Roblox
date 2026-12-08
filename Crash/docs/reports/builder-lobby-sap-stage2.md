# Builder: lobby restyle in the SAP look, stage 2 (applied to the real map)

Date: 2026-10-31. This stage applies Daniil's §19 decisions to `Workspace.Map`. No code, UI or vehicles were touched.

## What changed

### Garages (`Map.Garages.Garage_1..8`): variant B "Retro Auto Shop", identical, no "GARAGE" letters
- **Removed:** the old `Decor.Exterior` (red cladding and ribs). It was broken: every part sat about 600 studs above the garage, which is why the bounding box was 626 tall and big shadows showed in the sky. All garages now have a bounding-box height of 32.
- **Walls and roof:**
  - `WallL`, `WallR` and `WallBack` are now cream stud plastic.
  - `Roof` is grey.
  - `Header` was reshaped into the wall above the door (28×5).
- **New structural parts** (collision on): `FrontWallL` and `FrontWallR`. The front is now a 28×17 door opening, the same as sample B.
- **New `Decor.Facade`** (221 parts per garage, all CanCollide/CanQuery/CanTouch off). It contains:
  - the sample B front: brick pillars with globe lamps, brick base, courses, a black/yellow hazard frame, a **rolled-up** yellow door (only the top slats, so the door is open), and front windows with teal/white awnings;
  - side and back details: brick base, courses, parapet with coping, back pillars, 2 windows with awnings on each side, and the wrench sign moved to the side walls;
  - on the roof: AC units, skylights and a vent;
  - outside the door: a tyre stack, drums and a toolbox.
- **SignAnchor:**
  - Position: garage-local (0, 21.3, −51.3), just above the door on the front face. Size 16×4×0.2.
  - Properties: Transparency 1, CanCollide/CanQuery/CanTouch off.
  - The current `GarageSigns.luau` still finds it by name.
- **Checked on all 8 garages:**
  - `GarageIndex` is 1..8;
  - each garage has 12 Slots with `SlotIndex`;
  - Spawn, Showcase and SignAnchor are present;
  - PrimaryPart is Floor;
  - the Slots and the interior (CourtCircle, roof lights) were not touched.

### CaseShop (`Hub.CaseShop`): the stage-1 stall, moved into place
- The stage-1 sample stall now stands in the real place. It is rotated 180° so it faces the spawn.
- **Pedestals:**
  - `Pedestal_Common/Rare/Epic/Legendary/Mythic` and `RobuxPedestal` keep their names, `Tier` attributes, X/Z and **top heights**. These were checked and are unchanged: 603.2 / 603.7 / 604.2 / 604.7 / 605.2 / 605.7.
  - Their appearance now matches the coloured pads on the stall's stone plinths. The old Band and TierPlate child parts were removed.
- `ShopSeller` was moved onto the stall's SellerRiser.
- `Platform` is still PrimaryPart. Its PivotOffset keeps the model pivot where it was.

### WeeklyShop (`Hub.WeeklyShop`)
- Same awning-stall style as CASES, with **blue/white** stripes and 3D letters **"WEEKLY"** (blue face, white outline, same voxel font style as CASES).
- `Pedestal_W1..W3`:
  - keep their names, `Index` attributes, positions, top heights and rotation;
  - are restyled as light-grey decks with blue trim.
- `Platform` was deepened to 50×30, extending only behind the pedestals. It is still PrimaryPart, and its PivotOffset keeps the pivot. The old Sign/RoofTier/BackWall/Pillars were removed.

### Leaderboard
- The TyreTower was removed. `LeaderboardBoard` (now dark navy) and `LeaderboardHeader` ("TOP DEPTH", white text with a brown outline, on a yellow plank) were lowered to about eye level: the board is 604–618 and the header is at 621.
- Both keep their names and orientation (facing the spawn).
- New `Hub.LeaderboardFrame` (35 parts): a wooden frame like SAP's "MOST CANDY" board. It has posts, braces, a plank back, a small red roof and flower planters.

### Plaza (SAP style, much denser)
- **Ground:**
  - `Plateau` is brown dirt with studs, and `GrassTop` is a lime stud slab.
  - `Ground.GrassChecker` has 275 tiles of 20×20 forming a soft checker with random darker tiles.
  - The asphalt ring, hazard stripes, oil stains, the yellow disc and the old door aprons were removed.
  - `LaneApron` is now beige stone.
- **`Ground.Paths`** (beige stud slabs with darker raised edges):
  - an octagonal plaza around the spawn;
  - the main path north to the lanes;
  - a ring path (radius 90) connecting all 8 garage doors;
  - short stubs and aprons at each door;
  - NW/NE spokes from the spawn to the ring;
  - a south path to CASES.
- **White neon chevrons** (51 arrows):
  - from the spawn to the lanes and onto the apron, pointing at the cliff;
  - on the ring, pointing toward the lanes (the way back from any garage);
  - on the spokes;
  - into every garage door.
- **`Hub.Fences`:**
  - White picket fences on the west, east and south island edges and on the front corners. On the front edge, the existing EdgeRails stay.
  - An invisible 12-stud BoundaryWall sits behind each fence run.
- **`Hub.Decor.Plaza`:**

  | Folder | Contents |
  |---|---|
  | Lamps | 17 lamp posts |
  | Signposts | 2 English signposts (LAUNCH / GARAGES / CASES / WEEKLY) |
  | Trees | blocky trees (≈141) |
  | Flowerbeds | 18 flowerbeds |
  | Props | benches, crate stacks, barrels, tyre stacks, toolboxes, cones along the lanes |
  | GroundDetail | bushes, plus 170 clusters of 3 tufts, flowers and stones |

  Each gap between garages has its own small scene: a tyre corner, a delivery corner, a cone zone or a picnic bench.
- **Kept clear:** the walk paths, lanes, apron, StartArch, shop fronts and door aprons. Decor is placed through an exclusion check, and all decor has no collision except trunks, lamp poles, crates, barrels, bench seats and flowerbed frames.

### Cleanup
- `_GarageStyleVariants._LightingBackup_GoldenHour` → **`ServerStorage._LightingBackup_GoldenHour`** (15 attributes kept).
- `Workspace._GarageStyleVariants` and `Workspace.Map._LobbyVariants` are deleted.
- The lighting was not touched (bright day and clouds remain).

## Part count (BaseParts)
| Area | Parts |
|---|---|
| Map.Garages (8) | 2448 (≈221 facade + interior per garage) |
| Hub total | 3689 |
| — Decor (Plaza 1711, plus Crane and StartArch) | 1952 |
| — Fences | 816 |
| — Ground (tiles 275, paths about 240) | 515 |
| — CaseShop / WeeklyShop / LB frame | 204 / 155 / 35 |
| **Workspace.Map total** | **8733** (about 2700 of those are the tunnel) |

- There are no unions anywhere in the hub; everything is plain anchored Parts.
- Small detail parts have shadows off.
- 2711 parts of the old samples were deleted.

## Screenshots (`docs/reports/screens/builder-lobby-sap/`)
- `stage2_overview.png`: the whole island from above.
- `stage2_garages.png`: the garage row from the plaza.
- `stage2_plaza.png`: a close-up of the plaza at spawn, with signposts, flowerbeds, lamps and the path to START.

## Open questions for Daniil
1. **WEEKLY colour:** is blue/white OK, or should it be another colour (green/white, purple/white for "premium")?
2. **SignAnchor height:** it now sits just above the door (y +21). Should the owner BillboardGui float higher, above the roof line, so it can be seen across the plaza? The coder/UI can do this with StudsOffset; the anchor doesn't need to move.
3. **Door width:** the door is 28 wide, as in sample B. A wider door (e.g. 36) would show more of the cars inside from the plaza.
4. **Crane and the hanging red car** over the lanes are from the old junkyard look. Keep them as a landmark, or replace them with something farm/SAP-like?
5. **Density:** is it enough, or should there be more flowers and props inside the ring (it is already about 1700 decor parts)?

**Remember: press Ctrl+S in Studio** (or File → Save) to save the place.
