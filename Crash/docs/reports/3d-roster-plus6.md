# 3D: Roster +6, the 6th vehicle in each case (contracts §22, 31.10)

Status: **all 6 are built and pass the contract check (PASS 6/6).** They are not saved yet: Daniil, press **Ctrl+S** in Studio.
Scope: only these 6 Models, their signs, and the pad extensions. I did not touch the map, code, UI, VFX (VfxLocal), `ServerStorage`, Golden Trophy, or any existing vehicles.

## Where they are
Each new vehicle is the 6th in its row, at the same spacing as its row-mates. Every case keeps its own sign style; the new sign is a clone of its neighbour's.

| Case | Model (VehicleId) | Position (x, z) | Sign |
|---|---|---|---|
| JunkCrate | WheelbarrowRacer | -1242, -10 | `JunkCrate/_Display/Sign_Wheelbarrow Racer` + RarityStrip |
| Toolbox | QuadBike | -1242, 12 | `Toolbox/_Display/Sign_Quad Bike` + RarityStrip |
| GarageVault | GarbageTruck | -1158, 110 | `GarageVault/_Display/Sign_GarbageTruck` |
| NitroEngine | MuscleCar | -1158, 134 | `NitroEngine/_Display/Sign_MuscleCar` |
| CrystalCore | JetCar | -1152, 215 | `CrystalCore/_Showcase/Sign_Jet Car` |
| DragonEgg | PhoenixBike | -1152, 243 | `DragonEgg/_Showcase/Sign_Phoenix Bike` |

**Pads extended along X** so the new vehicles sit on the pad. The pad and its rim were resized together each time:
- Junk/Toolbox `ShowcasePad`: 84 → 98, centre x = -1207.
- Vault/Nitro `ShowcasePad`: 82 → 96, centre x = -1193.
- Crystal and Dragon `Pad`: 90 → 106, centre x = -1192.

The Golden Trophy pad was not touched.

Screenshots, two collages in `docs/reports/screens/3d-roster-plus6/`:
- `01_common_to_epic.png`
- `02_legendary_mythic.png`

## Vehicles
| Vehicle | Rarity | Parts | W×H×L | Rider top | Debris_* | Concept / focal point |
|---|---|---|---|---|---|---|
| Wheelbarrow Racer | Common | 248 | 5.6×6.0×11.2 | 1.85 | WheelF, WheelRL/RR, Sunflower, SoilBag, Shovel, Hose | **Body:** a blue garden wheelbarrow, voxel tray with rust patches and duct tape, a rolled rim, and wooden handles with red grips. **Wheels:** one big front wheel with a chevron tread and a red rim; two white pram wheels at the back. **Focal point:** a **sunflower in a pot with a face** on the nose. **Seat and cockpit:** a cushion seat and a COMPOST bag with a sprout as the seat back; a bike handlebar with a bell and mirror. **Props:** a watering can with a GAS sticker, a garden hose, a strapped-on shovel, a pinwheel, seed packets, and a cardboard number 7. **Neon:** only the bike lamp and a rear reflector. |
| Quad Bike | Uncommon | 330 | 6.6×5.9×10.5 | 3.05 | 4 wheels, FrontRack, Handlebar, Cooler | **Body:** an orange "BEAST 4x4" ATV with voxel fenders and mud spots, diamond-plate footboards, and 4 A-arms with yellow coil shocks. **Wheels:** knobby chevron tyres. **Focal point:** an **angry face with headlights and brows**. **Front:** a winch with a hook, a front rack with an LED light bar. **Rear:** a SNACKS cooler on bungees, a jerrycan, and a flag whip. **Other details:** a snorkel, a finned engine, and a BEAST plate. **Neon:** green underglow, tank stripe, dash, and hub glow. |
| Garbage Truck | Rare | 369 | 8.3×8.3×13.7 | 5.62 (cab roof) | 4 wheels, Beacon, BumperFront, Hopper, BinArm | **Livery:** a green and white CITY CLEAN truck with a voxel container, ribs, and a recycling logo. **Cab:** a cab-forward front with a grille and quad lights, amber beacons, a stack, and a fuel tank; dual rear wheels. **Focal point:** the **side arm lifts a blue bin above the hatch while trash falls out**. **Rear:** the hopper is stuffed with bags, a banana, a fish bone and a boot, with flies over it, a chevron stripe, and hydraulics. **Neon:** cyan accents. |
| Muscle Car | Epic | 319 | 8.2×5.0×12.0 | 4.92 (roof) | 4 wheels, Hood, Spoiler, BumperFront, BumperRear | **Livery:** a black 70s muscle car with **two gold racing stripes** over the hood, roof and trunk. **Focal point:** a gold shaker scoop labelled NITRO. **Front:** a chrome grille with quad headlights and hood pins. **Body and rear:** a fastback with louvres, a ducktail spoiler, side pipes, quad tail lights and quad exhaust tips, and fat rear tyres on chrome 5-spoke rims. **Neon:** violet underglow, chin line, and exhaust glow. |
| Jet Car | Legendary | 296 | 7.6×7.4×13.3 | 4.45 (canopy) | 4 wheels, Nose, Canopy, TailFin, Chute | **Body:** a pearl, blue and gold land-speed car with **twin jet nacelles**. **Engines:** gold intake lips with fan blades and a spinner at the front; chrome nozzles with petals at the back. **Focal point:** **Neon afterburners** with flame cones and shock diamonds. **Wheels:** solid gold disc wheels with wheel spats. **Cockpit and tail:** a glass canopy with a pilot, a stepped nose with a pitot tube and canards, and a T-tail fin labelled JC-1. **Other details:** a parachute pack, rivets, and crystal emblems. |
| Phoenix Bike | Mythic | 337 | 6.9×7.3×13.4 | 3.45 (seat) | WheelF, WheelRL/RR, Head, WingL, WingR, Tail | **Body:** a crimson chopper-trike with a feathered voxel body. **Focal point:** a **phoenix head** with a gold beak, Neon eyes and a fire crest. **Wings:** raised wings with 3 layers of feathers (crimson, orange, and Neon primaries with yellow tips). **Tail:** a fan of fire feathers with "eyes". **Wheels:** gold wheels with Neon fire spokes. **Other details:** a gold V-twin engine, exhausts with fire tips, gold talons on the footpegs, a chest gem, and ape-hanger handlebars. |

