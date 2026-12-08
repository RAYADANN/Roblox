# Builder: rarity gates, cash registers, 7-pedestal case shop (01.11)

Sources: contracts §2, §12, §19, §24–§27; GDD-core-v3 §4 and §9; coder-core-v3-stage1 §1.5 and §5; `ObstacleReactor.luau`; `Balance.luau`.
No code was touched and nothing was committed. Everything is in the place file, so **Daniil must press Ctrl+S in Studio**.

## 1. Rarity gate: 3 visual variants (Daniil chooses)

Screenshot: `screens/builder-gates/01_gate_variants_forest.jpg` shows the three variants at the Forest gate, seen from the falling camera. `02_gate_oldmine_rare.jpg` shows the Old Mine gate (variant A in Rare blue) seen through the timber gallery.

| | Variant | Look | Why it works / trade-off |
|---|---|---|---|
| **A** | **Force Field** *(recommended, installed at both gates)* | Charcoal stud arch with hazard-striped bases and rarity-coloured beacons. Inside: a grid of rarity-coloured energy-glass tiles (6×4) with a neon lattice and white cracks, plus a big cream padlock. The sign reads "UNCOMMON+" in white on a lime board, with a lock icon. | The player sees the next zone through the glass, which works as a tease. Glass shatter is the best fit for the break VFX and the sound. Of the three, it reads best at speed. Downside: it looks less "heavy" than bricks. |
| **B** | **Brick Buster** | Timber posts with lime paint bands and lime lanterns. Inside: a wall of lime stud bricks in mixed tones, with a zig-zag crack, two crossed chains and a padlock. A wooden plank sign carries lime "UNCOMMON+" text. | Instantly reads as "this will break", and the bricks give great debris for VFX. Downside: it is opaque, so the next zone is hidden, and it is busier. |
| **C** | **Garage Shutter** | A hazard-striped steel frame and a roll-up shutter of lime metal slats with a bottom bar, handles and a floor hasp, plus a big padlock. A white lightbox sign has a lime neon rim and lime text, and there are beacons on top. | Ties into the garage theme of the game. Downside: the slats read as a "door" more than as "breakable". |

**Swapping a variant.** All variants are stored in `ServerStorage._GateVariants`:
- `Forest_Uncommon/…` holds A, B and C in lime.
- `OldMine_Rare/…` holds A, B and C in blue.

Each variant is a Model with `Frame` and `Breakable`. To swap, run this in the command bar (change the zone and the variant name):
```lua
local z=workspace.Map.Tunnel.Zone_2; local v=game.ServerStorage._GateVariants.Forest_Uncommon.GateVariant_B_BrickWall
z.RarityGate.Visual:Destroy(); z.Decor.RarityGateFrame:Destroy()
local b=v.Breakable:Clone(); b.Name="Visual"; b.Parent=z.RarityGate
local f=v.Frame:Clone(); f.Name="RarityGateFrame"; f.Parent=z.Decor
```
After choosing, the builder will delete `_GateVariants` (826 parts, only in ServerStorage).

## 2. Functional gate (contract §27), identical for Zone_2 and Zone_3

| | Zone_2 (Forest entry) | Zone_3 (Old Mine entry) |
|---|---|---|
| `RarityGate` attributes `GateRank` / `GateLaunchSpeed` | 2 / 70 | 3 / 90 (Balance `gateLaunchSpeed`) |
| Colour | Uncommon lime (130,222,52) | Rare blue (46,170,255), the same as `Tokens.Rarity` |
| Panel plane (z) / floor y | −532 / 334.8 (just behind the old "FOREST" arches) | −1002 / 180.5 (right after the timber gallery exit) |

Structure, built so that it works with the current `ObstacleReactor` and needs no code change:
- `Zone_N.RarityGate` (Part with tag `RarityGate`, 124×120×16):
  - Invisible, CanCollide=false, CanTouch=true, Anchored.
  - It is a slab that starts at the panel and goes 16 studs downstream.
  - It covers the whole chute and the wall tops.
  - Extra attributes: `Material="Glass"`, `RequiredRarity`, `Variant`.
