# VFX: vehicle effects (VehicleFx), 31.10 — v1 SUPERSEDED by "v2 individual" (01.11, see bottom)

Status: **for Daniil to review.** These are not mutations. They emphasize each vehicle model, and their volume scales with rarity, to the same quality bar as CaseFx:
- Common / Uncommon: a glint, close to nothing.
- Rare / Epic: lively.
- Legendary / Mythic / Exclusive: layered, and they look good on their own.

Epic+ vehicles and Exclusive vehicles also get a **signature**, themed to the model, that uses the model's own parts as emitters.
Vehicle models are **not modified**. Effects live in `Workspace.VfxLocal/VehicleFX` (with `Target` pointing to the model). They are welded to `Body` with a WeldConstraint inside our own parts, and the model parts are re-read on every `apply`.

Screenshots (`docs/reports/screens/vfx-vehicles/`, taken in Play with the animation running, UI hidden):
- `01_epic_row_play.png`: Nitro Engine row. Purple tech rings, glow shell and violet sparkles, with the Rally Car caught on its pulse (flash, shock ring, burst). The Legendary pillars are visible in the background.
- `02_mythic_row_play.png`: Dragon Egg row. Crimson spiky emblem, ring of fire aura, embers, Kraken bubbles, Rocket Couch thrust. The Exclusive row is behind it.
- `03_exclusive_row_play.png`: Golden Trophy row. Gold mandala and emerald sunburst with the star laurel, sweeping spotlights, emerald pillar, sparkle crowns over the roofs, Mech reactor, and the Hypercar crown gem.

## API (`src/client/vfx/VehicleFx.luau`, also `Vfx.VehicleFx`)
| call | what it does |
|---|---|
| `VehicleFx.apply(vehicle, opts?) -> boolean` | Builds the effects. Rarity comes from the `Rarity` attribute. If it is missing, it comes from the `Case` attribute or the parent case folder (JunkCrate→Common … GoldenTrophy→Exclusive), and otherwise defaults to Common. `opts = { parent?, animate? }`. `animate` defaults to `RunService:IsRunning()`, so Edit shows a static frame. |
| `VehicleFx.clear(vehicle)` | Removes the effects. This also happens automatically when the model leaves the tree. |
| `VehicleFx.burst(vehicle)` | The "new vehicle revealed" moment (about 1–2 s, cleaned up after 3.5 s). It works without `apply`. If the ambient layer is running, its heartbeat and signature pulses fire in sync. |
| `VehicleFx.signature(v)` / `VehicleFx.stats(v)` | `signature` returns the signature key. `stats` returns steady particles, peak (steady + one round of all pulses), emitters, Beams and lights. |
| `VehicleFx.startShowcase(animate?) -> n` | **TEMPORARY** showcase. It scans `Workspace._VehicleRoster/<Case>/<Vehicle>` and removes orphan folders. The client calls it 2 s after start (`vfx/init.luau`). **Vehicles added later** are picked up by calling it again or by restarting Play. |

How the signature is chosen:
1. The `VehicleFx` attribute (override).
2. Otherwise the model `Name` with spaces, `_` and `-` removed.
3. Otherwise none: an unknown vehicle gets only the rarity layer, so future vehicles still work.

Signatures apply only to Epic, Legendary, Mythic and Exclusive.

## Coexistence with mutations
- If the model has the `Mutation` attribute (which `Mutations.apply` sets), **the mutation owns the ground and the vertical layers**. VehicleFx then does not build:
  - the emblem;
  - the ground shock rings;
  - the pillar;
  - the glow shell.
- With a mutation, the base particles are scaled ×0.6. Signature effects (flames, wisps and so on), Exclusive spotlights and the sparkle crown stay, because they belong to the model rather than to the ground.
- When `Mutation` changes, VehicleFx rebuilds itself on the next frame, so the order of `Mutations.apply` and `VehicleFx.apply` does not matter. This was checked in Edit: mutated Shark Car had 0 emblem and 0 Beams, peak 49.
- Layering:
  - our emblem sits at floor +0.02 (only when not mutated);
  - glow shell ZOffset −6;
  - base particles ZOffset 0.5–1;
  - signature effects 0.8–1.5;
  - flashes 2–3.

