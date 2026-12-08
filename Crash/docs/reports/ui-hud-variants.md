# UI: main HUD + Case Shop, 3 style variants (stage 1, approve STYLE only)

Date: 2026-10-31. Master reference: SAP "Steal A Pet And Ride It!" (docs/references.md, SAP_key_frames bottom-right = full HUD, Trail Shop window).
Studio: `c26232af-81e9-4755-b607-6c09511e251d`. Only `StarterGui._UIVariants` was created; Workspace, src and gameplay were not touched.

## Where it lives
- `StarterGui._UIVariants` holds static ScreenGuis, **all Enabled = false** (they would show up in Play otherwise). To view one, set Enabled = true:
  - `A_SAPClassic` (1920×1080)
  - `B_GarageWorkshop` (1920×1080)
  - `C_RacingBright` (1920×1080)
  - `B_GarageWorkshop_Phone1334` (the same B laid out at 1334×750)
- Each gui has a `Canvas` frame at the target resolution in pixels, scaled to the viewport with a UIScale. The layout uses 720-high units (`px = n × max(H/720, 0.75)`), the same rule as `Theme.luau`. The three dark circles top-left are a mock of the Roblox topbar, so you can see the safe area.
- Case cards render the real 3D models from `Workspace._CaseLineup` (clones inside ViewportFrames).
- Prices are mock values. Golden Trophy is shown at R$ 199.
- **Ctrl+S is needed** to keep these guis in the place. The builder script ran from the command context only and is not in the repo. That's fine for a style mock; the chosen style will be rebuilt properly in React from theme tokens.

## Screenshots (`docs/reports/screens/ui-hud-variants/`)
- `A_sap_classic_1080.png`
- `B_garage_workshop_1080.png`
- `C_racing_bright_1080.png`
- `B_garage_workshop_phone1334x750.png`

The Studio viewport is about 1070 px wide, so the shots are downscaled previews of the 1080p canvas.

## What is the same in all three (from SAP)
- **Layout:**
  - quest/tutorial panel top-center (tag "TUTORIAL 2/9", 3D icon, title, yellow hint, progress bar);
  - multiplier tag under it ("x2 CASH 4:59");
  - stat stack bottom-left (cash big + bones + best depth);
  - 2-column button grid on the left (Shop, Cases•2, Garage, Rebirth, Daily•1) with labels and red badges;
  - right column (Rewards•3, Weekly•NEW, Settings);
  - green "x2 Cash ONLY 49 R$" offer;
  - power bar with red/yellow/green zones and a needle, plus a big red LAUNCH button;
  - one run callout ("COMBO x3 / CRIT! / +$72") top-right.
- **Fonts (2):**
  - LuckiestGuy for numbers, titles and buttons;
  - FredokaOne for labels and hints.
  - Both are built-in Roblox fonts.
- **Number/label style** = the approved mutation-tag style: vertical gradient, dark outline and a dark "depth" copy offset down. Cash is green, bones cream, depth blue, multiplier gold, CRIT red.
- **Case Shop window:**
  - header with icon and "CASES", red X close;
  - 7 cards, 4 + 3, tinted by rarity: grey, lime, blue, purple, gold, crimson, emerald for Robux;
  - green price buttons, gold button for Robux;
  - the HUD is dimmed by 72% behind the window.

## How they differ
| | A, SAP Classic | B, Garage Workshop | C, Racing Bright |
|---|---|---|---|
| Idea | Closest to SAP: free-floating glossy icons, dark translucent plates | Bible "Living thematic": everything is a bolted steel or brick part of a garage | Bright "candy" racing look: white panels, chrome rings, checkered flags |
| Buttons | Bare 3D icons + outlined label below | Coloured chunky bricks (thickness layer, 2 bolts) + steel label plate | Chrome ring + coloured disc + icon (round "gauges") |
| Stats | Icon + outlined number on the 3D world (like SAP) | Cash on a cream licence plate; bones/depth on steel plates with bolts | Dark translucent pill chips, icon overlapping the left end |
| Quest panel | Dark translucent, blue tag | Steel plate, hazard stripe on the left, yellow stencil tag, 4 bolts | White panel, checkered strip, navy text |
| LAUNCH | Big red rectangular button bottom-center under the power bar | **Round red button in a tyre** bottom-right (thumb zone); power bar in a hazard frame bottom-center | **Speedometer gauge** bottom-right: arc of zone segments + needle, red button in the hub |
| Window | Dark navy body, purple header (SAP Trail Shop) | Steel plate with bolts, hazard header, steel "CASES" nameplate | White body, blue header with checkered flag |
| Strength | Proven, fastest to read, least visual noise | Most "ours": instantly a car/garage game, very chunky for 9–15 | Freshest and lightest; the gauge makes LAUNCH timing self-explanatory |
| Risk | Generic, looks like any SAP-style sim | Heaviest visually; the steel can look grey on dark scenes | White panels are less "Roblox sim", more mobile casual |

