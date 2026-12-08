# Builder: zones 4-8 (Crystal Caves, Lost City, Ice Caves, Magma, Core) + garages 12 -> 14 slots

Date: 01.11.2026. Sources: contracts §2, §12, §16, §26-§29; GDD-core-v3 §4; balance-v3 §1.3; GDD §5; builder-zone3-mine.md, builder-gates.md.
Only `Workspace.Map` touched (plus one Workspace property, see Issues). No code, no commits. **Daniil: press Ctrl+S in Studio.**

## Common structure (same conventions as zones 1-3)
- `Map.Tunnel.Zone_N` (Model): `ZoneIndex`, `ZoneName` = `ZoneNameEn` (English), `TopDepth`, `BottomDepth`; folders `Geometry / Obstacles / CaseSpots (empty) / Decor`; `RarityGate` at the TOP boundary; `Gate` plane (transparent, ZoneIndex) at the bottom boundary.
- Chute: straight along -Z, floor 112 wide (inner 96), walls 8 thick at x +-52, fillets, segments 40 long. Names `Floor_N`, `WallL_N`, `WallR_N` so `TunnelPhysics` applies zone friction automatically.
- **Zone layout:** gate -> 26-stud vestibule -> **entry drop (postcard)** -> chute A (10-12 deg) -> **mid-zone ledge drop** -> chute B, flattening 9 -> 4 deg -> runout -> next gate. Slow bodies stop on chute A before the ledge; fast bodies go over it (= deeper). Vertical drops give the large depth bands without adding speed.
- **Crash pads** (`Obstacles.CrashPads.CrashPad_N`): the floor where bodies land after each drop. Tag `Bumper`, `BumperForce` 18 (Core 22), attribute `CrashPad=true`, `Material`, physics friction 0.2 / elasticity 0 (weights 100). They kill the fall's vertical speed (bone breaks on landing, horizontal speed kept). Not named `Floor_`, so TunnelPhysics leaves them alone.
- Outer "shelves" (ground at wall-top level, decor) carry the scenery; cliff faces cover every shelf step.
- Rarity gate = exact clone of the approved Force Field gate (Zone_3) incl. `FieldTouch`, `CatchNet` (StopCatch), `SoftBumper` (Bumper 30), `Visual` (named `Shard_r_c`, `Lattice`, `Crack`, `Padlock`), `Field`, attachments `BreakFX / BlockFX / SignFX`, frame in `Decor.RarityGateFrame` with the sign. Recoloured per rarity; CatchNet tilted to the 10 deg floor. No obstacles within 40 studs before any gate.
- Gate sign raycast check (from chute centre, 40/70/100/130 studs before the gate, 8 and 25 studs above floor, decor included): all clear for gates 4-8 (one 70/8 sample at gate 6 was blocked by a pendulum, pendulum moved; re-check clear).
- Every obstacle part has the `Material` attribute (Glass, Rock, Metal, Wood, Rubber, Sandstone, Ice, Snow, Basalt). Decor: CanCollide/CanTouch/CanQuery off. Everything Anchored.

## Per zone

| Zone | Depth (map) | Balance plan | Gate (rank / launch / sign) | Bumper / Breakable / Bouncer / Booster | Parts |
|---|---|---|---|---|---|
| 4 Crystal Caves | 506.9 - 899.8 | 650 - 900 | 4 / 115 / EPIC+ (purple) | 20 / 18 / 4 / 3 | 1212 |
| 5 Lost City | 899.8 - 1200.0 | 900 - 1200 | 5 / 150 / LEGENDARY+ (gold) | 21 / 11 / 3 / 3 | 806 |
| 6 Ice Caves | 1200.0 - 1550.0 | 1200 - 1550 | 6 / 190 / MYTHIC+ (red) | 21 / 12 / 3 / 4 | 770 |
| 7 Magma | 1550.0 - 1949.9 | 1550 - 1950 | 7 / 200 / GOLD MYTHIC+ (red + gold) | 20 / 12 / 4 / 3 | 675 |
| 8 Core | 1949.9 - 2400.2 | 1950 - 2400 | 8 / 200 / RAINBOW MYTHIC+ (rainbow) | 23 / 10 / 5 / 4 | 966 |

