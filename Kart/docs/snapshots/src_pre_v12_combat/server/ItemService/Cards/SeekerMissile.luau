--!nonstrict
-- SeekerMissile "Seeker Missile" (Rare, v10 skills v6, homing): ONE missile at the car in the lock frame (aim from
-- ItemService = shared CardTarget rule; nobody = straight on). After HomingDelay it turns toward the target's lead point
-- at ≤ TurnDeg deg/s (Projectiles.Home: once the target is > 70° off the heading it flies on — a hard swerve shakes it
-- off). Target dead / respawn-protected → the nearest rival within RetargetDeg of the heading. Contact fuse on a car /
-- wall / mine, or Life: Damage within BlastRadius (box), never the shooter.
-- Server carrier = an invisible part (FxCards.SeekerMissile draws the missile, banks by its turn rate).
-- Fx: SeekerLaunch(kart, missile, target?) once, SeekerBoom(pos) on the blast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.SeekerMissile

local Card = {}

local function valid(t: Model?): boolean
	return t ~= nil and t.Parent ~= nil and t:GetAttribute("Dead") ~= true and t:GetAttribute("Alive") == true
		and t:GetAttribute("Invulnerable") ~= true
end

function Card.Fire(kart: Model, ctx, aim: Model?)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if not c then
		return false
	end
	local dir = P.Flat(c.CFrame.LookVector)
	local start = c.Position + dir * (c.Size.Z * 0.5 + 2.5)
	local g = P.Ground(start, 4, 20)
	start = Vector3.new(start.X, (g or (c.Position.Y - 1)) + CFG.Height, start.Z)
	local speed = math.max(CFG.Speed, c.AssemblyLinearVelocity:Dot(dir) + 20)
	local part = Instance.new("Part")
	part.Name = "SeekerMissile"
	part.Size = Vector3.new(1, 1, 2)
	part.Transparency = 1
	part.CFrame = CFrame.lookAt(start, start + dir)
	P.Prepare(part)
	part:SetAttribute("Card", "SeekerMissile")
	part:SetAttribute("Owner", kart.Name)
	if aim then
		part:SetAttribute("Target", aim.Name)
	end
	local move = P.Mover(part)
	move(dir * speed, dir)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)
	ctx.fx("SeekerLaunch", kart, part, aim)

	local m = { Kind = "SeekerMissile", Part = part, Owner = kart, Dir = dir, Last = start, Target = aim }
	local function explode(pos: Vector3, direct: Model?, why: string)
		ctx.fx("SeekerBoom", pos)
		local hit = P.Blast(pos, CFG.BlastRadius, m.Owner, CFG.Damage, "SeekerMissile", direct)
		print(("[Card] seeker %s boom (%s), hit %d at %s"):format(kart.Name, why, #hit, tostring(pos)))
	end
	function m:Step(dt: number): boolean
		local pos = self.Part.Position
		local from = self.Last
		self.Last = pos
		local age = os.clock() - self.Born
		if age > CFG.Life then
			explode(pos, nil, "life")
			return false
		end
		local ray = P.Cast(from, pos + self.Dir * 1.5)
		if ray and ray.Normal.Y < 0.55 then
			explode(ray.Position, nil, "wall")
			return false
		end
		if P.ShootMines(from, pos, 2, self.Owner) then
			explode(pos, nil, "mine")
			return false
		end
		local victim = P.HitKart(from, pos, CFG.HitRadius, self.Owner)
		if victim then
			local vc = victim:FindFirstChild("Chassis")
			explode(vc and vc.Position or pos, victim, "car")
			return false
		end
		if age >= CFG.HomingDelay then
			if not valid(self.Target) then
				local t = P.PickTarget(pos, self.Dir, self.Owner, CFG.RetargetDeg, CFG.Range)
				if t ~= self.Target then
					self.Target = t
					part:SetAttribute("Target", t and t.Name or nil)
				end
			end
			self.Dir = P.Flat(P.Home(self.Dir, pos, self.Target, speed, CFG.TurnDeg * dt, false))
		end
		local gy = P.Ground(pos, 4, 30)
		local wantY = gy and gy + CFG.Height or pos.Y
		local tc = self.Target and self.Target:FindFirstChild("Chassis")
		if tc and age >= CFG.HomingDelay then
			local d = tc.Position - pos
			if Vector3.new(d.X, 0, d.Z).Magnitude < CFG.ClimbRange then
				wantY = tc.Position.Y
			end
		end
		local vy = math.clamp((wantY - pos.Y) * 10, -30, 40)
		move(self.Dir * speed + Vector3.new(0, vy, 0), self.Dir)
		return pos.Y > -50
	end
	P.Add(m)
	return true
end

return Card
