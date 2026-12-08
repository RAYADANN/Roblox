--!nonstrict
-- HomingRockets "Rocket Salvo" (Epic, v5 Daniil 04.11): a fan of 6 rockets forward (±25°). After HomingDelay each
-- rocket turns (≤ TurnDeg deg/s) toward the nearest rival in the cone around its heading; nobody there = straight on.
-- Explodes on a kart or a wall (or at the end of Life): Damage to every rival within BlastRadius, never the shooter.
-- Bodies: server parts (template Assets.Cards.HomingRockets if vfx made one, else a Neon placeholder), LinearVelocity.
-- Fx: RocketLaunch(kart, rockets) once per salvo, RocketExplode(pos) per rocket.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.HomingRockets

local Card = {}

local function placeholder(cf: CFrame): BasePart
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.6, 0.6, 2)
	p.Color = Color3.fromRGB(255, 140, 40)
	p.Material = Enum.Material.Neon
	p.CFrame = cf
	return p
end

local function rotY(v: Vector3, deg: number): Vector3
	return CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(v)
end

-- current target for a rocket: keep the lock while it stays within ConeDeg/2 + 25° of the heading, else pick the
-- nearest in its own cone
local function retarget(P, r, pos: Vector3)
	local half = CFG.ConeDeg * 0.5
	if r.Target and P.InCone(pos, r.Dir, r.Target, half + 25, CFG.Range * 1.3) then
		return
	end
	r.Target = P.PickTarget(pos, r.Dir, r.Owner, half, CFG.Range)
end

local function spawnRocket(ctx, kart: Model, c: BasePart, i: number, speed: number, target: Model?)
	local P = ctx.P
	local fwd = P.Flat(c.CFrame.LookVector)
	local n = CFG.Count
	local ang = n > 1 and (-CFG.SpreadDeg + (i - 1) * (2 * CFG.SpreadDeg / (n - 1))) or 0
	local dir = rotY(fwd, ang)
	local scale = kart:GetAttribute("ScaleMult") or 1
	local right = fwd:Cross(Vector3.yAxis)
	local start = c.Position + fwd * (3.5 * scale) + right * (ang / CFG.SpreadDeg) * 1.2 * scale
	local g = P.Ground(start)
	start = Vector3.new(start.X, (g or c.Position.Y) + CFG.Height, start.Z)
	local part = P.Body("HomingRockets", CFrame.lookAt(start, start + dir), placeholder)
	P.Prepare(part)
	part:SetAttribute("Card", "HomingRockets")
	part:SetAttribute("Owner", kart.Name)
	local move = P.Mover(part)
	move(dir * speed, dir)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)

	local r = { Kind = "HomingRockets", Part = part, Owner = kart, Dir = dir, Last = start, Target = target }
	local function explode(pos: Vector3, direct: Model?)
		ctx.fx("RocketExplode", pos)
		local hit = P.Blast(pos, CFG.BlastRadius, r.Owner, CFG.Damage, "HomingRockets", direct)
		if #hit > 0 then
			print(("[Card] rocket hit %d at %s"):format(#hit, tostring(pos)))
		end
	end
	function r:Step(dt: number): boolean
		local pos = self.Part.Position
		local from = self.Last
		self.Last = pos
		local age = os.clock() - self.Born
		if age > CFG.Life then
			explode(pos)
			return false
		end
		local ray = P.Cast(from, pos + self.Dir * 1)
		if ray and ray.Normal.Y < 0.55 then
			explode(ray.Position)
			return false
		end
		if P.ShootMines(from, pos, 2, self.Owner) then
			explode(pos)
			return false
		end
		local victim = P.HitKart(from, pos, CFG.HitRadius, self.Owner)
		if victim then
			local vc = victim:FindFirstChild("Chassis")
			explode(vc and vc.Position or pos, victim)
			return false
		end
		if age >= CFG.HomingDelay then
			retarget(P, self, pos)
			self.Dir = P.Home(self.Dir, pos, self.Target, speed, CFG.TurnDeg * dt)
		end
		-- height: hug the ground; close to the locked target, match its chassis height (ramps, ledges)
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
	P.Add(r)
	return part
end

function Card.Fire(kart: Model, ctx, aim: Model?)
	local c = kart:FindFirstChild("Chassis") :: BasePart
	local fwd = ctx.P.Flat(c.CFrame.LookVector)
	-- never slower than the shooter, or he drives into his own salvo
	local speed = math.max(CFG.Speed, c.AssemblyLinearVelocity:Dot(fwd) + 20)
	-- salvo lock: the nearest rival in the cone around the NOSE (the outer rockets of the fan may not see him in
	-- their own cone); each rocket keeps it while it stays near its heading, else picks its own
	-- v7: aim = the car the lock frame showed (ItemService, shared CardTarget rule)
	local target = aim
	local rockets = {}
	for i = 1, CFG.Count do
		table.insert(rockets, spawnRocket(ctx, kart, c, i, speed, target))
	end
	ctx.fx("RocketLaunch", kart, rockets)
	return true
end

return Card