(Bumper counts include the crash pads.) Zones 1-3 for comparison: 825 / 1090 / 905 parts. Whole `Workspace.Map`: ~14,000 parts.

### 4 Crystal Caves (cold: indigo stone, violet/cyan crystals, magenta accents)
- Profile: drop 150 -> 10 segs (12 deg, 10 deg) -> ledge drop 102 -> 8 segs (9, 8 deg) -> runout 6 deg.
- **Landmark:** `HeartCrystal`: a giant violet bipyramid crystal with a magenta neon heart, 7 satellite crystals, a ring of 12 floating shards, and crystal roots to both shelves. It hangs over the ledge drop and is visible through the gate glass.
- **Postcard:** exit the gate -> 150-stud drop into a crystal canyon, with the `CRYSTAL CAVES` sign hanging on a crystal arch in front and the Heart Crystal beyond.
- **Obstacles (shatter / glass):** crystal clusters (Breakable glass) x8, geodes (Bumper 55) x6, magenta crystal bounce pads (Bouncer 95) x4, crystal light-rail boosters (45) x3, hanging crystal chandeliers on the flight line (h 10-14, Breakable) x7, glass shatter panes (Breakable, EnergyLoss 0.06) x3, crystal pillars by the walls (Bumper) x4.
- **Detail / story:** shelf crystal forests, wall crystals and glowing veins; `MinerCamp` (orange tent, cart of crystals, pickaxe stuck in a crystal, "DANGER: CRYSTALS BITE" sign, lantern) at the stopping area.
- **Secret:** `SecretDuckGeode`, a geode with a rubber duck at the right wall at the end.
- **Life:** sparkle emitters (heart, canyon x2).
- Zone 3 extended by 3 segments (runout to the gate). Old Zone_3 end (EndCap, Floor_End, walls, "ICE CAVES" sign) removed. RockMass added along the extension. Zone_3 `BottomDepth` is now 506.9.

### 5 Lost City (warm: sandstone, terracotta, gold, teal accents)
- Profile: drop 110 -> 9 segs -> ledge drop 65 -> 11 segs.
- **Landmark:** `PointingColossus`, a 150-stud blocky Roblox-style statue with a gold crown and glowing eyes, on the right shelf. Its arm points down the chute and a gold light glows on the fingertip.
- **Postcard:** stone arch with merlons and the `LOST CITY` sign; city ruins (houses with lit windows, ziggurats with gold domes, broken colonnades) on both shelves; braziers with fire along the walls.
- **Obstacles (knock-back):** gongs on red frames (Bumper 85) x4, stone pendulum balls on chains on the flight line (Bumper 70; static) x4, columns (Bumper 55) x5, sun-tile boosters (50) x3, market awnings (Bouncer 100) x3, pot clusters (Breakable) x8, treasure chests with coins (Breakable, 5 combo) x3.
- **Story:** `ExplorerCamp` (tent, map table with a red X, helmet, rope, shovel, spilled coins).
- **Secret:** `SecretGoldenIdol` in front of the right wall at the end.
- **Life:** dust emitters, braziers (Fire).

### 6 Ice Caves (cold: ice blue, snow, cyan)
- Profile: drop 130 -> 10 segs -> ledge drop 83 -> 12 segs. Walls Glacier, shelves Snow.
- **Landmark:** `FrozenMammoth`, a giant blocky mammoth (tusks, trunk) inside a translucent ice block on a glowing base, on the left shelf by the ledge.
- **Postcard:** ice arch with an icicle fringe and the `ICE CAVES` sign; frozen waterfalls on the walls; ice spires on snowy shelves.
- **Obstacles (slippery):** ice-ramp boosters (55) x4, icicle clusters on the flight line (Breakable) x8, ice spikes (Bumper 60, `Spiky=true`) x4, snowdrifts (Bumper 40) x5, snowmen (Breakable) x4, ice-jelly bouncers (105) x3.
- **Story:** `IglooCamp` (igloo, red sled, dead campfire with an ember, flag).
- **Secret:** `SecretFrozenNoob`, a classic blocky figure frozen in an ice cube.
- **Life:** snowfall emitters.

