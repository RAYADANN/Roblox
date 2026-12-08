# Tester report: UI V2 (clipping, scale, touch targets)

Date: 2026-11-01. Tester agent. Nothing was fixed or committed. 1 Play session (real state, 1242x729 viewport) plus the Edit preview. Screenshots: `docs/reports/screens/tester-ui/`. Audit script: `docs/reports/screens/tester-ui/ui_audit.luau`.

## Verdict
Daniil is right. The "clipped buttons" come from the Shop tabs: the scroll area is shorter than its content, so buy buttons are cut at rest (B1, B2). There are no blockers. The case buy flow, Daily claim, Settings, Index, Rebirth, Need-a-ride (full and compact), the depth bar and the case reveal all work in Play. No script errors came from the UI.

**Count: blocker 0, major 7, minor 13 (plus info notes in B21).**

## Method
- **Audit (read-only Luau).** `_G.UIAuditRun(label, {gui, realScale})` walks the whole `CrashV2` ScreenGui and reports:
  - clipping by ClipsDescendants and ScrollingFrames, including `scroll-cut` (a button cut by the scroll window edge at scroll 0) and `outside-canvas`;
  - off-screen elements and text overflow (TextBounds vs box);
  - touch targets below 44 pt, button overlaps and text overlaps;
  - 3D models cut by their ViewportFrame;
  - occlusion (via `GetGuiObjectsAtPosition`) and small chips that touch.
- **Run in Play** on 1242x729, scale 1.013 (about 1334x750 units). Windows: Case Shop, Shop (all 5 tabs), Daily, Rewards, Settings, Index, Rebirth, Need-a-ride full and compact, depth bar pre-launch and in-run, reveal.
- **Run in the Edit preview** at 1920x1080, 1334x750, 4:3, 21:9 and 2532x1170 (unit-exact, except the 21:9 and 2532x1170 clamp below). Windows: Case Shop with hover on all 7 cards, Shop tabs, x2 popup, Daily, Rewards, Settings, Index, Rebirth, Need-a-ride, reveal, HUD, plus the banner and popup patches.
- **Blind spots of the audit:**
  - It ignores unpainted (transparent) buttons for the clip checks. I measured the Settings controls separately.
  - It does not understand CanvasGroup `GroupTransparency`. The "+$X" float (`Top.Bar.Cash.1`) is invisible but reported as overlapping the cash number. This is a false positive, not a bug.
  - The 21:9 and 2532x1170 Edit preview clamps `MinScale` 0.75 (viewport height 524/574), so those layouts are slightly different from a real phone. 4:3, 16:9 and 1334x750 are exact.
  - Not verified: the YOU GOT popup (not seen about 2 s after a Daily claim), the server-boost banner and the RarePull banner. All three showed no issues in the audit but were not seen.
  - Not tested: a real touch device, gamepad navigation and the Studio device emulator.

## Bugs

### Major
**B1. Shop / Featured: the buy buttons are cut at the bottom.**
- Path: `Shop.Window.Content.Featured` (ScrollingFrame), `Pad.Starter.Buy`, `Pad.Row.Pass2xCash.Pop.Buy`, `Pad.Row.Boost2xCash15.Pop.Buy`.
- Steps: HUD SHOP → Featured (default tab).
- Expected: all three buttons are fully visible and tappable without scrolling.
- Actual: the window is 929x347 units and the canvas is 937x377. The bottom third of the 49 / 299 / 3 buttons is cut flat at rest; you have to scroll 30 units. The Golden Trophy model top is also cut by the scroll top.
- Screenshots: `01_shop_featured_buttons_cut.jpg` (Edit preview, painted), `07_play_shop_featured_soon_cut.jpg` (Play, real state).
- Same at every aspect.

