-- laser vision numbers, forwarded from GameCache onto the weapon table.
--
-- this one does not just forward, it MERGES -- and the reason is the shape of the
-- code it feeds. weapon values are read generically as weapon.Range, weapon.Depth,
-- weapon.Kerf off whatever weapon is in hand, and those same lines serve the rocket
-- and the slicer. repointing them at this module would mean special casing the
-- cutter at every read site, so instead the numbers are written into the cutter's
-- entry and every existing read keeps working.
--
-- the arrow still only runs one way. this requires GameCache and VoxelConfig;
-- neither of them requires the other, and VoxelConfig has no idea GameCache exists.
--
-- MOVED, not copied. the keys below were deleted from VoxelConfig rather than left
-- behind as defaults, because one number living in two files is how a config starts
-- lying -- and a merge that fails to run now throws on a nil rather than quietly
-- carving with numbers nobody is tuning.
local GameCache = require(script.Parent.GameCache)
local VoxelConfig = require(script.Parent.Parent.Voxel.VoxelConfig)

local Laser = GameCache.Laser
local Cutter = VoxelConfig.Weapons.Cutter

local FLAT = { "Range", "RangePerLevel", "Kerf", "Depth", "Interval", "DwellInterval", "ActivateVfxCooldown" }
local BLOCKS = { "Heat", "Fuel" }

-- a key that is still present on the cutter is one that was moved here and left
-- behind, which means two files now disagree about it. named loudly rather than
-- silently overwritten, because the copy that loses is invisible.
for _, key in FLAT do
	if Cutter[key] ~= nil then
		warn(
			`[Laser] Weapons.Cutter.{key} still exists in VoxelConfig and is about to be`
				.. ` overwritten by GameCache.Laser.{key}. delete the VoxelConfig one.`
		)
	end
	if Laser[key] == nil then
		warn(`[Laser] GameCache.Laser.{key} is missing, and the cutter needs it`)
	end
	Cutter[key] = Laser[key]
end

for _, key in BLOCKS do
	if Laser[key] == nil then
		warn(`[Laser] GameCache.Laser.{key} is missing`)
	end
	Cutter[key] = Laser[key]
end

return Laser
