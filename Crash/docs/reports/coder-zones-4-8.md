# Coder: zones 4-8 integration (01.11.2026)

Sources: builder-zones-4-8.md (issues 1-5), contracts §1, §26-§29, balance-v3 §1.3-1.4.
No commits. stylua only on coder folders (not src/client/ui). **Daniil: press Ctrl+S in Studio** (tags/attributes were added to `Workspace.Map`).

## 1. FallenPartsDestroyHeight
`default.project.json` -> Workspace `$properties.FallenPartsDestroyHeight = -5000` (place already had it; now Rojo keeps it).

## 2. Zone depths (Balance.Zones = map)
Read from `Map.Tunnel.Zone_N` attributes and copied into `Balance.Zones` (gate ranks, money multipliers, speed bands, launch speeds untouched — all bound to the index):

| Zone | Old plan | Map = new Balance | Length change |
|---|---|---|---|
| 1 Junkyard | 0-240 | 0-239.7 | ~0 |
| 2 Forest | 240-405 | 239.7-405.2 | ~0 |
| 3 Old Mine | 405-650 | 405.2-**506.9** | 245 -> 102 (-58 %) |
| 4 Crystal Caves | 650-900 | **506.9**-899.8 | 250 -> 393 (+57 %) |
| 5 Lost City | 900-1200 | 899.8-1200 | 0 |
| 6 Ice Caves | 1200-1550 | 1200-1550 | 0 |
| 7 Magma | 1550-1950 | 1550-1949.9 | 0 |
| 8 Core | 1950-2400 | 1949.9-2400.2 | 0 |

Runtime zone detection was already from map attributes (MapRefs.zones); Balance.Zones depths only feed the UI depth bar, so the bar now matches the map.

**Money pacing delta.** Run money = ZoneMult[stop zone index] x bones/parts + 0.1 $/stud depth. Multipliers are per index, so the pacing tables (minutes to each zone, pacing_v3) don't change. Effects:
- Depth coins: a rank-3 (Rare) run is capped at ~507 instead of ~650 -> at most -14 $ x mult per run. Negligible (base run in Old Mine ~750 $).
- Rare (rank 3) runs spend ~half as long inside Old Mine, so fewer bone hits at x5 (estimate -10..-25 % of Rare run money), and more Rare bodies reach the zone-4 gate (blocked bounce + "Need an EPIC ride"). This pushes toward Epic slightly sooner — acceptable, but **tester must measure the Rare series in Old Mine** (balance target +-25 %). If it drops too much: CoinsPerHit / bone prices for zone 3, or ZoneMult[3] 5 -> 6.
- Epic in Crystal Caves gets a longer zone (393): more hits at x11, slightly above target; same check.
- Zone-4 unlock reward / Rebirth.RequireZone (index 4) now trigger at 506.9 — same gate rank, so no progression change.