**B2. Shop / Passes: the second row is half hidden.**
- Path: `Shop.Window.Content.Passes` (win 898x335, canvas 906x408, ScrollBarThickness 8), `Pad.PassAutoCollect`, `Pad.PassDoubleOffline`.
- Steps: SHOP → Passes.
- Expected: all 6 passes are visible, or there is a clear scroll hint.
- Actual:
  - Auto Collect and 2x Offline show only the top 60%. Their description is truncated and their buy / OWNED buttons are not visible at all (hit-test is "covered by Dim").
  - The only affordance is a thin 8-unit bar. 73 units of content are below the fold.
  - Mouse-wheel scrolling works (scroll 0→72).
- Screenshot: `02_shop_passes_row2_cut.jpg`.

**B3. Settings: every control is below 44 pt.**
- Path: `Settings.Window.Content.*.Control` and `Control.O1..O5`.
- Expected: 44x44 pt minimum on phone (studio-bible 2.2 MUST).
- Actual, in units (pt on 1334x750 is about ×1.04):
  - all rows are 35 units tall = 36 pt;
  - toggles are 81x35;
  - UI Scale segments are 41x35;
  - Camera / Low graphics / Announcements / Language segments are 50 to 68 wide x 35;
  - the Restore button is 209x39;
  - the sliders are 35 tall.
- On 1136x640 phones it is about 31 pt.
- The audit only flags 6 of these; the others are transparent hit areas, measured by hand.

**B4. Shop hero buy buttons and Rewards CLAIM are below 44 pt.**
- Path: `Shop.Window.Content.Featured.Pad.Hero.Buy1/Buy2/Buy3` (108x36 units = 38 pt tall); `Rewards.Window.Content.G*.Pop.Claim` (102x34 = 35 pt).
- Expected: ≥ 44 pt.
- The x1 / x3 / x10 Golden Trophy buttons and the gift CLAIM buttons are the main purchase and reward actions. The Boost popup buy buttons (128x42 = 43.7 pt) are borderline.

**B5. Top-bar "+" button is 36x36 units.**
- Path: `Top.Bar.Cash.Pill.Plus` (the cash "+" that opens Shop → Cash).
- Actual: 38 pt at 1334x750, 36 pt at 1242x729 and 32 pt at 1136x640. It is flagged in every audit run. The StatPill token `plusSize = 36`.

**B6. Safe area: Play and the Edit preview use different insets.**
- Path: `PlayerGui.CrashV2`.
- Actual:
  - Play: `IgnoreGuiInset = true`, `ScreenInsets = DeviceSafeInsets`.
  - Edit preview: `CoreUISafeInsets`.
  - Other layers use `CoreUISafeInsets`.
  - `App.luau` lines 313–326 read as `CoreUISafeInsets`, so the live value does not match the file. I could not find where it is changed.
- Risk: on phones the top bar (y = 16 units) and the top-right Settings plate (56 units) can sit under the Roblox top bar icons (menu / chat on the left; right-side icons). I could not verify this in Studio, which has no device inset. Needs a check on a real phone or the device emulator.
- Related: the old prototype gui shows a gray "prototype" tag under the Settings plate (`CrashHUD`), and a "DEV UI" button over the Rebirth HUD button (`CrashDev`). Both are dev only.

**B7. Visual: the window frame looks blurry while the close X is sharp.** Explained, not a layout bug:
- **Cause:** in Play and the Edit preview the frame is a 627x353 dev copy (`devdata/panel_window.luau`, from the 1672x941 PNG), stretched to the window size. The close icon is a 160x160 dev copy (from 1254x1254), drawn smaller.
- **Measured** (window = 1095x616 units × `AppV2` scale × fit, close box = 80 units):

| Target | Scale | Panel on screen | Panel stretch | Close on screen | Close vs dev copy |
|---|---|---|---|---|---|
| 1920x1080 | 1.5 | 1642 px | 2.6x up | 120 px | 0.75x down |
| 1334x750 | 1.04 | 1141 px | 1.8x up | 83 px | 0.52x down |
| 2532x1170 | 1.625 | 1779 px | 2.8x up | 130 px | 0.81x down |

