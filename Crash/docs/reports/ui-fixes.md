# UI fixes: crisp window frame, one-page Shop, tester bugs B1–B20

Date: 2026-11-02. UI agent. Only `src/client/ui/**` and `tools/ui_v2_devdata.py` were edited. The new art pieces were generated into `assets/ui/panel/`. No commits, no uploads, and Experience Settings were not touched.

`stylua` (run from the repo root) is clean. `selene src/client/ui` shows only the 2 known dev-only errors (`_G` in DevImageLoader, `Content`). `rojo build` passes. Rojo was connected the whole time, and the Studio sources match the files.

## Screenshots (`docs/reports/screens/ui-fixes/`, Studio emulator "HD 1080" = true 1920×1080)
1. `01_shop_onepage_top.jpg`: the one-page Shop at rest.
   - FEATURED is lit.
   - The hero and the card row are whole, and every button is fully visible.
   - The PASSES header peeks under the bottom fade.
   - The gold scrollbar sits on a dark track.
2. `02_shop_onepage_scrolled.jpg`: the Shop scrolled to Cash.
   - The CASH tab lit up by itself while scrolling.
   - There is a soft fade at the top and the bottom fold.
3. `03_close_frame_closeup_1080p_1to1.jpg`: the close X and the frame corner at true 1080p pixels (1:1).
   - Both have the same crispness.
   - `03b_sharpness_sim.png` (a diagram, not a screenshot) compares before (dev copy), before (after upload, with the 1024 cap) and after, at 1334×750, 1920×1080 and 2560×1440.
4. `04_caseshop_cards_hover.jpg`: the Case Shop with Garage Vault hovered.
   - The odds plate is opaque and sits only over the name and unlock lines, so the case stays visible.
   - The tags and LUCKY pills are spaced apart.

## 1. Window frame vs close X (Daniil: "frame blurry, X super sharp")

**Cause.** The pixel density of the two images differed by a factor of 2.85 in the dev preview and 11 after upload:
- the frame was one 1672 px PNG. The dev copy is 627 px; after upload, Roblox caps images at 1024 px. Either way it was stretched up;
- the X was a 1254 px icon drawn at 80 units, so it was always strongly downsampled and very sharp.

**Fix.**
- **Native-resolution 9-slice.** `tools/ui_v2_devdata.py` cuts `panel_window.png` into 6 border pieces (4 corners/top-bottom halves + 2 side edges). Each piece is ≤ 1024 px, so Roblox keeps every pixel, and neighbouring pieces overlap by 1 px so there are no seams.
  - Output: `assets/ui/panel/panel_tl|tr|l|r|bl|br.png` and `src/client/ui/v2/PanelPieces.luau`.
  - The flat middle of the well (measured std dev 1.5/255) is not an image. It is a Frame in the measured well colours, so it is sharp at any size.
  - `WindowFrame` draws the pieces at native size. The bolts, studs and hazard stripe keep their pixels.
- **Close X at the frame's density.** `assets/ui/panel/win_close.png` is `icon_close` resampled to 150 px, which is the frame's source-pixels-per-unit. In the dev preview the pieces are native too, at about 1.2 MB of devdata.

**Measured: source pixels per screen pixel (frame / X).**

| Screen | Before, dev | Before, uploaded | After |
|---|---|---|---|
| 1334×750 | 0.55 / 1.57 | 0.90 / 10.0 | **1.47 / 1.47** |
| 1920×1080 | 0.38 / 1.09 | 0.62 / 6.97 | **1.02 / 1.02** |
| 2560×1440 | 0.29 / 0.82 | 0.47 / 5.23 | **0.76 / 0.77** |

- 1080p is now 1:1 for both images.
- 750p is a clean downsample.
- At 1440p both images are equally slightly soft, because 1672 px is the source limit. A sharper 1440p+ result needs a 2× frame source; that is optional.

**Other painted pairs (checked).**
- Price buttons and cards are downsampled at every size, so they are crisp next to the 1:1 frame.
- Title icons on the header are crisper than the frame at 1440p. They are separate break-out art, and this is not visible at 1080p. I left them as they are; they can get a frame-density copy like the X if Daniil wants.

**Upload list change.** Upload the 6 `panel_*` pieces and `win_close.png` (mapped as `icon_close`) instead of `panel_window.png`. See `Images.luau`.

## 2. Shop: one vertical page
- **Sections.** The page stacks Featured (hero + card row), Passes, Cash, Boosts and Style.
  - Each section after Featured has a header: tab icon, gold title and a rule.
  - The hero banner acts as Featured's header, so the whole Featured section fits the view at rest.
