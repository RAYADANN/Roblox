# 3D: case style, 3 concepts (Legendary)

Status: **stage 1, concepts to choose from. Nothing beyond this stage.** Location: `Workspace._CaseStyleVariants` (lime stud pad at x ≈ -1000, y 600, z 80; pad is a copy of the vehicle showcase pad). Seen from the front (camera at -Z), left to right: **A** (x -990), **B** (x -1000), **C** (x -1010). Every case faces -Z.
Not touched: `ServerStorage.Cases`, `_VehicleStyleVariants` (I only cloned its pad), map, code, UI.

Screenshots (`docs/reports/screens/3d-case-style/`):
- `01_lineup_ABC.png`: all three cases, 3/4 view at distance (silhouette check).
- `02_closeup_A_crystal_crate.png`: close-up of A.
- `03_closeup_C_nitro_engine.png`: close-up of C, with B in the background.

## Summary
| Concept | Parts | W × H × D (studs) | Focal point |
|---|---|---|---|
| A Crystal Crate | 311 | 4.5 × 5.5 × 4.05 | cluster of orange Neon crystals on the lid + steering-wheel emblem |
| B Garage Vault | 201 | 4.5 × 3.9 × 4.3 | wheel-lock (tyre + gold rim) on a round vault door + core glowing through the grille |
| C Nitro Engine | 170 | 4.0 × 4.3 × 3.85 | V8 with a blower, glowing scoop and 8 zoomie stacks |

All three fit on the Lift: Lift is 5 × 5, and the widest case is 4.5 wide (half-width 2.25 < 2.5). The heights of A (5.5) and C are higher than the old ones (max 3.95) but still well below TimerAnchor (~8.5). **Daniil to confirm: is a taller case OK?**

## Contract (kept from 3d-cases-tiers.md)
- `Model`, `PrimaryPart = Body`: flat dark plinth at the bottom, centred on X/Z, no rotation. Bottom is flat, front faces -Z.
- Every part is attached to Body with a `WeldConstraint`: Anchored = false, Massless, CanCollide = false (only Body collides). On the showcase copies only Body is anchored. Remove that anchor when moving them to `ServerStorage.Cases`.
- Attributes: `Tier = "Legendary"`, plus service attributes `StyleVariant` and `PartCount`. Once a style is chosen, I'll rename the models to `Case_Common..Case_Mythic` and `Case_Robux`.
- Each case has one `PointLight` inside the glowing core: Range 11–12, gold colour. This is part of the model, not VFX.
- Every case has the same **rarity pips** on the plinth front: small Neon cubes, 4 of them on Legendary. Tier can be read without colour too.

## Concepts
**A: Crystal Crate (SAP-cage).** Heavy voxel crate with 3×3 tiles on every side in an orange/gold checker. Each tile has a light top edge and a dark bottom edge, which fakes a bevel. Behind the tiles is a **glowing Neon core**, so the seams between tiles glow. Dark metal frame with gold corner caps and silver bolts. Hazard belt (yellow/black) around the bottom, leather side straps with gold buckles. Front: cream emblem plate with a steering wheel (black rim with red markers, 3 spokes, gold hub with a Neon centre). Lid has glowing cracks and gold nuggets. On top is a cluster of 13 voxel crystals (column, diamond tip, highlight strip, shadow face); 4 more crystals break out of the corners. Closest of the three to the Epic cage in SAP. Its silhouette (crystals) is the easiest to read at distance.

**B: Garage Vault.** A cross between a toolbox and a safe. Round vault door with 12 gold bolts and hinges. The lock is **a real wheel**: tyre with tread, gold rim with spokes, Neon cap. Round Neon headlights in chrome bezels, amber turn signals, glowing vents. Toolbox handle with rubber grips on top. Grille cage over a **glowing core orb** that shows between the slats. Two chrome exhaust pipes with gold tips and a glow inside. Side drawers with chrome handles, a hazard stripe and a "LGND 07" plate. Tyre bumpers on all 4 corners. The most "car-themed" concept. Weaknesses: the core is only visible from above, and the silhouette is a box with no spikes, so it reads weaker than A at distance.

**C: Nitro Engine (my own concept).** A loot case shaped like a dragster V8. Gold-orange crankcase with fins and Neon slits. Two cylinder banks with gold valve covers, chrome ribs and a **glowing gasket**, red plug boots. Chrome blower with a gold scoop; the scoop mouth glows Neon through a grille. Front drive: pulleys, belt, alternator, oil filter. Headers merge into collectors with glowing tips. 8 vertical zoomie stacks with Neon rings, which give the silhouette its "crown". Glass Nitro bottles with a Neon core at the back. Fits a car-crash game best ("open the engine, get a car"). Weakness: up close the many small parts read busy, and the front pulleys can look like a "face".

## How tiers would work (no models built yet, only the scheme)
Colours: Common grey, Rare blue, Epic purple, Legendary gold/orange, Mythic red/pink, Robux green. In every concept the swap is done by tags (`Primary`, `Secondary`, `Trim`, `Glow`) plus a pip count from 1 to 5. On top of that, each higher tier adds detail:
- **A:** Common is a wooden crate with no crystals and no glow. Rare adds a metal frame and 1–3 small crystals. Epic gets glowing seams and 5 crystals. Legendary is the current version. Mythic adds crystals on all corners and on the lid, plus a crown of tall shards, and the frame turns dark red. Robux is a black crate with green Neon crystals and a gold R$ emblem.
- **B:** Common is a plain metal toolbox with no headlights or core. Rare adds headlights and a wheel-lock. Epic adds exhausts and a glowing grille. Legendary is the current version (gold rim, tyre bumpers). Mythic adds a double exhaust with Neon tips, light bars on the roof and a red chrome finish. Robux is black and green with an R$ plate.
- **C:** a natural "engine class" progression. Common is an inline-4 with no blower. Rare is a V6. Epic is a V8 with glowing gaskets. Legendary is the current version (blower + zoomies). Mythic is a twin-turbo with two blowers, bigger Nitro bottles and red-pink Neon. Robux is a green "electro-motor" with glass coils.
- In every concept the outline gets taller and more complex as tier rises (more spikes and glow), so rarity can be read from silhouette alone.

## 3D agent's recommendation (decision is Daniil's)
**A** is the most "SAP": crystals give it WOW at distance and it scales cheaply across tiers. Details from **B** are worth borrowing for A: the wheel-lock in place of the emblem, headlights and tyre bumpers on the corners, so the car theme reads stronger. **C** is a strong unique idea; it could be used for 1–2 special cases (event or Robux) instead of the whole line.

## Self-check
- Silhouette readable at distance: A yes, C yes (zoomies + scoop), B partly (box).
- One focal point: A crystals, B wheel-lock, C scoop + stacks.
- Palette 60/30/10: orange-gold / graphite / Neon orange. Neon orange (255,84,0) was chosen deliberately, because yellow Neon washed out to white on a gold body.
- Next to the reference it **does not look cheaper in silhouette yet, but it is flatter**: Parts have no real bevel. The final version should be built in Blender as MeshParts with a 0.06 bevel, same as the trucks.
- Neon is weaker in daylight than in the reference. Sparkles and aura are the VFX agent's job.

## Questions for Daniil
1. Which concept (A / B / C), or a hybrid like "A + B details"?
2. Is a case 4.5–5.5 studs tall OK (the old ones were 3–4)?
3. Should the Robux case be green or rainbow (an old question, still open)?
4. Do we keep rarity pips on the plinth as a colour-free tier marker?
