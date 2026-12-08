# UI: case-opening cutscene integration, reveal card, ability button

Date: 2026-11-02. UI agent. Only `src/client/ui/**` was edited. No commits, no uploads, Experience Settings were not touched.
Checks: `stylua` clean; `selene src/client/ui` shows only the 2 known dev-only errors (DevImageLoader `_G`, `Content`); `luau-lsp analyze` reports 0 errors in new or touched files; `rojo build` OK.
Play runs: 2 (Studio window in front, HD 1080 emulator). No script errors from UI or cutscene code; only the known EditableImage warnings.

## Screenshots (`docs/reports/screens/ui-cutscene/`)
1. `01_ladder_legendary.jpg`: Mythic from a Crystal Core (Legendary case).
   - Runup shows the ladder word "LEGENDARY..." with the gold-coloured letterbox rim.
   - 5 of 6 pips are lit.
   - SKIP sits in the bottom bar.
2. `02_upgrade_stamp_epic.jpg`: Rare case upgraded to Epic, at the upgrade beat.
   - Shows "EPIC!" and the UPGRADE! stamp; the bars change to the purple rim.
   - Taken in run 1. The stamp now sits a little higher (y 0.45 instead of 0.50) so the sled stays readable.
3. `03_reveal_card_mutation_beat.jpg`: Epic Fire Truck + Neon, the mutation beat.
   - Lower-third card over Cam_Hero: EPIC banner, name restamped in neon, chips (SPEED, $/S, WATER CANNON, x3 INCOME, 1 IN 60).
   - Stamps: NEW! and the big NEON! stamp.
   - Buttons: EQUIP / CLOSE.
4. `03b_reveal_card_rainbow_settled.jpg`: Mythic Dragon Truck + Rainbow after the beat.
   - The stamp has left so the hero is clear.
   - The rainbow chip, UPGRADE! and NEW! stay.
5. `04_ability_button_flight.jpg`: Fire Truck in flight.
   - Water Cannon button in its ready state (purple ring, halo, heartbeat + shine) with the "SPACE / E" hint.

## 1. Cutscene integration (contracts §33)
- **Gating (`App.luau`).**
  - The reveal card shows only when `state.cutscene.revealReady` is true and its `payload.uid` has not been shown yet.
  - Fallback: when `lastOpened` has no cutscene, the card appears after 0.6 s. This covers a missing cutscene module or one that has not published yet, with no flash before the cutscene.
  - Shown uids are kept in a set, not a single value. Studio debug cutscenes have their own uids, and with a single value an older real `lastOpened` would pop up again.
  - When a cutscene ends (Exit, the 30 s safety limit, or abort), its uid counts as shown.
- **Card hold and close.**
  - Card mount calls `cutsceneHoldCard()`.
  - CLOSE and EQUIP call `cutsceneClose()`; EQUIP also calls `selectVehicle(uid)`.
  - Verified in Play: the card held for 60 s or more until CLOSE, then the white flash went back to the garage. EQUIP closed the cutscene the same way.
- **Everything waits while the cutscene is active.** This covers:
  - the V2 HUD, top bar, Tutorial, NearVehicle, the prototype tag, grant popups, ZoneUnlocked, the sell / garage / hub windows, and Results / Need-a-ride;
  - RarePull banners are queued (`paused`), so your own Legendary+ pull never spoils the reveal. They drop in after the cutscene.
- **Chrome.**
  - `init.luau` calls `Shot.setChromeVisible(false)` on the coder's module (found in PlayerScripts). The placeholder `CaseCutsceneChrome` is off (checked: Enabled = false).
  - Its replacement is `v2/screens/CutsceneOverlay.luau`:
    - **Letterbox**: ink bars at 11 % (= Config.LetterboxFrac). The inner rim and glow take the colour of the current ladder step. "CRASH TEST #N" sits in the top bar. The bars slide in on Prep (0.3 s outQuint) and out on Card/Exit (0.22 s inCubic). Fully retracted bars are hidden, so they do not darken the Roblox top-bar strip.
    - **SKIP >>**: a V2 plate, 148×52 (≥ 44 pt), at the bottom right in the bar. It pops in only while `skippable`.
    - **Colour ladder**: the rarity word plus 6 pips, re-punched on every step: "RARE..." → "EPIC..." → "LEGENDARY!". The "!" only appears on the result step. The step comes from the cutscene, so the ladder never shows higher than the result.
    - **UPGRADE!**: a big stamp on the Upgrade phase, re-punched on every further step.
    - **CRASH!**: a short comic stamp on Impact.
    - **Flashes**: the coder's beat flashes now live here, timed to the phases: white-out on the Prep cut and the Exit cut, tarp colour, upgrade colour, impact, wall, reveal white + fill colour, and mutation. The flash frame is hidden between flashes.
    - The overlay frames are never Active, so tap anywhere still skips (verified).
