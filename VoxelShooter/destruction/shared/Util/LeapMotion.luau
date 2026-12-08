local VoxelConfig = require(script.Parent.Parent.Voxel.VoxelConfig)

local LeapMotion = {}

function LeapMotion.Launch(direction: Vector3, charge: number): Vector3
	local leap = VoxelConfig.Leap
	local flat = Vector3.new(direction.X, 0, direction.Z)
	flat = if flat.Magnitude > 0.001 then flat.Unit else -Vector3.zAxis
	local speed = leap.MinSpeed + (leap.MaxSpeed - leap.MinSpeed) * charge
	local pitch = math.rad(leap.MinPitch + (leap.MaxPitch - leap.MinPitch) * charge)
	return (flat * math.cos(pitch) + Vector3.yAxis * math.sin(pitch)) * speed
end

function LeapMotion.Position(origin: Vector3, velocity: Vector3, acceleration: Vector3, elapsed: number): Vector3
	return origin + velocity * elapsed + acceleration * (0.5 * elapsed * elapsed)
end

return LeapMotion
