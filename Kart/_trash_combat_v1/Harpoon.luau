--!nonstrict
-- Harpoon (Common): a hook aimed at where the nearest rival in a ±25° cone will be, homing lightly (45°/s, a hard
-- turn dodges it), 160 studs/s, range 120. Hit: 55 damage + steals 15% of the victim's coins on board. No pull
-- since 03.11 (Daniil: "shot, hit, kill"). Part: workspace.Projectiles (Card, Owner, Target); chain = vfx (Owner).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.Harpoon

local Card = {}

local function placeholder(P)
	return function(cf: CFrame): BasePart
		local root = Instance.new("Part")
		root.Size = Vector3.new(0.4, 0.4, 3.2)
		root.Color = Color3.fromRGB(90, 95, 110)
		root.Material = Enum.Material.Metal
		root.CFrame = cf
		local hook = Instance.new("Part")
		hook.Name = "Hook"
		hook.Size = Vector3.new(1.6, 0.3, 0.6)
		hook.Color = Color3.fromRGB(220, 225, 235)
		hook.Material = Enum.Material.Metal
		hook.CFrame = cf * CFrame.new(0, 0, -1.7)
		P.Weld(root, hook)
		return root
	end
end

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart
	local fwd = P.Flat(c.CFrame.LookVector)
	local target = P.PickTarget(c.Position, fwd, kart, CFG.ConeDeg, CFG.Range)
	local dir = fwd
	local speed = CFG.Speed + math.max(c.AssemblyLinearVelocity:Dot(fwd), 0)
	if target then
		dir = (CFG.Lead and P.LeadDir(c.Position, target, speed)) or P.Flat(target.Chassis.Position - c.Position)
	end
	local start = c.Position + dir * (4 * (kart:GetAttribute("ScaleMult") or 1))
	local g = P.Ground(start)
	start = Vector3.new(start.X, (g or c.Position.Y) + CFG.Height, start.Z)
	local part = P.Body("Harpoon", CFrame.lookAt(start, start + dir), placeholder(P))
	P.Prepare(part)
	part:SetAttribute("Card", "Harpoon")
	part:SetAttribute("Owner", kart.Name)
	if target then
		part:SetAttribute("Target", target.Name)
	end
	local move = P.Mover(part)
	move(dir * speed, dir)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)
	ctx.fx("HarpoonFly", part)

	local proj = { Kind = "Harpoon", Part = part, Owner = kart, Dir = dir, Last = start, Traveled = 0, Target = target }
	function proj:Step(dt: number): boolean
		local pos = self.Part.Position
		local from = self.Last
		self.Last = pos
		self.Traveled += (pos - from).Magnitude
		self.Dir = P.Home(self.Dir, pos, self.Target, speed, CFG.HomingDeg * dt)
		local ray = P.Cast(from, pos + self.Dir * 1.5)
		if ray and ray.Normal.Y < 0.55 then
			ctx.fx("CardHit", "Harpoon", ray.Position, nil)
			return false
		elseif ray then
			pos = Vector3.new(pos.X, ray.Position.Y + CFG.Height, pos.Z) -- slope: hug it
		end
		if P.ShootMines(from, pos, 3) then
			return false
		end
		local victim = P.HitKart(from, pos, CFG.HitRadius, self.Owner)
		if victim then
			local vc = victim:FindFirstChild("Chassis")
			local hitPos = vc and vc.Position or pos
			ctx.fx("CardHit", "Harpoon", hitPos, victim)
			local applied = P.Damage(victim, self.Owner, CFG.Damage, "Harpoon", { Pos = hitPos })
			if applied then
				local stolen = 0
				if self.Owner.Parent then
					stolen = ctx.Coins.Steal(victim, self.Owner, CFG.StealFrac)
				end
				self.Owner:SetAttribute("LastSteal", stolen)
				print(("[Card] harpoon %s → %s stole %d"):format(self.Owner.Name, victim.Name, stolen))
			end
			return false
		end
		if self.Traveled >= CFG.Range then
			return false
		end
		local gy = P.Ground(pos, 4, 30)
		local vy = gy and math.clamp((gy + CFG.Height - pos.Y) * 12, -30, 60) or -20
		move(self.Dir * speed + Vector3.new(0, vy, 0), self.Dir)
		return true
	end
	P.Add(proj)
	return true
end

return Card
