# 3D: Golden Trophy +3 Exclusive vehicles (contracts §22, 31.10 additions)

**Status:** built and contract-checked, waiting for Daniil's review. I created and touched only these 3 Models in `Workspace._VehicleRoster/GoldenTrophy`, plus their 3 signs and a pad extension in `GoldenTrophy/_Showcase`. Existing vehicles, the map, code, UI and VFX were not touched.

Screenshots are in `docs/reports/screens/3d-roster-exclusive-plus3/`:
- `01_limo_chariot_row.png` shows the Royal Chariot and Diamond Limo, with the Hypercar, Mech and Hearse behind them.
- `02_neon_jet_bike.png` shows the Neon Jet Bike, with the Hearse behind it.

The VFX agent's effects (ground mandalas, sparkles, light beams) were live in the scene when I took the shots.

## Placement (same row z=271, 16-stud spacing, same flat signs at z=258.5)
| Slot x | Vehicle |
|---|---|
| -1232 (slot 1, was empty) | **Neon Jet Bike** |
| -1216 / -1200 / -1184 | Ghost Hearse / Mech Walker / Golden Hypercar (unchanged) |
| -1168 (slot 5) | **Diamond Limo** |
| -1152 (slot 6) | **Royal Chariot** |

The Chariot slot sits past the old pad edge (x -1155). I added `_Showcase/PadExt` (a clone of Pad, 14×28) and `PadRimExt`, so this row now ends at x≈-1140. If the rows above also get a 6th slot, their pads need the same extension.

## Vehicles
| Vehicle (Model / DisplayName) | Parts | W×H×L | Debris_* | Signature Neon | Concept |
|---|---|---|---|---|---|
| DiamondLimo / Diamond Limo | 421 | 8.1×7.0×17.0 | 4 wheels, Crest(29) | ice-diamond `8fefff` | Pearl-white stretch limo with a champagne-gold two-tone band. It has an ice Neon belt line and roof lines, chrome bumpers, grille frame, window trims and arch lips. Gold grille slats sit over an ice line. Other details: a "VIP" gold plate, a winged hood ornament with a diamond, and red/gold diplomat flags. Each side has 9 diamond studs on gold settings. The roof has a diamond tiara line and a crystal crest (`Debris_Crest`: 6 crystals, each a glass shell with a Neon core and a tip, plus beads). Through the sunroof you see a cream quilted seat with gold tufts, an ice bucket with champagne, and red carpet on the floor. Each side has a red-carpet running-board step with a gold rail, gold-capped rolls and chrome brackets. The underlights are ice Neon strips under the skirts, bumpers and body, plus 2 PointLights. Wheels have whitewalls, a gold ring, a chrome lip, 12 chrome spokes, a gold caliper, gold lugs and a diamond hub. |
| RoyalChariot / Royal Chariot | 415 | 8.3×9.0×12.0 | 4 wheels, Crown(39), Shield(22) | sapphire `3a7bff` + warm lanterns | Gold royal coach. Big spoked carriage wheels (rear r2.2, front r1.6) have a gold felloe, a sapphire Neon ring, a velvet backing, 12 gold spokes, a ruby hub and ivory rivets. The tiered gold tub has velvet side panels in ivory frames, ruby/sapphire/emerald medallions, a rim of jewels and hanging gold tassels. The tall velvet throne seat has gold tufting. The rear wall is gold with stepped arch jewels, volutes and plumes. The velvet canopy has a gold valance and fringe. **Crown** (`Debris_Crown`): octagonal band, 8 points with pearls, velvet cap, arches, orb and cross, 4 jewels and a PointLight. The front has a footboard, a swan neck and a crest shield with a ruby and a mini crown (`Debris_Shield`). There are 4 lanterns (warm Neon plus PointLight), a footman platform, gold C-springs and a sapphire under-light. |
| NeonJetBike / Neon Jet Bike | 413 | 5.8×5.4×12.6 | WheelF/R(51), JetL/R(32) | magenta `ff2bd6` + cyan `2ef2ff` | Tron-style jet bike in indigo, pearl and gunmetal. The energy wheels have treads, a magenta ring, turbine blades, a cyan ring, a magenta core and white pulse dots on both sides. Fenders have double magenta/cyan Neon arcs. The nose has a cyan V headlight, a visor and canards. Other details: a tinted magenta windscreen, a cyan dash, bars with Neon ends and mirrors. Under the seat sit glowing reactor coils. The tail has a magenta light hoop, a rear wing, fins and antennas. The **side jet nacelles** (`Debris_JetL/R`) have a chrome intake with a fan, a nozzle with a magenta and white-hot core, cyan bands, a hover strip, a wing and a pylon. The main thruster sits above the rear wheel. There are 2 PointLights (magenta under, cyan nose). |

## Contract check (script run on all 3): **OK**
- `PrimaryPart = Body`. Body is unrotated and is the only anchored part (showcase only). Front faces −Z.
- Every part reaches Body through `WeldConstraint`. There are no unwelded parts and no welds pointing outside the model.
- Each `Debris_*` has exactly one weld to Body. Its add-ons are welded to the debris part, so cutting that one weld frees the whole group (group sizes are in the table).
- `RiderPoint` is Transparency 1, CanCollide false and Massless, and its top face is the seat: Limo y=3.7 (sunroof seat), Chariot y=3.5 (throne), Bike y=3.85.
- Attributes: `VehicleId`, `DisplayName`, `Rarity="Exclusive"`, `Case="GoldenTrophy"`, `PartCount`.
- Mutation tags: every part carries a role tag (`Primary/Secondary/Accent/Trim/Glow/Dark`). Glass, gem shells and RiderPoint carry `MutationSkip` (the check found 0 untagged parts).
- Collision: Body, wheels, the main debris pieces and the limo belt/bumpers, tub base and hull have CanCollide on. All decoration has it off.

## Notes for the lead
1. **Sizes:** the Limo is 17.0 long (it is a stretch limo) and 8.1 wide because of the carpet steps. The Chariot is 9.0 tall to the crown cross. The 31.10 decision allows oversized vehicles; the garage slot needs to account for these.
2. **The Bike has 2 wheels** (`Debris_WheelF/R`) plus side jets. Vehicle physics may need hidden outrigger wheels or a hover setup (coder decision). Its wheel treads sink 0.03 into the ground, which is not visible.
3. **PointLights:** Limo 3, Chariot 6 (4 lanterns, crown, under), Bike 2. VFX/coder can switch them off on mobile.
4. Parts are block-based with no MeshParts, the same as the rest of the roster. The MeshPart pass from the style report still applies.

## Wow checklist (self-check)
- **Silhouette and focal point.** The Limo reads by length, the diamond crest and the carpet. The Chariot reads by the crown, canopy and big spoked wheels. The Bike reads by the neon wheels and jet nacelles. Yes.
- **Distinct Neon identity per vehicle.** Ice diamond (Limo), sapphire plus warm lanterns (Chariot), magenta/cyan (Bike). They do not overlap with the Hearse (spectral green), Mech (cyan) or Hypercar (emerald), except that the Bike's cyan is close to the Mech's. Yes.
- **Weaknesses:**
  - The Limo's large pearl side surfaces are calmer than the Hypercar's. The two-tone band and the studs help.
  - The Chariot's gold is very bright under the showcase light, matching the Hypercar's Foil.
  - From the side, the Bike reads more as a "sci-fi chopper" than a hover bike.