## Contract (same as the row-mates: 3d-vehicle-style.md and the 3d-roster-* reports)
- **Attributes:** `VehicleId` = Model name, `DisplayName`, `Rarity`, `Case`, and `PartCount` (equal to the real count).
- **Body:** `PrimaryPart = Body`, unrotated, front faces -Z. Body is the only anchored part (showcase); un-anchor it when moving the vehicle to ServerStorage.
- **RiderPoint:** 2×0.2×2, Transparency 1, CanCollide off, Massless; its top face is the seat.
- **Welds:** WeldConstraint only, and every part is connected to Body. Each `Debris_*` has exactly one weld to Body, its details are welded to that Debris, and the check confirms that cutting the Debris↔Body weld frees the whole group.
- **Collision:** only Body and Debris_* collide. All details have CanCollide off, CanTouch off and Massless on.
- **Mutation tags** are on every part: `Primary/Secondary/Accent/Trim/Glow/Dark`, with `MutationSkip` on glass and RiderPoint.
- **Check script results:** PASS 6/6. Part counts are within tier ranges (Common/Uncommon 150–350, Rare/Epic 200–400, Legendary/Mythic ≤500). Junk/Toolbox sizes are within 7×6×12. Each vehicle has 3–8 Debris parts.

## Notes for the lead
1. **Wheelbarrow and Phoenix have 3 wheels** (WheelF + WheelRL/RR), the same way the Pizza Scooter is a trike. The coder should check physics and steering with a single front wheel.
2. **Garbage Truck is 13.7 long and 8.3 tall** (because of the bin raised on its arm), within the Tow Truck and Ice Cream Truck range. Jet Car (13.3) and Phoenix (13.4) are long because of the nose and tail. Oversized vehicles are allowed by the 31.10 decision.
3. **Jet Car is at 296 parts**, just under the ~300 target, like Bulldozer and MiniTank.
4. **Rider heights:** Wheelbarrow is low (1.85; the rider sits in the tray) and Phoenix is 3.45. The coder should check the camera and ragdoll on these two.
5. **Pink line near the Muscle Car in the screenshot:** a thin pink line on the ground near the Muscle Car is not a part of my model (probably a VfxLocal beam). The VFX agent's rings and particles are already showing on the new vehicles.
6. **Viewport shared with other agents:** Studio was in Play mode for a few minutes (another agent was testing), and the viewport was sometimes blank. Nothing was lost.

## Wow checklist (self-check)
- **Silhouette and one focal point per vehicle:** yes. Sunflower, angry face, raised bin, gold scoop, afterburners, phoenix head and wings.
- **Tier palette:**
  - Common: almost no Neon.
  - Uncommon: green Neon.
  - Rare: cyan Neon.
  - Epic: violet Neon plus chrome.
  - Legendary: gold.
  - Mythic: plenty of fire Neon.
- **No repeated body colour within a row:** yes.
- **Weaker than the reference:** parts only, no real bevels (same as the rest of the roster). Phoenix wings read best from 3/4 or side; from straight ahead they are thin.