- Children:
  - `FieldTouch`: an invisible touch apron 12.5 deep, upstream of the panel, covering the full cross-section. The code finds the parent `RarityGate` by name. A blocked body therefore bounces at the visible force-field sheet 12 studs before the panel, and a passing body breaks the gate here.
  - `CatchNet`: tag `StopCatch`. It lies on the floor between the field and the panel, inside the apron. A passing body always touches the apron first, and `_breakLocal` then sets CanTouch=false on every descendant, so the net cannot end a good run. A blocked body bounces back, slides down through the field (the gate is already flagged `CrashGateBlocked`), lands on the net and the run ends. Meanwhile the slab has turned solid locally, so the body stops against the panel.
  - `SoftBumper`: tag `Bumper`, `BumperForce` 30, `Material` Rubber. This is the cushion roll at the foot of the panel.
  - `Field`: visuals for the ForceField sheet, the emitter bar, the net ropes and the bumper bands.
  - `Visual`: the breakable part of the variant.
- **Anchors for VFX/sound:**
  - Attachment `BreakFX`: centre of the panel.
  - Attachment `BlockFX`: centre of the force field, where the bounce happens.
  - Attachment `SignFX`: centre of the sign.
- **Named sub-parts for the break VFX:**
  - Variant A: `Shard_r_c`, `Lattice`, `Crack`, `Padlock`.
  - Variant B: `Brick_r_c`, `ChainLink`, `Crack`, `Mortar`.
  - Variant C: `Slat_NN`, `SlatGroove`, `BottomBar`, `Handle`.
  - All variants: `Padlock` contains `LockBody` and `LockShackle*`.
- The frame (pillars, beam, sign, beacons) is in `Zone_N.Decor.RarityGateFrame`. It is non-colliding and stays standing when the panel breaks. Everything under `RarityGate` disappears locally on a pass.
- Obstacles moved out of the gate area:
  - Zone_2: one `MossCushion`, moved to (26, −566), and `Bush_5`, moved to (−40, −572).
  - Zone_3: `DynamiteCrate_1` to (8, −1026), `Boulder_1` to (4, −1047), `X_RailFork_1` to (−32, −1030).
- Sign visibility was checked by raycast from the chute centre at 8 and 25 studs above the floor:
  - Forest: visible from z −380 to −500.
  - Old Mine: visible from z −860 to −970, including from inside the gallery.

## 3. `Garage_N.CashRegister` (all 8 garages, identical)
- **It is a Part, not a Model.** `ProgressService` attaches the Collect prompt only if `CashRegister:IsA("BasePart")`. Because `FindFirstChild` returns the register first, a Model would have stopped the fallback to `Showcase` and left the garage with no prompt.
- The root Part is the cabinet (6×3.6×4, money green with studs, CanCollide=true). The visuals are in the child Model `Visual`:
  - gold trim and a "$" plate;
  - a cream machine with a coloured keypad;
  - a display tower with a neon "$$$" screen;
  - an open drawer with bills, and a big gold "$" coin;
  - a bell, money stacks and a "$" sack;
  - a SAP-style green "COLLECT" floor pad with a white neon rim.
- Attachments on the root: `BillboardAnchor` (above the display, for the cash BillboardGui), `PromptAnchor` (front, at hand height) and `CollectFX`.
- Placement: inside the garage, front right of the door, at garage-local (19, floor, −42.5). It is turned toward the entrance at 3/4, so the owner sees it on spawn and when walking in. It does not overlap slots, the Showcase or Spawn.

## 4. Case shop: 7 pedestals
- `Hub.CaseShop.Pedestal_<CaseId>`: Parts with attribute `CaseId`. The old `Tier` attribute was removed.

  | Case | x | Pad top | Colour |
  |---|---|---|---|
  | JunkCrate | 21 | 603.25 | grey |
  | Toolbox (new) | 14 | 603.75 | lime |
  | GarageVault | 7 | 604.25 | blue |
  | NitroEngine | 0 | 604.75 | purple |
  | CrystalCore | −7 | 605.25 | gold |
  | DragonEgg | −14 | 605.75 | red |
  | GoldenTrophy | −21 | 606.25 | emerald, with gold neon rim `PedRim_GoldenTrophy` |

