# Coder: camera vs EscapeBlockers, selene clean-up (02.11.2026)

Source: lead task after `builder-pockets-02-11.md`. Code only; no Play started, no map edits, no commits, no deletions.

## 1. Camera ignores `EscapeBlocker_*`
- The flight/ride/orbit camera is our own (`src/client/camera/CameraController.luau`, Scriptable, BindToRenderStep). It clamps to walls with its own `workspace:Raycast` (Exclude list: character + `workspace.Runs`, `RespectCanCollide = true`). The 344 invisible blockers are CanCollide=true, so the ray hit them and the camera snapped toward the body at every slot/cap.
- Fix: `clampToWalls` now re-casts (max 4 passes) when the hit part's name starts with `EscapeBlocker_`, adding that part to the cached RaycastParams (`AddToFilter`). The params object is built once per `enter()` (was re-created every frame), so each blocker costs one extra ray only the first time per mode. Works with streaming (no up-front scan/tags). `DeflectorFillet_*` are visible geometry and stay camera-solid on purpose.
- Rejected alternatives: `CanQuery = false` — Roblox only honours CanQuery=false when CanCollide=false, so it is not possible on colliding blockers. CollectionService tag — would need a server/client tagging pass over the map; the name prefix is the builder's contract (§ builder report) and needs nothing else.
- Default Roblox camera (lobby, `Mode = "Default"`): PlayerModule Popper only treats parts as occluders if transparency < 0.25 and CanCollide, so Transparency=1 blockers are already ignored there.
- **Contract for builder:** any future invisible camera-transparent collider must be named `EscapeBlocker_*` (or ask coder to extend `CAMERA_IGNORE_PREFIX`).
- Not verified in Play (tester was running Play). Tester: at the slots after drops (z −1500, −1892, −2320 …) and when bodies hug wall tops, the flight camera must not jump to the body.

## 2. Selene: 2 errors + 8 warnings → 0 / 0 (no behaviour changes)
| File | Fix |
|---|---|
| `ui/v2/DevImageLoader.luau` | `-- selene: allow(global_usage)` on the dev-only `_G` cache (intentional, documented) |
| `ui/v2/Images.luau` | `-- selene: allow(undefined_variable)` for `Content` (real Roblox global, missing in selene 0.27 std) |
| `vfx/CutsceneFx.luau` | removed unused `local rng = Random.new()` |
| `vfx/CaseFx.luau` | unused `loopTween` → `_loopTween`; unused params `c` → `_c` (flashEmitter, confettiEmitters) |
| `vfx/VehicleFx.luau` | unused params `c` → `_c` (2 functions) |
| `server/world/GarageDisplay.luau` | local `root` (shadowed the `root()` function) → `display` |
| `shared/logic/ProgressLogic.luau` | unused loop key `caseId` → `_` |

## 3. Checks
stylua --check OK, selene 0 errors / 0 warnings, lune tests 120/120, rojo build OK.

## 4. Studio sync
**PENDING — not pasted.** Studio stayed in Play (tester session) for 32+ min of polling every 2–3 min; Source writes only allowed in Edit. Whoever syncs next (Edit mode only): paste these 9 modules from disk and verify byte length + hash (`h = (h*31 + byte) % 2147483647` over all bytes of `.Source`).

| Disk file | Studio path | Bytes | Hash |
|---|---|---|---|
| src/client/state/StateBridge.luau (stylua whitespace only) | StarterPlayer.StarterPlayerScripts.client.state.StateBridge | 7529 | 1621672012 |
| src/client/camera/CameraController.luau | StarterPlayer.StarterPlayerScripts.client.camera.CameraController | 8604 | 1882841872 |
| src/client/vfx/CaseFx.luau | StarterPlayer.StarterPlayerScripts.client.vfx.CaseFx | 87957 | 1575777068 |
| src/client/vfx/VehicleFx.luau | StarterPlayer.StarterPlayerScripts.client.vfx.VehicleFx | 132766 | 1861780457 |
| src/client/vfx/CutsceneFx.luau | StarterPlayer.StarterPlayerScripts.client.vfx.CutsceneFx | 33008 | 1934796828 |
| src/client/ui/v2/DevImageLoader.luau | ReplicatedStorage.UI.v2.DevImageLoader | 3624 | 1832175280 |
| src/client/ui/v2/Images.luau | ReplicatedStorage.UI.v2.Images | 3525 | 1618782890 |
| src/server/world/GarageDisplay.luau | ServerScriptService.server.world.GarageDisplay | 8883 | 1340503361 |
| src/shared/logic/ProgressLogic.luau | ReplicatedStorage.shared.logic.ProgressLogic | 5116 | 169316777 |

Only CameraController changes behaviour; the other 8 are lint/whitespace-only, so for the big VFX files an in-Studio string patch (the renames in §2) + hash check is enough instead of a full paste.

**Synced to Studio 02.11** (Edit mode): all 9 modules match disk by byte length and hash. StateBridge and CameraController were pasted in full; CaseFx, VehicleFx, CutsceneFx and the 4 small lint files were patched in place (§2 renames/comment/removal). Play was not started and the map was not touched.
