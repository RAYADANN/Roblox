# UI Style V2: main HUD + Case Shop (style approval)

Date: 2026-11-01. UI agent. Replaces the rejected `_UIVariants` attempt (few details, misaligned text, no WOW).
Master style: Steal A Pet And Ride It! Pro references: `ui_ref_stud_store`, `ui_ref_halloween_shop`, `ui_ref_beach_shop_settings`. Art: the approved style-B "Roblox studs" PNGs in `assets/icons` and `assets/ui`.

**Daniil: press Ctrl+S in Studio.** The `ui/init.luau` flag patch was applied in Studio by hand (Rojo was disconnected, see Known issues). Nothing else from this task lives only in the place.

## Screenshots (`docs/reports/screens/ui-style-v2/`)
- `01_hud.jpg`: main HUD over the lobby (edit viewport is about 1073×641, so it is a downscaled 1080p view; the layout is identical because everything is in 720-height units).
- `02_case_shop.jpg`: Case Shop open.
- `03_hover_closeup.jpg`: close-up of the Legendary card in hover (spring up, tilt, faster spin, brighter rays), Mythic red "can't afford" state, and the wide Exclusive card.
- `04_check_tablet_4x3.jpg`: 4:3 tablet check with the shop open (the window shrinks to fit; the close button stays on screen). The black is the preview letterbox, not the game.

## What was built
**HUD**
- Left menu: 2-column grid (Shop, Cases, Garage, Index, Rebirth, Daily, Rewards, Weekly, Settings).
  - Each button is a dark glossy stud plate. The painted icon breaks out of the plate, with an outlined LuckiestGuy label and red count badges (orange "NEW" on Weekly).
  - Idle: a gentle bob, phase-shifted per button.
  - Hover: spring up, -7° tilt, gold rim. Press: squash to 0.9 with a bounce back.
- Top-centre currency bar:
  - Cash: big pill, green gradient number, painted money icon breaking out, green "+" button.
  - Bones and best Depth: smaller pills with cream and blue gradient numbers.
  - The bar renders above open windows, so cash stays visible while shopping.
- x2 Cash offer (right, thumb zone): the painted green stud button, with the x2 money-bag icon breaking out, rotating sunburst behind it, and a "49" Robux price chip hanging below.
  - It is the only element with an idle pulse and a shine sweep (every 3.2 s).

**Case Shop window**
- Frame: the painted steel stud frame (`panel_window`, hazard stripe).
- Title (top-left, breaking out of the corner): big case icon bobbing in front of a rotating gold sunburst and glow. Tilted "CASES" in LuckiestGuy (gold gradient, thick ink outline and depth), with "OPEN A CASE, WIN A RIDE!" beside it.
- Close: the painted red X breaking out of the top-right corner.
- Decor spills out under the frame (money stack bottom-left, bone bottom-right), plus twinkling sparkles around the edges.
- 7 cards (4 + 3). Golden Trophy (Exclusive, Robux) is a double-width featured card with a short blurb.
- Each card has:
  - the rarity sunburst/studs art and a 4 px ink frame with an inner bevel in the rarity colour;
  - a darker bottom gradient so names always read;
  - a slowly rotating white ray burst and glow behind the case;
  - the **live 3D case model** from `Workspace._CaseLineup` in a ViewportFrame, slowly spinning and bobbing, breaking out above the card's top edge;
  - a rarity tag breaking out of the top-left corner;
  - the outlined name;
  - the painted stud buy button overlapping the bottom edge, with a money or Robux coin icon and the price.
- Sparkles on Legendary and above.
- Button colours: green = affordable, red = not enough cash (mock cash $48,250, so Mythic is red), yellow = Robux.
- Motion:
  - window opens with a bouncy spring (0.55 → 1, overshoot) while the dim fades in;
  - cards pop in staggered by 45 ms;
  - clicking the dim or the X closes the window.
- Text alignment:
  - fixed TextSize from a 5-step scale (54/34/24/20/16), never TextScaled;
  - every label is centred in its own box;
  - icon + price pairs are centred as one group using exact `TextService:GetTextSize`;
  - LuckiestGuy for titles, numbers and buttons; FredokaOne for the blurb and subtitle (2 built-in fonts only).

