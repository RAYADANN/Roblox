# 3D — Top-tier roster: Crystal Core, Dragon Egg, Golden Trophy (contracts §22)

Status: **built, contract-checked, waiting for Daniil's review.** Only my 3 folders were touched. `_VehicleStyleVariants` was not modified (I copied from it). Map, code, UI and `ServerStorage.Vehicles` were not touched.

## Where to look
`Workspace._VehicleRoster/{CrystalCore, DragonEgg, GoldenTrophy}`
- Each case folder holds its vehicle Models plus a `_Showcase` folder with the lime stud pad (a resized clone of ShowcasePad), the cream rim and the name signs.
- The pad is centred at (-1200, 600, 240). It has 3 rows along X, with vehicles 16 studs apart at x = -1232 / -1216 / -1200 / -1184 / -1168.
- Rows by Z: Crystal Core z = 215, Dragon Egg z = 243, Golden Trophy z = 271 (that row uses slots 2–4).
- Every vehicle faces −Z. A flat sign lies in front of each one (DisplayName + rarity · case).

Screenshots (`docs/reports/screens/3d-roster-top/`):
- `01_overview_crystal_core_front.png` — Crystal Core row from the front, with the two rows behind it. Bulldozer and Orange Crusher are cut off at the frame edges.
- `02_dragon_egg_row.png` — Dragon Egg row, close (Kraken, UFO, Couch). Dragon Truck and Lava Golem are visible in 01.
- `03_golden_trophy_row.png` — Golden Trophy row (Hypercar, Mech Walker, Ghost Hearse).

## Roster
| Case | Vehicle (Model / DisplayName) | Parts | W×H×L (studs) | Debris_* | Concept |
|---|---|---|---|---|---|
| Crystal Core (Legendary) | OrangeCrusher / Orange Crusher | 306 | 7.8×7.6×12.0 | 8 | Truck A, **original palette restored** |
| | BigRed07 / Big Red 07 | 320 | 7.7×8.5×11.5 | 8 | Truck B, original palette restored |
| | SharkCar / Shark Car | 360 | 7.8×9.3×13.8 | Jaw, DorsalFin, Tail, 4 wheels | Blue-grey voxel shark body, white belly, overhanging snout, teeth + glowing throat, gold-ringed eyes, gills, tall dorsal fin with gold edge, tail lobes, gold rims |
| | MiniTank / Mini Tank | 280 | 7.9×8.7×12.0 | TrackL/R, Barrel, Antenna | Olive/sand camo voxel tank, gold turret ring/hatch/bands, gold-star plates, Neon muzzle, sandbags, jerry cans |
| | Bulldozer / Bulldozer | 279 | 7.6×7.8×11.7 | TrackL/R, Blade, Ripper | Yellow toy dozer, hazard-striped blade with gold cutting edge, ROPS cab, amber beacon, ripper with gold teeth |
| Dragon Egg (Mythic) | DragonTruck / Dragon Truck | 412 | 9.2×9.1×14.4 | 7 | Truck C, original purple restored |
| | RocketCouch / Rocket Couch | 292 | 7.3×8.5×11.5 | Rocket, BoosterL/R, Cushion, 4 wheels | Crimson tufted couch, white/red rocket with fins + Neon flame core, armrest boosters, gold piping and tassels, TV antenna, soda, popcorn |
| | UFOHover / UFO Hover | 243 | 8.8×7.6×8.8 | Dome, 4× Jet | Mint/silver stepped voxel saucer, red/cyan rim lights, glass dome with gold ring, 4 hover jets (no wheels), tractor-beam emitter |
| | KrakenCar / Kraken Car | 369 | 7.8×9.9×11.8 | 6 tentacles, 4 wheels | Teal voxel kraken head on a car, red Neon eyes with gold rings, 6 curling tentacles with pink suckers, cyan bio-spots |
| | LavaGolem / Lava Golem | 327 | 8.0×8.6×13.0 | FistL/R (with arms), 4 wheels | Basalt tiles over a Neon lava core (lava glows through the gaps), giant fists with gold knuckles as a bumper, horns, magma heart, boulder wheels with lava rims |
| Golden Trophy (Robux) | GhostHearse / Ghost Hearse | 351 | 7.9×9.6×13.0 | Ghost, 4 wheels | 1930s black hearse, white-wall tyres with gold spokes, glowing ghost-green windows, lanterns, coffin on the roof with a ghost rising out of it |
| | MechWalker / Mech Walker | 282 | 7.3×9.2×8.7 | 4 legs, CannonL/R | Navy/pearl/gold 4-legged walker, cyan visor, open cockpit behind a canopy, twin cannons, thrusters |
| | GoldenHypercar / Golden Hypercar | 305 | 7.9×5.0×13.2 | Wing, 4 wheels | Gold-foil barchetta hypercar, carbon wing/diffuser, white-gold Neon lights, crown emblem, black rims with gold spokes |

