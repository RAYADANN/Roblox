# 3D: case lineup (7 cases, contracts §21)

Status: **for Daniil to review.** Location: `Workspace._CaseLineup`. This is a new folder with its own pad `LineupPad` (72 × 16 studs) and a rim. It sits behind `_CaseStyleVariants`, centred at (-991, 599.5, 113).

Not touched: `_CaseStyleVariants` (the copies were cloned from it), `_VehicleStyleVariants`, `ServerStorage.Cases`, map, code, UI.

## Layout
- Slots, seen from the front camera (-Z), left to right:

  | Slot | x | Case |
  |---|---|---|
  | 1 | -973 | Junk Crate |
  | 2 | -981 | Toolbox |
  | 3 | -989 | Garage Vault |
  | 4 | -997 | Nitro Engine |
  | 5 | -1005 | Crystal Core |
  | 6 | -1013 | Dragon Egg |
  | 7 | -1021 | Golden Trophy |

- Every case is at z 114. A flat name sign lies in front of each one at z 108.6 (`Label_1`…`Label_7`). A `LINEUP` header sign is at the left end.

Screenshots (`docs/reports/screens/3d-case-lineup/`):
- `01_lineup_all.png`: the whole lineup.
- `02_closeup_dragonegg_trophy.png`: close-up of Dragon Egg and Golden Trophy.
- `03_closeup_junkcrate_toolbox.png`: close-up of Junk Crate and Toolbox.

## Contract (checked by script on all 7 models)
- `PrimaryPart = Body`. Body is a flat slab at the bottom, unrotated, and its bottom sits at the pad top (y 600). The front faces -Z.
- Every other part is welded to Body with a `WeldConstraint` and is Anchored = false, CanCollide = false, Massless. Only Body is anchored, because this is the showcase.
- Attributes on every model: `Tier`, `StyleVariant`, `PartCount`.
- Rarity pips are Neon cubes on the plinth front: Common 1, Uncommon 2, Rare 3, Epic 4, Legendary 5, Mythic 6, Robux 7.
- **Lift fit (5 × 5):** all are ≤ 4.70 wide and deep.
- **Height:** all are ≤ 6.57.

## The 4 new cases

### 1. Case_JunkCrate (Common, scrapyard)
- **Concept:** a rusty scrap crate on a wooden pallet, with its lid bent half-open and springs popping out of the gap. A chrome hubcap is nailed to the front as the emblem.
- **Details:**
  - Bent front sheets: one grey, one rust, set at slightly different angles. Rust patches and drips.
  - Corner angle-iron posts, plus bands with rivets.
  - A dented yellow licence plate "JNK-01" with one bent corner.
  - 3 chrome springs.
  - A tyre with tread blocks leaning on the right side.
  - On the left side: a gear and a torn caution sticker.
  - On the lid: a bent scrap pipe and a muffler.
  - A rebar bundle with a rag flag at the back corner.
- **Glow:** none. The only Neon part is the single grey pip.
- **Size and parts:** 4.30 W × 4.31 H × 4.00 D, 163 parts.

### 2. Case_Toolbox (Uncommon)
- **Concept:** a classic red mechanic's rolling tool chest. Lime green is the rarity accent.
- **Details:**
  - 4 caster wheels with lime hubs.
  - 4 drawers with chrome handles, lime end caps and white tags. The second drawer is pulled out and shows a row of 7 sockets.
  - Black corner guards.
  - A top chest with its lid open and a lime carry grip on the lid.
  - Tools sticking out: a big chrome open-end wrench, a lime screwdriver and a small wrench.
  - A hammer hangs on a hook on the left side. A chrome side bar is on the right.
  - Stickers: checker, lightning bolt, round badge and slant stripes. A "CRASH TOOLS" plate is on the front.
- **Glow:** small. Lime Neon trim on the cabinet top edge and the chest seam, plus a PointLight with range 8.
- **Size and parts:** 4.11 W × 5.55 H × 3.84 D, 108 parts.

### 3. Case_DragonEgg (Mythic)
- **Concept:** a huge scaled dragon egg with glowing lava cracks, sitting in a steel nest built from car parts.
- **The egg:**
  - 10 octagonal voxel layers covered in crimson and pink scales.
  - Yellow-orange Neon lava cracks run down 3 faces. The front crack has branches and a hot core.
  - 4 gold claws grip the egg.
  - Ivory horns with pink Neon tips sit on the sides. A crown of 3 spikes is on top, and a row of dorsal spikes runs down the back.
