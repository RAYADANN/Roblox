# Builder — lobby (hub) and garage concepts, for Daniil to choose

Date: 2026-10-31. Contracts §16: concepts first, the real build only after Daniil picks one.

These are quick Stud-style sketches. They show composition and theme, not finished quality.

## Where to look in Studio
- Everything is in `Workspace.Map._LobbyVariants`, which is outside the contract. I'll delete it once Daniil has chosen.
- The concepts sit far from the map at the same height (Y = 600):

| Concept | Model | Centre |
|---|---|---|
| A | `A_JunkyardSummit` | x 1600 |
| B | `B_CrashTestGround` | x 2400 |
| C | `C_MountainVillage` | x 3200 |

- All three use the **real scale**:
  - garages are 56 × 100 × 24, 8 of them;
  - 4 lanes × 160 studs, ending in a drop-off ramp;
  - a STORE kiosk with 6 pedestals;
  - WEEKLY CARS with 3 pads;
  - a spawn (blue square) and a TOP DEPTH leaderboard.
- All text is in English.
- The working hub (`Map.Hub`, `Map.Garages`) is untouched.

## A — "Junkyard Summit"
A scrap-yard base on the mountain top.

**Layout:**
- A round sand plaza with the spawn in the middle.
- 8 coloured garages around the plaza in a fan, doors facing the centre.
- The STORE kiosk is the first thing you see from the spawn. WEEKLY CARS is to its left; on the right is the leaderboard on a tower of tyres.
- The lanes leave the plaza toward the cliff.
- Behind the garages: stacks of shipping containers. Over everything: a yellow crane holding a car (the same visual language as zone 1).

**Pros:**
- Equal walk from the spawn to every garage, so no player gets a "far" garage.
- The STORE sits at the focal point.
- Thematically it carries straight into the Junkyard; the crane is a landmark you can see from the lanes.

**Cons:**
- The fan takes a lot of space (~500 × 500).
- The two garages nearest the lanes sit right beside the lanes and compete with them for attention.
- Garages seen from the side look like flat boxes and would need dressing.

## B — "Crash-Test Ground"
A test track / race pit lane.

**Layout:**
- A straight asphalt boulevard with hazard stripes along the edges.
- Pit boxes on both sides, 4 + 4 (red and white), doors facing the boulevard.
- The spawn is at the far end, by a grandstand carrying the leaderboard.
- Going down the boulevard: WEEKLY CARS (three pads on an island), then the STORE kiosk, then a chequered START gantry over the 4 lanes.
- Also: a crash-test dummy statue and floodlight masts.

**Pros:**
- The clearest flow: spawn → shops → start, all in a straight line; you can't get lost.
- Most compact.
- The "test track" theme fits the crashing perfectly, and the START gantry makes a strong framing shot.

**Cons:**
- Monotonous and a bit "sterile", with no natural landmarks.
- Garages at the far end are ~250 studs from the lanes (about 15 s on foot).
- From the spawn you see the STORE from behind. If this is chosen, I'll turn the kiosk round or move it.

## C — "Mountain Village Gas Station"
A cosy mountain village.

**Layout:**
- A winding road from the village square (spawn with a fountain) down to a wooden START gate with a flag at the cliff.
- The garages are cottages with wooden walls and steep coloured roofs (4 colours), 4 on each side of the road, doors facing it.
- At the first bend: a gas station with a canopy and pumps, merged with the STORE kiosk.
- WEEKLY CARS is a forecourt by the road.
- The leaderboard is a billboard on a hill. Pine trees all round.

**Pros:**
- The friendliest and most "lived-in" hub, with a strong first impression.
- The road leads the player naturally to the start.
- Most room for set dressing and secrets.
- The gas station is a good, memorable STORE.

**Cons:**
- Most parts and set dressing, so the heaviest on phones.
- Garages are at different distances from the lanes (unequal).
- The cosy theme connects less directly to the Junkyard (zone 1 is right after the cliff).
- The roofs need more careful work.