## Rarity base layer
| Rarity | Ambient | Pulse | Burst (`burst`) |
|---|---|---|---|
| Common | A rare white glint on the body | — | Small flash, 6 glints, dust puff |
| Uncommon | Lime glints, faint lime motes rising from the floor | — | Lime flash, 10 glints, soft ring |
| Rare | Blue ring emblem (glow ring + slow dashed ring + 1 pulse ring), blue sparkles, big glints, blue motes | — | Flash, 14 glints, shock ring |
| Epic | Purple tech emblem (techRing 20 s + magenta dashRing −10 s + 2 pulse rings), purple helix glints rising in a spiral, violet energy arcs (velocity-stretched), glow shell, light | Every ~3 s: flash, burst, purple shock ring, light 0.6→2.4 | + fountain of 10 |
| Legendary | Gold mandala + sunburst + 2 pulse rings, **golden pillar** (+ white core), 4 gold helix sparkle streams, gold dust falling, glints, glow shell | **Heartbeat** every 3.2 s: flash, 12 glints, spiky shock ring, light 1→4 | 24 glints, double ring, fountain of 18 |
| Mythic | Crimson spiky emblem + lava sunburst, **ring of fire** (8 flame jets riding the turning hub), embers rising, 2 energy ribbons spiralling up, glow shell | **Two-beat heartbeat** every 3.4 s: thump (small flash + light), then 0.22 s later BOOM (flash, 14 embers, spiky ring, fire column from the roof, light → 5) | 28 embers, rings, fountain, fire column, dark smoke |
| Exclusive | Emerald-gold emblem (mandala + emerald sunburst + **laurel of 10 gold stars** + pulse rings), emerald pillar, **2 sweeping spotlights**, **sparkle crown** (7 gold/emerald stars circling and bobbing over the roof + crown glint), gold/emerald sparkles, gold stars rising | Champion pulse every 3.4 s: flash, glints, gold-emerald ring, **confetti poppers** on both sides (stars + hexagons), light | Flash, rings, confetti fountain 3 × 14, glints |

## Signatures (by model; parts read at apply time)
| Vehicle | Signature | Parts used (fallback) |
|---|---|---|
| Hot Rod, Drag Racer | Flames from the zoomie headers (2 per side, direction = pipe → flame), double-crack backfire (pop flash + sparks + dark puff + flame surge) | `ZoomieFlame`/`Zoomie` |
| Muscle Car | Zoomies if it has them, otherwise exhaust flames + backfire | `ZoomieFlame` / `ExhaustFlame`, `ExhaustTip`, `Exhaust` (rear points) |
| Dune Buggy | Exhaust flames + backfire, sand kicked up behind the rear wheels | `ExhaustFlame` |
| Rally Car | Exhaust backfire, headlight star flares | `ExhaustFlame`, `Headlight` |
| Fire Truck | Red/white strobe beacons + red light pulse, water mist from the monitor | `Beacon`/`CornerBeacon`, `Nozzle` |
| Orange Crusher, Big Red 07 | Stack smoke + stack flames, rev pulse (all stacks cough) | `ExhaustTip`/`Stack`, also `Blower` glint on Big Red 07 |
| Bulldozer | Stack smoke + amber rotating beacon | `Stack`, `Beacon` |
| Mini Tank | Barrel smoke wisp, periodic **muzzle flash** (fire + blast smoke + light) | `MuzzleGlow`, `Exhaust` |
| Shark Car | Bubbles from the gills, water sheen glints, fin spray | `Gill`, `Debris_DorsalFin` |
| Jet Car | **Jet heat**: blue afterburner, heat haze, core glow, kick pulse | `AfterburnerGlow`/`JetNozzle`/`Nozzle`/`Exhaust*` (rear) |
| Dragon Truck | Nostril smoke, glowing eyes, **dragon-breath puff** (fire tongue forward + embers + smoke + light) | `Nostril`, `Eye` |
| Rocket Couch | Booster + rocket flames, **rocket smoke trail**, thrust surge + sparks | `BoosterFlame`, `NozzleGlow` |
| UFO Hover | **Tractor beam** (cone Beam + scrolling ring Beam), glints lifted inside it, jet glows, light | `BeamEmitter`, `JetGlow` |
| Kraken Car | Bubbles from the suction cups, bio-glow spots, **ink clouds** puffed from the tentacles | `Cup`, `BioSpot`, `Debris_Tentacle*` |
| Lava Golem | **Lava drips** (falling glowing drops), vent smoke + embers, magma-core glow, magma belch | `LavaDrip`, `Vent`, `MagmaCore` |
| Phoenix Bike | **Fire feathers** shed from the body, tail flame + embers, wing-beat burst | body + `TailFlame`/`Tail`/rear |
| Ghost Hearse | **Ghost wisps** from the windows, flickering lanterns, ghost fog rolling out of the exhaust | `GhostWindow`, `Lantern`, `ExhaustGlow` |
| Mech Walker | **Reactor glow** (core glow + arcs + ring every 1.7 s + light), thruster jets, muzzle glows | `Core`, `ThrusterGlow`, `MuzzleGlow` |
| Golden Hypercar | Crown-gem star + glow, headlight flares, gold glitter from the exhausts | `CrownGem`, `Headlight`, `ExhaustGlow` |
| Diamond Limo | Diamond sparkle storm over the body + prism glints | body |
| Royal Chariot | Royal gold dust trail + emerald glints | body / rear |
| Neon Jet Bike | Magenta-violet neon jets + glow, thrust surge | `ThrusterGlow`/`JetGlow`/rear |

