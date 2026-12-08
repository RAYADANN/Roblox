# VFX: gates, abilities, world events, cutscene (02.11)

Status: **code done and checked in Play (2 sessions, no [VFX] errors). No screenshots:** `screen_capture` timed out on every call this session, in both Edit and Play (about 10 attempts). Judge the effects live. How to see each one is in the "How to view" section below.
No commits. stylua and selene were run on `src/client/vfx` only (0 errors). The only cutscene file touched is `src/client/cutscene/Config.luau`: `WorldPlaceholder = false`, as allowed.

## Files (src/client/vfx)
| file | what |
|---|---|
| `Kit.luau` (new) | Shared kit for event effects:<br>- textures (same Creator Store ids as CaseFx) and rarity colours (= UI Tokens);<br>- emitter/beam builders;<br>- **rig pool**: built once and reused; idle rigs are parked at y −4500 with everything off;<br>- **part pool** for flying pieces;<br>- one shared RenderStepped ticker;<br>- kinematic "fling" with BulkMoveTo;<br>- `Kit.timeScale` (Studio-only slow motion). |
| `GateFx.luau` (new) | `gate_break`, `gate_block` |
| `AbilityFx.luau` (new) | `ability_ready`, Couch Rocket ×3, Second Chance ×3, Water Cannon ×3 |
| `WorldFx.luau` (new) | `rare_pull`, `case_open_world`, `WorldFx.pillar`, Server x2 golden sky |
| `CutsceneFx.luau` (new) | `cs_launch`, `cs_ladder_step`, `cs_upgrade`, `cs_impact`, `cs_wall_break`, `cs_pillar`, `cs_drive_out`, `cs_reveal`, `cs_confetti`, `cs_mutation` |
| `init.luau` | Handlers for all the ids above. Golden-sky watcher and `GateFx.prime` run at boot. |

## 1. gate_break (big event, ~1.4 s, rarity colour; gate 8 = rainbow, gate 7 = gold)
1. **Impact:**
   - white→rarity core flash and a sharp star;
   - PointLight flash;
   - screen wave in the rarity colour.
2. **Shape:**
   - glow shock ring (6→74 studs) lying **in the force-field plane**;
   - a thin second ring 0.05 s later;
   - a spiky ring.
3. **Real shards.** Pool copies of every `Shard_r_c`, `Glint`, `Lattice` and `Crack`. Their original transparency is remembered at boot, because the reactor hides them before Feedback fires.
   - Each shard flies forward along the flight direction and outward from the pass point. Pieces near the body's path get a strong outward push, so they clear the camera quickly.
   - Shards spin, fall under gravity, fade over the last 55 % of their life and shrink to 0.35.
   - Lattice and Crack neon bars live only 0.25–0.4 s. In the first test they read as white slashes.
4. **Glass particles:**
   - force-field hex cells;
   - sharp glass glints;
   - glass dust (alpha, so it does not glow);
   - glitter settling for 1–1.8 s.
5. **Padlock:**
   - a copy of all 8 lock parts;
   - the shackle pops up 1.3 studs in 0.12 s ("unlocked");
   - the lock tumbles forward and up and fades;
   - gold "click" stars and a flash.

**Gate state:** the gate is purely local per client. ObstacleReactor and CouchRocket hide the panel only on the local client, and `restore()` brings it back after results, so other players never see it broken. VFX never edits the gate's real parts on a break; it uses copies. Nothing more was needed for re-arming.

**Real run:** Rocket Couch with dev rank 3. The couch broke gate 2 and the body broke gate 3, through the real `gate_break` path from both CouchRocket and ObstacleReactor, with no errors.

## 2. gate_block (medium, ~0.5 s)
- **Field ripple:** 3 thin rings, 0.07 s apart, at the contact point on the field plane, plus hex cells (rarity → red).
- **Small core flash** at the contact point.
- **Sparks** flying back along the bounce normal (neon debris, tinted by rarity).
- **"Denied":**
  - red spiky ring and red flash at the padlock;
  - red PointLight;
  - **padlock shake**: real parts, local only, ±0.22 rad decaying over 0.5 s, LockBody and LockOutline tinted red. Exact CFrame and colour are restored afterwards.

The block path was checked standalone in Play (Zone_4 gate). The real run with rank 1 could not start because the client was still in results.

