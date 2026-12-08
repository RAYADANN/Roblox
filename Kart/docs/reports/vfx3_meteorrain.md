# VFX v3 — Meteor Rain (N=2), report 03.11

**Status:** code done and synced (src/shared/FxCards/MeteorRain.luau = Studio, 51908 bytes, require OK). One preview round in Edit on the stage, judged by eye and then reworked (rev 2). **No final frames for rev 2**: screen_capture is broken, and Play was busy. No Play check in a fight.

## What's done (functions)
- **CardCast(kart,"MeteorRain")**: column of fire from the kart into the sky (Neon cylinder + white core, 140 studs, 0.22 s → thins out), Neon ring burst on the ground, sparks, PointLight, Charge+Whoosh. Other cards fall through to the previous CardCast.
- **MeteorRainStart(kart,s)**: (1) sky: own ColorCorrection + Atmosphere(Color/Decay/Haze/Glare) + OutdoorAmbient + Exposure −0.3, 0.9 s in, 1.3 s out, exact restore (token protects against overlapping casts). (2) Portal rift above the arena centre (floor +72, R 44): dark core, red/yellow Neon rings, ForceField halo, 3 rotating ring decals, 6 swirl arcs, 9 flickering lightning cracks, falling embers + flames (Box emitter on the slab). Opens with Back overshoot 0.6 s + flash + ring, closes with a swell → collapse + flash. (3) Caster: ForceField aura (pulse), 2 ring decals, fire + sparks LockedToPart, PointLight, "METEOR RAIN!" popWord above the kart; screen banner (LuckiestGuy, gradient, slash bar, Back pop + jitter), big for the caster, small for everyone else. Thunder ×2, BeamBlast low.
- **MeteorWarn(pos,s)**: pulsing Neon disc of radius R (from CardConfig.Radius), red Neon rim made of 24 segments (exact damage edge, blinks red→yellow), inner ring 0.55R, **approach ring** that closes from 2.3R onto the rim exactly at impact, growing shadow, soft glow decal. Meteor: rock Assets.Cards.Meteor (scaled 1.25–1.7, hot cracks) + white Neon core + Neon shell + ForceField, tail = 3 Trails (orange crossed + white core) + 2 Beam cones (orange 30 studs, white-hot 17) + 4 Beam flame tongues that wobble + embers/flames. Flies from the portal edge to the point with ease-in. FallWhistle ≤2 at once.
- **MeteorImpact(pos)**: white flash sphere 0.07 s + PointLight 9/34; Neon fire dome + ForceField skin; 2 Neon ring bursts + decal ring; ForceField shock wall; **10 anime spikes** (tapered Beams HOT→YEL→COL) + vertical ray; 7 debris chunks on ballistic paths with trails and a bounce; lava 22, sparks 18, stars 12, dark smoke 6; crater: scorch, cooling lava pool, 7 Neon cracks, 6 rim chunks, gone in ≤3 s. Shake 0.55 by distance, screen flash if the local kart is close. Explosion+HammerSlam+Debris with pitch variation. When >3 impacts land within 0.6 s, the secondary layers are cut down.
- **CardHit("MeteorRain",pos,victim)**: sparks + star on the body, the victim burns for 1.1 s (fire+smoke LockedToPart), light, KartBump low.

## Budget (estimate, 3 meteors/s)
Particles ≈ 250–320 live (portal ~60, aura ~25, meteors ~30, impacts ~150) ≤ 450. PointLight: 1 per impact (0.55 s) + 1 aura + cast. No templates in Assets (everything in code, nothing uploaded). Cleanup via Debris/Destroy, Heartbeat connections close themselves.

## Preview (rev 1, by eye)
Portal, cracks, meteors with tails read well against the red sky. Fixed in rev 2: the sky was a flat solid red (made softer, Density unchanged); the caster shell blocked the camera (8.6 studs, more transparent); the warning rings from TexRing decals were too soft (→ Neon segments + approach ring); the meteor flame "licks" were boxes (→ Beams); the fire pillar on impact read as a "tube" (→ spike fan).

## Known issues / risks
1. Rev 2 never checked visually; the spikes, Neon rings and new sky need a frame.
2. The portal is only visible when the kart is ≥~100 studs from the arena centre (camera pitch); from the centre the player sees only meteors and the sky. If that's a problem, lower PORTAL_H to ~60.
3. Lighting: the effect tweens Atmosphere/OutdoorAmbient/Exposure. A parallel effect that changes the same properties will get overwritten when we restore.
4. The banner is not checked (no GUI in Edit). ~40 Instance.new calls per impact, no pool. On a weak device that may cost FPS at 3/s.

## How to take frames
- Stage: workspace._VfxStage_MeteorRain (X=4600, Keep=true): Floor, Kart, Victim1, Victim2, ModuleScript Harness.
- Harness (copy: tools/vfx3_meteorrain_harness.luau): a fake clock/tween/Heartbeat/Debris to freeze a frame. Example in Edit:
```lua
local st=workspace._VfxStage_MeteorRain; local MR=require(st.Harness:Clone()); MR.portalAt=Vector3.new(4600,72,-70); MR.reset()
local f=MR.fns; f.CardCast(st.Kart,"MeteorRain"); f.MeteorRainStart(st.Kart,6); MR.advance(1.2,true)
f.MeteorWarn(st.Victim1.Chassis.Position+Vector3.new(3,-2,2),0.7); MR.advance(0.45,true); MR.freezeAll(true) -- warning frame
-- impact: MR.freezeAll(false); MR.advance(0.25,true); f.MeteorImpact(<same pos>); MR.advance(0.1,true); MR.freezeAll(true); MR.settleParticles(0.15)
```
Camera: workspace.CurrentCamera.CFrame = lookAt((4600,7,54),(4600,12,0)). **After the frames, run MR.reset()**: it restores Lighting. Otherwise the red sky stays in the Edit place and gets copied into Play.