- **Reveal card (`v2/screens/RevealCard.luau`, replaces CaseRevealV2).** Per case-opening-variants §2:
  - lower third, so the 3D hero vehicle stays visible;
  - rarity banner, name, chips (SPEED, $/S, ability, "1 IN N");
  - UPGRADE! or LUCKY! in the left corner; NEW! or "xN OWNED" on the right;
  - **mutation as a second beat**, on the cutscene's `Mutation` phase:
    - burst plus a big "<MUT>!" stamp;
    - the name restamps in the mutation gradient;
    - an "xN INCOME" chip pops in and the $/S chip punches up to the mutated value;
    - the stamp leaves after 1.3 s, so it does not cover the vehicle;
  - Fast Open and the fallback get a spinning 3D model above the card on a dim backdrop, and the mutation beat after 0.9 s.
  - All parts are code-drawn (PlateButton got a `tone="green"` main-action variant with heartbeat + shine), so the card renders in Play even before the art upload.
- **Fast Open (Settings).** A new FAST OPEN toggle row (14 rows, 7 per column, same layout).
  - It syncs to `cutsceneSetFastOpen`.
  - **Persistence: not possible from UI.** The server validator only accepts keys listed in `Monetization.Settings` (shared, coder's file), and `FastOpen` is not there. The value is sent via `setSetting` but rejected. `v2/LocalSettings.luau` keeps the session value so the toggle does not flip back after a shop sync.
  - **Coder:** add `{ key = "FastOpen", type = "bool", default = true }` to Monetization.Settings. After that it persists with no UI change.
- **SKIP CASE CUTSCENE** (an existing setting that nothing used) is now wired: when it is on, UI calls `cutsceneSkip()` as soon as the cutscene becomes skippable. Forced full plays (the first open of each case, the first Legendary+) still play, per §2.5.

## 2. Ability button (`v2/screens/AbilityHud.luau`, coder-abilities §7)
- **Tap trigger + phase Flying**: one round button on the right (y 62 %, 116 units, 132 on touch), with a key hint chip ("SPACE / E" on PC, "Y" on pad, none on touch).
  - Not ready: dim grey.
  - Ready: pops in, rarity ring + halo, heartbeat + shine.
  - Active: rarity fill, "GO!" punch.
  - Used: grey "USED", then shrinks away.
  - A press calls `useAbility()`.
  - Verified: the button appeared on separation. E fired `ability_water_cannon_start/hit/end` and the button switched to USED. It is hidden in Stopped.
- **Auto trigger**: a flashing name badge at the bottom centre while `active` (Couch Rocket, Second Chance). Not live-tested; no Auto vehicle run.

## 3. B17 with the cutscene
- The cutscene can start in phase Results/Stopped, because the coder's IN_RUN set is only Riding/Timing/Flying. When it does, Results and Need-a-ride (compact and first-time full screen) are hidden until the cutscene ends, and then they come back.
- The fallback path keeps the B17 rule: a compact strip yields to a pending reveal; the full-screen first block has priority.
- Not replayed in a real blocked run (logic only, as before).

## Issues / notes
1. **SKIP button click is not verified by synthetic mouse.** In this Studio window, clicks on the right ~25 % of the viewport never reached the game:
   - a tap-skip on the right side failed, while the centre worked;
   - `GetMouseLocation` = −1,−1;
   - probably a hidden overlay window (NVIDIA / FlClashX were masked).
   - The button is hit-tested on top (GetGuiObjectsAtPosition) and uses the same PlateButton path as CLOSE/EQUIP, which work.
   - A Studio-only counter `LocalPlayer.UiSkipClicks` is in place. Tester: click SKIP once by hand and check that the attribute increments.
2. **Fast Open persistence**: needs the coder (see above). Fast Open itself was not live-tested; it needs casesBought > 10.
3. **Flashes are re-timed from phases.** Three mid-beat flashes are approximated from the beat timings: tarp at hold×0.6, wall +0.25 s, colour fill at reveal +0.68 s. For exact sync the coder could add `phase`-like flash events (e.g. `state.cutscene.flash = {n, color, alpha, time}`).
4. **Coder, cutscene during Stopped / Results:** a case opened during a run starts its cutscene in Stopped (the orbit camera), because IN_RUN excludes it. Consider adding Stopped/Results or waiting for Hub.
5. **Coder:** `close()` set before `waitCard` starts (the dev hook "close" during Reveal) is lost, because `waitCard` resets `cardClosed`. The UI buttons are not affected (they only exist after revealReady).
6. `v2/screens/CaseRevealV2.luau` is now unused (replaced by RevealCard). I left it because deletes are not allowed in this folder; it can be removed.
7. For abilities not implemented yet, the name is derived from the id ("DragonBreath" → "DRAGON BREATH") until Balance.Abilities has a displayName.
8. Studio: the emulator is still on HD 1080; Play is stopped.

## Files
- New:
  - `v2/screens/CutsceneOverlay.luau`
  - `v2/screens/RevealCard.luau`
  - `v2/screens/AbilityHud.luau`
  - `v2/LocalSettings.luau`
- Changed:
  - `App.luau`
  - `init.luau`
  - `v2/AppV2.luau`
  - `v2/Tokens.luau` (Cutscene, RevealCard, Ability)
  - `v2/components/PlateButton.luau` (tone / pulse / shine)
  - `v2/screens/SettingsV2.luau`
  - `v2/screens/RarePullBanner.luau` (paused)