- So the panel is magnified and soft, and the icon is shrunk and sharp.
- **After upload** (native 1672 wide):
  - 1080p is about 1:1 (1642/1672), so it will be fine.
  - On a 1440p screen (s = 2) the panel is 1.3x up and slightly soft.
  - On a 4K screen (s = 3) it is 1.96x up and soft. The same applies to the 1254 px icons, but they are drawn small.
- **Risk:** Roblox may downscale images above 1024 px at runtime. This is not verified. Check after the bulk import, and consider a 9-slice or a larger panel PNG for the frame.

### Minor
**B8. Rebirth and Need-a-ride subtitles overflow their box and run over the header's middle bolt.**
- Path: `Rebirth.Window.Subtitle`, `NeedRide.Window.Subtitle`.
- Actual: "START OVER, EARN MORE FOREVER" is 228 px in a 171 px box (+33%); "YOUR RIDE BOUNCED OFF THE GATE" is 233 px in 149 px (+57%).
- The text is not clipped; it sits over the second header bolt. The fit uses only 20 or 16 px sizes, so there is no smaller fallback.
- Same at 4:3 and 21:9 and in real Play state. Screenshot: `03_rebirth_subtitle_over_bolt.jpg`.

**B9. Case Shop: the LUCKY pill and the next card's rarity tag touch (gap 0).**
- Path: `CaseShop.Window.Content.JunkCrate.C.Pop.Lucky` vs `Toolbox...Tag`; `Toolbox...Lucky` vs `GarageVault...Tag`; `GarageVault...Lucky` vs `NitroEngine...Tag`.
- They sit in the 16-unit inter-card gap and read as one strip. Same at every resolution.
- In hover, the hovered card's Lucky pill is overlapped by the RARE tag (the coin icon hides under it). Screenshots: `06_caseshop_chips_touch_crop.png`, `05_caseshop_hover_odds_ghost.jpg`.
- The Index tabs also touch (gap 0.4 units): `Index.Window.Content.TabJunkCrate` vs `TabToolbox`.

**B10. Case Shop hover odds panel is too transparent.** The card name and "UNLOCKS …" text ghost through the panel and fight the odds rows (cards 1, 3, 4: `...Pop.Odds.R3` overlaps `...Pop.Name`). The panel also hides the case model. Screenshot: `05_caseshop_hover_odds_ghost.jpg`.

**B11. Item badge text overlaps the item name.**
- Path: `Shop...Pop.Big` vs `Pop.Name` for AUTO / x3 / +2 on Passes cards and 15m on the Boost card.
- Overlap is 7–14%; visible in the screenshots, where "15m" sits on "X2 CASH 15 MIN" (`01_shop_featured_buttons_cut.jpg`, `07_play_shop_featured_soon_cut.jpg`).
- The Boost popup has the same: `Boost.Panel.Pass2xCash.Sub` ("2x Cash game pass") vs `Big` ("FOREVER") 14–17%, and `Boost2xCash15.Sub` vs "15 MIN" 9%.

**B12. Break-out art is cut flat at the top of the scroll area.**
- Path: `Shop.Window.Content.{Featured,Passes,Cash,Boosts}.Pad.*.Pop.Icon.Img` (95% visible, T5), `Rays` (70–76%), `Glow` (90%). Also the Golden Trophy hero model in `Shop.Window.Content.Featured`.
- The icons that should break out of the card top are sliced by the ScrollingFrame top edge.

**B13. Shop / Style: the sub-tab row collides with the main tab row, and the tabs lead to nothing.**
- Path: `Shop.Window.Content.Cosmetics.Pad.Sub.Trail` (visible 88%, label cut T2), `Tabs.Cosmetics`.
- The Trails / Crash FX / Skins / Gate FX row touches the main tab row. The raised selected tab is cut at the top. All four sub-tabs show the same "NEW STYLES COMING SOON!" empty state.
- Screenshot: `04_shop_style_subtabs_play.jpg`.

