# 3D: vehicle roster for Junk Crate (Common) and Toolbox (Uncommon), 10 vehicles

Status: **all 10 built, contract check PASS.** Studio: `Workspace._VehicleRoster/JunkCrate` and `/Toolbox`. The showcase sits on a lime stud pad at (-1200, 600, 1), 84×52, in `JunkCrate/_Display`. The Junk Crate row is at z = −10 and the Toolbox row at z = +12. Vehicles are spaced every 14 studs along X (x = −1172 … −1228) and all face −Z. Each vehicle has a tilted name sign in front, with a rarity stripe (grey Common, green Uncommon); the signs are in `<Case>/_Display`.
I did not touch the map, code, UI, VFX, `ServerStorage` or other cases.

Screenshots (`docs/reports/screens/3d-roster-junk-toolbox/`):
- `01_junk_crate_row.png`: Junk Crate row, front view.
- `02_toolbox_row.png`: Toolbox row, 3/4 view.
- `03_closeup_bathtub.png`: close-up of Bathtub on Wheels, with the Trash Bin, Forklift and Tractor behind it.

## Contract (per 3d-vehicle-style.md / contracts §3)
- `Model` named by VehicleId. Attributes: `VehicleId`, `DisplayName` (English), `Rarity` (`Common` / `Uncommon`), `PartCount`, `Case`.
- `PrimaryPart = Body` (frame, unrotated, front −Z). `RiderPoint`: 2×0.2×2, transparent, no collision, Massless; its top face is the seat.
- Everything is joined with WeldConstraint. **Only Body is Anchored** (showcase); remove the anchor when moving the vehicle to ServerStorage. Small parts are Massless with CanCollide off; tires and large parts keep collision.
- `Debris_*` parts: 7–8 per vehicle. Decorations are welded to their Debris part (wheel = tire + lugs + rim + hub), so a broken-off piece flies away whole, same as on the trucks.
- **Mutation tags (CollectionService) are on every visible part:** `Primary` (main paint), `Secondary` (light/cream/props), `Accent` (gold, yellow, bright accents), `Trim` (chrome, metal, wood frame), `Glow` (all Neon), `Dark` (tires, black). Glass, water and RiderPoint use `MutationSkip`.
- Check script: Body/PP, attributes, RiderPoint, exactly 1 anchored part, Debris 3–8, every part welded to Body (GetConnectedParts), every part tagged, 150–350 parts, size ≤ 7×6×12. **All 10 PASS.**

## Junk Crate: Common (scrappy, made from junk, Neon only as 1–3 tiny spots)
| Vehicle | Concept | Parts | W×H×L | RiderPoint top | Debris |
|---|---|---|---|---|---|
| Shopping Cart | Chrome supermarket cart with red plastic rails and handle. A cardboard box marked FRAGILE is the seat. Groceries inside: watermelon, milk, CRUNCH! cereal, bananas, toilet paper, soda six-pack. A baguette sticks out the front, plus a SALE! sign, a MEGA MART ad board, a coin lock and a bike light | 193 | 5.7×5.9×9.7 | 3.18 | Watermelon, Baguette, ChildSeat, SaleSign, 4 wheels |
| Lawn Mower | Orange ride-on "MOW 3000" with a voxel hood, chrome grille and headlights. A garden gnome rides on the hood. Grass clumps on the mower deck and spraying from the chute, a green grass bag at the back with tufts, a high-back seat, big chevron-tread rear wheels | 181 | 6.9×5.0×9.1 | 2.90 | Hood, Gnome, GrassBag, SteeringWheel, 4 wheels |
| Office Chair Racer | Purple "BOSS" gaming chair on a 5-star caster base. A fire-extinguisher "rocket" is duct-taped to the back, with a clipboard wing. Keyboard bumper with a mouse on its cable, desk-lamp headlight, #1 coffee mug with pencils, sticky notes, number 00 | 158 | 5.3×6.0×8.1 | 3.25 | Headrest, ArmrestL/R, Extinguisher, Lamp, Mug, Keyboard |
| Bathtub on Wheels | Pink clawfoot tub with gold claw feet on wheels. Blue water with foam bubbles, a big rubber duck on the front, shower pole with shower head, faucet with H/C taps. Plunger antenna, towel on the side, soap and shampoo, drain plug on a chain, SPLASH! sign | 220 | 5.4×6.0×9.0 | 3.25 | Duck, ShowerPole, Faucet, Plunger, 4 wheels |
| Trash Bin Kart | Green wheelie bin "13 / TRASH" lying on a wooden plank, with its own big wheels at the back and skateboard wheels at the front. The lid stands up as a spoiler with radioactive slime (the only Neon). A stack of newspapers is the seat, steering is a hubcap on a broom handle. Banana peel, fish skeleton, cans, an old boot, flies, a tire as the bumper, a tin-can exhaust | 187 | 6.0×5.9×10.4 | 2.20 | Lid, BananaPeel, FishBone, TireBumper, 4 wheels |

