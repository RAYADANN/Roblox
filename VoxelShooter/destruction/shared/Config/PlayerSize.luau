-- character size, forwarded from GameCache.
--
-- a FORWARDING module, holding no numbers of its own. it exists so the voxel side
-- can read a game number without requiring GameCache itself: the engine depends on
-- this, this depends on GameCache, and the arrow never runs the other way.
--
-- the machinery that applies these -- the attribute the scale is published on, the
-- clamp on an avatar's own build, the normalise switch -- stays in
-- VoxelConfig.Power.Size. numbers here, mechanism there.
return require(script.Parent.GameCache).Size
