# VFX brief v4 (04.11) — rare cards on custom textures + meshes [Approved by Daniil]

## References (from Daniil, 04.11) — docs/references/v4_*.jpg (thumbnails; videos linked below)
- v4_01 Chromatic Opus (Plebarae) https://www.youtube.com/watch?v=V-zNBHnx1kY: thin white glowing rings, chromatic/rainbow shards, anime smoke, white-hot core.
- v4_02 Astral Shot (Poom) https://www.youtube.com/watch?v=y083IZMPV7g: magic circle of crisp neon rings, compass star, cyan/magenta, dark centre, bloom. Made with custom flipbooks (Unity) + Blender meshes + Particles.
- v4_03 Enuma Elish (Ako Shiba) https://www.youtube.com/watch?v=vgYRw8hRj0g: gold vortex, light beam, swirling stylised wind meshes, star sparkles, streaks.
- v4_04 Light Moveset (Nyght) https://www.youtube.com/watch?v=5NqNGoV3a30: bright yellow light beams forming a shape, star flares, gold ribbons, sparks.
What makes them good: crisp texture-based shapes (rings, slashes, stylised smoke/wind flipbooks), not Neon blocks; mesh swirls with scrolling/fading textures; strong bloom with white core; star-flare sparkles; clean timing (anticipation → burst → linger).

## Method
- Textures: our own, made locally (Python PIL/numpy or Blender render) as PNG with alpha, 512–1024 px; flipbooks as 4×4 / 8×8 grids for ParticleEmitter FlipbookLayout. Meshes: Blender (via MCP) → .fbx/.obj, low poly, UVs for scrolling.
- Save in assets/vfx_v4/<Card>/ (textures/, meshes/, preview/).
- **UPLOAD RULE: nothing is uploaded to Roblox without Daniil's explicit OK.** Phase 1 ends with a preview sheet; lead shows Daniil; only after OK an upload happens (lead/agent), then phase 2 = build the effect in Studio.
- Effect code: src/shared/FxCards/<Card>.luau (existing hook, see vfx-brief-v3.md "Work method"); assets in ReplicatedStorage.Assets.Vfx.V4.<Card>.
- Budget: ≤200 particles, ≤2 PointLights per effect. Readable from the kart camera (distance 9.5, height 4.0, karts ~6.5 studs long).
- Gameplay: effects show damage only — no launch/flatten/pull visuals (GDD «Правки Daniil»).
- No long Play tests (Daniil's rule). Edit-mode preview stage only.