Phoenix Bike and Neon Jet Bike were not built at the time of writing; their signatures will attach when the models appear (with fallback points).

## Performance
Particles per vehicle (base + signature), measured with `VehicleFx.stats` in Studio. Peak = steady + one round of every pulse.
| Rarity | budget | steady | peak (max in row) |
|---|---|---|---|
| Common | ≤ 15 | ~0.2 | ~1 |
| Uncommon | ≤ 15 | 3 | 3 |
| Rare | ≤ 45 | 5 | 5 (+ emblem, 0 Beams) |
| Epic | ≤ 45 | 14–17 | 40–41 (Dune Buggy, Hot Rod, Drag Racer 41) |
| Legendary | ≤ 100 | 26–35 | 49–65 (Jet Car 65) |
| Mythic | ≤ 100 | 29–38 | 56–76 (Lava Golem 76) |
| Exclusive | ≤ 100 | 20–29 | 55–67 (Ghost Hearse 67) |

- Each vehicle has ≤ 4 Beams (UFO) and ≤ 2 PointLights, with no shadows and no Trails.
- **Shared loop:** VehicleFx registers through `Mutations.addTicker` (the same hook CaseFx uses) and has no Heartbeat of its own. The hub and crown move with `BulkMoveTo`.
- **Distance culling:**
  - under 140 studs: every frame;
  - 140–320 studs: 20 Hz;
  - beyond 320 studs: emitters and Beams are off and pulses stop.
- Ground emblems are SurfaceGuis rotated by engine tweens, so they need no particles and no Lua per frame.
- **Low quality:**
  - Rates and pulses are halved.
  - No lights and no glow shell.
  - Mythic loses its energy ribbons, the UFO loses its ring Beam, and the Exclusive has 1 spotlight and 4 crown stars.
  - The loop runs at 20 Hz.
- **Play test (1 run, 40 vehicles + 7 cases + 3 mutation cars + scene):**
  - Camera on the Exclusive/Mythic rows: **57.8 FPS**, worst frame 24 ms.
  - After `burst` on all 40 vehicles at once: 56.3 FPS, worst frame 60 ms.
  - No VFX warnings or errors.
- **Tweaks after the run, checked by stats in Edit but not re-run in Play:**
  - On the bright lime pad, additive particles washed out. Flames are now bigger (×1.6) with LightEmission 0.6. The Epic helix uses the 4-point glint at size 0.9 with LightEmission 0.35. The Epic energy arcs and Mythic aura and embers are larger with lower LightEmission.
  - Zoomie flames are now chosen 2 per side; before, 3 of 4 landed on one side.
  - The Exclusive glow shell is fainter (0.88 → 0.92), because the white Diamond Limo looked washed out.
  - To keep Epic peak ≤ 45, flame rates were trimmed and the Epic pulse burst cut from 8 to 6 particles.

## Notes for the coder / Daniil
- **Garage / reveal:**
  - Call `Vfx.VehicleFx.apply(model)` when a vehicle is placed on a stand or in the garage.
  - Call `Vfx.VehicleFx.burst(model)` when the gacha reveals a vehicle.
  - Removing the model is handled automatically.
  - If the vehicle is also mutated, call `Mutations.apply` before or after; it does not matter, and the layers sort themselves.
  - The burst has **no sound**. Add it through Feedback (suggested ids: `vehicle_reveal_<rarity>`).
