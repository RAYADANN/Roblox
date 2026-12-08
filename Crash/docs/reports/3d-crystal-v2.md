# 3D: new Crystal case concepts (A2), Legendary tier

Status: **3 concepts for Daniil to choose from.** Only the Legendary tier is built. Once a concept is picked, the other 5 tiers follow the same rules as the v2 grid (colour, glow, scale and pips).

What was touched: only new objects in `Workspace._CaseStyleVariants`. Rows A, B and C, `_VehicleStyleVariants`, `ServerStorage`, the map, code and UI were not changed.

## Why
Daniil's feedback: row A (Crystal Crate) reads like row B (Garage Vault). Both are boxes with a round wheel or lock on the front. Each new concept has a silhouette that is **not a box** and has **no round front emblem**.

## Layout
- **Pad.** A new lime pad `A2Pad` (34 × 9) with the rim `A2PadRim`. It sits in front of row A, centred at (-1000, 599.5, 56). The pad top is at y 600, the same as the main pad.
- **Sign.** A flat sign `Sign_A2` reads "A2 NEW CRYSTAL" and sits at the left end of the pad (x -988.5).
- **Labels.** There is a small label in front of each model: `Label_A2a/b/c` ("1 GEODE", "2 HOIST", "3 FUEL CELL").
- **Order.** Models stand at z 56. Seen from the front camera, left to right: A2a (x -996.5), A2b (x -1003.5, which is the Legendary column), A2c (x -1010.5).

## Concepts
| # | Model | StyleVariant | Parts | W×H×D | Silhouette |
|---|---|---|---|---|---|
| 1 | `A2a_Legendary` | A2a_GeodeTyre | 177 | 4.58×5.40×4.70 | **Geode in a tyre.** A dark rock egg with gold veins sits in a flat-lying racing tyre with a gold rim and 4 gold clamps. The egg is cracked open: the two top halves are tilted outward and lined with glowing crystal teeth, and a fan of orange crystals bursts out of the crack. Reads as a wide, low bowl with a spiky crown. |
| 2 | `A2b_Legendary` | A2b_HoistClaw | 136 | 4.60×5.66×4.39 | **Gem on an engine hoist.** A yellow-and-black hazard A-frame gantry holds a winch and chain, with a 4-finger claw at the end. The claw grips a double-pointed floating gem over a gold gear plinth that has a glowing emitter and a faint Neon lift column. Reads as an open frame (an arch) with a gem in the middle, the most "not a box" of the three. |
| 3 | `A2c_Legendary` | A2c_FuelCell | 120 | 4.32×5.75×4.32 | **Crystal fuel cell.** A tall hexagonal glass capsule with gold hex caps, a dark middle band with rivets, 3 hydraulic pistons with glow strips, and a red T-valve with a glowing tip on top. A crystal cluster glows inside the glass. Reads as a tall, narrow column. |

## Contract (all three)
- `PrimaryPart = Body` (a 4.3 × 0.35 × 4.3 plinth, not rotated). Front faces -Z. The bottom is flat at y 600.
- Every other part has a `WeldConstraint` to Body, with Anchored = false, CanCollide = false and Massless. Only Body is anchored, as in the rest of the showcase.
- Attributes: `Tier` = Legendary, `StyleVariant`, `PartCount`, plus `Concept` (a one-line description).
- One `PointLight` sits in the part named `Crystal`: range 12, brightness 2, colour ff5400, the same as A_Legendary.
- The Legendary palette is reused from the v2 grid: gold d68c14 / ffc028 / ffce40 metal, dark 302c3a / 1e1c22, Neon ff5400 / ffc846.
- Rarity pips: 4 gold Neon cubes on the front. On A2a they are on the tyre, on A2b on the plinth, on A2c on the lower cap.
- Lift fit (5 × 5): the widest is 4.60 and the deepest is 4.70 (A2a). The tallest is 5.75 (A2c), which is ≤ 6.

## Screenshots (`docs/reports/screens/3d-crystal-v2/`)
- `01_concepts_A2.png`: the 3 concepts together, front view.
- `02_A2_vs_rows_A_B.png`: the concepts in front of rows A and B, for comparison.

## Honest notes
- **A2a.** It is still the "heaviest" (177 parts), and from the front the broken shell halves read more like blocks than a rock. Mesh versions from Blender with real bevels would help most here.
- **A2b.** The gem is smaller than A's crystal pile. The frame makes the most distinctive silhouette, but at long distance the gem is the only focus. It could be scaled up by about 15% if Daniil picks it.
- **A2c.** The crystals inside the glass are dimmer than an open crystal. The reveal could be the glass panels opening or shattering, which is the VFX or code side. It is the most "car / tech" themed of the three and the clearest silhouette at distance.
- None of them use a round wheel or lock emblem on the front, so they no longer look like B.
- They are still Parts with no bevel, the same style as the grid.

## Questions for Daniil
1. Which concept: 1 Geode, 2 Hoist, 3 Fuel Cell, or a mix (for example, the fuel-cell capsule held by the hoist claw)?
2. After you pick one, should I build all 6 tiers of it to replace row A?
