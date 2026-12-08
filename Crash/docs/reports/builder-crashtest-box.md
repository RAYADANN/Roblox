# Builder — Crash-Test Box (case-opening cutscene set, Variant B)

Author: builder agent, 01.11.2026. Source: docs/case-opening-variants.md §2–§3 (Variant B), contracts §11, §19, §25, §31.
Screens: `docs/reports/screens/builder-crashtest/crashtest_wide.jpg` (Cam_Wide, ladder lamps 1–4 lit temporarily for the shot), `crashtest_hero.jpg` (Cam_Hero with DragonTruck placed temporarily at RevealSpot to check scale; both removed/reset after).

## 1. What was built
`Workspace.Map.CrashTestBox` (Model, PrimaryPart `Origin`) — an indoor crash-test bay in the Stud style (Plastic + Studs surfaces, hazard yellow/black, blue/white padded foam, LuckiestGuy signs). **584 parts, 68 colliding**, all Anchored, decor CanCollide/CanQuery/CanTouch = false.

- **Location:** far off-map, floor origin **O = (4500, 400, 4500)**, identity rotation. The map spans X −692…700, Z −7221…599, lobby Y ≈ 420–728; the box is ~6,000 studs from the lobby behind the players' backs and fully hidden by Atmosphere haze (density 0.22). No terrain there. Camera-only: the player stays in the garage.
- **Axes (box-local = world offset from O, no rotation):** track runs along **−Z**. Sled starts at +Z, hits the case at −Z. Floor top = local y 0 (world 400).
- **Bay interior:** x −22…22 (44 wide), z −30…+47 (77 long), height 26 to the ceiling.
- **Lighting trick:** shell (floor, walls, roof) has CastShadow = false, so daylight fills the bay (bright and readable, like outdoors), while props cast shadows for grounding. 4 neon skylight panels on the ceiling. 2 real lights: SpotLights `KeyLight` on the rear truss aimed at the plinth (Shadows off). VFX budget ≤4 lights → 2 left for VFX.

### Folders
| Child | Content |
|---|---|
| `Origin` (Part, invisible, at local (0,0.5,0)) | all cutscene attachments (below) |
| `Shell` | Floor, walls (back wall has a 20×16 opening for MythicWall), roof, skylights, pilasters, wainscot |
| `WallDecor` | hazard bands, checker calibration targets (right wall = Cam_Side background, left wall, floor), track tick marks, impact-zone hazard square, control booth window (left wall), lintel/jamb hazard around the Mythic opening |
| `Signs` | `LabSign` "CRASH TEST LAB" (right wall), `ScoreboardBack` (back wall above the Mythic wall), `LaunchSign` "LAUNCH BAY" (front wall), `JokeBoard` "DAYS WITHOUT A CRASH: 0" |
| `Track` | TrackBed (z +46…−7), 2 steel Rails (x ±1.9, top at y 0.75), sleepers, edge lines, hazard strips |
| `LaunchRig` | yellow/black buffer block + piston behind SledStart, start arch with 2 lights, fuel tank cluster |
| `Plinth` (Model) | `Stage` disc Ø14 (top y 1), `StageRing`, `StageGlow`, `CaseStand` 5×1×5 (top y 2) with **`CaseAnchor`**, 2 sensor posts |
| `RarityGantry` (Model) | posts at x ±12, z 28; beam; **`Lamps/RarityLamp_1..6`**, **`Lamps/UpgradeLamp`**, main **`Scoreboard`** on top of the gantry |
| `MythicWall` (Model, attr `Breakable`=true) | 16 `Panel_r_c` + 20 `Foam_r_c` + 5 `Strap_n` (breakable pieces) |
| `Padding` | static blue/white foam pads on the rest of the back wall |
| `Outside` | apron behind the Mythic wall (z −32…−74), `PillarPad` (light pillar spot), runway lights, railings, windsock — open sky beyond |
| `LightRig` | 2 trusses with flood lamps (front truss aimed at the track, rear truss at the plinth) |
| `TestCameras` | 3 high-speed cameras on tripods (decor) |
| `Props` | tire stacks, barrels, cones, tool cart, extinguisher (clusters of 3) |
| `CameraRig` | `Cam_Wide`, `Cam_Side`, `Cam_Impact`, `Cam_Reveal`, `Cam_Hero` (invisible Parts) |

