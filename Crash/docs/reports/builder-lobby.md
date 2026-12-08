# Builder — lobby (hub), concept A "Junkyard Summit". STOPPED at the lead's request

Date: 2026-10-31. The lead paused the work: Daniil has not approved lobby references yet (studio rule: final work starts only after approved references). The map is in a safe, working state; a new agent continues after approval.

## Map state now (checked by script in the Play/Server copy, 0 errors)
- All 8 `Garage_N` (GarageIndex), `Slots/Slot_1..12` (SlotIndex, geometry untouched), Showcase, SignAnchor, Spawn are in place. `Map.Garages` holds only the 8 garages, because `MapRefs.garageCount` counts its children.
- `Hub.CaseShop`: Pedestal_<Tier>, RobuxPedestal and ShopSeller are in place. `Hub.WeeklyShop` has Pedestal_W1..3, `Hub.PlayerSpawn` is in place, and so are `LaunchLanes/Lane_1..4` and `CliffEdge` (0, 600, −168).
- No garage overlaps the lanes (|x| < 31, z −170..12). No Cyrillic anywhere in `Map`.
- `_LobbyVariants` has **not** been deleted yet; it stays until the concept is approved.

## Done (layout follows concept A)
- **Plaza centre** (0, 600, 120). The 8 garages stand in a fan, doors facing the centre, with door radius 105.
  - Angles from +Z: G1 −140°, G2 −100°, G3 −60°, G4 −20°, G5 20°, G6 60°, G7 100°, G8 140°.
  - Garages were moved only as a whole (PivotTo), so the Slots and the CaseWorkshop template stay compatible.
- **Concept A's downside fixed:** with the centre shifted toward +Z, G1 and G8 sit ≥29 studs from the lanes at the start line. A container stack and tyres separate them (the tyres were planned but not built yet; see below).
- **STORE** (`Hub.CaseShop`) moved without changes to (0, 158) and turned to face the spawn.
- **PlayerSpawn** at (0, 600.5, 95), facing +Z, so the STORE is straight ahead.
- **WEEKLY CARS** at (−50, 124), turned toward the spawn.
- **TOP DEPTH board** on a tyre tower at (50, 124):
  - `Hub.LeaderboardBoard` (Front face looks at the plaza; empty, for the UI/coder);
  - `Hub.LeaderboardHeader` with the text "TOP DEPTH".
- **Plateau** enlarged to 500×520 (z −168..352), sand colour, studs. RockSkirt enlarged.
- **`Hub.Ground`:**
  - an asphalt ring road around a sand plaza, with a yellow edge and a dashed line;
  - an apron in front of the lanes;
  - a brick path from the spawn to the STORE;
  - yellow chevrons from the spawn to START;
  - hazard aprons at every garage door;
  - oil stains;
  - a ring around the spawn.
- **Garages** (in `Garage_N.Decor.Exterior`; contract parts were only recoloured):
  - colour cladding with ribs ("profiled sheet") on the outer walls;
  - a base skirt, a light top band, striped door posts;
  - "GARAGE n" plates on the header (above SignAnchor, which isn't covered);
  - a rust-coloured roof with ribs;
  - 2 lamps at the door.
  - Header and Roof were recoloured; the inner walls stay grey.
  - Colours: 1 red, 2 blue, 3 green, 4 yellow, 5 orange, 6 purple, 7 teal, 8 lime.
- **`Hub.Decor.Crane`:** a tower crane with its base at (−70, −70) beside the lanes. The jib runs toward the plaza. A red car hangs on chains at about (−6, 653, 42), above the way from the spawn to START. Red aviation lights.
- **`Hub.Decor.StartArch`:** a START arch over the lanes at z −1, posts at x ±37, checkers and checkered flags. "START" is on both sides.
- Removed from Hub: the old Plaza, LeaderboardPost, LeaderboardBoard (the placeholder; a new one has the same name).
- Hub now has ~870 parts (CaseShop accounts for 520 of them). Small decor has CanCollide, CanQuery and CanTouch all off.

## Not done (for the next agent)
- **Junk clusters.** The script is written but not run (Studio went into Play):
  - car stacks, containers, tyre piles, drums;
  - a heap behind the STORE;
  - containers between the lanes and G1/G8 at (±52, −52).
- Profiled-sheet perimeter fence, lamp posts on the ring, flags.
- Tyre walls along the lanes at x ±33.
- Particles: steam on garage roofs, sparks, flies over the heap, dust.
- Delete `_LobbyVariants`.
- Final screenshots: none were taken.

## Questions for Daniil
1. Garage colours (red, blue, green, yellow, orange, purple, teal, lime) and a rust-orange roof for every garage: OK?
2. Spawn faces the STORE, with the lanes behind the player (as in concept A). Or turn it so START is also visible at once?
3. "GARAGE n" plates on the header above the owner's name (SignAnchor): needed, or the name only?
4. Should the TOP DEPTH board get rows (who draws them, UI or coder)? For now it is an empty dark board.
