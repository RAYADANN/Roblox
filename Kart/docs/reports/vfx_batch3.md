# VFX batch 3: Rocket Salvo, Black Hole, Turret, Frost Charge (04.11, vfx)

Status: all 4 items run on templates, the Edit preview loop is running, DevMenu buttons call the new versions. One Play (~40 s): bots fired HomingRockets / BlackHole / Turret / FrostCannon, server bodies are the new models (rocket 16 parts, black hole 3, turret 41), client has no `[Fx]` errors.
**Nothing was uploaded to Roblox, nothing new was inserted from Toolbox.** Sources: `ServerStorage._VfxLib` packs (Euphoric, AstricFox) and the fire reference `V5_FireVariants.DClassic`. The templates and models live in the place, so **Daniil needs to save the place (Ctrl+S)**.
Frame sheet: `docs/reports/shots/vfx_b3_sheet.jpg`. Caveat: in Edit `screen_capture` only catches particles from bursts (Emit). Continuous emitters (rocket trail, black hole disc/suction, frost charge) mostly don't make it into the frame. The rocket-flight frame is from before the trail fix. The black-hole-in-flight frame is from the first loop run. Frost Charge has no frame. Watch everything live in the loop or in Play.

## Models (Assets.Cards, KartRoster style: SmoothPlastic + Metal + Neon accents, white / red / gold / dark)
- `HomingRockets`: rocket 3.3 × 0.9 studs (×1.5 of the placeholder), forward −Z. Parts: white body, red nose + gold tip, dark/gold/red bands, 4 red swept fins, steel nozzle with an orange Neon glow. PrimaryPart `Root` (invisible).
- `BlackHole`: black Neon core Ø3.6 (= Radius 1.8, flat black, no highlight) + ForceField shell Ø4.1 (violet shimmer = "distortion"). A Glass lens was tried and removed (it read as a soap bubble).
- `Turret`: Root at the ground centre (pivot). Base with a yellow ring, 4 feet with gold pads, white column. **`Head`** (blue body; all head parts are its children) has twin barrels with white shrouds, gold rings and Neon tips **2.8 studs ahead of the Head centre at height 2.4** (exactly matching `CardConfig.Turret.MuzzleHeight` and the server's `from = muzzle + flat*2.8`), plus a red eye, an antenna and an ammo box. Checked: welded anchored parts do not drag each other, so the server's head turning works.

## Templates (ReplicatedStorage.Assets.Vfx.V5; every emitter has a `Src` attribute)
### HomingRockets — fire in the D classic style (dark body LE 0 + glow on top, embers, little smoke)
| Event | Layers | Timing |
|---|---|---|
| Launch (per rocket, nozzle) | flash impact2, Shoot-01 ring, fire FireBody + FireGlow (DClassic Burn), 2 smoke puffs, sparks/embers backwards, light | 0.08–0.9 s |
| Trail (attachments set onto the rocket every frame) | FlameBody + FlameGlow (LockedToPart), hot core, white cel smoke (Rate 18), embers, Trail TA→TB 0.09 s, light | while the rocket flies; once it is gone the smoke stays where it is |
| Explode (per rocket) | copy of `V5_FireVariants.DClassic.Explode` ×0.6 (Orb, Body, Glow, Tongues, Embers, FireRing, Scorch, Shock) | ~0.1–2 s |
### BlackHole — violet / lilac / white + magenta accent (sizes for R=10, scale = radius/10)
| Event | Layers |
|---|---|
| Spawn | flash, PortalSuck ring closing, 14 MiniSparks, light |
| Orb (rides the server ball via follow) | Core: black void sprite (Part#18 Black), violet rim (Purple Expanding), Yars corona, shrinking Shockwave streaks (= pull). Disc (tilted 16°/10°): spinning Twirl spiral, swirl rings (Last Particle), bright band = accretion disc. Pull (invisible sphere Ø13): MiniSparks, dark-violet cel smoke and specks flying INWARD from the surface. Ground: faint blast-radius ring (PortalOutline) + dark shadow. Light. |
| Explode | 0–0.13 s collapse (streaks, spiral, void shrinking to the centre) → 0.13 s: white-violet flash, Punch-03 star, air ring, 30 sparks, glints, light 32 studs; ForceField sphere 2→20 + white Neon core flash; on the floor: **AstricFox Ring Shockwave Neon ring with outer diameter = 2R that holds 0.35 s** (shows exactly who got caught), PortalOutline rim at the radius, violet fill, ground wave, scorch, dust ring |
### Turret (blue / white)
- Spawn: ground ring + PortalOutline pad, dust, flash, Lines1 deploy beam, sparks, light. Code: the real turret is hidden locally for 0.35 s while a local copy grows out of the floor with Back easing and a slight turn.
- Shots: the existing MachineGun (`MachineGunShot(nil, from, dir, 130)`): muzzle flash at the barrel tips, tracer, hit. Not changed.
- Destroyed: copy of DClassic.Explode ×0.7 + blue electric arcs (Lighting-02 8x8) ×2 waves, grey metal bits with gravity, blue sparks. Code: up to 9 of the turret's own parts fly off as debris (charred, anchored, hand-made arc with a bounce, fade 1.1–1.7 s).
### FrostCannon.Charge (FrostCharge, 0.25 s)
- On the shooter's Chassis (LockedToPart), the attachment sits on `CardConfig.Muzzle`: PortalSuck ring closing, Purple-Expanding ring in ice tint, Charge-01 Energy1, white core growing 0.3→1.8, ice glints (Specs), mist, light FadeIn. Lifetimes = the charge time.
- **Orb on the server part (4th argument of FrostShot):** the template already followed `orb.Position`. Fixed: with `orb` the effect duration is now 8 s, stopping when the ball disappears (it used to be Range/Speed+0.5 = 3.5 s, so on a long homing path the look would have vanished before the ball). In the loop the orb flies on a separate invisible part along a curve.

## Code
- New: `src/shared/FxCards/HomingRockets.luau` (RocketLaunch, RocketExplode), `BlackHole.luau` (BlackHoleSpawn, BlackHoleExplode; looped BeamRumble rumble while it flies, screen flash if you are inside the radius), `Turret.luau` (TurretSpawn, TurretDestroyed).
- `FrostCannon.luau`: + FrostCharge, orb duration. `FxTemplate.luau`: `follow` runs on Heartbeat in Edit and on RenderStepped in the game (in Edit RenderStepped only ticks while the viewport renders). Nothing else changed.
- DevMenu (VFX tab, buttons only): **Frost Cannon** = FrostCharge 0.25 → FrostShot on a local ball at 50 st/s homing onto the nearest bot → FrostHit + FrozenAura. **Rocket Salvo** = 6 copies of the rocket model in a fan, after 0.2 s they turn at 240°/s onto the nearest bot. **Black Hole** = black hole model at 28 st/s, explodes after 40 studs (R 10). **Turret** (new) = turret to the right of the kart, 4 shots/s at the nearest bot for 3 s, Head turns, then destroyed.
- Combat logic and server cards: **not touched**.

## Preview in Edit (stage `workspace._VfxLibStage._B3`, X 7930–8130, Z 450–530, wall at Z 529)
Slots: ROCKET SALVO (3 targets) · BLACK HOLE (2 karts inside the radius, 1 outside) · TURRET (spawn, 10 shots, destroyed) · FROST CHARGE + ORB. Karts ×1.5 (9.75 studs), labels above the slots. Cycle 4 s.
- Start / restart (Command Bar): `_G.VfxLoop3Run = 0; task.wait(0.2); require(game.ServerStorage._VfxLib.B3Loop:Clone()).start()`
- Only some: `.start({"Rockets","BlackHole"})` (Rockets, BlackHole, Turret, Frost); cycle: `_G.VfxLoop3Cycle = 2`
- Stop: `_G.VfxLoop3Run = 0`
- Camera: whole stage (8030, 30, 430) → (8030, 2, 490); rockets (7966, 6, 468) → (7955, 2.5, 488); black hole (8003, 11, 458) → (8002, 2, 488).
- Green dots in Edit are Studio's attachment gizmos, not particles (they do not exist in the game).
- Build helpers for the templates: `ServerStorage._VfxLib.B3Build` (Edit only).

## Budget
Salvo: trail ≈ 30 particles per rocket + launch ≈ 15 + blast ≈ 40 → ~450 at the peak for 6 rockets (on a phone, cut Trail.Smoke Rate 18 and Motes 20 first). Black hole: ≈ 80 while flying, explode ≈ 90 + 3 parts. Turret: spawn ≈ 25, destroyed ≈ 60 + 9 debris. Frost Charge ≈ 20. 1 light per event.

## Weak points / questions for Daniil
1. **Most of it hasn't been seen live by anyone**: frames from Edit don't catch continuous emitters (trail, black hole disc, charge). Watch it in the loop or press the DevMenu buttons.
2. The turret is ~3.6 studs tall next to a 9.75 kart. If it should be bigger, the head can only be raised together with `CardConfig.Turret.MuzzleHeight` (that is a coder number).
3. Black hole: the radius ring is the ring mesh (exact). The flat PortalOutline ring takes up 0.62 of its texture, so Size 32.3 = radius 10. **For the coder / the other vfx:** in MeteorRain.Warn the rim is 14.5 for R=7, which by the same measure is ≈ a 4.5-stud ring instead of 7. Worth checking.
4. The rocket explosion is a copy of DClassic, not a reference to it. If the fire reference changes again, Explode / Turret.Destroyed have to be copied again (`V5_FireVariants.DClassic.Explode` → ×0.6 / ×0.7).
5. Sounds are existing ones (Whoosh, Explosion, Charge, BeamRumble, BeamBlast, Land, Debris, KartBreak, BalloonPop). A launch hiss, a black-hole hum and a turret deploy sound need the sound role.
