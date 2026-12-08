--!nonstrict
-- BlackHole "Black Hole" (Legendary, v5 Daniil 04.11): a slow sphere (Speed) flies straight ahead with a weak flat
-- homing (≤ TurnDeg deg/s) toward the nearest rival in the cone ahead. Explodes on touching a rival or a wall, or
-- after Life: Damage (999 = kill) to every rival within BlastRadius. Never hurts the shooter. No pull (Daniil).
-- Body: server part (template Assets.Cards.BlackHole if vfx made one, else a Neon placeholder), LinearVelocity.
-- Fx: BlackHoleSpawn(kart, orb) — the client follows the orb part itself; BlackHoleExplode(pos, radius).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.BlackHole

local Card = {}

local function placeholder(cf: CFrame): BasePart
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * CFG.Radius * 2
	p.Color = Color3.fromRGB(130, 50, 255)
	p.Material = Enum.Material.Neon
	p.Transparency = 0.35
	p.CFrame = cf
	local core = Instance.new("Part")
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.one * CFG.Radius * 1.3
	core.Color = Color3.new(0, 0, 0)
	core.Material = Enum.Material.SmoothPlastic
	core.CFrame = cf
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = p, core
	w.Parent = core
	core.Parent = p
	return p
end

function Card.Fire(kart: Model, ctx, aim: Model?)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart
	local dir = P.Flat(c.CFrame.LookVector)
	local scale = kart:GetAttribute("ScaleMult") or 1
	local start = c.Position + dir * (5 * scale)
	local g = P.Ground(start)
	start = Vector3.new(start.X, (g or c.Position.Y) + CFG.Height, start.Z)
	local speed = CFG.Speed
	local part = P.Body("BlackHole", CFrame.lookAt(start, start + dir), placeholder)
	P.Prepare(part)
	part:SetAttribute("Card", "BlackHole")
	part:SetAttribute("Owner", kart.Name)
	local move = P.Mover(part)
	move(dir * speed, dir)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)
	ctx.fx("BlackHoleSpawn", kart, part)

	local half = CFG.ConeDeg * 0.5
	local h = { Kind = "BlackHole", Part = part, Owner = kart, Dir = dir, Last = start, Target = aim } -- v7: lock frame target
	local function explode(pos: Vector3, direct: Model?)
		ctx.fx("BlackHoleExplode", pos, CFG.BlastRadius)
		ctx.Placeholder("BlackHoleExplode", pos, CFG.BlastRadius, 0.5, Color3.fromRGB(130, 50, 255))
		local hit = P.Blast(pos, CFG.BlastRadius, h.Owner, CFG.Damage, "BlackHole", direct)
		print(("[Card] black hole exploded at %s, hit %d"):format(tostring(pos), #hit))
		if #hit >= 2 then
			ctx.Feed(("BLACK HOLE! %s x%d"):format(ctx.NameOf(h.Owner), #hit))
		end
	end
	function h:Step(dt: number): boolean
		local pos = self.Part.Position
		local from = self.Last
		self.Last = pos
		if os.clock() - self.Born > CFG.Life then
			explode(pos)
			return false
		end
		local ray = P.Cast(from, pos + self.Dir * CFG.Radius)
		if ray and ray.Normal.Y < 0.55 then
			explode(ray.Position)
			return false
		end
		P.ShootMines(from, pos, CFG.Radius + 1, self.Owner)
		local victim = P.HitKart(from, pos, CFG.HitRadius, self.Owner)
		if victim then
			explode(pos, victim)
			return false
		end
		if not (self.Target and P.InCone(pos, self.Dir, self.Target, half + 15, CFG.Range * 1.2)) then
			self.Target = P.PickTarget(pos, self.Dir, self.Owner, half, CFG.Range)
		end
		self.Dir = P.Home(self.Dir, pos, self.Target, speed, CFG.TurnDeg * dt)
		local gy = P.Ground(pos, 4, 30)
		local vy = gy and math.clamp((gy + CFG.Height - pos.Y) * 8, -30, 30) or 0
		move(self.Dir * speed + Vector3.new(0, vy, 0), self.Dir)
		return pos.Y > -50
	end
	P.Add(h)
	return true
end

return Card