**B14. Window decor is cut by the bottom of the screen.**
- Path: `*.Window.DecorR.Img` and `DecorL`.
- At 16:9 it is cut by 8 units (95% visible); in the 21:9 preview by 4–9 units. It affects every window.

**B15. Boost popup: the close X is partly off-screen.** `Boost.Panel.Close.X.Img` is 93% visible, 4 units past the screen's right edge, at every aspect.

**B16. Window swap has no exit animation.**
- Steps: open Rebirth, then press "+" in the top bar.
- Actual: Rebirth is removed within 0.15 s and Shop opens at once; the window never plays its close. Only one window is ever open (good). Blur is removed after a normal close.
- Opening another window 120 ms after pressing X was ignored, because the HUD is still sliding back in.

**B17. A compact Need-a-ride strip blocks the case reveal.**
- Steps: block a run, leave the strip up, open a case.
- Actual: the reveal is held back until AGAIN is pressed (priority Need-a-ride > Reveal). The strip never closes by itself. After AGAIN the reveal showed fine.
- The strip headline is 298 px in a 290 px box (+3%, not clipped).

**B18. Daily reward tiles are not aligned.** The cash amount sits at different heights from tile to tile (Day 1 y 398, Day 3 y 415, Day 5 y 416 with a two-line label). Check against the card grid in an uploaded-art run.

**B19. UI Scale 120 does not enlarge windows.** At 120 the HUD and top bar grow, but windows keep the same pixel size, because the fit rule shrinks them back. 80 to 120 therefore only changes the HUD, which will surprise players. Setting 80 was not tested.

**B20. Stale leftovers.** `StarterGui._UIVariants` (an empty Folder from the rejected attempt) is still in the place.

**B21. Info (not bugs).**
- The Golden Trophy price is **99 in Play**:
  - `Balance.GoldenTrophy.robuxPrice = 99`;
  - the Case Shop card reads `caseShop[].robuxPrice` from `ClientStore`, which is built from `Balance`;
  - the Shop hero uses the catalogue's 99 / 249 / 799.
- The Edit preview still shows **199**. This is a Studio module cache from before the change, not a bug in the game.
- The buy buttons show "SOON" because the product ids are 0 (known); the Golden Trophy buy answers "Coming soon to the store".
- In Play the cash-gain float "+$X" (inside `Top.Bar.Cash.N`) stays mounted at transparency 1.

## What passed
- **HUD:** no clipping at 4:3, 16:9, 1334x750 or 21:9. Menu cells 88x96 units, badges inside their cells, the "+" in the top bar aside.
- **Case Shop in Play:** 7 cards laid out, Crystal Core and Dragon Egg locked with REBIRTH 1 / 3, Golden Trophy shows 99. Buying a Junk Crate took $500 (50,000 → 49,500). The "+$500" and the cash count-up worked. The Golden Trophy buy answers with the toast.
- **Daily:** claim gave +$360, the tile stamped CLAIMED, the countdown ran.
- **Rewards:** 8 gift tiles with timers, the first one CLAIM, the Group strip shows SOON.
- **Index:** 7 tabs; all 6/6 with every vehicle granted; models inside their frames.
- **Rebirth:** red REBIRTH $150K button (cash short), all text inside.
- **Need-a-ride:** full screen on the first block at a gate, compact strip on the second. No clipping apart from the headline +3%. Safe at 4:3 and 21:9.
- **Depth bar:** pre-launch and in-run, no issues.
- **Reveal:** shows after AGAIN, no clipping.

## Reproducing
1. Edit: mount `Preview` (see `ui-style-v2.md`), then paste `ui_audit.luau` and run `_G.UIAuditRun("label", {gui = game.StarterGui._UIStyleV2, realScale = 1.04})`. In Play use `PlayerGui.CrashV2`.
2. Real blocked run: `DbgAction:Invoke(player, "setGateRank", 1)`, then `startRun`, 1.