## Toolbox: Uncommon (shinier: chrome, gold, green Neon as the rarity accent)
| Vehicle | Concept | Parts | W×H×L | RiderPoint top | Debris |
|---|---|---|---|---|---|
| Go-Kart | Blue-and-yellow racing kart #12 with gold 6-spoke rims and slick tires with yellow sidewall stripes. Side pods with TURBO, green Neon underglow, a finned engine with red air filter, chrome exhaust, rear wing with Neon edge, checkered flag on a whip, nerf bars, brake disc | 159 | 7.0×5.2×9.6 | 1.50 | NoseCone, SidePodL/R, Engine, 4 wheels |
| Pizza Scooter | Mint retro delivery trike (3 wheels, so it stays stable). Voxel leg shield with a ZOOMA badge, round headlight, mirrors, windshield. A red PIZZA box with an Italian stripe and HOT! on the back, and a giant pizza-slice sign with pepperoni on the box. Green Neon underglow | 151 | 5.0×6.0×8.4 | 3.10 | PizzaBox, PizzaSign, FrontShield, Windshield, 3 wheels |
| Golf Cart | Sky-blue country-club cart with a striped canopy and windshield. Golf bag with clubs and pom-pom covers, flag "18", ball washer, golf balls on the dash, scorecard, CLUB badge, golf-ball hood ornament, drink. Neon dash, roof edge and underglow | 182 | 5.6×5.7×9.2 | 2.68 | Roof, GolfBag, FlagPin, 4 wheels |
| Forklift | Yellow voxel forklift with a black-and-yellow hazard stripe and a counterweight with stripes. Propane tank, overhead guard, orange beacon. Mast with chains and a lift cylinder, forks carrying a pallet with a FRAGILE / THIS SIDE UP crate. Mast headlights, levers, spinner knob | 229 | 5.6×6.0×10.5 | 3.33 | Forks, Pallet, Crate, Beacon, 4 wheels |
| Mini Tractor | Classic red tractor with cream rims and big chevron tread. A chicken rides on the hood. Exhaust stack with a flap, glass air cleaner, front weight stack, fender lamps, yellow sprung seat, hay bale with a pitchfork at the back, toolboxes, green Neon line on the hood | 195 | 6.6×5.3×9.4 | 3.38 | Hood, Chicken, HayBale, 4 wheels |

## Style (per approved trucks A/B/C)
Toy proportions, oversized wheels with block-lug tread and spoked/dished rims. Body panels are voxel tiles in two tones of the main color with a seam gap, as on truck A. Mechanical detail follows truck B: suspension, exhausts, levers, chains. Each vehicle has one clear concept and one focal point: the duck, gnome, pizza slice, chicken, crate, extinguisher and so on.
Body colors don't repeat inside a case: red / orange / purple / pink / green and blue / mint / sky-blue / yellow / red. The Common row has almost no Neon. On the Uncommon row, green Neon marks the rarity.

## Notes / for the lead
- Part counts: 151–229, budget 150–350.
- Size limit: the Go-Kart is exactly 7.0 wide and the Forklift and Chair exactly 6.0 tall, both right at the limit. The Trash Bin Kart is 10.4 long, which is within limits.
- Rider heights vary by concept: the kart is low (1.5), the tractor and forklift sit high (3.3–3.4). The coder should check camera and ragdoll on the low kart.
- In the reference view the thin vertical white line belongs to someone else's object, not to this folder.
- Not done (outside my zone): transfer to `ServerStorage.Vehicles` and balance config. Particle VFX for mutations comes from the VFX agent; the tags are already set.
