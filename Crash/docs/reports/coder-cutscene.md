# Coder — case-opening cutscene "Crash-test" (contracts §25, variant B)

Source: docs/case-opening-variants.md §2 + §3 B (approved), builder-crashtest-box.md, 3d-cutscene-props.md, coder-core-v3-stage1.md. No commits.
Frames: `docs/reports/screens/coder-cutscene/` — `cutscene_strip.jpg` (6 frames: prep/ladder → run-up + UPGRADE! → impact → Mythic wall break → silhouette reveal → hero), plus `x1_hold_tarp_mythic`, `x2_mutation_rainbow`, `x3_common_cart`. The current HUD is still visible in the frames (UI must hide it while `cutscene.active`).

## 1. What was done
- **Client, `src/client/cutscene/`** (new Rojo entry `cutscene` in default.project.json):
  - `CaseCutscene` — entry point. Watches `state.lastOpened` (new uid → queue), §2.5 rules (skip, first-open full play, Fast Open), card hand-off, abort, publishes `state.cutscene`, Studio dev hook.
  - `Director` — beats up to impact: prep, hold (tarp + siren, long version only), run-up with the colour ladder and UPGRADE!, impact in slow-mo, Mythic wall.
  - `Reveal` — silhouette drive-out to RevealSpot, Cam_Hero, mutation beat, skip fast-forward.
  - `Stage` — box refs and cleanup stack, prop clones, lamps and scoreboard, placement by bounding box.
  - `Breakers` — dummy ragdoll, case BreakChunks, debris, MythicWall break, smoke and pillar placeholders.
  - `Shot` — camera (CFrame/FOV only, shake from Feedback.sample), letterbox, white flash, SKIP button, input lock.
  - `Kit` — shared helpers: waits, ladder colours, Feedback wrapper.
  - `Seen` — "already saw the full version" flags.
  - `WorldOpen` — what neighbours see: `case_open_world`.
  - `Config` — all numbers.
- **Server, `src/server/world/CutsceneService.luau`** (new) does three things:
  - copies `ServerStorage.CutsceneProps` → `ReplicatedStorage.CutsceneProps`;
  - creates `ReplicatedStorage.CutsceneNet` with `CaseOpenWorld` (server→all) and `MarkSeen` (client→server);
  - stores the seen flags in the save.
- **One-line hooks.** `CaseService.openCase` calls `CutsceneService.onCaseOpened(...)` before `GarageService.changed` (the workshop is still on the slot, so PillarFX is found). Start-up calls are in `init.server.luau` and `boot.client.luau`. Nothing else was touched; Balance.luau was not edited.
- Everything happens on the client. The player stays in the garage; the camera cuts into `Workspace.Map.CrashTestBox`.

### Beats (full version)
| Beat | Camera | What happens | Feedback id |
|---|---|---|---|
| Prep | white flash-cut → Cam_Wide slow push | case preview on CaseAnchor, sled + seated dummy, lamps 1..caseStep lit in their colours, scoreboard `#N` (= casesBought) | `cs_prep` |
| Hold (Mythic/Exclusive) | low front 3/4 on the ram | UpgradeLamp blinks result colour, tarp yanked off (weld off, flies up/back, fades), ram lamps tinted | `cs_siren`, `cs_tarp_pull` |
| Run-up | follows the sled beside it (Cam_Side offset), FOV 60→85 | sled accelerates SledStart→ImpactPoint; ladder +1 step every 0.6 s up to the result (lamp + nozzle/rarity lamps tint, trauma, FOV kick). First step above the case tier: 0.3 s breath, then UPGRADE! (UpgradeLamp, boosters revealed, scoreboard "UPGRADE!") | `cs_launch`, `cs_ladder_step` (step, stepRarity), `cs_upgrade` |
| Impact | Cam_Impact push-in | slow-mo (×0.25 for 0.5 s real: own clock + `SlowMo.trigger` for physics), case breaks by BreakChunk, CaseDebris tinted, dummy ragdoll flung, smoke puff, flash, shake. Ram does not stop | `cs_impact` (position, speed, velocity, direction), `slowmo_start` |
| Wall (Mythic/Exclusive) | Cam_Reveal (back) | ram front reaches the wall → local copy of MythicWall unanchored + impulse, original hidden locally; light pillar at LightPillarFX | `cs_wall_break`, `cs_pillar` |
| Reveal | Cam_Reveal pulling back/wider | sled/dummy removed under a flash, CaseStand hidden, vehicle preview drives from the plinth to RevealSpot as a black silhouette with a rarity rim (Highlight), skid yaw, then fills | `cs_drive_out`, `cs_reveal`, `cs_confetti` (Legendary+) |
| Card | Cam_Hero (+FOV for vehicles longer than 9 studs), slow push | `revealReady = true` → UI card | — |
| Mutation (if any) | +0.4 s, small push-in | `Mutations.apply(vehicle, kind, {animate=true, label=false})` (cleared on exit) | `cs_mutation` (position, source=model) |
| Exit | white flash → camera back to Custom/humanoid | everything destroyed/restored | — |