- **The nest:**
  - A ring of 10 chrome and steel exhaust pipes with heat-tinted (purple) tips.
  - 4 upright exhaust stacks with Neon flame tips.
  - 3 wheel rims, a gold chain draped across the front, and 8 Neon ember crystals.
  - A lava pool lights the inside with a PointLight (range 14).
- **Plinth:** dark with gold trim and corner studs, and a crimson underglow on all 4 sides.
- **Size and parts:** 4.70 W × 6.57 H × 4.70 D, 276 parts. This is the heaviest model.

### 4. Case_GoldenTrophy (Robux)
- **Concept:** a giant racing trophy cup.
- **Base:**
  - A stepped plinth: black, then an emerald step, then black with gold edges. Emerald underglow.
  - A gold pedestal with corner pillars and white Neon diamonds.
  - A big gold **R$ coin** with an emerald Neon rim on the front. Emerald side gems.
- **Cup:**
  - The stem has gold octagon tiers and an emerald band.
  - The bowl has an emerald band set with 8 diamonds.
  - Big C-handles with emerald gems.
  - An emerald laurel wreath with a ribbon on the front.
  - Emerald glowing "liquid" in the cup, with a large emerald gem in gold prongs on top (PointLight, range 12).
  - Two crossed checkered flags behind the cup.
- **Size and parts:** 4.70 W × 6.57 H × 4.70 D, 196 parts.

## Slots 3–5 (built from existing designs, per the lead)
- **Case_GarageVault** (copy of B_Legendary):
  - Tier set to Rare and recoloured to the B_Rare blue palette. Colours were mapped part by part from B_Legendary to B_Rare. Hazard yellow and the heat rings stay as they are.
  - Pips cut to 3 and re-centred. Plate changed to "RARE 03".
- **Case_NitroEngine** (copy of C_Legendary):
  - Tier set to Epic and recoloured to the C_Epic purple palette, mapped the same way.
  - Keeps its 4 pips (now purple).
- **Case_CrystalCore** (copy of A2b_Legendary, Hoist):
  - Tier Legendary, with the original gold/orange colours.
  - The floating crystal (36 parts) is scaled ×1.15 around its centre.
  - Pips raised from 4 to 5, and the pip plate widened to 1.65.
  - Size 4.60 × 5.66 × 4.39.
- The `StyleVariant` attribute on these 3 is kept from the source models. A `SourceModel` attribute was added to each.

## Honest notes
- **Junk Crate:** the front reads more rust-orange than grey. The plate text is slightly cut on the left ("NK-01" in the close-up).
- **Dragon Egg:** in the warm daylight it reads more pink-red than deep crimson.
- **Golden Trophy:** the flags are small from the front camera. The cup reads mostly as one big gold shape.
- **Part counts:** 108–276. All are still Parts with no bevel, the same as the other cases. Blender MeshParts would cut the counts.
- **Thin white lines:** there are thin white lines in the sky in the wide shot. They are not part of `_CaseLineup`; they come from something else in Workspace.

## Questions for Daniil
1. **Junk Crate:** keep the rust-orange look, or push it greyer (more grey sheets, rust only as patches) so Common clearly reads grey?
2. **Toolbox:** keep the red body with a lime accent, or go full green?
3. **Dragon Egg:** keep it pinker and brighter as built, or make it darker crimson with lava as the main glow?
4. **Golden Trophy:** make the checkered flags larger (they would push the width to the 5-stud limit)?
5. **Garage Vault and Nitro Engine:** are the plain recolours of the Legendary builds OK for Rare and Epic, or should they get their own extra details?

## v2 fixes (Daniil approved, 31.10)

Screenshots (`docs/reports/screens/3d-case-lineup-v2/`):
- `01_lineup_all.png`: the whole lineup.
- `02_closeup_junk_rare_epic.png`: Junk Crate, Toolbox, Garage Vault and Nitro Engine.
- `03_closeup_dragonegg_trophy.png`: Dragon Egg and Golden Trophy.

The shots show the VFX agent's effects in `VfxLocal` (green orbs, beams). Those are not part of the models.

### 1. Case_JunkCrate (Common)
- **Greyer:**
  - Right front sheet, bands, corner posts, lid strap and lid lip are now steel or gunmetal greys.
  - One scrap pipe is grey.
  - The pallet is weathered grey wood.
- **Rust as accents only:** rust edge strips on the bottoms of both front sheets, 3 rust patches, rusty feet on the 4 corner posts, plus the rust that was already there (drips, rebar, fold, nails).
- **Plate rebuilt:**
  - 1.62 × 0.56, nearly flat (3° roll), and in front of the sheets.
  - The text reads **"JUNK-01"** in full.
  - A small dented corner sits clear of the text.
