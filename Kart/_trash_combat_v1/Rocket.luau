--!nonstrict
-- Rocket: homes on the nearest rival inside a 70° cone, turns 120°/s (a kart out-turns it: radius ~52 vs ~27),
-- hugs the ground, explodes on walls/cover, near a kart or after 6 s. Attribute Target = target kart name (Fx beeps, HUD).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig).Rocket
local Fx = require(Shared.Fx)
local P = require(script.Parent.Projectiles)

local Rocket = {}
Rocket.Banana = nil

local HALF_CONE = math.rad(Config.ConeDeg * 0.5)

local function body(cf: CFrame): BasePart
	local root = Instance.new("Part")
	root.Name = "Rocket"
	root.Size = Vector3.new(1.1, 1.1, 3.4)
	root.Color = Color3.fromRGB(230, 40, 40)
	root.Material = Enum.Material.SmoothPlastic
	root.CFrame = cf
	local nose = Instance.new("Part")
	nose.Name = "Nose"
	nose.Shape = Enum.PartType.Ball
	nose.Size = Vector3.new(1.15, 1.15, 1.15)
	nose.Color = Color3.fromRGB(250, 250, 250)
	nose.Material = Enum.Material.SmoothPlastic
	nose.CFrame = cf * CFrame.new(0, 0, -1.7)
	P.Weld(root, nose)
	for i = 0, 3 do
		local fin = Instance.new("Part")
		fin.Name = "Fin" .. i
		fin.Size = Vector3.new(0.12, 0.9, 1.0)
		fin.Color = Color3.fromRGB(255, 210, 50)
		fin.Material = Enum.Material.SmoothPlastic
		fin.CFrame = cf * CFrame.Angles(0, 0, i * math.pi / 2) * CFrame.new(0, 0.75, 1.3)
		P.Weld(root, fin)
	end
	return root
end

-- nearest alive rival within the cone around `dir` from `pos`
function Rocket.PickTarget(pos: Vector3, dir: Vector3, owner: Model?, range: number?): Model?
	local best, bd = nil, range or math.huge
	for _, e in P.Karts() do
		if e.Kart ~= owner then
			local to = e.Chassis.Position - pos
			local flat = Vector3.new(to.X, 0, to.Z)
			local dist = flat.Magnitude
			if dist > 1 and dist < bd then
				local ang = math.acos(math.clamp(flat.Unit:Dot(dir), -1, 1))
				if ang <= HALF_CONE then
					best, bd = e.Kart, dist
				end
			end
		end
	end
	return best
end

local function explode(self, pos: Vector3)
	Fx.RocketExplode(pos)
	local age = os.clock() - self.Born
	for _, e in P.Karts() do
		if (e.Chassis.Position - pos).Magnitude <= Config.ExplodeRadius then
			if e.Kart ~= self.Owner or age > Config.SelfHitAfter then
				P.Hit(e.Kart, self.Owner, "Rocket", Config.SpinTime)
			end
		end
	end
	if Rocket.Banana then
		Rocket.Banana.HitBy(pos, pos, Config.ExplodeRadius)
	end
end

local function rotateToward(dir: Vector3, want: Vector3, maxAngle: number): Vector3
	local a = math.atan2(-dir.X, -dir.Z)
	local b = math.atan2(-want.X, -want.Z)
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	a += math.clamp(d, -maxAngle, maxAngle)
	return Vector3.new(-math.sin(a), 0, -math.cos(a))
end

function Rocket.Fire(kart: Model, _dir: string)
	local chassis = kart:FindFirstChild("Chassis") :: BasePart
	local d = P.Flat(chassis.CFrame.LookVector)
	local start = chassis.Position + d * Config.SpawnAhead
	local g = P.Ground(start)
	start = Vector3.new(start.X, (g or chassis.Position.Y) + Config.Height, start.Z)
	local target = Rocket.PickTarget(chassis.Position, d, kart)
	local part = body(CFrame.lookAt(start, start + d))
	P.Prepare(part)
	part:SetAttribute("Item", "Rocket")
	part:SetAttribute("Owner", kart.Name)
	if target then
		part:SetAttribute("Target", target.Name)
	end
	local move = P.Mover(part)
	move(d * Config.Speed, d)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)
	Fx.RocketFly(part)

	local proj = { Kind = "Rocket", Part = part, Owner = kart, Dir = d, Target = target, Last = start, Retarget = 0 }
	function proj:Step(dt: number): boolean
		local pos = self.Part.Position
		local age = os.clock() - self.Born
		local from = self.Last
		self.Last = pos
		if age > Config.Life then
			explode(self, pos)
			return false
		end
		local ray = P.Cast(from, pos + self.Dir * 1.5)
		if ray and ray.Normal.Y < 0.55 then
			explode(self, ray.Position)
			return false
		elseif ray then
			pos = Vector3.new(pos.X, ray.Position.Y + Config.Height, pos.Z)
		end
		local skip = age > Config.SelfHitAfter and nil or self.Owner
		if P.HitKart(from, pos, Config.FuseRadius, skip) then
			explode(self, pos)
			return false
		end
		-- keep the lock while the target lives; otherwise look for a new one in the cone ahead
		local t = self.Target
		if not (t and t.Parent and t:GetAttribute("Alive") == true) then
			self.Retarget -= dt
			if self.Retarget <= 0 then
				self.Retarget = Config.RetargetInterval
				self.Target = Rocket.PickTarget(pos, self.Dir, self.Owner, 200)
				self.Part:SetAttribute("Target", self.Target and self.Target.Name or nil)
			end
		else
			local tc = t:FindFirstChild("Chassis")
			if tc then
				local want = P.Flat(tc.Position - pos)
				self.Dir = rotateToward(self.Dir, want, math.rad(Config.TurnRate) * dt)
			end
		end
		local gy = P.Ground(pos, 4, 30)
		local vy = gy and math.clamp((gy + Config.Height - pos.Y) * 12, -30, 80) or 0
		move(self.Dir * Config.Speed + Vector3.new(0, vy, 0), self.Dir)
		return true
	end
	return P.Add(proj)
end

return Rocket