Measured, time to the card hand-off:

| Case | Time to card |
|---|---|
| Common | ~2.6 s |
| Rare (with skip at 0.9 s) | 1.9 s |
| Epic, real open | ~4.2 s |
| Mythic | 7.7 s |

After the card:
- The card hold is at least `CardAutoClose` (4 s) plus the beat's hero time, unless UI holds or closes it.
- A mutation adds 0.4 + 1.2 s.

Full durations by rarity are in §2.4 and can be tuned in `Config.Beats`.

### Rules (§2.5)
- **Skip.** Tap or click anywhere, Space/ButtonA, or the SKIP button. It works from 0.6 s and jumps straight to Reveal:
  - lamps are honestly completed up to the result;
  - the case and sled are removed under a smoke puff;
  - the Reveal and the card cannot be skipped.
  - Feedback id: `cs_skip`.
- **Always full play.** The first open of each case (`case:<CaseId>`) and the first Legendary/Mythic/Exclusive/Secret (`rarity:<R>`) play in full. These flags are saved:
  - stored in `data.cutsceneSeen` (no schema version bump; the default is created on first use);
  - sent to the client as the player attribute `CsSeen` ("case:JunkCrate,rarity:Mythic,…");
  - the client marks them through `MarkSeen` when the reveal starts;
  - the server validates the keys (valid CaseId / rarity; at most 4 per call and 32 in total).
- **Fast Open.** Applies to Common/Uncommon when `casesBought > 10`, the case was already seen, and the setting is on.
  - It does not change the camera. Only the world burst plays at the slot (owner included).
  - `phase = "Fast"`, then `revealReady` after 1.5 s.
  - The same fallback is used if CrashTestBox or CutsceneProps is missing.
- **Queue.** A new open during a cutscene waits until the current one ends.
- **Robustness:**
  - A run starting (phase Riding/Timing/Flying) aborts the cutscene immediately: queue cleared, everything cleaned up, the camera left to the run controller.
  - Respawn mid-cutscene: controls are re-disabled, and the camera is restored to the new humanoid at the end (tested).
  - Leaving: everything is client-local, nothing is left on the server.
  - All world changes go through one cleanup stack. That covers clones, the hidden wall/stand (LocalTransparencyModifier), lamp colours, scoreboard texts, mutation VFX, Heartbeat connections and the letterbox.
  - A `pcall` around the whole cutscene calls `abort()` if it fails.

## 2. CONTRACTS
### UI (src/client/ui — UI agent)
- **State `state.cutscene`** (nil when idle, frozen table):
  - `id: number`
  - `active: boolean`
  - `phase`: "Prep" | "Hold" | "Runup" | "Upgrade" | "Impact" | "Wall" | "Reveal" | "Card" | "Mutation" | "Exit" | "Fast"
  - `revealReady: boolean`
  - `skippable: boolean`
  - `full: boolean` — a forced full play (no skip)
  - `fast: boolean`
  - `long: boolean` — the Mythic/Exclusive version
  - `upgraded: boolean`
  - `step: number` — the current ladder step 1..6
  - `stepRarity: string`
  - `payload` — the CaseOpened info, plus `casesOpened`