- 172 parts.

### 2. Case_DragonEgg (Mythic)
- **Darker scales:** deep crimson/blood red (#32030c / #4e0511) with a near-black egg core (#1e0207). No pink.
- **Lava cracks:**
  - Cracks are wider and orange Neon (#ff7000), with a hot yellow Neon core strip (#ffd23c) on every crack that faces the camera.
  - New crack lines on the front-left and front-right faces (+14), so the glow reads from the front camera.
- **Other recolours:**
  - Horn tips, crown tips and ember crystals went from pink to orange/gold.
  - The exhaust heat-tint tips went from pink-lilac to dark violet-grey.
  - The lava-pool light is orange.
- The rarity pips are still Mythic pink.
- 313 parts and 95 Neon. It is still the most spectacular case and the heaviest model.

### 3. Case_GoldenTrophy (Robux)
- The old flags were hidden behind the bowl.
- **New flags:**
  - Two checkered flags, each 3 × 4 squares of 0.30 (0.9 × 1.2).
  - Each flies outward on its own gold pole with a ball finial. The poles stand on the handle tops at mid-depth.
  - The flags are fully above the handles and to the side of the cup, so they are clearly visible from the front.
  - They have a slight wave and droop.
- Size 4.74 W × 6.57 H × 4.70 D.

### 4. Tier rework for Garage Vault (Rare) and Nitro Engine (Epic)
Silhouettes are unchanged. The glow ladder by Neon count: Rare 4, Epic 33, Legendary 34, with a much bigger glowing mass and light on the Legendary.

**Case_GarageVault (Rare): clean, solid**
- Only 4 Neon parts: the 3 pips and the lock centre.
- **Glow removed:** vent glows, exhaust glows and side badges are now solid. Headlights and signals are glass (not Neon). The top orb is a blue glass dome, and its PointLight is removed.
- **Cleaner colours:** the yellow/black hazard side stripes are now white/blue. The purple heat rings are plain steel. The stripe and plate are clean white.

**Case_NitroEngine (Epic): more glow and detail than Rare, still below Crystal Core**
- **Body:** deeper purples on the banks, fins and crankcase, so the glow pops.
- **Metal:** cooler steel (gunmetal-chrome) instead of lilac.
- **Accents:** red is replaced by hot magenta (plug boots, oil filter), and the nitro valves are magenta Neon.
- **Glow:**
  - Brighter violet Neon; scoop flames are now Neon.
  - New: Neon halo rings behind the crank and blower pulleys (visible from the front).
  - New: Neon violet trim on all 4 top edges of the plinth.
- PointLight brightness 1.6 and range 9, below Crystal Core (2 and 12).
- 176 parts.

### Contract re-check (script, all 7)
All 7 are **OK**:
- PrimaryPart = Body. Body is anchored, unrotated, and its bottom is at y 600.
- Every other part is welded to Body, unanchored, has no collision and is Massless.
- `Tier`, `StyleVariant` and `PartCount` are set, and `PartCount` matches the real part count.
- Width and depth are ≤ 4.74, and height is ≤ 6.57.

| Case | W × H × D | Parts | Neon |
|---|---|---|---|
| Junk Crate | 4.30 × 4.31 × 4.00 | 172 | 1 |
| Toolbox | 4.11 × 5.55 × 3.84 | 108 | 8 |
| Garage Vault | 4.48 × 3.90 × 4.32 | 200 | 4 |
| Nitro Engine | 4.00 × 4.29 × 3.85 | 176 | 33 |
| Crystal Core | 4.60 × 5.66 × 4.39 | 137 | 34 |
| Dragon Egg | 4.70 × 6.57 × 4.70 | 313 | 95 |
| Golden Trophy | 4.74 × 6.57 × 4.70 | 196 | 39 |

### Honest notes
- **Global light:** the warm, bright scene light (Lighting / ColorCorrection, not my zone) still lifts reds and makes chrome slightly pink. The egg scale tops read bright red in the sun, but the egg core and the overall read are now deep crimson.
- **Trophy flags:** they are 0.9 wide each. They are not wider because of the 5-stud Lift limit, but now they are fully visible instead of hidden.
- **Dragon Egg cost:** it rose to 313 parts. Converting to MeshParts later would cut this.
- **Process lesson (3d):** setting `CFrame` on a part welded to an anchored Body moves the whole assembly. To move one part, first remove its weld, move it, then re-weld. This happened once to Junk Crate and Golden Trophy; both were restored to their exact slots (-973 / -1021, y 600.15, z 114) and checked.
