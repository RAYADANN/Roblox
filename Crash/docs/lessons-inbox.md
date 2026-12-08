# Lessons inbox (studio-lessons)

- [ui] Images for a local Studio preview without upload: generate base64 RGBA Luau modules from the PNGs (gitignored, synced by Rojo) and build EditableImages; never send pixel data through tool arguments. In Play it also needs Experience Settings → Security → "Allow Mesh / Image APIs". — UI style V2, 01.11
- [ui] A minimized Studio window makes MCP screen_capture hang; restore the window first. GUIs in CoreGui do not render in the edit viewport; preview in StarterGui and always unmount before saving or Play. — UI style V2, 01.11
- [ui] Items breaking out of cards in a multi-row grid: give the upper row the higher ZIndex, or the lower row's break-out art covers the upper row's price buttons. — UI style V2, 01.11
- [ui] Measure art insets (content well, header line, button face) on the full-size PNG with PIL and store them in Tokens.Art; lay content out from those numbers, and size windows at the art's own aspect instead of stretching it. — UI V2 polish, 01.11
- [ui] Icons from one painted set still differ in visual weight: centre each on its painted bbox and scale to equal painted area (IconMetrics + Icon component), never to the PNG canvas. — UI V2 polish, 01.11
- [ui] ViewportFrame cases: fit the camera from the visible parts' corners (turning radius + projected height), anchor every model to one floor line, use a narrow FOV (~12°) so near corners don't clip, and turn the light with the camera. — UI V2 polish, 01.11
- [ui] A window that would overlap the side HUD: slide the side clusters out while it is open (keep the currency bar) instead of shrinking the window. — UI V2 polish, 01.11
- [ui] execute_luau in the Client datamodel gets its own module instances: `require(ClientStore)` there returns an empty copy, not the game's store. Test real state by reading the rendered UI text (or via a dev BindableFunction), not by requiring the store. — UI core v3, 01.11
- [ui] Text groups measured with TextService (`"UNLOCKS " .. zone`): trailing spaces are not measured; put an explicit token gap between the parts instead of a space. — UI core v3, 01.11
- [ui] After device_commit_files, verify the device file (grep a new line) before testing in Studio: one commit silently wrote the previous version. — UI core v3, 01.11
- [ui] Run stylua only from the repo root (or with --config-path): run on a subfolder it misses stylua.toml, switches files to tabs, and later space-indented replace scripts silently match nothing — why: half of a batch of edits was lost unnoticed (01.11 UI motion).
- [ui] Every scripted text replacement must assert that the old text exists — why: silent no-op edits looked applied until a screenshot showed old geometry.
- [ui] To prove motion with still captures, freeze the animation clock at t (Motion.freezeAt) and capture several frames — why: MCP screen_capture is too slow to catch a 0.3 s animation.
- [ui] A UIScale pop must sit on a centre-anchored frame — why: top-left anchored panels "grow from the corner", which looks broken.