## Files (all new code in `src/client/ui/v2/`, self-contained)
| File | Purpose |
|---|---|
| `Tokens.luau` | Theme tokens: fonts, 5 text sizes, spacing, ink, colours, text gradients, **rarity colours** (main/light/dark + card art), motion constants |
| `Images.luau` | **The one mapping table name → asset id** (all empty now) + `props(name)` / `preload()` |
| `DevImageLoader.luau` | DEV ONLY: base64 pixel module → EditableImage (cached in `_G`) |
| `devdata/*.luau` | DEV ONLY, **gitignored**: 29 generated pixel modules (icons 160², cards 192², panel 627×353, buttons 434×145, fx) |
| `AppV2.luau` | Root: measures the screen, 720-unit UIScale (min 0.75 → 64-unit buttons ≥ 48 pt), shared clock, mock data, shop state |
| `Preview.luau` | `mount(parent, {shopOpen, forceHover, aspect})` → `{update, unmount}` |
| `Clock.luau`, `useSpring.luau`, `Util.luau` | Shared clock context, Flipper spring hook, merge/commas |
| `components/` | `StrokeText`, `Img`, `Badge`, `MenuButton`, `StatPill`, `BuyButton`, `CaseCard`, `CaseModelView` |
| `screens/` | `HudV2`, `TopBarV2`, `CaseShopV2` |

Other changes:
- `src/client/ui/init.luau`: when the `ReplicatedStorage` attribute `UIStyleV2 = true`, it mounts V2 instead of the prototype App. **The flag is off**, so other agents' play tests are unchanged.
- `.gitignore`: added `src/client/ui/v2/devdata/`.
- `assets/ui/fx_glow.png`, `fx_rays.png`, `fx_sparkle.png`: procedural FX sprites, which need upload too.

## How images are loaded now (no upload)
1. In the container, Python/PIL downsizes each PNG (premultiplied-alpha resize) and writes it as a Luau module with base64 RGBA (`devdata/<name>.luau`).
2. Rojo syncs the modules into `ReplicatedStorage.UI.v2.devdata`.
3. `DevImageLoader` decodes each one into an `EditableImage` (`AssetService:CreateEditableImage` + `WritePixelsBuffer`). Components get `ImageContent = Content.fromObject(ei)`.
   - Decoding all 29 images takes about 0.6–1 s.
4. Edit-mode preview from the command bar or MCP:
   ```lua
   local c = game.ReplicatedStorage.UI.v2:Clone(); c.Parent = Instance.new("Folder")
   _G.h = require(c.Preview).mount(game.StarterGui, { shopOpen = true })  -- StarterGui renders in the edit viewport
   _G.h.update({ shopOpen = false }) ; _G.h.unmount()  -- ALWAYS unmount before saving / Play
   ```
5. Play mode: set `ReplicatedStorage` attribute `UIStyleV2 = true`.
   - **It also needs Experience Settings → Security → "Allow Mesh / Image APIs" = ON.** Without it, layout and animation work but every image is blank (console: "EditableImage is not accessible"). I did not change this security setting.

## Final asset upload (what Daniil does)
1. Asset Manager → Bulk Import these 29 PNGs:
   - `assets/icons/`: the 15 icons used;
   - `assets/ui/`: `card_*` ×7, `panel_window`, `btn_green`, `btn_red`, `btn_yellow`, `fx_glow`, `fx_rays`, `fx_sparkle`.
2. Copy each id into `src/client/ui/v2/Images.luau` → `Images.AssetIds` as `"rbxassetid://…"`. Nothing else changes.
3. After all ids are filled, delete `DevImageLoader.luau` and `devdata/`, and drop the dev branch in `Images.props`.
4. With real ids, the "Allow Mesh / Image APIs" setting is no longer needed, and images render at full resolution (now 160–627 px dev copies).

## Checks
- Edit preview at about 1073×641 (16:9-ish, scale 0.89): HUD and shop OK.
- 4:3 (2048×1536 aspect): shop fits and the close button is on screen.
- Fit rule: the window scales to `min(1, (W−70)/1000, (H−150)/600)` units, so 2560×1080 and 1334×750 are covered by the same rule (21:9 just adds side space). I did not capture these.
- One Play run with the flag on: V2 mounted in PlayerGui, no script errors from V2; images blank only because of the security setting above. The flag was reset to off after the run.
- Touch: menu buttons are 88×100 units (plate 64), buy buttons are ≥ 56 units tall, close is 84; all ≥ 48 pt at minimum scale.