- **Tabs are jump links.**
  - A tap smooth-scrolls to the section (outQuart 0.45 s).
  - The tab of the section in view lights up while scrolling.
  - A wheel scroll or touch drag cancels a running jump.
  - The cash "+" opens the Shop and glides to Cash after the open animation.
- **Scroll affordance.**
  - The scrollbar is 14 units, gold, on a dark rounded track, in its own lane.
  - A bottom fade sits exactly below the last whole button, with the next header peeking under it.
  - A top fade appears once you scroll, so content never ends in a flat cut.
- **Style.** All cosmetics are disabled, so Style shows one tidy "NEW STYLES COMING SOON!" card. Once cosmetics are enabled, they appear there as one grid.

## 3. Tester bugs

| Bug | Fix |
|---|---|
| B1 Featured buttons cut | One page. The hero is 120 tall, cards 160, and the view grew to 356. Buttons cut at rest: **3 → 0** at 16:9, 4:3 and 21:9. |
| B2 Passes row 2 hidden | It is now a normal section in the scroll, and the fold shows a fade plus the next header. |
| B3 Settings < 44 pt | Every control's tap area is 52 units: toggle, slider and segment hit boxes. Segments are ≥ 54 wide (UI Scale control is 276). Rows are 54 tall, and Restore is 52 tall. |
| B4 Hero / CLAIM < 44 pt | `BuyButton`: the art is now an ImageLabel with a transparent `Hit` button of at least 52 units. Hero buttons went from 108 to 120 wide. |
| B5 "+" 36 | The painted disc is 40, with a 52×52 hit area. |
| B6 Safe area | Root cause: `IgnoreGuiInset = true` silently switches `ScreenInsets` to DeviceSafeInsets. The prop was removed, so CrashV2 uses CoreUISafeInsets only. The dim backdrops bleed 600 units past the safe area, so the Roblox top-bar strip is dimmed too. **Play check (PC):** ScreenInsets = CoreUISafeInsets, gui 1920×1022 below the 58 px inset, top bar at y 11 inside it. |
| B8 Subtitle overflow | `Util.fitLines`: one line at 20 or 16, otherwise 16 on two lines inside the space before the header bolt. Rebirth now shows "START OVER, EARN MORE / FOREVER" with no text-overflow. |
| B9 LUCKY vs tag | Tags and pills poke out 2 instead of 8, and their padding is 4 smaller. That leaves ≥ 12 units between neighbours (≥ 6 while hovered), and the hovered card draws on top. Index tab gap went from 8 to 16. Odds chip gaps went from 4 to 8. |
| B10 Odds panel | Fully opaque. It covers only the name and unlock lines, which hide while it shows, so the case model stays visible. |
| B11 Badge over name | The ShopCard badge box ends above the name line. The Boost popup Sub line moved below the big label's depth copy. |
| B12 Art cut at scroll top | Canvas top padding is 16, and the hero and "coming soon" rays were reduced so they fit. The top fade softens the top while scrolling. |
| B13 Style sub-tabs | Removed. There is one Style section and one coming-soon card. |
| B14 Decor off-screen | The fit now uses the rotated decor box. The decor spills only as far as the screen allows and otherwise tucks behind the frame. Windows on 4:3 grew from 0.72 to 0.85 fit. |
| B15 Boost close off-screen | Moved inside the gutter, with a 52 hit area. |
| B16 No exit on swap | `WindowPresence` plays the old window's exit first, then mounts the new one, without remounting the old one. Measured: Rebirth 1.03 → 0.78, then the Shop opens. |
| B17 Strip blocks reveal | `App.luau`: a compact Need-a-ride strip yields to a pending case reveal, and the strip comes back after it. The full-screen first block still has priority. Logic only; it was not reproduced in a real blocked run. |
| B18 Daily amounts | `RewardCard` uses fixed geometry: amount and label lines are identical on every tile and in every state, and the label is top-aligned. |
| B19 UI Scale and windows | Windows follow UI Scale while the screen has room. 120 % never shrinks a window any more (it did by 3 %). Measured window height at 1080p: 80 % → 753 px, 100 % → 924 px, 120 % → 925 px. At 16:9 the window already fills the height at 100 %, so 110/120 can only grow it on very large screens. |
| B20 `_UIVariants` | Deleted from StarterGui (approved by lead). The leftover `_UIStyleV2` preview was removed too. |