### 7 Magma (warm: basalt, lava orange; gate red + gold)
- Profile: drop 150 -> 10 segs -> ledge drop 113 -> 12 segs. Lava seams along the floor edges and walls.
- **Landmark:** `Lavafall`, a 250-stud lava fall from a basalt cliff into a lava pool with crust rafts on the right shelf (fire-splash particles, strong light).
- **Postcard:** basalt arch with a lava seam and the `MAGMA` sign (gold rim, lava-gradient text).
- **Obstacles (launch):** geysers (Bouncer 140, steam / fire particles) x4, basalt column clusters (Bumper 60) x5, basalt stumps (Bumper 65) x3, obsidian chunks (Breakable) x7, lava-slide boosters (55) x3, hanging magma lanterns (Breakable) x5.
- **Story:** `ResearchOutpost` (half-melted yellow rover, measuring mast with beacon and gauge, "HOT! DO NOT LICK" sign, barrels).
- **Secret:** `SecretMarshmallow`, a marshmallow on a stick roasting over a lava crack.
- **Life:** rising embers.

### 8 Core (finale: space)
- Profile: drop 190 -> 11 segs -> ledge drop 120 -> 17 segs flattening to 4 deg. **Final `Tunnel.Bottom` (StopCatch) and EndCap at the bottom of zone 8** (depth 2400).
- Walls are **translucent energy glass** (Glass, Transparency 0.72, still colliding) with neon edges, so the space vista is visible: 140 stars, 3 planets (one with rings), 40 drifting debris pieces from all zones.
- **Landmark:** `TheCore` behind the end of the chute: a white-hot core star (light, ForceField halo), 8 crust petals opened outward like a flower, 3 tilted segmented rainbow rings, and a dark space disc behind.
- **Postcard:** rainbow energy arch with the `THE CORE` sign (rainbow text).
- **Obstacles (low-gravity feel):** energy trampolines (Bouncer 130) x5, gravity rings (Booster 60 under a rainbow ring) x4, floating debris from all zones hovering on the flight line (tire, crystal, pot, ice, basalt, crate, barrel; Breakable) x10, energy orbs (Bumper 70) x6, asteroids (Bumper 60) x4. Rainbow lane lines on the floor.
- **Story / finale:** `FinaleCamp` (crashed probe, gold flag, "YOU MADE IT!" board).
- **Secret:** `SecretGoldenCart`, a golden shopping cart (the starter vehicle) with a "JUNKYARD TO CORE" plaque.
- **Life:** rising rainbow motes.

## Garages: 12 -> 14 slots (contract §29, all 8 garages)
- Each garage is now 12 studs deeper at the back. Long parts were stretched (Floor, WallL/R, Roof, facade courses, parapets, coping, bases). The back parts (WallBack, back pillars, coping, parapet, base, courses) and the back row `Slot_9..12` moved 12 back. Front, door, Showcase, CashRegister, Spawn and SignAnchor are unchanged.
- New `Slot_13` (left row, faces +X like Slot_7) and `Slot_14` (right row, faces -X like Slot_8), at local z 29. They are clones of Slot_7/8 with `SlotIndex` 13/14, stripes, wheel stop and number plates "13" / "14". Overlap check: free.
- 13 plaza trees behind garages were moved 17 studs outward. 3 that ended up off the ground were removed.
- **Slot size limits:** side slots 12 wide x 19 deep, back slots 12.5 x 19, roof clearance ~24. Fits vehicles up to ~11.5 x 18.5 footprint. Diamond Limo (17 long) fits at Lv1 but not at the x1.5 upgrade scale (25.5). Any vehicle longer than ~12.6 at Lv1 overflows at Lv10 scale. If oversized cars must fit at full scale, the slots need ~19 x 28, which means a different layout (fewer, larger slots, or a second floor). Daniil to decide.

