# UI core v3: V2 becomes the real UI (real state)

Date: 2026-11-01. UI agent. Built on the approved UI Style V2 (`ui-style-v2.md`, including the polish pass and tweaks) and on the coder's core v3 stage 1 (`coder-core-v3-stage1.md` §4, contracts §24–§27).

**The `UIStyleV2` flag is ON.** The code treats a missing attribute as ON. In this place the attribute was explicitly `false`, so I set `ReplicatedStorage.UIStyleV2 = true` in Studio. **Daniil: Ctrl+S in Studio** to keep it. Setting the attribute to `false` brings back the old prototype HUD and shop.

## Screenshots (`docs/reports/screens/ui-core-v3/`)
The shots are from the Edit preview (viewport about 1073×641, a scaled 16:9 view) with demo player data. Images show here because dev EditableImages work in Edit mode.
1. `01_hud_and_depth_bar.jpg`
   - Left: the hub HUD with real badges (Cases 4 = cases you can afford; Garage 1 = a case ready to open; Weekly NEW), the x2 offer and the new **RAREST PULL** board.
   - Right: the depth bar before launch ("YOUR RIDE REACHES FOREST"; every locked zone is outlined and padlocked in the colour of the rarity it needs; Magma = GOLD MYTHIC, Core = RAINBOW MYTHIC).
2. `02_case_shop_lucky_locks.jpg`: Case Shop on real config data. LUCKY bar per case (top-right corner, mirroring the rarity tag); the Toolbox bar shows the rainbow "next open is guaranteed" state at 11/12. Odds column own / +1 / +2. "UNLOCKS <ZONE>". Crystal Core and Dragon Egg are locked behind a rebirth (padlock in the rarity colour, red "REBIRTH 1/3" button that opens the Rebirth window). Golden Trophy has the Robux price and mutation odds 60/30/10. The Toolbox card is focused (pulsing gold ring), as it is when the shop opens from Need-a-ride.
3. `03_need_a_ride.jpg`: the "BLOCKED! / NEED AN UNCOMMON RIDE!" screen after a run stopped at the Forest gate.

**The Play run** (flag ON, `Allow Mesh / Image APIs` is off) confirms the wiring works:
- What works:
  - V2 mounts in PlayerGui with no script errors.
  - The top bar shows real cash. The dev "+$10k" key made it count up to $49,500.
  - CASES opens the shop with real LUCKY counters. Buying a Junk Crate called `buyCase("JunkCrate")` and the server answered "Case bought".
  - INDEX opens with real data: 1/42 found, +2 % cash, the Shopping Cart shown and silhouettes for the rest.
  - The cash register sign in Garage_1 shows the live amount and "+$2/s".
- What does not show: every painted image is blank. This is expected: the console says "EditableImage is not accessible". **I did not change that setting.**

## What was built
**Architecture**
- `ui/init.luau` mounts the prototype `App` with `v2 = true`.
- `App` now:
  - hides the old HubHud and the old Case Shop;
  - adds a `CrashV2` ScreenGui (DisplayOrder 21: above the prototype windows, below the toasts) with `v2/AppV2`;
  - keeps the one-window-at-a-time order: Need-a-ride / Results > Reveal > Zone unlocked > panels.
- Screens that are not V2 yet still come from the prototype: timing bar, flight HUD, results (when not blocked), garage, weekly shop, zone unlocked, tutorial, toasts, sell dialog.
- `AppV2` reads only `StoreContext` (ClientStore) and calls only `ClientActions` (`buyCase`, `rebirth`, `closeResults`).
- Static data (vehicle catalogue, zone depth bands, rebirth table) is read **read-only** from `shared/config/Balance` through `v2/Data.luau`.

**1. HUD on real state**
- The top bar shows real cash with a 0.45 s count-up and a punch on gains, plus best depth.
- **Bones are hidden**: the state has no bones total yet (request to the coder below).
- Menu routing:
  - CASES → Case Shop;
  - GARAGE, WEEKLY → the prototype windows;
  - INDEX, REBIRTH → the new windows;
  - SHOP, DAILY, REWARDS, Settings, x2 Cash and the cash "+" → a "COMING SOON!" bubble (no such screens or products yet).
- Badges:
  - Cases = number of cases you can afford and have unlocked;
  - Garage = cases ready to open;
  - Index = new finds since you last opened it (this session);
  - Rebirth = "!" when you can rebirth;
  - Weekly = NEW until opened.