## 3. Abilities
| id | effect |
|---|---|
| `ability_ready` | Rarity-coloured 4-point star that spins and pops to 6 studs over the torso, a thin ring and 10 sparkles. It follows the torso for 0.6 s. |
| `ability_couch_rocket_start` | **Ignition:** ring, fireball ×10, smoke cloud ×12, sparks, orange light flash. **Then for the 3 s:** flames, white-hot cores and a smoke trail come from `NozzleGlow` plus both `BoosterFlame` parts, all on the couch (rig follows Body). There is also an orange→grey Trail and a flickering PointLight. The first 0.25 s runs a ×1.3 surge. Safety cut-off at duration + 1.5 s. |
| `_end` | Thrust falls with 2 backfire pops (0 s and 0.15 s). Smoke thins out, and everything is off after 0.6 s. |
| `_hit` (catapult) | White "pop" ring perpendicular to the eject direction, a star, 10 velocity-stretched streaks, a cushion-fluff puff, and 7 fabric chunks (cream/red). |
| `ability_second_chance_start` | **Kraken tentacle:** 12 cylinder segments with ball joints, teal `145f73`→tip, and pink suction cups. It **rises from the floor** next to and behind the body in 0.18 s, then **wraps the torso** with a spinning spiral coil (the last 38 % of the chain). Ink comes out of the floor: a teal ring ×2, dark-violet ink clouds and ink drops. |
| `_hit` | The tentacle **whips** along the fling direction and sinks into the floor in 0.45 s. Whoosh streaks, an ink burst plus drops, and a short cyan Trail on the torso. A 1.2 s safety limit applies if `_hit` never arrives. |
| `ability_water_cannon_start` | **Jet:** 3 Beams (white core with streak texture, blue body, soft spray) with an **arc** (CurveSize). They run from the Fire Truck `NozzleTip` if it is within 160 studs, otherwise from 26 studs behind and 7 above the body, tracking it every frame. **Muzzle mist.** **At the torso:** droplets, mist, a splash ring every 0.14 s and a cyan light. The jet width pulses slightly. |
| `_hit` / `_end` | **Hit:** big splash (28 drops, mist, ring, light). **End:** the beams narrow to zero over 0.25 s, with a last drip and mist. |

Real run: Couch Rocket start, end and hit fired in sequence with no errors. Second Chance and Water Cannon were triggered standalone in Play with the real data shape (Kraken and Fire Truck runs need tester runs).

## 4. World
- **`rare_pull`** (Legendary+, Exclusive, any Rainbow):
  - **Sky beam** over the puller's garage roof, 700 studs high:
    - core, glow and haze beams; the beam opens with an overshoot, breathes, and fades over 1.5 s;
    - glow rings rising up the beam;
    - glints rising inside it;
    - a ground shock ring ×2, a 46-stud star flash and a star fountain;
    - a PointLight.
  - **Glitter rain:** glints plus fluttering stars falling from a 170×170 box that follows the camera (Hub phase only), so it shows anywhere in the lobby at low cost.
  - **Duration:** Legendary 7 s, Mythic/Exclusive 9 s, Rainbow 10 s (rainbow colours).
  - **Finding the puller:** the Feedback data has no userId, so VFX reads the newest `ClientStore.rarePulls` entry on the next frame, then the player's `GarageIndex`, then `MapRefs.garage`.
- **`case_open_world`:** `WorldFx.pillar` at PillarFX:
  - core and glow beams (60 studs; `long` gives 120 studs for 10 s, otherwise 2.5 s);
  - star flash, ring, sparkle fountain, rising glints;
  - case chunks;
  - light.
  - `Config.WorldPlaceholder = false` is set, so the coder's neon cylinder and spheres are off.
- **Server x2 golden sky** (`workspace.ServerX2EndsAt > GetServerTimeNow()`, Hub phase only, checked every 1 s and on attribute change):
  - its own `ColorCorrectionEffect` "VfxGoldenSky", tween 2 s: TintColor 255,241,214, Brightness +0.02, Saturation +0.08;
  - gold motes (14/s) and gold glints (4/s) in a 110×40×110 box around the camera.
  - It turns off by itself when the boost ends; checked in Play.

## 5. Cutscene (coder-cutscene.md §2)
- **`cs_launch`:**
  - flame, core and smoke emitters plus a Trail are put **on the sled's own** `NozzleFX` / `BoosterFX_*` attachments, so they ride with the sled and are cleaned up with it;
  - Common sled: the `FuseFX` sparks;
  - ignition burst (ring, fireball, smoke, sparks) and a ×1.4 surge.
- **`cs_ladder_step`:**
  - flames retint to `stepRarity` and the thrust rises per step;
  - star, ring and sparks at the lamp.
- **`cs_upgrade`:** flames turn the final rarity, ×1.8 thrust, 3 stacked energy rings, a star, a rising glitter fountain and sparks.
- **`cs_impact`** at SparkFX:
  - sled flames off with a final smoke puff;
  - white core, rarity star, white shock ring ×2 (perpendicular to the hit), rarity spiky ring;
  - glints, a floor dust ring, a dust cloud, neon sparks back and up, chunks;
  - 1 light flash.