- **Budget with a mutation:** a mutation costs about 90 particles and a mutated vehicle's own layer about 50, so a mutated Mythic or Exclusive peaks around 140. That is acceptable for a single showcase vehicle. If many mutated top-tier vehicles end up on screen together, the next step is to cap that combination.
- **Showcase:**
  - The rows sit on a bright lime pad. Additive effects read much richer on a dark garage or reveal backdrop.
  - Edit keeps a static frame in `VfxLocal/VehicleFX`. Play rebuilds it animated.
  - `startShowcase` in `vfx/init.luau` is TEMPORARY. Remove it with the rows and delete `VfxLocal/VehicleFX`.
- **Part names:** if the 3D agents rename anchor parts (`ZoomieFlame`, `LavaDrip`, `GhostWindow`, `Core` …), the signature falls back to bounding-box points. It keeps working but sits less precisely.
- **`Rarity` attribute:** Diamond Limo and Royal Chariot had no `Rarity` attribute yet; their rarity is inferred from the case folder. The 3D agents should still set it.

---

# v2 individual (01.11) — replaces the rarity layers above

Daniil's verdict on v1: the vehicle effects looked like the mutations. So v2 **removes every generic layer**: there are no ground emblems or mandalas, no floor rings, no pillars or spotlights, no glow shells or auras, no heartbeat flashes and no confetti. Each of the 42 vehicles instead gets **its own effect, designed for that model**. The effect comes from the vehicle's own parts (found by exact part name when `apply` runs) and tells the model's story.

**Rarity** is now shown by how rich the vehicle's own effect is:
- Authored detail: Common has 2–3 small touches, while Mythic and Exclusive have 4–6 layers with pulses.
- Rate multiplier `RICH`: Common/Uncommon ×1, Rare ×1.1, Epic ×1.15, Legendary ×1.25, Mythic ×1.35, Exclusive ×1.4.

**Exclusive washout fixed:**
- There is no body-sized glow anywhere.
- Lamp glows are small sprites sitting on lamp parts, at alpha ≥ 0.4.
- Chrome glints are sharp 4-point stars.