- **Actions.** These are added at runtime to the same `ClientActions` object UI receives in `start(store, actions)`:
  - `actions.cutsceneHoldCard()` — UI took the card. The camera stays on Cam_Hero until close; safety limit 30 s. Without it, the camera returns by itself `CardAutoClose` (4 s) + hero time after `revealReady`.
  - `actions.cutsceneClose()` — the card was closed: white flash back to the garage.
  - `actions.cutsceneSkip()` — the same as a tap. It only works while `skippable`.
  - `actions.cutsceneSetFastOpen(on)` — for the Settings toggle. Default on; not saved yet.
- **What UI needs to change:**
  - `App.luau` currently shows `CaseRevealV2` the moment `lastOpened` changes. Gate it on `state.cutscene == nil or state.cutscene.revealReady` with a matching `payload.uid`.
  - On mount, call `cutsceneHoldCard()`. On AWESOME/close, call `cutsceneClose()`.
  - While `cutscene.active` and not `revealReady`, hide the HUD/menus. They currently cover the frames.
  - Optional overlays:
    - "CRASH!" on `phase == "Impact"`;
    - "UPGRADE!" on `phase == "Upgrade"`;
    - the mutation caption on `phase == "Mutation"`;
    - a speedometer coloured by `stepRarity`.
- **Placeholder chrome** — the `CaseCutsceneChrome` ScreenGui (letterbox, flash, SKIP, DisplayOrder 50) is mine:
  - UI can restyle it, or hide it with `Shot.setChromeVisible(false)`;
  - the flash/letterbox are then UI's job.

### VFX (src/client/vfx — VFX agent) and audio
All ids go through `Feedback.play(id, data)`.
- **Fields on every `cs_*` id:** `strength` (0.75–1.5 by result step), `rarity`, `mutation`, `caseId`, `upgraded`, `long`.
- **Extra fields, positions from CrashTestBox attachments:**

| Id | Extra fields |
|---|---|
| `cs_prep` | `position` |
| `cs_siren` | — |
| `cs_tarp_pull` | `position` |
| `cs_launch` | `position` = SledStart |
| `cs_ladder_step` | `step` 1..6, `stepRarity`, `position` = lamp. Sound: one tone up per step |
| `cs_upgrade` | `step`, `position` = sled |
| `cs_impact` | `position` = SparkFX, `speed`, `velocity`, `direction` |
| `cs_wall_break` | `position` = WallBreakFX, `count` |
| `cs_pillar` | `position` = LightPillarFX |
| `cs_drive_out` | `position` |
| `cs_reveal` | `position` = RevealSpot, `source` = vehicle Model; `fast = true` in Fast Open |
| `cs_confetti` | `position` = ConfettiFX (Legendary+) |
| `cs_mutation` | `position`, `source` = vehicle Model |
| `cs_skip` | — |
| `cs_fast` | — |

- **`case_open_world`** goes to every client. Fields:
  - `position` = PillarFX on the owner's Lift (or the slot centre);
  - `rarity`, `mutation`, `caseId`, `slot`, `userId`;
  - `own` — it is my own garage;
  - `long` — Mythic/Exclusive/Secret or Rainbow; the doc wants a 10 s pillar for these;
  - `strength` 0.4–1.5.
- **Placeholders.** These are on while `Config.WorldPlaceholder = true`:
  - a neon pillar (cylinder) plus a sphere "smoke puff", used in the world, at SmokeFX and at LightPillarFX;
  - when VFX implements `case_open_world`, `cs_impact` and `cs_pillar`, set the flag to `false` in `src/client/cutscene/Config.luau`;
  - the sled flame should hang off `NozzleFX*` and `BoosterFX_*` (3D contract), coloured by the rarity in the data.