My pick: **B**. The phone shot is B. An A+B hybrid is also possible: A's free-floating icons on the HUD plus B's bricks, plates and tyre on windows and LAUNCH.

## Phone check (1334×750, B)
- u = 1.04.
- Smallest text 16 units = 16.7 px. Grid and column buttons 80 units = 83 px, LAUNCH 108 units, all above 44 pt.
- Nothing goes under the Roblox topbar; the quest panel starts to the right of it. Nothing is clipped.
- Width per height is about 1280 units at 16:9.
- Not checked: 2532×1170 notch, 4:3 tablet, 21:9. These must be done before acceptance of the real build.

## Theme tokens (proposal for `theme.luau`, chosen variant only)
- Common:
  - Outline `#1C1628`.
  - Fonts: LuckiestGuy (display), FredokaOne (body).
  - Text scale 56/36/28/22/18, plus 16 for small labels.
  - Spacing 8/16/24/32/48.
  - Outline thickness: 3–4 on panels, 2.5 on small parts.
  - Button "thickness" 6–8 units, bottom colour = face darkened 50%.
- Currencies:
  - cash gradient `#D2FF82→#28C83C`, stroke `#0A3C14`;
  - bones `#FFFFFF→#E8D6B0`, stroke `#50341C`;
  - depth `#AAF0FF→#2896FF`, stroke `#0A285A`;
  - multiplier/gold `#FFF8BE→#FFAA14`, stroke `#5C2E00`;
  - CRIT `#FF9678→#E61428`, stroke `#46000C`.
- Rarity (cards): Common `#AAAAB2`, Uncommon `#78DC3C`, Rare `#3C8CF5`, Epic `#A550EB`, Legendary `#FFBE28`, Mythic `#E6323C`, Robux `#28D278`.
- Buttons: primary/buy green `#96F55F→#28AA32`; main action red `#FF735F→#DC1E28`; Robux gold `#FFF078→#F0A014`; badge `#FF6464→#DC1E28`.
- Per-style panels:
  - A: `#0C0E1A` at 30% transparency;
  - B: steel `#68728A→#383E4E`, hazard `#FFE146→#F0AA0A` with `#1E1C24` stripes, licence plate `#FFFAE4→#E8D6AA`;
  - C: white `#FFFFFF→#DEE6F5`, navy text `#1E285A`, header blue `#64BEFF→#1E6EEB`.

## Icons (bible 2.4)
- **No image generator is available here.** `generate_texture` only re-textures meshes, and `upload_image` needs an HTTP URL. So the mock icons are vector placeholders built from GUI shapes in one style: gradient fill, one shared dark outline, white gloss highlight.
- Set: cash, bone, depth, shop, cases, garage, rebirth, daily, rewards, weekly (★ glyph), settings, car, robux.
- They show the layout and colour coding only. They are not final art.
- Proposed style to fix in the GDD: **glossy 3D cartoon render, 3/4 front view, chunky soft-bevel shapes, saturated colours, thick dark-purple outline (#1C1628, ~6% of size), top-left key light with a white specular highlight, transparent background, no text, readable at 32 px.** This matches the SAP icons.
- Prompt template: `"Roblox game UI icon of {OBJECT}, glossy 3D cartoon render, chunky rounded shapes with soft bevel, {MAIN COLOR} with lighter top and deeper bottom gradient, thick dark purple outline, bright top-left light with white glossy highlight, 3/4 front view, centered, isolated on transparent background, no text, no shadow on ground, consistent with a set of mobile game icons"`.
- Objects:
  - cash = stack of green banknotes;
  - bone = cartoon bone;
  - depth = blue double down-chevron;
  - shop = orange shopping bag;
  - cases = wooden crate with a purple crystal;
  - garage = red-roof garage with a shutter door;
  - rebirth = magenta circular arrow with a gold gem;
  - daily = calendar with a red top;
  - rewards = red gift with a gold bow;
  - weekly = gold star;
  - settings = silver gear;
  - x2 = cash stack with a "x2" badge.
- Generation needs an external image tool (or Daniil's library in `assets/icons`), then upload through Studio.

## Questions for Daniil
1. Which style: A, B, C, or A+B hybrid (A's free-floating HUD icons + B's bricks, plates and tyre on windows and LAUNCH)?
2. LAUNCH placement: bottom-center (A, like SAP) or bottom-right thumb zone (B tyre / C gauge)?
3. Second stat in the stack: keep both bones and best depth, or only one?
4. Approve the icon style and prompt above? And where should icons come from: an external generator or your `assets/icons` library?
5. Keep a top-right leaderboard like SAP (People / Money / Depth)? It is not in the mock.