## Compared with the references
- **Taken:**
  - SAP layout: left grid with labels and badges, green x2 offer on the right, outlined chunky numbers;
  - Stud Store / Halloween Shop: painted art, items breaking out of frames, decor spilling outside the window, thick tilted title with an icon breaking out of the corner, coloured rarity cards with sunburst, green stud price buttons, bouncy open.
- **Ours:**
  - live spinning 3D cases instead of flat renders;
  - steel stud-and-hazard frame (garage/junkyard theme);
  - stud buttons.
- **Weaker than the refs:**
  - the frame art is a stretched dev copy (627 px), so rivets are slightly soft;
  - no particles yet;
  - ViewportFrame lighting is flatter than painted renders.

## Self-critique (3 weakest points)
1. **Models clipped / hidden rays.** Fixed: camera now fits the bounding sphere, models are smaller, and they break out of the card top. Also fixed row-2 models covering row-1 prices (z-order).
2. **Title area crowding.** The subtitle was hidden under the break-out cases; it now sits beside "CASES". The title icon still touches the currency bar at 16:9 (small overlap, intended "spill").
3. **"x2 CASH" label repeats the "x2" on the icon.** Left as is (SAP does the same); change it to "CASH BOOST" if Daniil prefers.

## Known issues
- **Rojo disconnected** in this Studio window after the MCP reconnect. "Connect" did nothing, even with the "serving at localhost:34872" prompt showing. My later edits were applied in Studio by hand, identical to the repo. Daniil: reconnect Rojo (or restart `rojo serve`) and Ctrl+S.
- MCP `screen_capture` sometimes shows the Mythic button green. It is red in the real Studio viewport. This is a capture-path quirk with EditableImages, not the UI.
- Studio was minimized at the start, so `screen_capture` hung. I restored it via computer use (granted: Roblox Studio + taskbar click).
- Mock data only (cash 48,250; bones 1,337; depth 1,240 m; Golden Trophy 199 R$; badges). Wiring to `ClientStore` and actions comes after style approval.
- Hover/press need a mouse in Play to see live. The close-up uses `forceHover`.

## Questions for Daniil
1. Approve this style (HUD + Case Shop) as the base for all windows?
2. Golden Trophy Robux price (mock 199) and blurb text?
3. Unaffordable price button: red (as now) or green with a red price/lock?
4. Turn on "Allow Mesh / Image APIs" so V2 can be seen in Play before the bulk import? Or do the bulk import first?
5. Keep Bones and Depth in the top bar, or show only Cash there and move Depth to the run HUD?

## Lessons
See `docs/lessons-inbox.md` (3 lines).

## Polish pass (01.11, UI agent)

Daniil's verdict on V2: "the style is interesting, but elements are placed crookedly, everything is done too sloppily". The art, colours, fonts, motion and break-out items stay as approved. This pass only fixes precision.

### Screenshots (`docs/reports/screens/ui-style-v2-polish/`)
The edit viewport is about 1073×641, a downscaled 1080p view. The layout is identical at 1080p because everything is in 720-height units.
- `01_hud.jpg`: HUD over the lobby.
- `02_case_shop.jpg`: Case Shop open. The HUD side clusters have slid out.
- `03_cards_closeup.jpg`: cards at 1.3× zoom. Legendary is in the hover state.

### Layout system (no more magic numbers)
**`Tokens.luau`**
- Spacing scale `Space` (4/8/16/24/32/48).
- `Stroke` weights.
- `TextRole`: size, stroke and depth per text kind (windowTitle, stat, menuLabel, cardName, featureName, price, tag, subtitle, blurb, offer). Every label of one kind is now identical.
- Layout blocks `Hud`, `TopBar`, `Offer`, `Window`, `Card`.
- `Art`: insets measured with PIL on the full-size PNGs.
  - `panel_window` content well: 117/206/1557/835 px.
  - Header centre line y=112, bolts at x=185 and x=940.
  - Button faces: studs 6%, body 15%, face 28–81%, bottom 94.5% of the height.
