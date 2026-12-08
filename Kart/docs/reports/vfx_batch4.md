# VFX batch 4: anime skills Hollow Void, Spirit Wave, Rubber Fist, Sword Rain (04.11, vfx)

Status: all 4 effects are templates in Studio, the code only plays them. The FxCards modules and events are in place, the Edit preview loop is running, the DevMenu has 4 buttons, and a frame sheet is made. One Play (~25 s): all 9 new and changed events exist on the client, a manual call of every event on your own kart gives no `[Fx]` errors, and the DevMenu loads.
After Daniil's feedback at 16:55 ("Hollow Void is too simple, Spirit Wave is awful"), Hollow Void got more layers and Spirit Wave was rebuilt from scratch (v2, described below).
**Nothing was uploaded to Roblox, nothing was inserted from Toolbox.** Sources: the `ServerStorage._VfxLib` packs (Euphoric, AstricFox). Each emitter and part has a `Src` attribute naming its pack source. The templates live in the place, so **Daniil needs to save the place (Ctrl+S)**.
Frame sheet: `docs/reports/shots/vfx_b4_sheet.jpg` (6 frames, daytime). The frames are frozen through the `B4Shot` harness, so all particles in them appear at once and the white glow looks heavier than in motion. Judge it live (loop or DevMenu).

## New event signatures (for coder-combat)
All are visual only and called from the server through `Fx.*` (relayed to clients), like the other cards. If the kart is missing they exit quietly.
| Event | Parameters | What it shows |
|---|---|---|
| `SpiritWaveCharge(kart)` | kart: Model | 0.6 s charge in front of the hood (time = `CardConfig.Cards.SpiritWave.Charge`, if that exists) |
| `SpiritWaveBeam(kart, length, width)` | length studs (default 80), width studs (default 6) | the beam for `CardConfig.Cards.SpiritWave.Duration` (default 1.0 s). **It rides the kart: origin and direction follow the chassis every frame.** If the hit line on the server is fixed at the moment of the shot, tell me and I will lock it |
| `RubberFistLaunch(kart, length)` | length studs (default 40) | inflate 0.16 s, then out to `length` in 0.2 s, hold 0.1 s, back 0.24 s (total 0.7 s). Also rides the kart. Contact is at ~0.36 s after Launch |
| `RubberFistHit(pos)` | pos: Vector3 (point of contact) | cartoon impact + "POW!" (a fist in flight bounces slightly) |
| `SwordRainStart(kart)` | kart | the caster's gate: 5 gold portals behind and above the kart, sword tips poking out (1.2 s) |
| `SwordPortal(pos, seconds?)` | pos = target point on the ground; seconds = how long the sword hangs (default 3) | a gold portal **16 studs above pos** (template attribute `Portal.Height`), a sword slides out of it and hangs |
| `SwordStrike(pos)` | pos = ground point | drop 0.12 s + impact. It takes the nearest SwordPortal sword **within 30 studs** (the target may have moved: the sword flies at an angle). With no portal it creates a quick portal + sword on the spot. Call one SwordPortal + one SwordStrike per sword, recommended 0.5–1 s apart |
| Hollow Void = card `BlackHole` | `BlackHoleSpawn(kart, orb)` / `BlackHoleExplode(pos, radius)` **unchanged** | mechanics not touched (the ball can go 55 studs/s) |

Card IDs on the visual side don't matter: the events are called by name. Placeholders are also declared in `src/shared/Fx.luau` (v6 block before "Per-effect modules").

