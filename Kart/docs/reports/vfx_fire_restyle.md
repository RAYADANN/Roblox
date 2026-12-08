# VFX: fire restyle to the anime/cel style (04.11, vfx)

Daniil's note: "the fire is too realistic, it stands out from the other skills". Every fire, fire-smoke and blast emitter in `ReplicatedStorage.Assets.Vfx.V5` was moved to stylized cel flipbooks from the Euphoric pack that is already in the place (`ServerStorage._VfxLib`). **Nothing was uploaded to Roblox, nothing new was inserted from Toolbox** (the Toolbox search for "anime fire flipbook" / "stylized fire flipbook" turned up only unrelated decals). Template structure, timings, Rate/Lifetime/Speed and code are unchanged; only Texture / Flipbook / Color / Size / Transparency / LightEmission / Brightness were changed.

**Daniil: save the place (Ctrl+S)**, the changes live only in the place.

Frame: `docs/reports/shots/vfx_fire_restyle.jpg` (left: old and new textures; right: MeteorRain + KartExplode, and the mine fuse + Burn on the kart, in Edit).

## Replacements

| Was (realistic) | Became (cel) | Where (21 emitters) |
|---|---|---|
| 94020768704862 Toolbox "fire flipbook colorable" (soft shading, one tone) | **13818306392** Euphoric Big/Ball-01 Fire1 (flame licks, yellow core, orange, red edge) | TrampolineMine.Idle.Fuse.Flame, TrampolineMine.Burn.{FL,RR,Top}.Flame, MeteorRain.Start.Aura.Licks, MeteorRain.GroundFire.Flame0–5.Flame, KartExplode.Explode.Wreck.Flames |
| 17703378809 Toolbox "Recolorable Big Fire Flipbook" (photo-like wisps) | **11395118687** Euphoric Big/Explosion-01 Fire3 (big cel flame swirls) | TrampolineMine.Explode.Core.Tongues, MeteorRain.Impact.Core.Tongues, KartExplode.Explode.Core.Tongues |
| 12782553831 Euphoric Realistic-Explosion-01 (realistic fireball turning into brown smoke) | **16951289316** Euphoric Anime/Fire-Slash-01 SlashFireSpecs1 (cel fireball, then ring, then sparks) | MeteorRain.Impact.Core.Blast, KartExplode.Explode.Core.Blast |
| 10180479311 Euphoric Big/Explosion-01 SmokeDark1 (soft blurred smoke) | **16669188960** Euphoric Anime/Smoke-01 (cel puffs with dissolve, Grid4x4) | MeteorRain.Meteor.Core.Smoke, KartExplode.Explode.Core.Plume, BowlingBall.Strike.Core.Smoke, SkyHammer.Slam.Core.Dust |

Parameters:
- Flames: Grid4x4 OneShot, Color white → ffe2b0 → ff8a6a (the texture already holds the 3 tones; the color only shifts them toward red with age), LightEmission 0.25, LightInfluence 0, Brightness 1.3. The flame size curve was flattened (max of the old one ×1.25: the flipbook grows and shrinks the tongue itself inside the frame). Tongues: Size ×1.2, Rotation ±35° (they used to point any way, 0–360).
- Blast: Size ×1.1, LE 0.3, Br 1.4, Color white → ffa070.
- Smoke: Grid4x4 OneShot, LE 0 (smoke does not glow), the old smoke colors lifted slightly (the cel tones read better), Transparency 0.05 → 0.5 (the dissolve lives in the flipbook), Size ×0.9.
- Already cel fire emitters (Fire1/Fire2/Fire3/Ball-01) `TrampolineMine.Explode.Core.{Fireball,Fire}`, `MeteorRain.Start.Burst.Column`, `MeteorRain.Meteor.Core.{Wrap,Tail}`, `MeteorRain.Impact.Core.{Fireball,Fire}`, `KartExplode.Explode.Core.{Fireball,Fire}`: kept the texture, LightEmission 0.5–0.6 lowered to 0.25 (in daylight the additive washed out the cel tones).

Rollback: the old values are in the emitter attributes `TextureFireV5`, `FlipbookFireV5`, `LightEmissionFireV5`.

## Unchanged / worth a look
- Embers / sparks (11187840108, 8068783649), the glowing crater, the Neon meteor shells, the Trail: they are simple shapes, not realistic.
- `Workspace._VfxLibStage` (the pack showcase) was not touched; it is not used in the game.
- In the frame the meteor blast is dense (fireball + tongues + fire + smoke overlap). If Daniil wants it "cleaner", cut `MeteorRain.Impact.Core.Fire` (Emit count) or Tongues ×0.8.
- Previews: B1Loop and B2Loop are running.