- `Light3D` presets for the ViewportFrames.

**New components**
- `components/Icon.luau` + generated `IconMetrics.luau`: optical icon sizing.
  - Each icon is centred on its painted content, not on the PNG canvas.
  - Each icon is scaled to the same painted area (`size × 0.78/√coverage`, capped at the box).
  - This fixes the "Shop small, Cases big" problem everywhere: menu, pills, offer, buttons, decor.
- `StrokeText` takes `role`. It lifts the fill by half the depth, so the text block is optically centred (numbers sit in the middle of pills).
- `Util.textWidth` / `Util.fitSize`: TextService measuring for every width and every auto-fit title.

### HUD
- **Left menu:** a 2×4 grid of identical 88×96 cells.
  - Same 64 plate, same 76 optical icon box, labels centred on the plate's bottom edge (one baseline).
  - Badges are centred on the plate's top-right corner in every cell.
  - Settings left the orphan last row: it is now a compact plate in the top-right corner, on the top bar's centre line.
- **Top bar:** one `StatPill` component.
  - Same 48 height for all pills; numbers use the `stat` role (34).
  - The 64 optical icon is centred vertically and overlaps each pill's left end by exactly 24.
  - Pill width = measured number + paddings.
  - Gaps are 24 (they clear the next icon). The whole group is centred.
- **x2 Cash offer:**
  - The icon is centred on the button face and breaks out the same way as the pill icons.
  - The text sits on the measured face.
  - The Robux chip is centred under the button and overlaps its body by exactly 10, with no tilt.
  - The menu grid and the offer share one top line.
- **Window open:** the menu, Settings and the offer slide out with a spring (`Motion.hudFreq/hudDamp`). The window never covers or sits under HUD buttons. The top bar (cash) stays visible.

### Case Shop
- **Frame:** the window uses the art's own aspect (1672×941 × 0.655 = 1095×616). It is no longer stretched, so studs and bolts stay round.
- **Title badge:** the case icon and its sunburst sit on the header's left bolt, attached to the title.
  - The icon top breaks out by 12, the same as the close X.
  - "CASES" (tilted only −2°) and the subtitle sit on the header plate's centre line.
  - The subtitle is measured and stops before the right header bolt. It no longer sits on the bolts.
- **Close X:** the top-right corner, breaking out by 12 up and right. Its hit area matches the icon.
- **Grid:** computed from the measured content well.
  - Equal side margins; 16 between cards.
  - Row gap = button overhang + model break-out + 8, so nothing touches.
  - Cards no longer touch the bolts, the edges or the header.
- **3D models (`CaseModelView`):**
  - The camera is fitted from the real extents of the visible parts (footprint radius and projected height over a full turn), so every case has the same visual size.
  - Every case's lowest point sits on the same floor line. Every case breaks out of the card top by the same 18.
  - Narrow 12° lens, so there is no top clipping.
  - The light turns with the camera, so cases are always front-lit.
  - Crystal Core and Dragon Egg use the `bright` lighting preset.
- **Cards:**
  - The rarity tag is in a fixed top-left corner.
  - The name sits on a fixed baseline (above the button studs) with a dark backing band.
  - The model box ends at the name's centre line.
  - Every buy button uses the same 168 width. Its face centre is 6 above the card bottom, so the overhang is identical. Icon + price are centred as one measured group on the face, not on the studs.
- **Golden Trophy (wide card):**
  - The model is in the left half.
  - The text column is in the right half, with padding.
  - The title auto-fits (h1 on 2 lines here, gold).
  - The blurb wraps evenly on 2 lines.
  - The button is centred on the text column.
- **Decor:** the money stack and the bone mirror each other on the bottom corners (same size, ±14°, behind the frame). The HUD is hidden while the window is open, so decor can never cover a button.
- **Fit rule:** `min(1, (W − 2·(16 + decor overhang))/1095, (H − 88 − 12)/616)`. The window top is fixed below the top bar.

