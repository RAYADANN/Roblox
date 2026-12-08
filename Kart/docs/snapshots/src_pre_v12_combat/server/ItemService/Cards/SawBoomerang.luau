--!nonstrict
-- SawBoomerang "Saw Boomerang" (Rare, v9 skills v6, projectile forward): an invisible server carrier (= disc centre,
-- Height above the ground; FxCards.SawBoomerang draws the saw on it) flies along the nose at Speed, bounces off walls
-- (Fx.SawBounce(pos, normal)) up to Bounces times. After OutTime or on the last bounce it turns back and flies to the
-- thrower at ReturnSpeed (through walls) until it is within CatchRadius of his chassis box (or Life runs out).
-- Every touch of a rival's chassis box (≤ HitRadius) = Damage + Fx.SawHit(pos); the same car at most once per Rehit s,
-- so the throw + the way back = 2 hits = a kill. Never hits the thrower. Fx.SawThrow(kart, saw) once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.SawBoomerang

local Card = {}

local function reflect(d: Vector3, n: Vector3): Vector3
	local f = Vector3.new(n.X, 0, n.Z)
	if f.Magnitude < 1e-3 then
		return -d
	end
	f = f.Unit
	local r = d - 2 * d:Dot(f) * f
	return Vector3.new(r.X, 0, r.Z).Unit
end

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if not c then
		return false
	end
	local dir = P.Flat(c.CFrame.LookVector)
	local start = c.Position + dir * (c.Size.Z * 0.5 + 2.5)
	local g = P.Ground(start, 4, 20)
	start = Vector3.new(start.X, (g or (c.Position.Y - 1)) + CFG.Height, start.Z)
	local speed = math.max(CFG.Speed, c.AssemblyLinearVelocity:Dot(dir) + 20) -- never slower than the thrower
	local part = Instance.new("Part")
	part.Name = "SawBoomerang"
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.CFrame = CFrame.lookAt(start, start + dir)
	P.Prepare(part)
	part:SetAttribute("Card", "SawBoomerang")
	part:SetAttribute("Owner", kart.Name)
	local move = P.Mover(part)
	move(dir * speed, dir)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)
	ctx.fx("SawThrow", kart, part)

	local proj = { Kind = "SawBoomerang", Part = part, Owner = kart, Dir = dir, Last = start, Bounces = 0, Back = false,
		HitAt = {} }
	function proj:Step(_dt: number): boolean
		local pos = self.Part.Position
		local from = self.Last
		self.Last = pos
		local now = os.clock()
		local age = now - self.Born
		if age > CFG.Life then
			return false
		end
		local oc = self.Owner.Parent and self.Owner:FindFirstChild("Chassis") :: BasePart?
		-- hits: every rival touched by this step's segment (passes through cars)
		for _, e in P.Karts() do
			local k = e.Kart
			if k ~= self.Owner and k.Name ~= self.Owner.Name and now - (self.HitAt[k] or -1) >= CFG.Rehit
				and P.SegBoxDist(from, pos, e.Chassis) <= CFG.HitRadius then
				self.HitAt[k] = now
				local hp = e.Chassis.Position
				ctx.fx("SawHit", Vector3.new(pos.X, hp.Y + 0.5, pos.Z):Lerp(hp, 0.5))
				P.Damage(k, self.Owner.Parent and self.Owner or nil, CFG.Damage, "SawBoomerang", { Pos = hp })
			end
		end
		P.ShootMines(from, pos, 2.5, self.Owner)
		if not self.Back then
			local ray = P.Cast(from, pos + self.Dir * 1.5)
			if ray and ray.Normal.Y < 0.55 then
				self.Bounces += 1
				ctx.fx("SawBounce", ray.Position, ray.Normal)
				if self.Bounces >= CFG.Bounces then
					self.Back = true
				else
					self.Dir = reflect(self.Dir, ray.Normal)
				end
			end
			if age >= CFG.OutTime then
				self.Back = true
			end
		end
		local vel
		if self.Back then
			if not oc then
				return false -- thrower gone (died / left): the saw fades out
			end
			if P.BoxDist(oc, pos) <= CFG.CatchRadius then
				return false -- caught
			end
			local d = oc.Position - pos
			self.Dir = d.Unit
			vel = self.Dir * math.max(CFG.ReturnSpeed, oc.AssemblyLinearVelocity.Magnitude + 25)
		else
			local gy = P.Ground(pos, 4, 30)
			local vy = gy and math.clamp((gy + CFG.Height - pos.Y) * 12, -40, 60) or -30
			vel = self.Dir * speed + Vector3.new(0, vy, 0)
		end
		move(vel, Vector3.new(self.Dir.X, 0, self.Dir.Z))
		return pos.Y > -50
	end
	P.Add(proj)
	return true
end

return Card
