--!nonstrict
-- BowlingBall (Rare): a heavy ball rolls forward at 90 studs/s hugging the ground, bounces off walls twice and
-- rolls through karts: 110 damage each (kills an average car), no knock-over since 03.11. 3 karts = STRIKE.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.BowlingBall

local Card = {}

local function placeholder(cf: CFrame): BasePart
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * CFG.Radius * 2
	ball.Color = Color3.fromRGB(40, 30, 90)
	ball.Material = Enum.Material.Glass
	ball.Reflectance = 0.2
	ball.CFrame = cf
	return ball
end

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
	local c = kart:FindFirstChild("Chassis") :: BasePart
	local dir = P.Flat(c.CFrame.LookVector)
	local start = c.Position + dir * (5 * (kart:GetAttribute("ScaleMult") or 1))
	local g = P.Ground(start)
	start = Vector3.new(start.X, (g or c.Position.Y) + CFG.Radius, start.Z)
	-- never slower than the thrower, or he runs his own ball over
	local speed = math.max(CFG.Speed, c.AssemblyLinearVelocity:Dot(dir) + 15)
	local part = P.Body("BowlingBall", CFrame.lookAt(start, start + dir), placeholder)
	P.Prepare(part)
	part:SetAttribute("Card", "BowlingBall")
	part:SetAttribute("Owner", kart.Name)
	local move = P.Mover(part)
	move(dir * speed, dir)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)
	ctx.fx("BowlingRoll", part)

	local proj = { Kind = "BowlingBall", Part = part, Owner = kart, Dir = dir, Last = start, Bounces = 0, Hit = {}, Count = 0 }
	function proj:Step(_dt: number): boolean
		local pos = self.Part.Position
		local from = self.Last
		self.Last = pos
		if os.clock() - self.Born > CFG.Life then
			return false
		end
		local ray = P.Cast(from, pos + self.Dir * CFG.Radius)
		if ray and ray.Normal.Y < 0.55 then
			if self.Bounces >= CFG.Bounces then
				ctx.fx("CardHit", "BowlingBall", ray.Position, nil)
				return false
			end
			self.Bounces += 1
			self.Dir = reflect(self.Dir, ray.Normal)
			ctx.fx("WallHit", ray.Position, ray.Normal, 40)
		end
		P.ShootMines(from, pos, CFG.Radius + 1, self.Owner)
		local victim = P.HitKart(from, pos, CFG.HitRadius, self.Owner, self.Hit)
		if victim then
			self.Hit[victim] = true
			local vc = victim:FindFirstChild("Chassis")
			local hp = vc and vc.Position or pos
			ctx.fx("CardHit", "BowlingBall", hp, victim)
			local applied = P.Damage(victim, self.Owner.Parent and self.Owner or nil, CFG.Damage, "BowlingBall", { Pos = hp })
			if applied then
				self.Count += 1
				if self.Count == CFG.StrikeCount then
					ctx.fx("BowlingStrike", hp)
					ctx.Feed(("STRIKE! %s"):format(ctx.NameOf(self.Owner)))
					self.Owner:SetAttribute("Strikes", (self.Owner:GetAttribute("Strikes") or 0) + 1)
					print("[Card] STRIKE", self.Owner.Name)
				end
			end
		end
		local gy = P.Ground(pos, 4, 30)
		local vy = gy and math.clamp((gy + CFG.Radius - pos.Y) * 12, -40, 60) or -40
		move(self.Dir * speed + Vector3.new(0, vy, 0), self.Dir)
		return pos.Y > -50
	end
	P.Add(proj)
	return true
end

return Card