- From the spawn, the order runs left to right, with the same 7-stud spacing and the same rising "stairs" as before.
- Plinths are renamed `Plinth_<CaseId>` and re-heightened. Flags (`TierPost`/`TierFlag`) are rebuilt for all 7 in rarity colours.
- The decor crates and barrel were moved back 7 studs so they don't clip the end plinths.
- Fit check: the largest case is 4.7 wide, the spacing is 7, and the plinths span x ±24 on the 50-wide platform.
- `MapRefs.casePedestals()` now returns exactly the 7 CaseIds.

## 5. Screenshots
- `docs/reports/screens/builder-gates/01_gate_variants_forest.jpg`: A / B / C, falling view.
- `docs/reports/screens/builder-gates/02_gate_oldmine_rare.jpg`: Old Mine gate (A, Rare).
- **Register and pedestals: no screenshot.** `screen_capture` timed out on every attempt after the gate shots (more than 8 tries; Studio stayed responsive to scripts). To check by eye:
  - Register: in Garage_1, stand inside the door and look at the right side (camera at −82, 609, 28 looking at −85, 604, 46).
  - Pedestals: stand in front of the CASES stall (camera at 0, 611, 122 looking at 0, 606, 152).

## 6. Issues / for others
- **Coder:**
  1. The contract says "Model with PrimaryPart", but your code needs a BasePart. The register is a Part with children. If you switch to a Model, update `ProgressService`.
  2. The prompt could use the `PromptAnchor` attachment.
  3. The GDD §2 line about "blue gates of Forest" contradicts §27: Forest uses Uncommon lime.
- **Tester:** please run 1 blocked run (Shopping Cart) and 1 passing run (Golf Cart) at the Forest gate. Check that:
  - the bounce happens at the field;
  - the body ends on the net (`StopCatch`), not only via the 1.5 s timeout;
  - a passing body is never caught by the net.

  I did not do a Play run.
- **VFX:** `gate_break`: shards at `BreakFX`, in rarity colour; use the named sub-parts. `gate_block`: sparks at `BlockFX`. The ForceField sheet already shimmers.
- `Zone_1.Gate` and `Zone_2.Gate` (the old zone planes) have Transparency 0.85, so they are faintly visible. They were left as they are because that is out of scope for this task. If Daniil wants, they can be set to 1.
- Zones 4–8 were not built, as instructed.

**Daniil: press Ctrl+S in Studio to save the place.**

## Tidy (01.11, after Daniil chose variant A "Force Field")
- `ServerStorage._GateVariants` deleted. Variant A stays installed at both gates; B and C no longer exist (the swap snippet in section 1 is obsolete).
- Old Mine sign: the "RARE+" board sat at y 248, level with the roof of the timber gallery (y ~240), so the gallery and the big "OLD MINE" sign hid it from the falling camera. `Zone_3.Decor.RarityGateFrame.Sign` (with the lock) now hangs on the gate frame at y 223 (was 248) and 8.5 studs upstream (z -996.5, in front of the glass, below the top beam). It is non-colliding. The `SignFX` attachment moved with it (now 0, 223.5, -992.5). The padlock on the glass is not covered. Screenshot: `screens/builder-gates/03_oldmine_sign_fix.jpg`.
- Forest gate checked from the approach: "UNCOMMON+" is above the gallery-free frame and fully readable (only a stray obstacle crosses the view in the test camera), so it was left as is.
- `Zone_1.Gate` and `Zone_2.Gate` (old zone planes) Transparency 0.85 -> 1. CanTouch (true), CanCollide (false) and everything else unchanged.
- Remember: Daniil must press Ctrl+S in Studio.