- **Light budget:** KeyLights 2 plus 0 of mine, so 2 lights are free for VFX.
- **Audio:**
  - ducking during `cutscene.active`;
  - every `cs_*` id and `case_open_world` currently logs the audio module's own warning "[Audio] нет звука" once per id. This is not an error.

### Builder / 3D (no changes needed)
- I use the contract as-is: `Origin` attachments, `Cam_*` with `FOV`/`LookAt`, `RarityLamp_1..6`, `UpgradeLamp`, ScoreGui `Title`/`Number`/`Upgrade`, `CaseStand`/`CaseAnchor`, `MythicWall` pieces, and `CutsceneProps` (DummySeat, RagdollJoints, UpgradeBoosters, Tarp/TarpWeld, BreakChunk, CaseDebris Tintable).
- RevealSpot orientation = vehicle LookVector, checked on Tow Truck and Dragon Truck (`Config.VehicleYaw = 0`).

### Tester / dev (Studio only)
`Players.LocalPlayer.DbgCaseCutscene` (BindableEvent, client) accepts:
- `:Fire({vehicleId, rarity, caseTier, mutation, upgraded, forceFull=false})` — play any result. `forceFull=false` marks it as seen so it can be skipped.
- `:Fire("skip" | "close" | "abort" | "freeze" | "unfreeze")` — `freeze` is a still frame for screenshots.

Player attributes `CsPhase` and `CsCam` are for checks from execute_luau. Note: start the cutscene through `task.delay` — the MCP plugin resets CameraType when an execute_luau call itself changed it.

## 3. Checks
- selene 0/0, stylua, luau-lsp 0 errors on my files and the touched ones.
- **Play, cases opened:**
  - real server open: Nitro Engine → Fire Truck Epic. `case_open_world` fired, flag `case:NitroEngine` saved, card at 4.2 s;
  - debug: Common (cart), Rare (skip at 0.9 s → Reveal at 1.0 s), Epic upgraded Rare→Epic with Gold, Mythic upgraded Legendary→Mythic with Rainbow and without mutation, Mythic first open of Dragon Egg (skip ignored: full play).
- **Edge cases:**
  - respawn in the middle (camera back to the new humanoid);
  - run started in the middle → instant abort: 0 clones left, wall restored, lamp colour restored, gravity 196.2, letterbox 0.
- Console: 0 errors from my code (only the known audio "no sound for id" warnings).
- Not checked live: Fast Open (needs casesBought > 10) and the Exclusive path (same code as Mythic, emerald colour).

## 4. Issues / open
1. **UI not wired yet:**
   - the placeholder `CaseRevealV2` pops up at CaseOpened, on top of the cutscene;
   - the HUD stays visible in the box.
   - UI task, see §2.
2. **VFX/audio missing.** There are no effects or sounds for the `cs_*` ids and `case_open_world`. The neon/sphere placeholders stand in for now. The sled flame is not coloured by VFX yet: only the Neon `NozzleGlow`/`RarityLamp` parts change colour.
3. **Timing vs storyboard.** Epic reaches the card at ~3.7–4.2 s (storyboard 3.1 s), because the flash-cut and preview loading add ~0.4 s. Mythic is on target. Tune in `Config.Beats` after review.
4. **Fast Open setting** is session-only. Saving it belongs in the Settings save (MonetService settings, not my zone).
5. **Garage world view is not handled.** The garage slot switches to the vehicle model immediately, because the server rebuilds the slot. The pillar and puff cover the swap, but a "case bursts on the lift" with the real case model needs VFX (CaseFx.burst on a client clone) or a server delay.
6. **Contracts.** Lead: please add a short pointer in contracts.md (state.cutscene, actions, Feedback ids, `CutsceneNet`, `data.cutsceneSeen`). I did not edit contracts.md, which is the lead's file.
7. **Shared Studio.** Other agents kept starting and stopping Play, and the Studio window lost focus, which pauses rendering. A frozen frame grabbed while unfocused shows a wrong camera; this is a test artefact, not a bug (verified by `CsCam` positions).
