# 3D: case-opening cutscene props (variant B "Crash-test", contracts §25/§31)

Status: **built, for lead/Daniil review.** Owner: 3D agent. No map, code, UI or VFX touched.

- Delivered to: `ServerStorage.CutsceneProps` (5 models).
- Showcase: `Workspace._CutscenePropsShowcase`, on its own pad centred at (-1000, 600, -70). It is temporary and safe to delete. The showcase copies have the dummy's rig attachments and joints stripped so Studio's constraint gizmos don't clutter the shots. Use the ServerStorage copies in code.
- Screenshots: `docs/reports/screens/3d-cutscene-props/`:
  - `01_lineup.jpg`, left to right: Ram revealed with the dummy in its hatch, Ram under its tarp, RocketSled, the Common cart, then the debris set.
  - `02_closeup_sled_cart.jpg`.
  - The green dots in the shots are Studio's attachment gizmos, not geometry.
- Style: same as the approved Monster Trucks (§20). Chunky toy proportions, bevelled boxes (a 3-box chamfer), SmoothPlastic/Metal/Foil, Neon only on rarity-coloured elements. Crash-test identity: yellow/black quadrant markers, hazard stripes, white/orange test-rig paint.

## Common contract (all models)
- `PrimaryPart` is set and is the **only anchored part**. Every other part is `Anchored=false`, welded with a `WeldConstraint` (to the PrimaryPart, or to its limb/sub-root), `Massless`, `CanCollide/CanTouch/CanQuery=false`. This is the same contract as `ServerStorage.Cases`.
- **Move with `model:PivotTo(cf)`.** For physics, set `PrimaryPart.Anchored=false`. All of them face **-Z** (the PrimaryPart's LookVector = forward), with the ground at the bottom of the model. They are delivered pivoted at (0, 50, 0).
- Attributes: `PropId`, `PartCount`.
- Attachment orientation: on every `NozzleFX*` / `BoosterFX*` attachment, **+Y (Top) points along the exhaust** (backwards). A ParticleEmitter/Beam with the default `EmissionDirection = Top` therefore shoots out of the nozzle.

## Rarity tell: what to recolour
Rarity colours are from variants §2.1: Common `#B8BEC6`, Uncommon `#7BE04A`, Rare `#3FA9FF`, Epic `#B04BFF`, Legendary `#FFC21A`, Mythic `#FF3B3B`, Exclusive `#18D49A` (+ gold `#FFD34D` accent).
```lua
local function tintRarity(model, color)
  for _, p in model:GetDescendants() do
    if p:IsA("BasePart") and (p.Name == "RarityLamp" or p.Name == "NozzleGlow" or p.Name == "BoosterGlow") then
      p.Color = color          -- all are Neon; tween Color per ladder step
    end
  end
end
```
- `NozzleCore` (small white-hot Neon disc in each nozzle) stays near-white. It is the "hot core" layer the VFX flame sits on.
- For the ladder beat, tween the colour on the step. For a pulse, briefly add `Transparency` or a `PointLight` parented to the `NozzleFX` attachment (VFX agent's domain).

## 1. `CrashDummy` (158 parts)
- **Look:** a classic crash-test dummy. Yellow body; black/yellow quadrant markers on both sides of the head, the chest and the outer thighs and upper arms; black segment bands at every limb end; black ball joints (shoulders, elbows, hips, knees, ankles); belt + buckle; a black head stripe; simple face (eyes with glints, brow, nose, mouth); a back "sensor box" with red/green LEDs and a cable; mitten hands with thumbs; black shoes with soles.
- **Size:** about 5.3 studs standing. Delivered in a **seated pose** (thighs forward, hands forward at grip height), bounds 3.83 W × 4.31 H × 2.97 D.
- **Rig (R15 names and proportions):** `HumanoidRootPart` (invisible, Massless, PrimaryPart), `LowerTorso`, `UpperTorso`, `Head`, `Left/RightUpperArm`, `Left/RightLowerArm`, `Left/RightHand`, `Left/RightUpperLeg`, `Left/RightLowerLeg`, `Left/RightFoot`. Each limb's long axis is local Y (R15 convention). Decoration parts (`*Bev`, markers, bands, balls) are welded to their limb.
- **Joints:** in folder `CrashDummy.RagdollJoints`. Per joint there is:
  - an R15-named attachment pair `<Joint>RigAttachment`, one in each of the two parts, at exactly the same world point (checked: error < 0.0001). The attachment X axis = direction of the child limb;
  - `RigWeld_<Joint>` (WeldConstraint, **Enabled**): holds the pose;
  - `Ragdoll_<Joint>` (BallSocketConstraint, **Enabled=false**, limits set);
  - `NoCollide_<Joint>` (NoCollisionConstraint), plus a few `NoCollide_Extra` pairs (head/arms, legs/arms, thighs).

| Joint | Part0 → Part1 | UpperAngle | Twist ± |
|---|---|---|---|
| Root | HumanoidRootPart → LowerTorso | weld only | — |
| Waist | LowerTorso → UpperTorso | 20 | 20 |
| Neck | UpperTorso → Head | 35 | 45 |
| L/R Shoulder | UpperTorso → UpperArm | 90 | 60 |
| L/R Elbow | UpperArm → LowerArm | 75 | 15 |
| L/R Wrist | LowerArm → Hand | 35 | 20 |
| L/R Hip | LowerTorso → UpperLeg | 70 | 30 |
| L/R Knee | UpperLeg → LowerLeg | 75 | 10 |
| L/R Ankle | LowerLeg → Foot | 30 | 15 |

**How to ragdoll it (client-side cutscene):**
```lua
local d = props.CrashDummy:Clone(); d.Parent = workspace
d:PivotTo(sled.Body.DummySeat.WorldCFrame)       -- seat it; weld HRP to sled Body while riding
-- at impact:
for _, j in d.RagdollJoints:GetChildren() do
  if j:IsA("WeldConstraint") and j.Name ~= "RigWeld_Root" then j.Enabled = false end
  if j:IsA("BallSocketConstraint") then j.Enabled = true end
end
for _, p in d:GetChildren() do                    -- limbs only (direct-child BaseParts that are not *Bev / details)
  if p:IsA("BasePart") and not p.Massless then p.CanCollide = true end
end
d.HumanoidRootPart.Anchored = false               -- RigWeld_Root stays on: the invisible HRP rides with LowerTorso
d.UpperTorso.AssemblyLinearVelocity = sledVelocity + Vector3.new(0, 25, 0)  -- fling
```
- Only the 15 limb parts are non-Massless, so `not p.Massless` selects exactly the limbs. Put them in a collision group that ignores the sled if they snag.
- To animate instead of ragdolling, create `Motor6D`s from the same `RigAttachment` pairs (Part0/Part1 as in the table, C0/C1 = the attachment CFrames).

## 2. Sleds
### `RocketSled_Common` (148 parts, 3.1 W × 3.4 H × 7.0 L)
- **The funny Common one:** a chrome **shopping cart** (wire basket, red handle and corner caps, red kid-seat flap, caster wheels, a lower tray). The dummy sits on a cardboard box inside it.
- A **red/white firework rocket** is duct-taped to the back, with a stick, a gold nose, a fuse and a Neon `FuseSpark`.
- A cardboard **"TEST" sign** with a quad marker is taped to the front, plus 2 clip-on bike lamps (`RarityLamp`) and a receipt and store tag.
- Attachments on `Body`:
  - `NozzleFX`: firework exhaust.
  - `FuseFX`: the fuse tip, for sparks.
  - `DummySeat`.
  - `FrontImpact`: the front of the basket.
  - `CameraFocus`.
- Rarity parts: `RarityLamp` ×2, `NozzleGlow` ×1.

### `RocketSled` (222 parts, 5.5 W × 5.6 H × 12.2 L)
- **Chassis:**
  - A steel chassis on 2 skids with rail shoes. White side skirts with hazard stripes and rivets.
  - A black/yellow **pusher pad** at the front (this is the part that hits the case), on struts.
  - A white wedge fairing with an orange stripe and quad markers.
  - A handlebar (the dummy's hands grip it), a dash with 2 gauges, a windscreen and 2 headlamps.
  - A footplate, a black/orange bucket seat with bolsters and a headrest, and a yellow roll hoop.
- **Rocket and extras:**
  - A **big rocket engine** behind the seat: a white tube, black rings, an orange band and 3 red fins.
  - A **stepped voxel nozzle bell** (heat-tinted metal) with `NozzleGlow` + `NozzleCore` inside.
  - 2 beacons on the rocket and 2 long Neon strips along the chassis, all `RarityLamp`.
  - A crash-test **high-speed camera on a boom** with a red tally light, and an antenna with a checker flag.
- **`UpgradeBoosters`** (sub-model):
  - 2 side booster pods with `BoosterGlow` and attachments `BoosterFX_L` / `BoosterFX_R` on Body.
  - They are **visible by default**. For the "UPGRADE!" beat (variants §3 B), hide them at spawn (set Transparency to 1 for every part in the sub-model) and reveal or slide them in on the beat.
- Attachments on `Body`:
  - `NozzleFX`: the main nozzle exit.
  - `BoosterFX_L` and `BoosterFX_R`.
  - `DummySeat`: put the dummy's HRP CFrame here. Its hands land on the grips.
  - `FrontImpact`: the pusher pad face.
  - `CameraFocus`.

## 3. `Ram_Mythic` (356 parts, 8.3 W × 5.7 H × 17.1 L with tarp)
- **The ram:**
  - A heavy **tracked battering ram**. 2 tank tracks with tread blocks, road wheels with yellow hubs, sprockets with teeth and idlers.
  - Fenders, skirt armour with hazard stripes, and a gunmetal hull with a glacis.
  - Big quad markers on the hull sides, and a cupola with a glowing slit (`RarityLamp`) and a hatch.
  - 2 caged beacons (`RarityLamp`), 2 exhaust stacks and 2 headlamps.
- **The ram head:**
  - A steel **ram's head** on a piston with a yellow collar and 2 side pistons.
  - Curled voxel horns striped hazard-yellow and gunmetal, with yellow tips, Neon eyes (`RarityLamp`), a snout with nostrils, a brow, hazard chevrons and bolts.
- **Rear thrusters:** 3 of them (a large centre one and 2 side ones), each with a bell, `NozzleGlow` and `NozzleCore`.
- Attachments on `Body`:
  - `NozzleFX` (centre), `NozzleFX_L` and `NozzleFX_R`. Loop over all attachments whose name starts with `NozzleFX`.
  - `FrontImpact`: the ram face, for the wall-smash VFX.
  - `DummySeat`: in the hatch. Optional, if the dummy should ride the ram.
  - `CameraFocus`.
- **`Tarp`** (sub-model, PrimaryPart `TarpMain`):
  - A dark canvas drape (Fabric) with folds, hems, orange tie-down straps and buckles, and 2 lumps that hint at the horns.
  - A yellow **"!" warning diamond** hangs on the front.
  - 2 thin `RarityLamp` strips at the bottom hem make the rarity light **leak out from under the tarp** during the "drag-out" pause.
  - All tarp parts are welded to `TarpMain`. `TarpMain` is welded to Body by `TarpWeld`.
  - **To pull it off:**
    ```lua
    ram.Tarp.TarpMain.TarpWeld.Enabled = false
    -- then tween ram.Tarp:PivotTo(...) up/back and fade its parts,
    -- or unanchor it and fling it
    ```
  - The tarp's own `RarityLamp`s go with it. Re-tint the ram's lamps on reveal.
- Default lamp colour is Mythic red. For Exclusive, tint `RarityLamp` emerald, and optionally `NozzleGlow` gold.

## 4. Case bursting / debris
- **The 7 cases are already splittable — no rebuild needed.** Every part of every `ServerStorage.Cases.*` model is welded alone to `Body` (the plinth). I added the attribute `BreakChunk` = 1..8 to every non-Body part (an octant around the model centre: +X, +Z, +Y bits) and `BreakChunks = 8` on the model.
- Part counts per chunk range from 4 to 73 (Dragon Egg is the biggest).
- **Burst in chunks** (reads better than 200 single pieces):
  ```lua
  local roots = {}
  for _, p in case:GetDescendants() do
    local k = p:IsA("BasePart") and p:GetAttribute("BreakChunk")
    if k then
      local w = p:FindFirstChildWhichIsA("WeldConstraint"); if w then w:Destroy() end
      if roots[k] then
        local nw = Instance.new("WeldConstraint"); nw.Part0 = roots[k]; nw.Part1 = p; nw.Parent = p
      else
        roots[k] = p; p.Massless = false
      end
    end
  end
  for k, r in roots do
    r.Anchored = false; r.CanCollide = true
    r.AssemblyLinearVelocity = (r.Position - case.Body.Position).Unit * 40 + Vector3.new(0, 20, 0)
  end
  ```
  Alternative for small cases or low quality: unanchor only, and keep single parts.
- **`CaseDebris_Generic`** (49 parts):
  - 16 toy-brick chunks (1×1 to 3×1, with real stud cylinders on top) in yellow, black, grey, white and orange. They are arranged in a ring around an invisible `Root` (PrimaryPart).
  - Each `Chunk` is an independent anchored part with its studs welded to it. Attributes: `ChunkIndex`, and `Tintable` (false on the black ones).
  - Use: clone, `PivotTo` the case centre, then per chunk `Anchored=false`, `CanCollide=true` and give it velocity.
  - Optionally tint `Tintable` chunks with the rarity colour to fill the "cloud of debris" from which the vehicle emerges.

## Notes for the coder and builder
- Lane fit: the sled is 12.2 L and the ram 17.1 L. Both fit a ~40-stud lane. Skid and track bottoms are at the model's bottom; the lane surface is y = bottom.
- For the Common "push with a cart" beat, the dummy sits in the cart, with its hands on the front rim.
- Performance: 148 to 356 parts per prop. Everything is client-side and lives for the cutscene only. CastShadow is left on.

Reminder for Daniil/lead: **Ctrl+S** in Studio to keep `ServerStorage.CutsceneProps` and the `BreakChunk` attributes.