### Robux icon
- `assets/icons/icon_robux.png` (Daniil's) replaces `icon_robux_coin` everywhere: the x2 Cash chip and the Golden Trophy button.
- `icon_robux_coin` was removed from `Images.AssetIds`, so it does not need an upload.

### Dev pipeline
- `tools/ui_v2_devdata.py` (new, run from the repo root) regenerates `devdata/*.luau` and `IconMetrics.luau`.
- New "rle" devdata format (quantized palette + run-length). `icon_robux` is 10 KB instead of 136 KB. `DevImageLoader` reads both formats.
- After uploading assets, `IconMetrics` stays valid: it describes the source PNGs.

### Checks
- 16:9 (1920×1080 and 1334×750 have the same aspect, so the unit layout is identical): HUD and shop OK. No overlaps; nothing off-screen.
- 21:9 (2560×1080 letterbox): shop and top bar fit.
- 4:3: HUD fits; the top bar and Settings do not touch.
- All text is measured. No clipping: names, prices, title, subtitle and blurb.

### Still open
- **Rojo is still disconnected.** Every edit was applied in Studio by hand, identical to the repo (each module's source length was checked against the file). **Daniil: Ctrl+S**, or reconnect Rojo.
- The edit viewport is about 1073×641, so true 1920×1080 pixels were not captured.

## Tweaks (01.11, UI agent)

Daniil's 4 point fixes. Nothing else changed: button art, colours, fonts and sizes are the same.

### Screenshots (`docs/reports/screens/ui-style-v2-tweaks/`)
- `01_case_shop.jpg`: Case Shop open (edit viewport, about 1073×641).
- `02_hud_topbar_closeup.jpg`: the real `TopBarV2` at 1.15× over the lobby.

### Root cause: text sat high
LuckiestGuy caps and digits sit high in their line box. I measured this on zoomed captures (2.6× UIScale) at sizes 24, 34 and 54. The glyph centre is **0.155 × TextSize** above the label centre at every size. So "centred" labels were 4–8 units too high.
- New token `Tokens.FontMetrics.title.capCenter = 0.155`.
- New `StrokeText` prop `optical = true`: it puts the fill glyphs exactly on the box centre (the depth copy hangs below as a drop shadow).
- It is used only where Daniil asked: price buttons, top-bar numbers and the "CASES" title.

### Changes
1. **Price buttons.**
   - Cash prices have no money icon now (`CaseCard`: `icon = nil` unless Robux). The price is centred on the button alone.
   - The text is `optical`, centred on the measured flat face (`Art.button` 0.28–0.81, between the top rim highlight and the dark lip).
   - Golden Trophy keeps the Robux icon + text, with the same vertical centring.
   - Measured on the 2.6× zoom (fill glyphs vs the face; rows with commas excluded):
     - `$10,000`: 18 px above, 24 px below. That is 0.9 units high, which the 2-unit depth below balances.
     - Horizontal: the text centre is 1 px from the body centre.
2. **Close X.**
   - Its centre is now on the frame's top-right bevel. The new token `Art.panel.close = (1620, 100)` art px is measured from the PNG (plate top y=85, right edge x=1653).
   - It overlaps the corner (the lower half is on the frame) instead of floating above it. It moved down 37 units.
   - `Window.breakOut` was removed (no longer used).
3. **"CASES" title + chest icon.**
   - The icon, sunburst and glow are centred on the header plate's centre line (`header.cy`). They moved down 29 units.
   - The "CASES" fill glyphs are now on the same line (`optical`); they moved down about 8 units. The subtitle was not changed and still sits on that line.
4. **Top bar pills.**
   - The numbers are `optical`.
   - Measured at 1.6×: `1,337` fill is 0.5 units from the pill centre (1 px), and `1,240m` is 0.46 units off.
   - Before the fix they were about 5.5 units high.

### Files
`Tokens.luau`, `components/StrokeText.luau`, `components/BuyButton.luau`, `components/StatPill.luau`, `components/CaseCard.luau`, `screens/CaseShopV2.luau`.

### Workflow
- Rojo is still disconnected. Every edit was applied in Studio by hand, identical to the repo (all 6 modules' source lengths match the files).
- The temporary previews (`_UIStyleV2`, `_UIZoom`) were removed from StarterGui. `_UIVariants` (the old rejected attempt, not mine) is still there.
- **Daniil: Ctrl+S in Studio**, or reconnect Rojo.