## 2. CONTRACT — names, positions, orientation
Positions: box-local (offset from O) → world. "faces" = LookVector.

### Attachments on `CrashTestBox.Origin`
| Name | Local pos | World pos | Faces | Use |
|---|---|---|---|---|
| `SledStart` | (0, 0.75, 38) | (4500, 400.75, 4538) | −Z (travel direction) | sled pivot start, base on the rail top |
| `ImpactPoint` | (0, 0.75, −11.5) | (4500, 400.75, 4488.5) | −Z | **contact plane** = front face of the case at rail-top height. Sled target = `ImpactPoint.WorldCFrame * CFrame.new(0,0,sledHalfLength)` (nose touches the case). Run length ≈ 49.5 studs |
| `RevealSpot` | (0, 0, 4) | (4500, 400, 4504) | +Z turned ~13° toward Cam_Hero (LookVector (−0.23, 0, 0.97)) | where the vehicle parks after driving out of the smoke. Put the vehicle's **bounding-box bottom-centre** here. Room for 17 long × 10.6 tall (nose reaches z ≈ 12.5; gantry at z 28 is clear) |
| `SmokeFX` | (0, 3, −14) | (4500, 403, 4486) | — | smoke cloud on impact (rarity-coloured) / silhouette reveal |
| `SparkFX` | (0, 2.5, −11.5) | (4500, 402.5, 4488.5) | −Z | sparks/flash at the contact point |
| `LightPillarFX` | (0, 0.6, −56) | (4500, 400.6, 4444) | — | sky-coloured light pillar on `Outside.PillarPad`, seen through the broken Mythic wall |
| `ConfettiFX` | (0, 16, 4) | (4500, 416, 4504) | — | confetti burst above RevealSpot (card beat) |
| `WallBreakFX` | (0, 7, −29) | (4500, 407, 4471) | — | extra: dust/debris when MythicWall breaks |

### Case
- `CrashTestBox.Plinth.CaseStand.CaseAnchor` — local (0, 2, −14), world (4500, 402, 4486), **faces +Z (toward the sled)**. Put the case's bottom-centre here. Front face of a ~5-wide case ≈ z −11.5 = ImpactPoint.
- `CaseStand` (5×1×5) may be hidden by code on impact if the revealed vehicle should appear at the plinth; the `Stage` disc (top y 1) is low enough to drive off.

### Camera rig — `CrashTestBox.CameraRig.Cam_*` (Parts, Transparency 1; use `Part.CFrame` directly; attributes `FOV`, `LookAt` (world Vector3), `Shot` (text))
| Name | Local pos → look-at | World pos | FOV | Storyboard beat |
|---|---|---|---|---|
| `Cam_Wide` | (6,15,46) → (0,5.5,−14) | (4506, 415, 4546) | 62 | prep 0.0–0.4 s: down the track through the gantry (frame) to the case; main Scoreboard "CRASH TEST #N" on top of the frame |
| `Cam_Side` | (−13,4,36) → (0,5.5,36) | (4487, 404, 4536) | 60 (→85 during run-up) | run-up 0.4–2.6 s: beside the sled, looking +X; checker targets + CRASH TEST LAB behind. **Translate along −Z with the sled** (same offset from the sled); slight upward tilt so the gantry lamps enter the frame as it passes z 28 |
| `Cam_Impact` | (−11,4,−23) → (0,3.5,−11) | (4489, 404, 4477) | 55 | impact 2.6–3.1 s (slowmo): low front 3/4 behind the plinth, looking back up the track at the sled and case. Out of the ram's path (x 0) |
| `Cam_Reveal` | (0,6,20) → (0,5,−14) | (4500, 406, 4520) | 50 | reveal: straight at the plinth/smoke (silhouette), Mythic wall + ScoreboardBack behind; vehicle drives toward this camera |
| `Cam_Hero` | (−9,6,23) → (0,4.5,4) | (4491, 406, 4523) | 45 | card + mutation: front 3/4 of the vehicle at RevealSpot; 17×10.6 vehicle fits (checked with DragonTruck 14.4 long) |

