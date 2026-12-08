--!nonstrict
-- Rocket "Rocket" (Common, v10 skills v6, projectile forward): ONE big rocket straight along the nose, no homing.
-- Server carrier = an invisible part (FxCards.Rocket draws the rocket on it, heading = its motion), ground-hugging at
-- Height, Speed (never slower than the shooter + 20). Explodes on a rival's chassis box (≤ HitRadius), a wall, a mine /
-- turret on its path, or after Life: Damage to every rival within BlastRadius (box), never the shooter.
-- Fx: RocketFire(kart, rocket) once, RocketBoom(pos, BlastRadius) on the blast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.Rocket

local Card = {}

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
	local speed = math.max(CFG.Speed, c.AssemblyLinearVelocity:Dot(dir) + 20)
	local part = Instance.new("Part")
	part.Name = "Rocket"
	part.Size = Vector3.new(1, 1, 2)
	part.Transparency = 1
	part.CFrame = CFrame.lookAt(start, start + dir)
	P.Prepare(part)
	part:SetAttribute("Card", "Rocket")
	part:SetAttribute("Owner", kart.Name)
	local move = P.Mover(part)
	move(dir * speed, dir)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)
	ctx.fx("RocketFire", kart, part)

	local r = { Kind = "Rocket", Part = part, Owner = kart, Dir = dir, Last = start }
	local function explode(pos: Vector3, direct: Model?, why: string)
		ctx.fx("RocketBoom", pos, CFG.BlastRadius)
		local hit = P.Blast(pos, CFG.BlastRadius, r.Owner, CFG.Damage, "Rocket", direct)
		print(("[Card] rocket %s boom (%s), hit %d at %s"):format(kart.Name, why, #hit, tostring(pos)))
	end
	function r:Step(_dt: number): boolean
		local pos = self.Part.Position
		local from = self.Last
		self.Last = pos
		if os.clock() - self.Born > CFG.Life then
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
		local gy = P.Ground(pos, 4, 30)
		local vy = gy and math.clamp((gy + CFG.Height - pos.Y) * 10, -30, 40) or -20
		move(self.Dir * speed + Vector3.new(0, vy, 0), self.Dir)
		return pos.Y > -50
	end
	P.Add(r)
	return true
end

return Card
