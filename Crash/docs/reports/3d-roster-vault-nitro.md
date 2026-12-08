# 3D: Garage Vault (Rare) + Nitro Engine (Epic) roster, 10 vehicles

Status: **built, contract check PASS on all 10.** Not saved: Daniil, press **Ctrl+S** in Studio.
Scope: vehicle models only. I did not touch the map, code, UI, VFX, `ServerStorage` or other cases' folders.

## Where to look
- `Workspace._VehicleRoster/GarageVault/<Vehicle>` and `/NitroEngine/<Vehicle>`.
- The showcase pad and signs are in `GarageVault/_Display` (lime stud pad 82×50 at (-1200, 600, 120)) and `NitroEngine/_Display`.
- Each row runs along X with vehicles 14 studs apart at x = -1228 / -1214 / -1200 / -1186 / -1172. Garage Vault is at z = 110 and Nitro Engine at z = 134. Every vehicle faces -Z and has a tilted name sign in front (white name, rarity in the case colour: cyan Rare / violet Epic).
- Screenshots (`docs/reports/screens/3d-roster-vault-nitro/`): `01_row_garage_vault.png`, `02_row_nitro_engine.png`, `03_closeup_hot_rod.png`.

## Vehicles
| Case | Vehicle | Parts | Size W×H×L | Rider top | Debris_* (besides 4 wheels) | Concept / hero details |
|---|---|---|---|---|---|---|
| Vault | Old Taxi | 246 | 8.1×6.2×12.0 | 5.36 (roof) | Hood, Trunk, RoofSign, BumperFront | 70s checker cab: voxel checker band (56 tiles), TAXI roof sign, quad round headlights, chrome grille, whitewalls, primer door with tape X, rust voxels, "HONK!" sticker |
| Vault | Ice Cream Truck | 233 | 8.1×10.6×11.8 | 5.56 (roof) | Cone, BumperFront | Pink/mint van, giant 2-scoop cone with cherry and neon sprinkles, frosting drips along the roof, striped awning serving window with treats on the counter, MENU board, speaker horn, ladder |
| Vault | School Minibus | 222 | 8.2×6.7×11.6 | 5.62 (roof) | RoofSign, StopArm, BumperFront | Snub bus, black rub rails, 8 windows, red/amber warning lights, octagon STOP arm, crossover mirrors, roof rack with backpack, books and football, EMERGENCY DOOR |
| Vault | Tow Truck | 205 | 8.3×6.1×13.7 | 5.06 (cab) | Hood, LightBar, BumperFront, Boom | Red cab, amber light bar, hazard-striped boom with pulley, chain and hook, yellow wheel-lift, diamond-plate toolboxes, chrome stacks, push bar and winch, spare tyres, traffic cone |
| Vault | Police Cruiser | 203 | 8.2×6.0×12.5 | 5.26 (roof) | Hood, LightBar, PushBar, BumperFront | Black-and-white "panda" livery, red/white/blue light bar, push bar with strobes, gold shield badges, POLICE doors, spotlight, ducktail, steel wheels |
| Nitro | Dune Buggy | 207 | 8.8×8.8×11.3 | 5.34 (cage roof) | Nose, LightPod, Spare | Candy-orange tub with voxel flames, white roll cage with pink neon, 4-lamp light pod, exposed chrome engine with velocity stacks and flaming headers, balloon rear tyres, whip flag |
| Nitro | Hot Rod | 240 | 8.4×5.1×11.0 | 5.06 (roof) | Hood, Scoop | Chopped candy-violet coupe, 5-tier voxel flames per side, chrome blower and scoop with neon butterflies, 8 zoomies with flame tips, cycle fenders, NOS bottles, rake on big rear tyres |
| Nitro | Rally Car | 203 | 8.5×6.9×11.8 | 5.26 (roof) | Hood, LightPod, BumperFront, Wing | 90s Group-A hatch in blue/white with pink neon, gold rims, box flares, 4-lamp light pod, big wing, roof scoop, red mud flaps, "77" roundels, splitter |
| Nitro | Fire Truck | 225 | 8.3×6.4×12.8 | 5.06 (cab) | LightBar, Ladder, Cannon, BumperFront | Red/white/chrome, ladder with 10 rungs, water cannon, 6 chrome roll-up doors with slats, hose reels, gold bell, siren, gold "NITRO FD" |
| Nitro | Drag Racer | 206 | 8.8×6.2×13.6 | 3.16 (canopy) | Nose, Wing, Chute | Hot-pink dragster with slick rear tyres (no tread), skinny spoked fronts, huge blower scoop, 8 zoomies, high wing with NITRO end plates, wheelie bar, parachute pack, checker panels |

Rare vs Epic: Rare vehicles are characterful everyday machines with cyan Neon accents (hub glow, underglow) and less chrome. Epic vehicles are flashier: more chrome, violet/pink Neon, voxel flames, blowers and zoomies, wings, light pods and gold.

## Contract (follows 3d-vehicle-style.md)
- `Model` attributes: `VehicleId` (e.g. `OldTaxi`), `DisplayName`, `Rarity` (`Rare` / `Epic`), `Case` (`GarageVault` / `NitroEngine`), `PartCount`.
- `PrimaryPart = Body` (dark frame, no rotation, front -Z). Only Body is anchored (showcase); un-anchor it when moving to `ServerStorage`.
- `RiderPoint` is 2×0.2×2, Transparency 1, no collision, Massless; its **top face** is the rider spot.
- Every part is welded with `WeldConstraint`. Details belonging to a `Debris_*` part are welded **to that part**, and each `Debris_*` has exactly one weld to Body. Wheels are `Debris_WheelFL/FR/RL/RR` (Cylinder) with treads, rim, spokes, hub and glow cap welded to the tyre.
- Collision: Body, tyres and `Debris_*` have CanCollide on. All detail parts have CanCollide and CanTouch off.
- Mutation tags (CollectionService) are on **every** part: `Primary / Secondary / Accent / Trim / Glow / Dark`. Glass is tagged `Dark` so it is not recoloured.
- **Contract check script** (connected weld graph from Body, anchoring, RiderPoint, 4 wheels, Debris welds, tags, 200–400 parts): **PASS 10/10.**

## Checklist (studio-visual-craft)
- Silhouette and concept are readable per vehicle: yes. Each has one focal piece (TAXI sign, cone, STOP arm, boom, light bar, cage and pod, blower, wing and pod, ladder, slicks and wing).
- Palette 60/30/10 with an accent: yes. Rarity Neon colour is consistent (Rare cyan, Epic violet/pink).
- Same style as the approved trucks (chunky toy proportions, big wheels, bevel caps, lots of small parts): yes.
- Weaker than the reference: same Part-based limitation as the approved trucks (no real bevels). Hot Rod and Buggy flames read best from the side, less from the front 3/4.

## Notes / open questions
1. Ice Cream Truck is 10.6 tall because of the cone (other vehicles are ≤ 8.8). The cone is `Debris_Cone` and flies off on a crash. Should it be shrunk?
2. Tow Truck (13.7) and Drag Racer (13.6) are longer than the 12-stud frame because of the boom, wheel-lift and wheelie bar. Same question as for the dragon truck C.
3. Drag Racer's rider spot is low (3.16, canopy). It is a dragster by genre. Coder: check that the ragdoll launch works from that height.