### Rarity ladder and UPGRADE
- `RarityGantry.Lamps.RarityLamp_1..6` — Neon Balls Ø2.3, local x −10, −6, −2, 2, 6, 10; y 12.5 (bottom 11.35 — **a 10.6-tall ram passes under**); z 28. Attribute `Step` = 1..6. Off colour = (104,112,128). **Code sets `.Color`** (rarity colours §2.1) step by step.
- `RarityGantry.Lamps.UpgradeLamp` — Neon bar 23×0.8×0.8 over the beam (y 18.1, z 28.3), same off colour; light it for the UPGRADE! beat.
- `RarityGantry.Scoreboard` — SurfaceGuis `ScoreGui` (faces +Z, toward Cam_Wide) and `ScoreGuiRear` (faces −Z). Each has TextLabels `Title` ("CRASH TEST"), `Number` ("#000" → set "#128"), `Upgrade` ("UPGRADE!", TextTransparency 1 + its UIStroke Transparency 1 — show it on the UPGRADE beat and hide Title/Number).
- `Signs.ScoreboardBack.ScoreGui` — TextLabels `Title`, `Number` (same "#N"), seen in Cam_Reveal/Cam_Impact.

### MythicWall (Mythic/Exclusive ram)
- Opening in the back wall: local x −10…10, y 0…16, wall plane z −32…−30. Behind it is the `Outside` apron (open sky, light pillar pad at z −56).
- Pieces (all Anchored, CanCollide = true, CanQuery = true; **code unanchors them and applies an impulse**):
  - `Panel_<row>_<col>` (row 1..4 bottom→top, col 1..4 left→right): 4.96×3.96×2 slabs at z −31; attribute `Layer`="Panel".
  - `Foam_<row>_<col>` (row 1..4, col 1..5): 3.94×3.14×2 blue/white foam blocks at z −29, y 0…12.8; `Layer`="Foam".
  - `Strap_1..5`: yellow strap across the foam (no collision); `Layer`="Strap".
- After the break, ram path straight along x 0 through the opening onto the apron (apron 36 wide, 42 long, railings at the sides and the end).
- Reset after the cutscene: code should keep a clone of the original `MythicWall` (or store CFrames) and restore it.

## 3. Scale assumptions
- Vehicles up to **17 long × 10.6 tall** (≈ 9.2 wide). Rails top y 0.75; sled/dummy are the 3D agent's models — put the sled base on `SledStart`.
- Gantry clearance: lamps bottom 11.35, beam bottom 15.4; posts at x ±12 (track ±3.5).
- The case: ~5×5 footprint, any height (nothing above the plinth below the truss at y 23).
- Collisions for physics (dummy ragdoll, debris): Floor, walls, roof, TrackBed, Rails, BufferBlock, Stage, CaseStand, MythicWall pieces, Padding, Apron, PillarPad. Everything else is non-colliding.

## 4. Garage world part (neighbours' view)
- `ServerStorage.GarageProps.CaseWorkshop.Lift` had no suitable attachment (only `TimerAnchor` at +6.3) → added **`PillarFX`** (Attachment) at the Lift top (local (0, 0.3, 0)). Every garage gets it through the template clone (garages have no own workshop instances). Use it as the base of the light pillar; the case burst uses the case model itself (it sits on the Lift top).

## 5. Requests to others
- **Coder:** cutscene controller per this contract (camera = `CameraRig` CFrames + `FOV`; sled tween `SledStart → ImpactPoint`; lamp colours; Scoreboard `Number`/`Upgrade`; MythicWall unanchor + restore; RevealSpot placement by bounding box). Keep everything client-side (the box is in the Workspace, StreamingEnabled is off).
- **VFX:** effects at `SmokeFX`, `SparkFX`, `LightPillarFX`, `ConfettiFX`, `WallBreakFX`; flame of the sled = 3D/VFX. Max 2 extra lights (2 KeyLights already used).
- **3D:** sled + crash dummy + ram-under-tarp; sled base sits on the rail top (y 0.75), nose forward = −Z.

## 6. Checklist
- [x] Bright and readable; one focus (plinth + case) framed by the gantry; hazard/checker language reads at a glance.
- [x] Named anchors and cameras per the task; vehicle scale checked with a real vehicle.
- [x] 584 parts (budget 400–700), decor non-colliding, all Anchored.
- [ ] Not tested in Play (the UI agent is working in Studio in parallel) — the coder checks the shots in the real cutscene.
- Remember **Ctrl+S** in Studio (the box is only in the place file).