## Per-vehicle effects
| Case | Vehicle | Effect (parts used) |
|---|---|---|
| Junk Crate | Shopping Cart | Price tags and receipt slips flutter off `AdBoard`. Wheel squeak: sparks plus a white "squeak" star at a random caster. `BikeLight` blinks red. |
| | Lawn Mower | Grass clippings spray sideways out of `Chute`, with a bigger clump every ~3 s. Small 2-stroke puff from `ExhaustCap`. |
| | Office Chair Racer | Coffee steam from `Coffee`. Sticky notes peel off `StickyNote`. Extinguisher "boost": a CO2 jet from `NozzleGlow`. |
| | Bathtub on Wheels | Soap bubbles rise off the `Water` surface. `Spout` drips. Rubber duck squeak: sparkle plus pop at `DuckHead`. |
| | Trash Bin Kart | 3 buzzing flies (tiny parts on Lissajous loops) over the lid. Paper scraps blow out. Faint green stink lines. `SlimeDrip` drips. |
| | Wheelbarrow Racer | Sunflower petals drift off. Watering-can `CanRose` sprinkles. Dirt crumbs fall from the tray. `Bell` dings (stars). |
| Toolbox | Go-Kart | Exhaust puffs with a small backfire pop. Floor pan scrapes sparks under the nose. Flag-tip twinkle. |
| | Pizza Scooter | Pizza steam from `BoxLid`. Glints on the slice sign. Blue 2-stroke puffs. Amber `Blinker`s alternate. |
| | Golf Cart | Turf kicked off the rear tyres. Soda fizz from the cup holder. "FORE!" pop on `GolfBallOrnament`. |
| | Forklift | Amber `BeaconDome` strobe plus light. Gas `TankValve` hiss. Wood splinters from the pallet. |
| | Mini Tractor | Stack chugs on a 0.7 s beat. Straw blows off the hay bale. The chicken sheds feathers. |
| | Quad Bike | Mud flecks flung from the rear tyres. `LightBar` LED shimmer. Exhaust puff and cough. |
| Garage Vault | Old Taxi | Sputtering exhaust with a cough. The TAXI `SignGlow` hums and flickers (lamp and light dip). Meter "ka-ching" gold stars. `Ornament` glint. |
| | Ice Cream Truck | Rainbow sprinkles fall off the giant scoop. Melting drip from the cone. Jingle stars bob out of `SpeakerBell`. Cherry shine. |
| | School Minibus | Bus flashers: `WarnAmber` pairs alternate, then `WarnRed` plus `StopLamp`. Homework sheets escape the roof backpack. |
| | Tow Truck | Amber light bar chases back and forth across 6 `Beacon`s, with light. Twin stack smoke. `Hook` clinks sparks. |
| | Police Cruiser | Red/blue light bar: double flash left red, then double flash right blue. `GrilleStrobe` and `PushFlash` echo it, and the PointLight swaps colour. `SpotLens` glint. |
| | Garbage Truck | 4 flies over `HopperMouth`. Stink wisps. Litter falls out the back. Amber `BeaconDome`s. Diesel stack. |
| Nitro Engine | Hot Rod | `ZoomieFlame` flames (2 per side) with heat haze. Double-crack backfire. Heat shimmer over the blower scoop. NOS frost purge. |
| | Drag Racer | Zoomie flames and backfire. Burnout smoke boils off the rear slicks. Blower heat haze. |
| | Muscle Car | `PipeTip`/`QuadTip` flames, backfire and heat haze. `TipGlow` hot tips. Shaker-scoop haze. |
| | Dune Buggy | Header flames and backfire. Sand rooster tails (dust plus grains) behind the rear tyres. `PodLens` flare sweep. |
| | Rally Car | Anti-lag pops. Gravel off all 4 tyres, plus rear dust. Light-pod star flare sweep. |
| | Fire Truck | Water mist and spray arc from `NozzleTip`. Red/white beacon strobe chase plus red light. `Bell` ring. |
| Crystal Core | Orange Crusher | Stack smoke and flames with a rev cough. Crystal `Shard` prism glints, and motes rise from the cargo. `LBLight` sweep. |
| | Big Red 07 | Stack smoke and flames. `StackGlow`. Blower heat haze plus belt glint. Mud clods flung by the monster tyres. |
| | Shark Car | `Gill` bubbles. Sea drips from `Snout`. Fin spray burst. Wet sheen glints on `Hull`. Eye glints. |
| | Mini Tank | Barrel smoke wisp. Muzzle shot (flash, fire tongue, blast smoke) kicks dust off both tracks. Exhaust smoke. Antenna glint. |
| | Bulldozer | Stack cough. Amber `Beacon`. Dirt spills off `CuttingEdge`. Ripper teeth scrape sparks. |
| | Jet Car | Blue afterburners from `BurnerCore` with heat shimmer and core glow. `ShockDiamond` glow. Air streaks pulled into the intakes. Afterburner kick. Red/green `TipLight` nav blink. |
| Dragon Egg | Dragon Truck | Smoke and embers from `Nostril`s. Glowing eyes. Dragon-breath puff (fire tongue, embers, smoke ring, light). Shard glints. Embers drift off the wing membranes. |
| | Rocket Couch | Booster and rocket flames. Smoke trail. Thrust surge. Popcorn pops out of the bucket. Soda fizz. |
| | UFO Hover | Tractor beam under the saucer from its own `BeamEmitter` (Beam plus ring Beam), lifting pebbles and sparkles. `RimLight` chase around the disc. `JetGlow`s. |
| | Kraken Car | Violet ink bubbles from the suction `Cup`s. `BioSpot` glow. The raised tentacles drip. Ink clouds puff from the rear tentacles. Crown glint. |
| | Lava Golem | `LavaDrip` glowing drops. `ArmCrack` embers. `Vent` smoke and embers with a magma belch. `MagmaCore` glow plus light. |
| | Phoenix Bike | Fire feathers shed from both wings and the tail, fluttering up and back. `ExhaustFlame` flames. Tail embers. `ChestGem` glow. Wing-beat burst. |
| Golden Trophy | Ghost Hearse | Ghost wisps drift out of `GhostWindow`s. Lanterns flicker like candles, with the light dipping. Ghost fog from the exhausts. Soul-eye twinkles. A ghost swoops out of the coffin. |
| | Mech Walker | Reactor `Core` glow, crackling arcs and a light beat. `SideVent` steam ripple. Stack heat haze. Idle thrusters. Muzzle glows. |
| | Golden Hypercar | `CrownGem` star. Gold glitter and heat from the exhausts. Engine-bay shimmer. Glints racing along the `CharLine`s. Headlight sweep. |
| | Diamond Limo | Diamond glints along the chrome (`BeltIce`, `RoofChrome`, `GrilleIce`, `TailIce`) with a periodic "shine pass". Crystal crest prism sparkles. Champagne fizz from the `Bottle`. Hub gems wink. |
| | Royal Chariot | Gold dust sifts from the crown `Orb`, with a fanfare shower. 4 lanterns flicker. Crown gems and jewels twinkle. |
| | Neon Jet Bike | Neon light comets race around both wheel rims (Trails on orbiting parts: magenta front, cyan rear). Magenta thruster with heat haze. Cyan side jets. Tesla `CoilGlow` arcs. Thrust surge. |