## 3. Lighting + friction
- `Feel.Lighting.Zones` re-ordered per §26: [4] Crystal (old [5]), [5] Lost City (old [6]), [6] Ice (old [4]); [7] Magma and [8] Core = builder's values. Core also gets `ClockTime = 22` (dark sky for the space vista; 22 instead of 0 so the 1 s tween passes through dusk, not noon) [proposal].
- `Balance.Slide.ZoneFriction` = `{0.03, 0.10, 0.22, 0.30, 0.38, 0.45, 0.50, 0.55}` (7-8 [proposal], continue the curve; tester calibrates). Verified in Play: TunnelPhysics logs zone 7 = 0.5, zone 8 = 0.55.
- Note: friction is by index, so Ice Caves (now index 6) is *less* slippery than earlier zones. If "slippery ice" should be felt, that is a design call (lead/Daniil): e.g. zone 6 = 0.30.
- Builder issue 4 (scale gate launch by the vehicle's band fraction so speed matters inside zones 4-8): not done, open question for lead.

## 4. Ambient animation (client) — new `src/client/fx/AmbientAnim.luau`, math `src/shared/logic/AmbientMath.luau`
Client-only, started in boot. Time = `workspace:GetServerTimeNow()` -> every client shows the same pose. Distance-culled (camera, `Feel.Ambient.Range` 900 + object radius, re-checked every 0.5 s); out of range objects return to the build pose. Moves via one `workspace:BulkMoveTo` per frame (PreSimulation). Defaults in `Feel.Ambient`.

### Tag contract (for the builder)
Tag goes on a **Model** (all descendant BaseParts move) or a **BasePart**. Attributes on the tagged instance; all optional.

| Tag | Attributes (default) | Effect |
|---|---|---|
| `AnimSwing` | `SwingPivot` Vector3 world (= pivot), `SwingAxis` Vector3 world (0,0,1), `SwingAmplitude` deg (15), `SwingPeriod` s (3.5), `SwingOffset` deg (0, rest angle of the swing centre relative to the build pose) | pendulum / wobble around a point |
| `AnimSpin` | `SpinSpeed` deg/s (12, negative = reverse), `SpinAxis` Vector3 world (0,1,0), `SpinCenter` Vector3 world (= own pivot) | rotation. Parts with the same SpinCenter/Axis/Speed turn as one rigid ring — no regrouping needed |
| `AnimBob` | `BobAmplitude` studs (1.5), `BobPeriod` s (4), `BobAxis` Vector3 (0,1,0) | hover up/down |
| `AnimPulse` | `PulseScale` fraction (0.06; never shrinks below build size), `PulsePeriod` s (1.6), `PulseLight` fraction (0.5, Lights inside the instance) | size + light pulse around the instance centre |
| common | `AnimPhase` rad (from position; set the same value to sync a group), `AnimRange` studs (900) | |
| `AnimStatic` = true (attribute on a descendant part) | | this part stays put (frames, posts, beams) |

Tags can be combined (order: Spin, then Swing, then Bob). Don't combine AnimPulse with moving tags on the same instance for colliders. Anchored parts only; decor ideally CanCollide/CanQuery off.

### Applied now (one-time Studio script, tags + attributes only, no geometry change) — 207 animated instances
- Z4 `HeartCrystal`: HeartCore, HeartGlow, central Core -> `AnimPulse` (1.4 s, light +-60 %, synced); ring of 12 floating shards (36 parts) -> `AnimSpin` 10 deg/s around HeartCore + `AnimBob` 2 studs, synced.
- Z5 `Pendulum_1..4` -> `AnimSwing` +-22 deg, 3.6 s, pivot at beam centre, axis Z (swing across the chute, centred on vertical: `SwingOffset` cancels the builder's static tilt). `Beam` = AnimStatic.
- Z5 `Gong_1..4` -> `AnimSwing` +-5 deg, 2.4 s around TopBar (disc, boss, rim move; Post/PostCap/TopBar/Roof static).
- Z8 `TheCore`: Ring1/2/3 (36 segments each) -> `AnimSpin` 6 / -9 / 12 deg/s around each ring's own axis (computed from segments); CoreStar / CoreHalo -> `AnimPulse` (3 s). Range 2500.
- Z8 `FloatingDebris_*` (10 obstacles) -> `AnimBob` 1.5 studs + `AnimSpin` +-10 deg/s.
- Z8 `DriftDebris` (40 decor) -> `AnimBob` 2.5-5 studs, 7-11 s + `AnimSpin` 8-20 deg/s on random axes (fixed seed, stored in attributes).
- Not animated: GravityRing arches (open-bottom arch, spinning would push the gap through the floor), Lavafall, Mammoth, Colossus.

### Moving colliders (pendulum balls, gong discs, floating debris) — chosen option and why
They **physically move on every client**, server keeps them static. Safe because: ragdoll bodies and wrecks are simulated by their owner client (SetNetworkOwner), all obstacle reactions (Bumper/Breakable/Gate) run in the client's ObstacleReactor, the server never simulates bodies nor checks obstacle positions (validation is speed/depth plausibility). With the shared server clock every client has the collider exactly where it is drawn, so a hit always matches what the player sees. A "visual-only swing + static collider" would make players hit invisible balls — worse. Speeds are low (pendulum ball max ~30 studs/s vs bodies 150-280), no tunnelling; the Bumper knock-back comes from code, so no physics push from a CFrame-moved part is needed. Out of camera range the collider returns to its build pose. If one day the server needs obstacle geometry (server-side physics/anti-cheat), switch these to visual-only.

## 5. Dev-only gate rank override (Studio only; nothing in live servers)
- Key **K** (Studio client): cycles own -> 1 -> 2 ... 8 -> own; sends `EconomyAction{action="devRank", slot=rank}` (hub only; server ignores outside Studio).
- Tester (server command bar): `game.ServerStorage.DbgHooks.DbgAction:Invoke(player, "setGateRank", 8)` (0/nil clears).
- Server keeps it in session memory only (weak table in SessionStore, never saved), mirrors to Player attribute `DevGateRank`, re-syncs the client (vehicle cards show the overridden rank / reach zone). Applies to gate passing, server depth validation and the "Need a ride" logic, since all use `SessionStore.gateRankOf`.
- Verified in Play: Shopping Cart (rank 1) with override 8 broke gates 2 and 3 (`gate_break`), stopped at 421 (too slow to go further).

## Verification
- `lune run tests`: 94 passed, 0 failed (new tests/Ambient.test.luau: 4 tests).
- selene: 0 errors (2 old warnings in GarageDisplay). stylua: coder folders only. `rojo build`: OK.
- 1 Play run: 0 new errors (only existing EditableImage/UIV2 dev-image and DataStore Studio messages; `[Audio] no sound for gate_break` is the audio agent's). `[Ambient] 207 animated`; pendulum ball X moved 17.9 -> -3.9 over 1.2 s; HeartGlow size pulsed 20 -> 22.4; friction zones 7/8 = 0.50/0.55.
- No screenshots (not needed for code; the visual check of animations is for the tester/lead).

## Contract changes (lead to add to contracts.md)
- Builder: `Anim*` tags/attributes table above (new markers).
- Coder: `Balance.Zones` depths = map attributes; `Feel.Ambient`; Dev rank `DevGateRank` / DbgAction `setGateRank` / key K.

## Files
default.project.json; src/shared/config/Balance.luau, Feel.luau; src/shared/logic/AmbientMath.luau (new); src/client/fx/AmbientAnim.luau (new); src/client/boot.client.luau; src/client/dev/DevKeys.luau; src/server/player/SessionStore.luau; src/server/init.server.luau; src/server/dev/DevHooks.luau; tests/Ambient.test.luau (new), tests/init.luau.
