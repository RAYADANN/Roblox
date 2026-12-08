# Builder: lobby restyle in the SAP look, stage 1 (style samples)

Date: 2026-10-31. Stage 1 only: samples for Daniil to choose from. Nothing in `Workspace.Map` was changed. The real `Garage_1`, its Slots, `Hub.CaseShop`, the lanes and CliffEdge are untouched.

Note: `docs/references.md` has no section called "MASTER STYLE: Steal A Pet And Ride It!" or "Our adaptation" yet. I worked from the existing "Lobby" and "Adaptation to Crash" sections and from these images: SAP_key_frames.jpg, SAP_walkthrough.jpg and lobby_user_ref.png.

## Where it is
Everything is in **`Workspace._GarageStyleVariants`**, a temporary folder outside the contract.
- It sits away from the map, at around (1000, 600, 0).
- Delete it after Daniil chooses.

| Model | What it is |
|---|---|
| `A_RedBarnGarage` (front at x 955, z −30) | **Variant A.** A red barn-garage. The front face is the real one: 56 wide, 24 high, with a 28 × 16 door. It has: white trim (corner posts, eave band, door frame); vertical boards; white X-braces; windows with mullions and flower boxes; a white roll-up door with a glass strip; a pitched slate roof with white fascia; a hayloft door in the gable; a cupola with a weathervane; two lanterns (PointLight); a stone base; tyres, crates and a drum. |
| `B_RetroAutoShop` (front at x 1045, z −30) | **Variant B.** A retro auto workshop. It has: cream brick walls with courses; brown brick corner pillars with globe lamps; a parapet; **3D chunky outlined letters "GARAGE"** on the roof (yellow with a dark-brown outline); a yellow roll-up door in a black-and-yellow hazard frame; teal-and-white striped awnings over the windows; a wrench sign; a tyre stack with red/white hubs; drums and a toolbox. |
| `CaseShop_SAPStall` (x 1130, z −20 … −50) | **CaseShop as an SAP awning stall.** It has: a stone platform 50 × 30; a wooden counter and posts; a red-and-white striped awning with a scalloped edge; **3D letters "CASES"** (red with a white outline) on a yellow board; 6 pedestals with coloured pads per tier (Common grey, Rare blue, Epic purple, Legendary gold, Mythic red, Robux green). The pedestals use the same x spacing (7) and top heights (+3.2 … +5.7) as the real `Pedestal_<Tier>`. It also has a seller (a clone of ShopSeller on a SellerRiser), post lanterns, a barrel and crates. |
| `GroundSample` | Lime stud grass in 10 × 10 tiles with a soft checker and a slight random shift in tone. It has a brown dirt band underneath. `PathSample` is a beige slab path with a darker edge, running into a cross path and door aprons. `Chevrons` are white arrows pointing **−Z**, toward the launch lanes in the real hub. |
| `PicketFences` | A white picket fence: posts with caps, two rails and pickets. |
| `DecorSample` | Black lamp posts with lights along the path. Grass tufts, flowers and stones are placed in clusters of 3. There are blocky trees behind the buildings for the silhouette. |

## Global changes (affect the whole game, can be rolled back)
- **Lighting moved from "golden hour" to bright SAP daylight:**
  - ClockTime 13.6, Brightness 3.2;
  - Ambient (128,128,140), OutdoorAmbient (176,176,186);
  - Atmosphere is light blue (Density 0.22, Haze 0.6, Glare 0);
  - GoldenHourCC: Saturation 0.2, Contrast 0.1, neutral tint;
  - Bloom 0.4.
- **Added `Terrain.Clouds`** (Cover 0.55, Density 0.75, white), for puffy clouds.
- The previous values are stored as attributes on `_GarageStyleVariants._LightingBackup_GoldenHour`. Old values were: ClockTime 16.3, Brightness 2.8, Ambient (70,62,78), OutdoorAmbient (165,152,150), Atmosphere warm Density 0.28 Haze 1, CC Saturation 0.12, Bloom 0.6.
- If this is rejected, I'll restore those values and delete the Clouds.

## Screenshots (`docs/reports/screens/builder-lobby-sap/`)
- `sap_stage1_overview.png` — the whole sample: A, B, the stall, paths, fence.
- `sap_stage1_garages_AB.png` — A (left) and B (right) close up, from the path.
- `sap_stage1_caseshop.png` — the CASES stall. In this shot the seller is hidden behind the counter. That was fixed afterwards: it now stands on a SellerRiser.

## Questions for Daniil
1. **Garage A (red barn) or B (retro auto shop with 3D "GARAGE" letters)?** Or a mix, for example A's barn body with 3D letters on the roof?
2. With 8 garages: one style in 8 colours (barn walls red / blue / green / …), or alternate between two styles?
3. A 3D "GARAGE" sign on every garage, or none (only the player's name on SignAnchor)? Every garage having one may be too much.
4. The CASES stall: are red-and-white stripes and red letters OK, or should it be another colour (for example blue-and-white like SAP's TALISMANS)?
5. Grass: is the current tone right (bright green, soft checker)? Should the floor be denser with tufts and stones, as in lobby_user_ref?
6. Is the bright daylight approved for the whole game? This replaces the golden hour that was approved earlier.

**Remember: press Ctrl+S in Studio** (or File → Save) to save the place.