## Screenshots (`docs/reports/screens/builder-lobby-concepts/`)
| File | What it shows |
|---|---|
| `A_junkyard_summit_spawn.jpg` / `A_junkyard_summit_top.jpg` | Concept A from the spawn / from above |
| `B_crash_test_ground_spawn.jpg` / `B_crash_test_ground_top.jpg` | Concept B from the spawn / from above |
| `C_mountain_village_spawn.jpg` / `C_mountain_village_top.jpg` | Concept C from the spawn / from above |

## Question for Daniil
Which concept: A, B, C, or a mix? For example, "B's layout (straight boulevard) in A's theme (scrap base and crane)".

After the choice I'll rebuild `Map.Hub` and `Map.Garages` properly, keeping the contract (Garage_N, Slots, Showcase, SignAnchor, Spawn, CaseShop / Pedestal_*, WeeklyShop / Pedestal_W*, LaunchLanes / Lane_N, CliffEdge). Then I'll delete `_LobbyVariants`.

---

## Handoff for the next builder agent (everything you need to know)

### Coordinates and axes of the working map
- Units are studs. The hub floor is at **Y = 600**. The launch lanes run along **−Z**, toward the cliff.
- **CliffEdge** (contract): `Map.CliffEdge`, at (0, 600, −168). The tunnel starts here.
  - Depth = 600 − bodyY.
  - **Do not move CliffEdge.** If you do, the whole chute geometry has to be rebuilt.
- **Lanes** `Map.LaunchLanes.Lane_1..4` (attribute LaneIndex):
  - x = −21 / −7 / 7 / 21, 12 studs wide, Track z 0 … −160, top surface at Y 600.5;
  - StartPad (x, 600.3, 6); VehicleSpawn (x, 601, −10), LookVector −Z; TimingStart (x, 604.5, −110);
  - LaunchPoint (x, 609, −165) points forward and 25° down, turned toward the tunnel axis by 11° (outer lanes) and 5° (inner lanes);
  - there are no barriers (§12).
- **Tunnel entrance:** a funnel 112 → 96 wide over S 0–90 from the edge. `Tunnel.SeparationZone` is about 10 studs below the edge.
  - Whatever you put in the lobby must not block the strip x ±40 at z < −150. The funnel walls stand there and stick up above the plateau.

### Current hub (being replaced)
`Map.Hub` (Model):
- Plateau: 440 × 458, top at Y 600, centre (0, 570, 61).
- RockSkirt.
- Plaza: x ±46, z 10..170.
- `PlayerSpawn` (SpawnLocation, Neutral): (0, 600.5, 140).
- Leaderboard placeholder: z 160.
- EdgeRail_L/R at the cliff.
- LaneCurbs: x 0, ±14, ±28.
- **CaseShop** (contract §13): stone platform 50 × 30, centre z 52.
  - Pedestals in a row at z = 61, x = −17.5 / −10.5 / −3.5 / 3.5 / 10.5 / 17.5, LookVector +Z, attribute Tier:
    `Pedestal_Common` (top 603.2), `_Rare` 603.7, `_Epic` 604.2, `_Legendary` 604.7, `_Mythic` 605.2, `RobuxPedestal` (Tier = "Robux") 605.7.
  - Pedestal top = where the display case sits.
  - Behind them, the kiosk:
    - brick pillars (14, 41/53), a beige back wall at z 40.4 and a counter at z 52.6;
    - a 4-step yellow roof from Y 619.4;
    - a sign "◆ STORE" at Y ≈ 631, z 57.4.
  - `ShopSeller` = R15 "Old R15 Mesh Dummy" (Creator Store asset 81310021475463), scaled ×1.3, Anchored, CanCollide = false, on `SellerRiser` (top 604.0), facing +Z.
- **WeeklyShop:** platform 50 × 24, centre z 100. `Pedestal_W1..3`: 10 × 1 × 14, x −15 / 0 / 15, z 101, top 602.2, LookVector +Z, attribute Index 1..3.

