--!nonstrict
-- Banana: dropped behind (default) or lobbed forward on an arc; lands and lies 30 s.
-- Driving over it: spin-out 1.2 s + one balloon. Own banana is armed after 1 s. Darts/rockets clear bananas.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig).Banana
local Fx = require(Shared.Fx)
local P = require(script.Parent.Projectiles)

local Banana = {}
local list = {}

local YELLOW = Color3.fromRGB(255, 214, 40)

local function body(cf: CFrame): BasePart
	-- curved peel from 3 tilted segments + brown tips (no meshes: nothing to upload)
	local root = Instance.new("Part")
	root.Name = "Banana"
	root.Size = Vector3.new(1.5, 0.9, 1.0)
	root.Color = YELLOW
	root.Material = Enum.Material.SmoothPlastic
	root.CFrame = cf
	for i, s in { -1, 1 } do
		local seg = Instance.new("Part")
		seg.Name = "Seg" .. i
		seg.Size = Vector3.new(1.3, 0.8, 0.85)
		seg.Color = YELLOW
		seg.Material = Enum.Material.SmoothPlastic
		seg.CFrame = cf * CFrame.new(s * 1.15, 0.3, 0) * CFrame.Angles(0, 0, s * math.rad(28))
		P.Weld(root, seg)
		local tip = Instance.new("Part")
		tip.Name = "Tip" .. i
		tip.Size = Vector3.new(0.35, 0.35, 0.35)
		tip.Color = Color3.fromRGB(110, 70, 30)
		tip.Material = Enum.Material.SmoothPlastic
		tip.CFrame = cf * CFrame.new(s * 1.85, 0.75, 0)
		P.Weld(root, tip)
	end
	return root
end

local function landCF(pos: Vector3, yaw: number): CFrame?
	local gy, n = P.Ground(pos, 2, 8)
	if not gy then
		return nil
	end
	local up = n or Vector3.yAxis
	local look = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local right = look:Cross(up).Unit
	look = up:Cross(right).Unit
	return CFrame.fromMatrix(Vector3.new(pos.X, gy + 0.45, pos.Z), right, up, -look)
end

function Banana.Fire(kart: Model, dir: string)
	local chassis = kart:FindFirstChild("Chassis") :: BasePart
	local fwd = P.Flat(chassis.CFrame.LookVector)
	local kv = chassis.AssemblyLinearVelocity
	local start, vel
	if dir == "Forward" then
		start = chassis.Position + fwd * 6 + Vector3.new(0, 3, 0)
		vel = Vector3.new(kv.X, 0, kv.Z) + fwd * Config.ForwardSpeed + Vector3.new(0, Config.ForwardUp, 0)
	else
		start = chassis.Position - fwd * Config.BackOffset + Vector3.new(0, 1.5, 0)
		vel = Vector3.new(kv.X, 0, kv.Z) * 0.3 - fwd * Config.BackSpeed + Vector3.new(0, Config.BackUp, 0)
	end
	local yaw = math.random() * math.pi * 2
	local part = body(CFrame.new(start) * CFrame.Angles(0, yaw, 0))
	P.Prepare(part)
	part.CanCollide = true -- the "Item" group only collides with the world
	part:SetAttribute("Item", "Banana")
	part:SetAttribute("Owner", kart.Name)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)
	part.AssemblyLinearVelocity = vel
	part.AssemblyAngularVelocity = Vector3.new(0, 9, 0)

	local proj = { Kind = "Banana", Part = part, Owner = kart, Landed = false, Yaw = yaw }
	function proj:Step(_dt: number): boolean
		local p = self.Part
		local age = os.clock() - self.Born
		if age > Config.Life or p.Position.Y < -80 then
			return false
		end
		if not self.Landed and age > 0.12 then
			local gy = P.Ground(p.Position, 1, 2.2)
			if gy and p.AssemblyLinearVelocity.Y <= 1 then
				local cf = landCF(p.Position, self.Yaw)
				if cf then
					self.Landed = true
					p.Anchored = true
					p.CFrame = cf
					Fx.BananaDrop(p)
				end
			end
		end
		local pos = p.Position
		for _, e in P.Karts() do
			if e.Kart ~= self.Owner or age > Config.SelfArm then
				local d = e.Chassis.Position - pos
				if Vector3.new(d.X, 0, d.Z).Magnitude < Config.HitRadius and math.abs(d.Y) < 4.5 then
					if P.Hit(e.Kart, self.Owner, "Banana", Config.SpinTime) then
						Fx.BananaSpin(e.Kart)
						return false
					end
				end
			end
		end
		return true
	end
	table.insert(list, proj)
	-- cap: the oldest banana goes first
	local alive = 0
	for i = #list, 1, -1 do
		if list[i].Dead or not (list[i].Part and list[i].Part.Parent) then
			table.remove(list, i)
		else
			alive += 1
		end
	end
	if alive > Config.MaxActive then
		P.Remove(list[1])
		table.remove(list, 1)
	end
	return P.Add(proj)
end

-- true if a banana is within r of segment a→b (it is removed with a puff)
function Banana.HitBy(a: Vector3, b: Vector3, r: number): boolean
	local any = false
	for _, proj in list do
		local p = proj.Part
		if not proj.Dead and p and p.Parent and P.SegDist(a, b, p.Position) < r then
			proj.Dead = true
			Fx.DartHit(p.Position)
			any = true
		end
	end
	return any
end

-- for bots: landed bananas
function Banana.List()
	return list
end

return Banana
