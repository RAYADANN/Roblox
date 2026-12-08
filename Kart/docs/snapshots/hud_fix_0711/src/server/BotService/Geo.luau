--!nonstrict
-- Geo: small flat-plane helpers shared by the bot modules.
local Geo = {}

function Geo.Flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Geo.Unit(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end

-- signed angle (deg) of world point `p` relative to the chassis nose; + = right
function Geo.AngleTo(c: BasePart, p: Vector3): number
	local lv = c.CFrame:VectorToObjectSpace(p - c.Position)
	return math.deg(math.atan2(lv.X, -lv.Z))
end

-- distance of point p from the ray origin→dir (flat), and how far along it is (negative = behind)
function Geo.Lane(origin: Vector3, dir: Vector3, p: Vector3): (number, number)
	local d = Geo.Flat(p - origin)
	local along = d:Dot(dir)
	return (d - dir * along).Magnitude, along
end

function Geo.Predict(c: BasePart, t: number): Vector3
	return c.Position + Geo.Flat(c.AssemblyLinearVelocity) * t
end

return Geo
