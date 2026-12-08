-- per hero balance, forwarded from GameCache onto the engine's own tables.
--
-- the same shape as Laser: this requires GameCache AND VoxelConfig, neither of them
-- requires the other, and VoxelConfig has no idea GameCache exists. the arrow only ever
-- runs one way.
--
-- REQUIRED FOR ITS SIDE EFFECT as much as its return. requiring it scales the carve
-- radii, which the damage path reads generically off whatever weapon is in hand -- so
-- the numbers have to be written INTO those tables rather than read from here, or every
-- read site would need a special case.
local GameCache = require(script.Parent.GameCache)
local VoxelConfig = require(script.Parent.Parent.Voxel.VoxelConfig)

local Tuning = GameCache.Heroes and GameCache.Heroes.Tuning or {}

local HeroTuning = {}

-- MULTIPLIERS, NOT REPLACEMENTS, which is the opposite of what Laser does and is
-- deliberate: a radius here is one number the whole game is balanced around, and moving
-- it out of VoxelConfig would take the cube-law warning that sits next to it away from
-- the person tuning it. scaling it in place keeps that comment where it is read.
local function scale(table_, key: string, factor: number?, label: string)
	if factor == nil or factor == 1 then
		return
	end
	if type(table_[key]) ~= "number" then
		warn(`[HeroTuning] {label} is not a number, so {label} cannot be scaled`)
		return
	end
	table_[key] *= factor
end

scale(VoxelConfig.Weapons.Punch, "Radius", Tuning.PunchCarve, "Weapons.Punch.Radius")
scale(VoxelConfig.Grab, "Radius", Tuning.GrabCarve, "Grab.Radius")

-- WRITTEN ON rather than scaled, because there is no engine default to multiply: the
-- throw had no aim setting at all, it simply read the mouse. this is the whole value.
VoxelConfig.Grab.ThrowAimPitch = Tuning.ThrowAimPitch or 0
VoxelConfig.Leap.WallPunchNudge = Tuning.WallPunchNudge

-- the leap crater, widened and deepened together. the radius already had a multiplier
-- to scale; the depth one is new and defaults to no change, so a config without
-- LeapCarve behaves exactly as before.
scale(VoxelConfig.Leap, "ImpactRadiusMultiplier", Tuning.LeapCarve, "Leap.ImpactRadiusMultiplier")
VoxelConfig.Leap.ImpactDepthMultiplier = Tuning.LeapCarve or 1

-- whether the leap may cling to and hop up walls.
HeroTuning.WallJump = Tuning.WallJump ~= false

-- a hero's movement multipliers. a hero with no entry moves exactly as everybody else
-- does, which is what makes this safe to leave empty.
function HeroTuning.Movement(id: string?)
	local entry = Tuning.Movement and Tuning.Movement[id or ""]
	return {
		Jump = (entry and entry.Jump) or 1,
		Speed = (entry and entry.Speed) or 1,
	}
end

return HeroTuning
