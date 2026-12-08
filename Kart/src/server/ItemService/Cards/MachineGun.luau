--!nonstrict
-- MachineGun (Common): 8 bullets forward, 0.08 s apart, auto-aim cone ±14°, 8 damage each (burst 64), Speed + the
-- shooter's forward speed, range 200. Every bullet leaves the kart's CURRENT muzzle (CardConfig.Muzzle: front edge of
-- the chassis, from its real size), so the burst stays on the kart while it drives and turns (Daniil 04.11 14:59).
-- Bullets are simulated points (no part): Fx.MachineGunShot(kart, from, dir, speed) draws the tracer. Each bullet aims
-- at where the nearest rival in the cone will be (lead) and homes on it at HomingDeg/s; a hard dodge still escapes.
-- Card.Bullet is shared with the Turret.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CardConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig"))
local CardTarget = require(ReplicatedStorage.Shared:WaitForChild("CardTarget"))
local CFG = CardConfig.Cards.MachineGun

local Card = {}

-- opts (all optional): Damage, Card (id for feed / Fx), HomingDeg, Range
function Card.Bullet(ctx, owner: Model, from: Vector3, dir: Vector3, speed: number, target: Model?, opts: any?)
	local P = ctx.P
	opts = opts or {}
	local dmg, card = opts.Damage or CFG.Damage, opts.Card or "MachineGun"
	local homing, range = opts.HomingDeg or CFG.HomingDeg, opts.Range or CFG.Range
	local b = { Kind = "Bullet", Owner = owner, Pos = from, Dir = dir, Speed = speed, Traveled = 0, Target = target }
	function b:Step(dt: number): boolean
		self.Dir = P.Home(self.Dir, self.Pos, self.Target, self.Speed, homing * dt, true)
		local step = self.Speed * dt
		local to = self.Pos + self.Dir * step
		local ray = P.Cast(self.Pos, to)
		local stop = ray and ray.Position or to
		if P.ShootMines(self.Pos, stop, 3, self.Owner) then
			return false
		end
		local victim = P.HitKart(self.Pos, stop, CFG.HitRadius, self.Owner)
		if victim then
			local c = victim:FindFirstChild("Chassis")
			local pos = c and c.Position or stop
			ctx.fx("CardHit", "MachineGun", pos, victim)
			P.Damage(victim, self.Owner.Parent and self.Owner or nil, dmg, card, { Pos = pos })
			return false
		end
		if ray then
			ctx.fx("CardHit", "MachineGun", ray.Position, nil)
			return false
		end
		self.Pos = to
		self.Traveled += step
		return self.Traveled < range
	end
	P.Add(b)
end

-- aim (v7): the car the lock frame showed (ItemService: CardTarget.Validate / Pick); the burst starts on it
function Card.Fire(kart: Model, ctx, aim: Model?)
	local P = ctx.P
	task.spawn(function()
		local lock: Model? = aim -- the burst stays on its first target while it is inside KeepConeDeg
		for _ = 1, CFG.Bullets do
			local c = kart.Parent and ctx.Alive(kart) and kart:FindFirstChild("Chassis") :: BasePart?
			if not (c and ctx.Round.IsLive()) then
				break
			end
			local from, fwd = CardConfig.Muzzle(c)
			local target = nil
			if lock and P.InCone(c.Position, fwd, lock, CFG.KeepConeDeg, CFG.Range) then
				target = lock
			else
				target = CardTarget.Pick("MachineGun", kart, c, P.Karts())
				lock = target
			end
			local dir = fwd
			local speed = CFG.Speed + math.max(c.AssemblyLinearVelocity:Dot(fwd), 0)
			if target then
				dir = (CFG.Lead and P.LeadDir(from, target, speed, true)) or dir
			end
			ctx.fx("MachineGunShot", kart, from, dir, speed)
			Card.Bullet(ctx, kart, from, dir, speed, target)
			task.wait(CFG.Interval)
		end
	end)
	return true
end

return Card