## 4. Audit (tester's `ui_audit.luau`, realScale 1.0417, Edit preview in the HD 1080 emulator)
- 1920×1080 and 1334×750 have the same unit layout, so the 16:9 rows cover both.
- Counts are major / minor.
- **"strict"** means my extra check: every active button, including transparent hit areas, smaller than 44 pt. The tester's audit sees only painted buttons.
- **"fold"** means issues on content that is below or above the Shop's scroll window by design. The original audit treats a long scroll page as off-screen. In the BEFORE runs, the fold items on Featured are the 3 cut buy buttons (B1).
- Letterbox artifacts of the 4:3 and 21:9 preview are removed from both sides.

| Window (16:9) | Before | Before strict | After | After strict |
|---|---|---|---|---|
| Hub | 1 / 0 | 1 | 0 / 0 | 0 |
| Case Shop | 4 / 4 | 1 | 0 / 0 | 0 |
| Shop Featured / at rest | 5 / 5 (+3 cut buttons) | 4 | 0 / 0 | 0 |
| Shop Passes / mid scroll | 4 / 8 | 1 | 0 / 2 | 0 |
| Shop Cash | 1 / 6 | 1 | (in page) | |
| Shop Boosts | 2 / 4 | 1 | (in page) | |
| Shop Style / bottom | 1 / 3 | 5 | 0 / 0 | 0 |
| x2 Boost popup | 3 / 2 | 1 | 0 / 0 | 0 |
| Daily | 1 / 0 | 1 | 0 / 0 | 0 |
| Rewards | 2 / 0 | 2 | 0 / 0 | 0 |
| Settings | 7 / 2 | **27** | 0 / 0 | 0 |
| Index | 1 / 1 | 1 | 0 / 0 | 0 |
| Rebirth | 2 / 2 | 1 | 0 / 0 | 0 |
| Need-a-ride | 2 / 2 | 1 | 0 / 0 | 0 |
| **Total** | **36 / 39** | **48** | **0 / 2** | **0** |

| Aspect | Before (major / minor / strict) | After (major / minor / strict) |
|---|---|---|
| 4:3 (windows shrink to fit) | 50 / 27 / 75 (Settings 27, Case Shop 8, Index 8, Shop 12) | 0 / 4 / 0 |
| 21:9 | 32 / 32 / 40 | 0 / 4 / 0 |

- Buttons cut at rest in the Shop: before 3 (Featured) + 1 (Style sub-tab) at every aspect; after 0.
- The only remaining minors are `outside-canvas` FX `Rays`. These are spinning sunburst tips whose rotated box reaches past the canvas edge at the far left or bottom; it is soft FX, not content.

## 5. Play run (1 of 2 budgeted)
- In real state, CrashV2 has `ScreenInsets = CoreUISafeInsets` and `IgnoreGuiInset = false`. The GuiInset is 58, the gui is 1920×1022, and the top bar is inside the safe area.
- No script errors from the UI.
- Images are blank in Play, as before, because "Allow Mesh / Image APIs" is off. This is not a new problem.

## Left / notes
- **Notched phones.** These were not emulated. Studio's "Manage devices" lists phones, but switching the emulator category did not work through the UI, and I did not add custom devices. CoreUISafeInsets already includes device safe insets, so a phone check (for example an iPhone 14 Pro emulation) is still worth doing once.
- **Real small phones in points** (667×375) clamp to MinScale 0.75 (720 → 500 units tall). The windows then fit at about 0.65. The tester's 44 pt checks assume 1334×750 pixels, so a separate pass for point-sized phones may be wanted.
- **B17** was fixed in logic but not replayed in a real blocked run.
- **Studio state.**
  - The device emulator was left on "HD 1080" (it was on "Current device").
  - The MCP disconnect opened 2 extra empty Studio start windows; close them.
  - Daniil: Ctrl+S in Studio to keep the `_UIVariants` deletion.
- **Upload list** (when uploading): 6 × `assets/ui/panel/panel_*.png` and `assets/ui/panel/win_close.png` (as `icon_close`). `panel_window.png` is no longer used.

## Files
- `v2/components/WindowFrame.luau` (9-slice, fit, decor, subtitle, bleed)
- `v2/PanelPieces.luau` (generated)
- `v2/screens/ShopV2.luau` (one page)
- `v2/components/{BuyButton,Tabs,Controls,StatPill,CaseCard,ShopCard,RewardCard}.luau`
- `v2/screens/{SettingsV2,BoostPopup,IndexV2}.luau`
- `v2/{AppV2,Clock,Tokens,Util,Images,Preview}.luau`
- `ui/App.luau`
- `tools/ui_v2_devdata.py`
- `assets/ui/panel/*` (generated)