### Garages (contract §2, §8, §11 — names are mandatory)
`Map.Garages.Garage_1..8` (Model, attribute GarageIndex). Footprint 56 (front) × 100 (deep).

Parts:
- Floor (top 600.4), WallBack / WallL / WallR at 24 high, Header at the entrance (Y 614–624), Roof (60 × 1 × 104, underside at 24).
- `SignAnchor`: 16 × 3.5 × 0.4 on the Header, front face pointing outward. The UI agent draws the text on it.
- `Showcase`: the B-variant display, with a round RoundTop, on the entrance axis.
- `Spawn`: front left, 17 off the axis, 10 inside from the entrance. CanCollide = false.
- 3 PointLights in the roof. A Decor folder (circle on the floor).
- **There is no CashRegister** (removed, §13).

**Slots** `Slots/Slot_1..12` (SlotIndex), layout B ("horseshoe"):
- odd numbers 1, 3, 5, 7 are the left row, even numbers 2, 4, 6, 8 the right row; these face the centre of the courtyard;
- 9–12 are the back row, nose toward the entrance.
- Slot 12 × 0.3 × 19, top at 600.7 = the place's floor; LookVector = where the car faces. Pitch along the side: 13.
- Each slot has: side and back marking lines, a wheel stop, and a number plate on the floor.
- **The game ships with 6 starting slots**: the 3 pairs nearest the entrance.

Current garage positions (door at the front plane of the garage; the inside runs away from the plaza):
- 1 and 2 on the left: (−46, 600, 48) and (−46, 600, 112), facing +X.
- 3–6 at the back: x −90 / −30 / 30 / 90 at z 170, facing −Z.
- 7 and 8 on the right: (46, 600, 112) and (46, 600, 48), facing −X.

**Case workshop** `ServerStorage.GarageProps.CaseWorkshop`, 20 parts:
- placed on a Slot via `PivotTo(slot.CFrame * w.Footprint.CFrame:ToObjectSpace(w:GetPivot()))`;
- Lift top = 2.5 above the slot; TimerAnchor = 8.5 above the slot.
- **The Slot geometry must not change**, or the template breaks.

### How the concepts are built (`Map._LobbyVariants`)
- A: centre (1600, 600, 0). B: (2400, 600, 0). C: (3200, 600, 0).
- They are sketches. **Don't copy them as finished parts**: the garages in them are simplified boxes with no Slots.
- Base the real build on the working `Garage_N` (layout B) and only move or rotate each garage as a whole (`PivotTo`). That keeps Slots and the CaseWorkshop compatible.
- Lanes in the concepts are drawn with plain blocks. In the real hub, keep `Map.LaunchLanes` and `CliffEdge` where they are. Move the lobby around them, not the lanes to the lobby.
- In concept A the two garages next to the lanes cut into the area beside the lanes. In the real build, push them outward.
- In B the STORE has to be turned to face the spawn.
- Delete `_LobbyVariants` after the choice.

### Studio rules
- Studio id: `a7235fd8-ebaf-4dbc-9d49-1818c3e74cd6`.
- **Edit only.** Before every change run get_studio_state. The coder and Daniil often sit in Play for 10–20 minutes, so wait.
- execute_luau: build in chunks (`task.wait()` between them).
- **Text is English only** (§16). SurfaceGui on parts rotated by π: set the Face to Back, or duplicate the GUI on both faces.
- Stud style:
  - `TopSurface = Studs`, `BottomSurface = Inlet`, Plastic;
  - warm brown bricks (150, 92, 56) / (132, 78, 46); beige (232, 210, 166);
  - stone (150, 150, 154); yellow roof (250, 200, 36).
- Lighting is the "golden hour" (ClockTime 16.3); see `builder-lighting-shop.md`.
- Reports: `docs/reports/`. Screenshots only when the lead asks for them (Daniil's economy rule).