- RAREST PULL board under the x2 offer (`state.rarestPull`). Empty state: "BE THE FIRST!"

**2. Case Shop V2**
- Data: `state.caseShop`, 7 cases in config order.
- Prices use short money ($35,000 / $1.5M); the button turns red when you can't afford the case; `buyCase(caseId)`.
- Rebirth lock: when `rebirthRequired > rebirths`, the case model is dimmed, a padlock in the rarity colour sits on it, and a red "REBIRTH N" button opens the Rebirth window.
- "UNLOCKS <ZONE>" in the zone colour. Junk Crate says "REACHES JUNKYARD", because zone 1 is always open.
- Odds: a chip column (own / +1 / +2, non-zero only, rarity colours). Golden Trophy shows its mutation odds instead.
- LUCKY bar from `luckyCounters[caseId]` / `luckyN`. It turns rainbow and pulses when the next open is the guaranteed one.
- Golden Trophy: Robux stub (yellow 199 R$ button → `buyCase("GoldenTrophy")`; the server answers "not available").
- To make room for the new rows, the window chrome moved into `components/WindowFrame` with the approved geometry unchanged, and the card layout changed:
  - the Golden Trophy title is now one line (h2);
  - the odds sit as a column on the right edge;
  - the model box ends at the unlock line.

**3. New screens** (all use `WindowFrame`, the 5-step text scale and Tokens)
- **Need a <RARITY> ride** (`NeedRideV2`). Shown instead of Results when `result.blockedGate` is set.
  - Left: the gate (a padlock on a sunburst in the rarity colour), the zone name and its ×cash.
  - Right: "NEED A/AN <RARITY> RIDE!", depth and cash for the run.
  - Main button: pulsing green "GET <RARITY>". It closes the results, then opens the Case Shop focused on the case that sells that rarity (`Balance.CaseOfRarity`).
  - "AGAIN" (dark plate button) and the X close the results.
- **Depth bar** (`DepthBarV2`), on the left edge.
  - Before launch (Riding / Timing): header plus all 8 zone names; locked zones have the needed-rarity chip.
  - In a run (Flying / Stopped): a knob follows the live depth with the current zone name; a gold "BEST" tick marks the best depth.
  - It subscribes to the store by itself, so 60 Hz depth updates do not re-render the HUD.
- **Cash register sign** (`v2/world/CashRegisterSign`). A BillboardGui in PlayerGui on the player's own `Garage_N.CashRegister` (fallback: `Showcase`).
  - Shows the live amount (`cashRegister + incomePerSec × (serverNow − registerAt)`) and "+$X/s".
  - Collect feedback: when the register empties, "+$X" flies up and the sign punches. The top-bar cash counts up, and the server toast still shows.
- **Rebirth** (`RebirthV2`).
  - Shows REBIRTH N and the multiplier ×1.0 > ×1.5 "CASH FOREVER".
  - RESETS: cash, upgrades. KEEPS: vehicles & garage, Index & records, LUCKY bars, Robux items.
  - UNLOCKS: the case it opens (or the next case unlock), and Drill (at R6 / R12).
  - Main button: "REBIRTH $150K" (green or red), "REACH CRYSTAL CAVES" with a padlock when the zone condition is missing, "MAXED OUT" after the last rebirth → `rebirth()`.
- **Index** (`IndexV2`).
  - 7 case tabs (rarity colours, n/6, gold outline when the set is complete) over a 3×2 grid.
  - Found vehicles: live 3D model from `Workspace._VehicleRoster`, rarity card, name, profile chip.
  - Unknown vehicles: an ink silhouette with "?" and "???".
  - Subtitle: found/42 and +N % cash (`indexMult`).
  - The window opens on the first incomplete set. Only 6 ViewportFrames exist at a time.
- **RarePull banner** (`RarePullBanner`): new `rarePulls` entries queue up and drop in under the top bar for 4.5 s each.
  - The ribbon is in the rarity colour (animated rainbow for a Rainbow mutation), with a sunburst.
  - Text: "<PLAYER> PULLED A MYTHIC!" / "RAINBOW ROCKET COUCH" and a "1 IN N" chip.
  - Entries that already exist when the UI mounts are not replayed.