Normal footprint is about 7.8 × 12. Vehicles above it:
- **UFO** is 8.8 wide (round).
- **Shark** is 13.8 long, because of the tail.
- **Dragon** is 9.2 × 14.4 (unchanged).
- **Hearse** is 13.0 long and **Hypercar** is 13.2 long.

Height ranges from 5.0 to 9.9; Kraken is the tallest at 9.9 because of its head. Check these against the garage slot.

**Part count:** 5 of the 13 vehicles fall below the 300 target:
- UFO 243. The saucer is round and clean, so more parts would only be noise.
- Bulldozer 279, MiniTank 280, MechWalker 282 and RocketCouch 292 are just under.

All others are 305–412. None is above 500. Detail density matches the trucks: voxel tiles with a seam gap, gold accents and Neon focal points.

## Contract (3d-vehicle-style.md) — check script run on all 13: all OK
- `PrimaryPart = Body`. Body is unrotated and the only anchored part (showcase only — un-anchor it when moving to ServerStorage). Front faces −Z.
- Every part is connected to Body through `WeldConstraint`, with no unwelded parts.
- Each `Debris_*` is welded only to Body. Its add-ons are welded to the debris itself, so cutting the Debris↔Body weld frees the whole group (the check confirms nothing else ties it to Body).
- `RiderPoint` is present: Transparency 1, CanCollide false, Massless. Its top face is the seat.
- Attributes: `VehicleId`, `DisplayName`, `Rarity`, `PartCount`, plus a new `Case`. The 3 copied trucks had `Mutation`, `ShowcaseMutation` and `StyleVariant` removed.

## Mutation recolour (vfx-mutations.md rules)
- **New 10 vehicles:** every part has an explicit CollectionService tag (`Primary` / `Secondary` / `Accent` / `Trim` / `Glow` / `Dark`, and `MutationSkip` on glass and RiderPoint), so Gold, Neon and Rainbow apply exactly.
- **3 copied trucks:** these keep their original untagged setup. The VFX module's fallback rules still classify them, as before.
- **Truck restore:** the showcase copies were mutated (A Gold, B Neon, C Rainbow). I restored 216 / 161 / 324 parts from the stored `_MutC/_MutM/_MutR` originals and deleted the `MutationFX` folders. The original lights (crystal, underglow, throat) are kept.

## Notes / for the lead
1. **No `Debris_Wheel*` on 4 vehicles.** Mini Tank and Bulldozer have tracks (`Debris_TrackL/R`), UFO has hover jets (`Debris_Jet*`) and Mech Walker has legs (`Debris_Leg*`). If vehicle physics needs 4 wheel parts, the coder can add invisible wheels, or I can add hidden ones.
2. **`Rarity` on Golden Trophy is `"Exclusive"`.** The roster says "Robux", so the lead should confirm the enum value.
3. **Signs and pad live in `<Case>/_Showcase`,** so the case folders contain only vehicle Models.

## Wow checklist (self-check)
- **Silhouette:** each vehicle reads at a glance — shark fin, tank barrel, dozer blade, couch + rocket, saucer, tentacles, fists, ghost, legs, wing. Yes.
- **One focal point each:**
  - Glowing eyes on Kraken, Golem and Shark.
  - The ghost on the Hearse, the visor on the Mech, the dome on the UFO, the rocket flame on the Couch.
- **Palette and accents:**
  - Gold accents on all Legendaries.
  - Neon "wow" on the Mythics: lava, tentacles, hover jets, rocket flame.
  - Premium navy/black/gold for Robux.
- **Weaknesses:**
  - Shark from straight-on reads more as a "blue box with teeth"; its best angle is 3/4 or side.
  - Part-based bevels as before. The MeshPart pass from the style report still applies.

## v2 (31.10) — Premium rework of the Robux cars + new Shark face (approved by Daniil)
Only these 4 models were touched (in `Workspace._VehicleRoster`). Backups of the v1 versions are in `ServerStorage._3dBackup_RosterTopV1` (delete it once v2 is approved).
Screenshots: `docs/reports/screens/3d-roster-top-v2/` — `01_golden_trophy_row_34.png`, `02_hypercar_closeup.png`, `03_shark_front.png`.

