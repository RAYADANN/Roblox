--!nonstrict
-- Dart: flies straight and fast at hover height (follows slopes), bounces off a wall once, pops one balloon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig).Dart
local Fx = require(Shared.Fx)
local P = require(script.Parent.Projectiles)

local Dart = {}
Dart.Banana = nil -- set by ItemService (banana interaction)

local function body(cf: CFrame): BasePart
	local root = Instance.new("Part")
	root.Name = "Dart"
	root.Size = Vector3.new(0.5, 0.5, 2.8)
	root.Color = Color3.fromRGB(255, 70, 70)
	root.Material = Enum.Material.SmoothPlastic
	root.CFrame = cf
	local tip = Instance.new("Part")
	tip.Name = "Tip"
	tip.Shape = Enum.PartType.Cylinder
	tip.Size = Vector3.new(1.0, 0.3, 0.3)
	tip.Color = Color3.fromRGB(235, 235, 245)
	tip.Material = Enum.Material.Metal
	tip.CFrame = cf * CFrame.new(0, 0, -1.8) * CFrame.Angles(0, math.rad(90), 0)
	P.Weld(root, tip)
	for i, a in { 0, 90 } do
		local fin = Instance.new("Part")
		fin.Name = "Fin" .. i
		fin.Size = Vector3.new(1.3, 0.08, 0.9)
		fin.Color = Color3.fromRGB(255, 220, 60)
		fin.Material = Enum.Material.SmoothPlastic
		fin.CFrame = cf * CFrame.new(0, 0, 1.15) * CFrame.Angles(0, 0, math.rad(a))
		P.Weld(root, fin)
	end
	return root
end

function Dart.Fire(kart: Model, dir: string)
	local chassis = kart:FindFirstChild("Chassis") :: BasePart
	local fwd = P.Flat(chassis.CFrame.LookVector)
	local d = dir == "Back" and -fwd or fwd
	local start = chassis.Position + d * Config.SpawnAhead
	local g = P.Ground(start)
	start = Vector3.new(start.X, (g or chassis.Position.Y) + Config.Height, start.Z)
	local speed = Config.Speed + math.max(chassis.AssemblyLinearVelocity:Dot(d), 0)
	local part = body(CFrame.lookAt(start, start + d))
	P.Prepare(part)
	part:SetAttribute("Item", "Dart")
	part:SetAttribute("Owner", kart.Name)
	local move = P.Mover(part)
	move(d * speed, d)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)
	Fx.DartFly(part)

	local proj = { Kind = "Dart", Part = part, Owner = kart, Dir = d, Speed = speed, Last = start, Traveled = 0, Bounces = 0 }
	function proj:Step(dt: number): boolean
		local pos = self.Part.Position
		local age = os.clock() - self.Born
		local from = self.Last
		-- wall / slope ahead
		local ray = P.Cast(from, pos + self.Dir * 1.5)
		if ray then
			if ray.Normal.Y < 0.55 then
				if self.Bounces < Config.Bounces then
					self.Bounces += 1
					local n = Vector3.new(ray.Normal.X, 0, ray.Normal.Z).Unit
					self.Dir = P.Flat(self.Dir - 2 * self.Dir:Dot(n) * n)
					pos = ray.Position + n * 1.2
					self.Part:PivotTo(CFrame.lookAt(pos, pos + self.Dir))
					Fx.WallHit(ray.Position, ray.Normal, 30)
				else
					Fx.DartHit(ray.Position)
					return false
				end
			else
				pos = Vector3.new(pos.X, ray.Position.Y + Config.Height, pos.Z)
				self.Part:PivotTo(CFrame.lookAt(pos, pos + self.Dir))
			end
		end
		-- karts: owner only after a bounce (it came back)
		local skip = (self.Bounces > 0 and age > Config.SelfHitAfter) and nil or self.Owner
		local victim = P.HitKart(from, pos, Config.HitRadius, skip)
		if victim then
			local vc = victim:FindFirstChild("Chassis")
			Fx.DartHit(vc and vc.Position or pos)
			P.Hit(victim, self.Owner, "Dart")
			return false
		end
		if Dart.Banana and Dart.Banana.HitBy(from, pos, 2.5) then
			Fx.DartHit(pos)
			return false
		end
		self.Traveled += (pos - from).Magnitude
		self.Last = pos
		if self.Traveled > Config.Range then
			Fx.DartHit(pos)
			return false
		end
		-- hover over the ground: rise fast, sink slower (over pits it glides on)
		local gy = P.Ground(pos, 4, 30)
		local vy = 0
		if gy then
			vy = math.clamp((gy + Config.Height - pos.Y) * 14, -40, 90)
		end
		move(self.Dir * self.Speed + Vector3.new(0, vy, 0), self.Dir)
		return true
	end
	return P.Add(proj)
end

return Dart