**4. Rarity colours and labels**
- Tokens: Uncommon lime and Exclusive emerald with gold (`accent`). Also added: Secret, the rarity order, mutation colours (Gold, Neon, Rainbow gradient), zone colours 1–8, and case light presets.
- Prototype `Theme.Rarity`: added Uncommon and Exclusive.
- `Strings`:
  - `rarity_Uncommon` and `rarity_Exclusive`;
  - `tier_<CaseId>` ×7;
  - the 7 new `notice.*` keys from coder report §4. Before this they showed as raw keys.

**5. Case opening**
- `CaseRevealV2` is a **placeholder hook** driven only by `lastOpened`:
  - the rarity card with the spinning 3D vehicle;
  - UPGRADE! / NEW! / LUCKY! stamps;
  - mutation chip, "1 IN N" and the LUCKY bar after this open;
  - an "AWESOME!" button.
- The Crash-test cutscene will replace this one component; it can reuse the `onRevealClose` hook.
- The old `CaseOpenOverlay` (flag off) still works with the new payload: it only reads `uid`, and the rarity colour and label now exist.

## Files (all in `src/client/ui/`)
- **New:**
  - `v2/Data.luau`
  - `v2/components/`: `WindowFrame`, `Pill`, `Lock`, `LuckyBar`, `PlateButton`, `VehicleView`
  - `v2/screens/`: `IndexV2`, `RebirthV2`, `NeedRideV2`, `DepthBarV2`, `RarePullBanner`, `RarestBoard`, `CaseRevealV2`, `SoonToast`
  - `v2/world/CashRegisterSign.luau`
- **Changed:**
  - `App.luau`, `init.luau`, `i18n/Strings.luau`, `theme/Theme.luau`
  - `v2/AppV2.luau` (now the real root), `v2/Preview.luau` (edit preview with the real initial store plus a demo patch: `mount(parent, {window, focusCase, patch, aspect})`), `v2/Tokens.luau`
  - `v2/components/`: `CaseCard`, `BuyButton` (`role`, `pulse`), `StatPill` (`punch`, `onPlus`), `CaseModelView` (`dim`)
  - `v2/screens/`: `CaseShopV2`, `HudV2`, `TopBarV2`
- The old prototype screens are still in the repo; with the flag on they are unmounted.

## Checks
- `selene src/client/ui`: no new findings. The 2 remaining errors are the known dev-only ones (`_G` in DevImageLoader, `Content` global).
- `stylua` applied. `rojo build` OK.
- 4:3 (letterboxed preview): the Case Shop fits and the X stays on screen. I fixed the "UNLOCKSOLD MINE" collision at small scale with an explicit gap token.
- One Play run: see Screenshots. Not tested live in Play:
  - the depth bar in a real run;
  - the Need-a-ride screen (no gates on the map yet);
  - the banner from a real RarePull.
  All three were checked in the Edit preview on the same components.

## Requests to the coder
1. **`bonesTotal`** (or another name) in State: the lifetime bones count for the top-bar Bones pill. It is hidden until this exists.
2. **The vehicle catalogue in State** (vehicleId → displayName, rarity, case, profile) and **the zone depth bands** (`zones[i].topDepth/bottomDepth`). Today UI reads them read-only from `shared/config/Balance`. It works, but the contract says UI reads only the store.
3. Client-side vehicle models for Index and the reveal. Today they come from the showcase `Workspace._VehicleRoster`, which only works while that folder stays in the place.
4. Optional: `chanceOneIn` per vehicle (Index "1 in N", GDD §10.3), and a `rarePulls[i].id` (today new entries are detected by table identity).

## Questions for Daniil
1. **Allow Mesh / Image APIs**: turn it on now so V2 shows in Play before the bulk image upload, or do the bulk import first (see `ui-style-v2.md`)? Today in Play every painted image is blank.
2. SHOP, DAILY, REWARDS, Settings and x2 Cash show "COMING SOON!". Keep these buttons visible, or hide them until the screens exist?
3. The Need-a-ride screen replaces Results on **every** blocked run. GDD §9.2 suggests a compact plate after the first time. Full screen every time, or only the first time per gate?
4. Case Shop cards: the odds sit as a small chip column on the right (own / +1 / +2, by colour only), so the 3D case keeps its size. OK, or do you want a "% RARE"-style text row (smaller case)?

## Lessons
3 lines added to `docs/lessons-inbox.md`:
- Client `execute_luau` gets its own module instances.
- TextService does not measure trailing spaces.
- Verify the device file after a commit.