An unknown future vehicle gets a tiny body glint scaled by rarity. Set the `VehicleFx` attribute to reuse another vehicle's effect.

## `burst` (reveal)
The reveal is the vehicle's own effect blooming:
- Every emitter puffs a themed handful of particles. The cap per emitter is 4 for Common and up to 10 for Exclusive.
- Every pulse fires (twice from Rare up), so you get the duck squeak, the breath puff, the police strobe and so on.
- A small star appears **above** the roof.
- From Rare up, a light kick tinted in the vehicle's colour.

There is no pillar, ring or flash over the model. The folder is cleaned up after 3.5 s. Sound is still the coder's job, via Feedback: `vehicle_reveal_<rarity>`.

## Budgets
Measured with `VehicleFx.stats` in Studio on the final code. Steady = Σ rate × life; peak = steady + one round of every pulse.

| Rarity | budget | steady max | peak max |
|---|---|---|---|
| Common | ≤ 15 | 6 | 12 |
| Uncommon | ≤ 15 | 5 | 14 |
| Rare | ≤ 40 | 8 | 16 |
| Epic | ≤ 40 | 13 | 32 |
| Legendary | ≤ 70 | 17 | 39 |
| Mythic | ≤ 70 | 20 | 40 |
| Exclusive | ≤ 70 | 19 | 29 |

Hardware and loop limits:
- **Per vehicle:** ≤ 2 PointLights, no shadows, 2 Beams only on the UFO, 4 Trails only on the Neon Jet Bike, and ≤ 8 tiny mover parts (flies, comets).
- **Shared ticker and culling:** the shared `Mutations.addTicker` loop and its culling are unchanged (320 / 140 studs).
- **Low quality:**
  - All rates and pulse emits are halved.
  - No lights.
  - Half as many flies.
  - No UFO ring Beam.
  - The loop runs at 20 Hz.

## Test (1 Play run, plus 1 restart to load the size tweak)
- **Load:** all 42 vehicles get v2 (`Version = v2-individual`), with no `[VFX]` warnings.
- **FPS:** ambient 60 FPS near the Mythic/Exclusive rows. With `burst` on all 42 vehicles at once, 59.5 FPS and a worst frame of 33 ms.
- **Readability pass after the first look:**
  - Scraps ×1.7, drops ×1.5, twinkles ×1.35, sparks ×1.4, bubbles ×1.6.
  - Flames ×1.5 with LightEmission 0.35, so fire reads as solid colour on the bright lime pads.
  - Steam is tinted so it shows against the sky.
- **Screenshots** (`docs/reports/screens/vfx-vehicles-v2/`):
  - `01_common_uncommon.png`: Junk Crate from behind (bubbles, duck, flies, coffee steam).
  - `02_rare_epic.png`: Nitro Engine and Garage Vault rears (beacons, strobes, exhaust).
  - `03_legendary_mythic_exclusive.png`: Golden Trophy and Dragon Egg rows.
- **Screenshot caveat:**
  - The Studio capture tool stalls a frame, so short-lived particles (flames, sparks, strobes under ~0.5 s) mostly do not appear in the captures. Long-lived ones (bubbles, wisps, dust, feathers) do.
  - A check with flames held for 1.5 s showed them correctly.
  - Daniil's PC also had `SslConnectFail` errors during the run (some asset textures failed to load), so the effects look fuller in a normal session than in these PNGs.
  - **Judge them live in Play.**

## Notes
- `Edit` keeps a static frame in `Workspace.VfxLocal/VehicleFX`, including the flies parts. `startShowcase` in `vfx/init.luau` is still TEMPORARY.
- If the 3D agents rename anchor parts, each effect falls back to bounding-box points.