| Vehicle | Parts v1 → v2 | W×H×L | What changed |
|---|---|---|---|
| Golden Hypercar | 305 → 349 | 7.7×5.0×13.3 | **Body fully rebuilt; only the tyres were kept.** The flat tile box is now a wedge hypercar: a hood sloping down at 10° with vents and a chrome spine; sculpted front and rear fenders with chrome arch lips (wider than the doors); a front fascia with a chrome grille and emerald glow line; a carbon splitter with an emerald edge and canards; side doors with seams, a handle and a character line; a side scoop with glowing emerald slats and a gold frame; an open cockpit (wrap-around emerald glass, cowl, dash with an emerald display, steering wheel, quilted seat with gold stitching, chrome roll hoop); a glass engine cover over a chrome V12 (12 trumpets + gold cam covers); rear louvres and roof scoops; red + emerald tail-light lines; a carbon diffuser with fins and an emerald rain light; centre-exit exhausts with emerald glow; a swan-neck wing (`Debris_Wing`) with a gold flap and endplates. Wheels: chrome lip, black barrel, brake disc, **emerald caliper**, 10 gold spokes (5×2), emerald hub + gold centre-lock. Identity: gold + chrome + emerald Neon light lines. |
| Mech Walker | 282 → 442 | 7.9×9.2×8.7 | **Reactor core on the chest** (gold ring, cyan Neon core, white centre, 4 clamps, PointLight) replaces the star. Visor: frame, gold brow, white "eyes". Angled chest armour with gold trim and cyan lines; side power lines and vents; hip plates; **hydraulic pistons** on the body (4) and on every thigh (sleeve, chrome rod, gold cap) and shin rods. Each leg: navy thigh armour, pearl shin guard, cyan power lines, glowing ring on the ankle and knee, foot armour, heel spur, glowing toe strip. Cannons: layered pauldrons (pearl + navy, gold trim, cyan line), missile pods with 6 cyan tips, cooling fins on the barrels. Back: exhaust stacks with cyan glow, a rear core, a second antenna, a canopy HUD line and gold canopy pillars. |
| Ghost Hearse | 351 → 527 | 7.9×9.6×13.0 | Windows split into 2 panes (pillar with gold edge, gold tracery, gold gable on top), **"souls" inside the windows** (dark eyes on the glowing glass); glass colour now more emerald-green (`33f0a8`). **Chains:** draped along both sides across the windows, two chains wrapped over the coffin with a gold padlock, plus chains on the rear lanterns. **Coffin:** gold corners, 6 handles, glowing green interior + a cyan seam under the lid. **Lanterns:** carriage lamps beside the cab on gold brackets, and hanging lanterns at the rear corners (all with PointLights). **Roof:** a wrought-iron crest of spikes with gold tips, and 4 gold finials with cyan orbs. Gold pinstripes on the body, fog lights, a winged hood ornament, underglow switched from purple to spectral green (the exhaust stays purple). **3 floating mini-ghosts** with glowing eyes are welded to `Debris_Ghost`, and the big ghost's eyes now glow. |
| Shark Car | 360 → 365 | 7.8×9.3×14.2 | **New head** (`Head` and `Snout`; the old Head/Snout/teeth/eyes were removed). The snout tapers in 5 voxel steps (5.0 → 1.5 wide) with a crown, white "lips" and pink gums. **The mouth is open:** dark-red throat with an orange glow + PointLight, upper and lower rows of teeth (front row + side rows + a second inner row, 32 teeth in total), a tongue. Cheeks and **eyes on the sides of the head** (amber ring, gold ring, black eyeball with glint, brow) stick out and read from the front. 3 gills on the sides of the head (the gills on the hull are kept). New `Debris_Jaw` = a 3-step white lower jaw with a **chrome bumper**, gold tips and a gold chin strip. The dorsal fin is wider (0.6 → 0.9) and its front edge is now blue instead of gold, so from the front it reads as a fin rather than a gold pole. |

**Contract check, re-run on all 4 vehicles: OK.**
- `PrimaryPart = Body` and only Body is anchored.
- Every part is welded to Body.
- Each `Debris_*` is welded only to Body and comes off as a whole group: Wing(12), Ghost(32), Jaw(26); legs and cannons are kept.
- RiderPoint is OK; it has not moved on any vehicle.
- Attributes are kept: `Rarity="Exclusive"` / `"Legendary"`, `Case`, `VehicleId`, `DisplayName`. `PartCount` was updated.
- Every new part has a role tag (`Primary/Secondary/Accent/Trim/Glow/Dark`, with `MutationSkip` on glass), so Gold / Neon / Rainbow mutations will recolour them.

**Notes:**
- PointLights were added: Mech core 1, Hearse 4, Shark throat 1. VFX/coder can turn them off if they cost too much on mobile.
- The Hearse is the largest at 527 parts (about 500, as agreed). I trimmed it from 599.
- Sizes are still oversized, as the 31.10 decision allows. The Hypercar is now 7.7 wide (was 7.9).
- The Golden Trophy row screenshot is a 3/4 view; the Hypercar is slightly cut off at the left edge of the frame (the Dragon Egg row blocks any wider angle from the front).