- **`cs_wall_break`:** star, shock, spiky ring, glints, a dust cloud, a floor ring, 12 slate chunks and sparks. No light.
- **`cs_pillar`:** `WorldFx.pillar` 140 studs tall, 6 s (long: 9 s), no light, no chunks.
- **`cs_drive_out`:** smoke parts left and right of the path.
- **`cs_reveal`:**
  - rarity sun-rays sprite behind the car (2.4 s, slowly rotating);
  - star, floor ring, 3 rising rings, star fountain, sparkles in the car's volume;
  - 1 light.
  - `fast = true` gives a short version.
- **`cs_confetti`:** 2 volleys of fluttering hexagons (multicolour) and stars (rarity colour), plus glitter.
- **`cs_mutation`:** Gold, Neon (cyan/magenta) or Rainbow colours; 5 rings rising up the car, star, floor ring, sparkles and a fountain.
- **Lights:** at most 1 VFX light at a time inside the box (impact, then reveal). Within the 2-light budget.
- **Checked in Play** via `DbgCaseCutscene`:
  - Mythic DragonTruck, Gold, upgraded: all 11 ids fired;
  - Epic HotRod from Garage Vault, upgraded: launch, ladder and upgrade fired;
  - 9 sled emitters were found on the sled;
  - no errors.
- **Not covered:** `cs_prep`, `cs_siren`, `cs_tarp_pull`, `cs_skip` and `cs_fast` were not asked for (the cutscene's own flashes cover them).

## 6. "Green dots" across the CaseFx lineup
These are **not particles**. They are Studio **Attachment gizmos** of the static Edit-mode frames saved in `Workspace.VfxLocal`: 398 attachments in CaseFX and VehicleFX, at beam ends, spiral emitters and so on.
- They show only in Studio Edit views, such as the 3D agent's `3d-case-lineup-v2/01_lineup_all.png` (dots exactly at the beam endpoints).
- The Play capture `vfx-cases/01_lineup_play.png` has none, and players never see them.
- No emitter in VfxLocal has green-dot colours. The only green one is the Golden Trophy's emerald confetti, which fires only in pulses.

**Fix:** delete `Workspace.VfxLocal` in Edit. The client rebuilds it in Play, so nothing is lost. I could not do this because Studio was back in Play (another agent) when I tried. **Lead/Daniil:** in Edit, delete `Workspace.VfxLocal` and press Ctrl+S. Do not call `CaseFx.apply` / `VehicleFx.apply` in Edit again.

## Performance
| effect | particles (peak, High) | other |
|---|---|---|
| gate_break | ~110 for < 1.5 s | ≤ 66 pooled pieces (Low: 24 shards only); 1 light |
| gate_block | ~15 | 12 spark pieces, 8 lock parts moved; 1 light |
| couch ride | ~45 alive (flames + smoke) | 1 Trail, 1 PointLight |
| tentacle | ~40 (ink) | 30 pooled parts |
| water jet | ~40 | 3 Beams, 1 light |
| rare_pull | beam ~90 + rain ~200 (Low: ~40 + 80) | 3 Beams, 1 light |
| golden sky | ~85 steady (Low ~40) | 1 ColorCorrection |
| cutscene impact / reveal | ~60 / ~50 | 1 light each, never together |

- **Low quality:** halved rates, fewer pieces, no haze beam, no lights.
- **Lifecycle:** every rig is pooled (max copies per kind 1–4) and parked when idle. Nothing is created per frame. One shared ticker disconnects when idle. Pieces go back to the pool.
- **FPS:** I could not measure FPS under load.

## How to view (Play)
- **Gates:**
  - `DbgAction(p, "selectVehicleId", "RocketCouch")`, `setGateRank 3`, `startRun 1`: gates 2–3 break.
  - Rank 1 with any Common: gate 2 blocks.
- **Abilities:** Kraken Car and Fire Truck runs (E for the cannon).
- **Cutscene:** `LocalPlayer.DbgCaseCutscene:Fire({vehicleId="DragonTruck", rarity="Mythic", caseTier="DragonEgg", mutation="Rainbow", upgraded=true, forceFull=true})`.
- **Golden sky:** set `workspace.ServerX2EndsAt = workspace:GetServerTimeNow()+60` (client or server).
- **Slow motion for stills:** `require(<client.vfx>.Kit).timeScale = 0.05`, plus `ParticleEmitter.TimeScale` on `VfxLocal`.

## Issues / requests
1. **No screenshots.** `screen_capture` hangs, every call times out. Studio may need a restart. Daniil, please view live.
2. **Coder:**
   - `rare_pull` Feedback data has no `userId`. Please add `userId = msg.userId` in StateBridge; VFX already reads `data.userId` first.
   - The gate_block real-run check is still open (the second run could not start while the client was in results).
3. **Audio:** none of these ids have sounds yet (gate_*, ability_*, rare_pull, cs_*).
4. **Tester:**
   - mobile/Low check of gate_break with a 66-piece fling (Low limits it to 24);
   - 10 consecutive gate breaks in one run (Rocket Couch, rank 8).
5. **Edit `VfxLocal` cleanup** (see §6), then Ctrl+S.
