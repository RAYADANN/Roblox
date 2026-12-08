# Coder — follow-ups 02.11 (cutscene sync, fall-out payout, Fast Open, garage swap delay, VfxLocal)

Source: contracts §31–§33, ui-cutscene.md issues 3–5, coder-cutscene.md, coder-abilities.md §8, vfx-gates-abilities.md §6. No commits. Only my zone touched (no src/client/ui, vfx, audio).
Checks: `lune run tests` 112/112; stylua on my files; selene 0 errors (2 old warnings elsewhere); luau-lsp 0 errors on touched files. Play runs: 1 (no script errors; only known EditableImage/DataStore Studio warnings).

## 1. Cutscene
- **Exact flash events.** `state.cutscene.flash = { kind, n, t, duration, color, alpha, mode }` is published in the same frame as the placeholder flash.
  - `kind`: `prep_in` (whiteOut), `prep_out`, `tarp`, `upgrade`, `impact`, `wall`, `reveal` (white), `fill` (rarity colour fill of the silhouette), `mutation`, `exit_in` (whiteOut), `exit_out` (published right before `cutscene` goes nil).
  - `mode`: `"out"` = flash at `alpha`, fades in `duration`; `"in"` = fade TO `color` over `duration`.
  - `n` increases with every flash (session counter) — UI reacts when `n` changes; `t` = `os.clock()`.
  - Studio: player attribute `CsFlash` = `"<kind>#<n>"` for testers.
  - All flashes go through `Kit.flash` / `Kit.whiteOut` (Director, Reveal, CaseCutscene).
  - **UI agent:** replace the approximated tarp/wall/fill timings in CutsceneOverlay with `cutscene.flash`.
- **No cutscene in Stopped/Results.** A cutscene only starts in phase `Hub`; a case opened during a run (incl. Stopped/Results) stays queued and plays once the player is back in the hub/garage. Abort on run start (Riding/Timing/Flying) unchanged.
- **`close()` before the card** (dev hook "close", or any call while `revealReady` is false) now aborts the current cutscene cleanly (clones removed, camera back to Custom, state nil); the queue continues. Verified in Play: Epic debug, close during Runup → phase nil, CameraType Custom, `CutsceneLocal` 0 children.

## 2. Fall-out payout (lead decision §32)
- A body that leaves the map is paid by its **last depth inside the tunnel**.
  - "Inside" = a downward ray (`Balance.Validation.TunnelRayDown` = 600 studs, Include `Map.Tunnel`, RespectCanCollide) from the torso hits tunnel collision. The tunnel is open on top and always has a floor; a body beside the chute or below the bottom sees nothing.
  - `FlightTracker` stores `lastInsideDepth` / `inside` every 0.1 s sample.
  - `RunManager.finalize`: if the result is `below_map` OR the body ends outside the tunnel → `depth = min(validated depth, lastInsideDepth)`, flag `out_of_map`, then the usual gate clamp and `payZone`. Never pays more than the validated depth; no samples → old behaviour.
  - Zone unlock during flight (`checkZones`) also counts only the last inside depth while the body is outside.
- Pure logic `FlightValidator.outOfMap` / `trackInside` + 6 lune tests in `tests/DepthValidation.test.luau` (below map → last inside zone, sideways exit, inside unchanged, no samples, never more than validated, tracker keeps last inside depth).
- Play check of the ray: zone 2 centre → inside; 300 studs to the side → outside; below map → outside; just above Tunnel.Bottom → inside.

## 3. Fast Open setting
- CaseCutscene reads `state.settings.FastOpen` (Monetization.Settings, from ShopSync) at start and on every change of the stored value; `cutsceneSetFastOpen` still works for instant toggle. Default true (also when the key is missing).
- `tests/Rewards.test.luau` updated for 13 settings (+ FastOpen default/validation).

## 4. Garage slot swap delay
- `GarageDisplay.holdSlot(player, slot, secs, getData)`: the slot model (and Showcase) is not rebuilt while held; after the delay → refresh with current session data. `CaseService.openCase` holds the slot for `Balance.Garage.CaseBurstSwapDelay` = 1.2 s.
- Data/state change immediately (vehicle owned and earning at once, `SessionStore.sync` as before). Leaving the game clears holds.
- Verified in Play: data `Vehicle` immediately; model `Case` at 0 s and 0.5 s, `Vehicle` at 1.5 s.

## 5. Workspace.VfxLocal
- Verified first: with VfxLocal removed from Edit, the Play client rebuilt it (`Host.folder()`): 1487 descendants.
- Then deleted `Workspace.VfxLocal` in Edit. **Lead/Daniil: save the place (Ctrl+S)** — I did not save. Note: CaseFx's Edit showcase function (`_CaseLineup`, CaseFx.luau ~2448) recreates a static VfxLocal if run in Edit — VFX agent should not call it in Edit (or clean up after).

## Contract changes (for lead to add to §33/§32)
- `state.cutscene.flash` (above); cutscene starts only in `Hub`; `close()` before card = abort.
- Run result may carry the server flag `out_of_map` (log only); `Balance.Validation.TunnelRayDown`, `Balance.Garage.CaseBurstSwapDelay`.

## Files
- `src/client/cutscene/CaseCutscene.luau`, `Kit.luau`, `Director.luau`, `Reveal.luau`
- `src/shared/logic/FlightValidator.luau`, `src/shared/config/Balance.luau`
- `src/server/run/FlightTracker.luau`, `src/server/run/RunManager.luau`
- `src/server/world/GarageDisplay.luau`, `src/server/economy/CaseService.luau`
- `tests/DepthValidation.test.luau`, `tests/Rewards.test.luau`