## Verification
- Raycast floor checks for every obstacle placement; gate sign line of sight (above).
- 1 Play run (server-side test): 10 sliding test blocks (2 per zone at the zone's speed band lo/hi) launched from each gate. All stayed inside the chute (|x| <= 40), landed on floors, no holes or falls through. Blocks are not ragdolls, though: some hung up on obstacles (the code reactions don't apply to plain parts), and two zone-6 blocks slid on into zone 7 (gates don't stop parts). **Ragdoll stopping positions are not calibrated:** tester run needed (one Epic+ run per zone, or a dev rank override).
- **Screenshots: none.** `screen_capture` timed out (60 s) on every attempt this session (6 tries), the same issue builder-gates.md reported. Studio scripts kept responding. Camera bookmarks for postcards (Edit, look from -> to):
  - Z4: (0, 140, -1420) -> (0, 70, -1720)
  - Z5: (0, -255, -2265) -> (0, -330, -2560)
  - Z6: (0, -555, -3110) -> (0, -640, -3400)
  - Z7: (0, -905, -4035) -> (0, -990, -4330)
  - Z8: (0, -1300, -4960) -> (0, -1420, -5300)
  - Overview: (600, -500, -3600) -> (0, -900, -3900)

## Issues / requests for others
1. **Workspace.FallenPartsDestroyHeight was -500.** The tunnel now goes down to Y -1800, so bodies below -500 would be deleted. I set it to **-5000** in the place file. Coder: please also put it into `default.project.json` Workspace `$properties`.
2. **Coder, Balance.Zones depths:** zone 3 bottom / zone 4 top is 506.9 on the map (Balance plan 650). Old Mine was built shorter earlier. Zones 5-8 match the plan within 0.3. Please sync `topDepth/bottomDepth` (depth bar UI) or accept it as is. Map attributes are the runtime truth.
3. **Coder, Feel.Lighting.Zones** still uses the old zone order (4 = Ice, 5 = Crystal, 6 = Lost City) and has no 7/8. Suggested: [4] = current [5] Crystal preset; [5] = current [6] Lost City preset; [6] = current [4] Ice preset; [7] Magma: Brightness 1, Ambient (70,30,20), OutdoorAmbient (90,40,25), AtmosphereDensity 0.45, AtmosphereColor (120,40,20), Haze 2.5, ColorShiftTop (255,120,50), CCTint (255,220,200), Sat 0.15, Contrast 0.15; [8] Core: Brightness 1.5, Ambient (50,40,90), OutdoorAmbient (70,60,120), AtmosphereDensity 0.2, AtmosphereColor (40,30,80), Haze 1, ColorShiftTop (255,200,255), CCTint (240,230,255), Sat 0.3, Contrast 0.1. A dark sky helps the Core vista.
4. **Coder / tester, physics:** `ZoneFriction` has 6 entries, so zones 7-8 use 0.45. Zones are ~850-1140 studs long. Gates raise slower bodies to `GateLaunchSpeed`, so most bodies enter a zone at about the same speed. Within-zone differentiation then depends on the vehicle speed only in zones 1-3. Consider scaling the launch by the vehicle's band fraction. Crash pads are `Bumper` with `CrashPad=true` if code wants to treat landings specially (e.g. "SPLAT" feedback, no combo).
5. **Animation (coder / VFX), static for now:** HeartCrystal pulse, pendulum swing, gong wobble, rings/ core rotation, floating-debris bob. Names as listed above.
6. **VFX / sound:** new gate materials are Glass (all). New obstacle `Material` values: Ice, Snow, Basalt, Sandstone (all already mapped in audio/vfx).
7. Builder kit module `ServerStorage._BuilderKit` (chute / gate generator, builder template) is kept for future zones. It can be deleted any time.
8. StreamingEnabled is still off (contract §7). Each zone is a separate Model, so it is ready to stream when the coder enables it.

**Daniil: press Ctrl+S in Studio to save the place.**