## What was done
### 1. Hollow Void (V5.BlackHole, module `src/shared/FxCards/BlackHole.luau`)
- **Merge 0.28 s** (`Twins`: Red/Blue Neon balls + soft glow + arcs + wake). They spiral in from both sides of the ball, accelerating, and chase its real position. The server ball is hidden locally during this time (LocalTransparencyModifier). On the merge: white flash, comic star, ring, red-violet-blue sparks (`Spawn`).
- **Sphere** (follows the ball): white core (Charge-01 Core1), purple rim + corona + pulse, 2 kinds of lightning (Lighting-03, Lightning One) plus large crackling arcs (Big/Lighting-01). Also a dark distortion halo (alpha, not additive), a purple swirl disc, lightning on the sphere surface, and motes plus purple smoke **drawn inward** (`Suck` part, ShapeInOut Inward).
- `OrbParts` (code-driven): a pulsing Neon purple aura, a ForceField distortion shell and **3 spinning energy rings** (AstricFox Ring mesh at different tilts and speeds).
- **Erasing trail**: a wide purple Trail (2 ribbons) + a dark "erased space" wake (alpha) + sparks left behind. On the floor, a dark strip (f ground1, world space) with a glowing edge.
- **Explosion**: compress 0.13 s → purple-white flash (BigFlash) + violet lightning + 26 glowing fragments + ForceField sphere. On the floor, a ring **exactly at the radius**, held 0.35 s, plus a shockwave, scorch and dust ring.
- Ball body `Assets.Cards.BlackHole`: recoloured only (Core Neon 6c28e6, Shell lilac). Sizes and names are untouched.
### 2. Spirit Wave v2 (V5.SpiritWave, `FxCards/SpiritWave.luau`): rebuilt
- Charge: a blue Neon sphere + white Neon core + aura that **grow** over 0.6 s in front of the hood and pulse. Sparks and streaks are drawn in (Inward). Plus particles: energy flipbooks, a closing ring, a halo, light.
- Beam: a **thick continuous cylinder**. Layers: white Neon core (0.5×width), blue Neon body (1.0×), ForceField soft swirling edge (1.35×), a soft glow beam (2×) and 2 spiral beams (Tornado Windspin). The head bulb at the front is made of 3 balls (Neon white / Neon blue / ForceField, up to 2.4×width). Spiral rings run along the axis (Twirl, VelocityPerpendicular) with blue sparks and arcs. At the muzzle: 2 mesh shock rings + flash. At the far end: flash, rings, sparks, dust ring (`End`). Along the floor under the beam: debris + dust. Readable in daylight (Neon instead of additive).
### 3. Rubber Fist (V5.RubberFist, `FxCards/RubberFist.luau`)
- Fist model built from 25 parts (SmoothPlastic, skin tones, KartRoster style): 4 fingers with ball knuckles, thumb, back of the hand, red wrap with a white stripe at the wrist. Plus an arm (skin cylinder that stretches with a wobble) and a red cuff at the bumper. Scale ×1.4 (`Fist.Scale`), timing in the model attributes.
- Speed lines + a wind trail while it flies out. At the bumper: puff, ring, streaks. Hit: flash, comic burst (Punch-03 / Punch-01), shock ring, 9 yellow stars with gravity, sparks, ground shockwave mesh, floor dust ring, "POW!".
### 4. Sword Rain (V5.SwordRain, `FxCards/SwordRain.luau`)
- Sword built from 19 parts: silver-blue Metal blade, blue Neon fuller, gold Neon edges, wedge tip, gold guard with wings and a blue gem, blue grip with gold rings, gold pommel with a gem. It carries gold glints, plus a gold Trail during the drop.
- Portal: gold PortalOutline + PortalLines + ripples + golden "water" fill + glints + 2 gold mesh rings (Back pop, spinning). The flat layers face **Back** (up for overhead portals, toward the camera behind the kart for the gate).
- Strike: flash, star, 22 gold + 10 blue sparks, floor ring, dust, glowing crack + scorch. The sword stays stuck 0.7 s with a wobble, then dissolves into glints.
### Other
- **Fx.BossKilled**: coin fountain and the CoinsDrop sound removed. The explosion, Growth burst, "KING DOWN!", fanfare and crowd remain.
- **DevMenu** (VFX tab, targeted edits only): "Black Hole" → **Hollow Void** (55 studs/s, explodes after 70 studs). New: **Spirit Wave** (charge → beam 80/6), **Rubber Fist** (40 studs + hit), **Sword Rain** (gate + portals over the 4 nearest bots, strike 0.6 s later).
- Did not touch: ItemService, Projectiles, ItemClient, CardConfig, server cards.

## Preview in Edit (stage `workspace._VfxLibStage._B4`, X 7930–8130, Z 610–690, wall Z 689)
Slots (labels at height 16): HOLLOW VOID x 7960 · SPIRIT WAVE 8005 · RUBBER FIST 8050 · SWORD RAIN 8095. Shooters at Z 622 face +Z, targets ahead. Cycle 5 s. **Running.**
- Start / restart (Command Bar): `_G.VfxLoop4Run = 0; task.wait(0.2); require(game.ServerStorage._VfxLib.B4Loop:Clone()).start()`
- Only some: `.start({"Void","Wave"})` (Void, Wave, Fist, Sword); cycle `_G.VfxLoop4Cycle = 5`; stop `_G.VfxLoop4Run = 0`
- Camera on the whole stage: (8028, 40, 580) → (8028, 3, 648). Note: +X is to the LEFT of the frame (the camera looks along +Z).
- Frozen frames: `require(game.ServerStorage._VfxLib.B4Shot:Clone()).run("A"|"B"|"C")`, then screen_capture after ~1 s, then `.clear()`. A = merge / charge / inflate / portals, B = flight / beam / fist hit / strikes, C = explosion. Uses the `FxPause` attribute (the batch 4 modules hold their pose while it is set). **Make sure `FxPause` and `FxPreviewFreeze` are nil before Play** (they are nil now).
- The loop and harness play CLONES of the modules with a patched `task` (a Heartbeat scheduler `_G.__B4Task`), because in Edit execute_luau flushes pending task.delay calls when a command ends. The game code is not patched.

## Budget (peak per event)
Hollow Void: flight ≈ 110 particles + 5 parts + 3 Trails; explosion ≈ 120 + 3 parts. Spirit Wave: charge ≈ 70 + 4 parts; beam ≈ 100 + 8 per 10 studs + 6 parts. Rubber Fist: ≈ 30 + 27 local parts; hit ≈ 60 + 1 mesh. Sword Rain: per sword ≈ 25 (portal) + 55 (strike) + 19 parts; gate 5 portals ≈ 90 + 5×19 parts. 1 light per event. On a phone, cut first: Void `Suck.Inward` Rate 50 and `Ground.Erase` 42, Wave `Axis.Bits` EmitPer10.

## Weak points / questions for Daniil
1. Hollow Void: in the frozen frames the white core and lightning overpower the purple. If it is too white live too, lower `Orb.Core.WhiteCore` / `Crackle` (Size/Brightness).
2. Spirit Wave and Rubber Fist follow the kart (origin + direction). If the mechanics fire them in a fixed direction, tell me and I will lock it.
3. Fist: from behind (the player's camera) you see the back of the hand and the red wrap; the knuckles face forward. If it should be "comic-book" bigger, raise `Fist.Scale` (now 1.4).
4. Sword Rain: the portal is 16 studs above the target. If the arena camera cuts it off, lower `SwordRain.Portal.Height`.
5. Sounds are existing ones (Charge, BeamBlast, BeamRumble, Boing, Whoosh, HammerSlam, HookHit, Debris). Proper beam, "rubber" and sword-ringing sounds are needed (sound role).
6. Old Black Hole (batch 3) backup: `ServerStorage._VfxLib._old_BlackHole_b3` (template + body).
