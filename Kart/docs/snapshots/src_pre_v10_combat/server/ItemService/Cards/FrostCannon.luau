--!nonstrict
-- FrostCannon (Common): a short charge (ChargeTime, attribute Charging, Fx.FrostCharge), then ONE slow, visible ice
-- ball (Speed + the shooter's forward speed; Daniil 04.11 14:59: "the shot is too fast") from the kart's current
-- muzzle. v7 (Daniil 04.11 16:34): NO aim assist — no target pick, no lead, no homing: the ball flies dead straight
-- along the kart's nose. No damage (v6): the victim freezes for 1.5 s (RoundService.Status.Freeze); ram it to kill.
-- The ball is a server part (invisible; the client draws FxCards/FrostCannon Orb on it via FrostShot's 4th arg), so
-- what the player sees is where it really is. Shoots mines down.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CardConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig"))
local CFG = CardConfig.Cards.FrostCannon

local Card = {}

local function body(cf: CFrame): BasePart
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * 1.6
	p.Transparency = 1 -- the look is the client's Orb template
	p.CFrame = cf
	return p
end

local function launch(kart: Model, ctx, c: BasePart)
	local P = ctx.P
	local from, fwd = CardConfig.Muzzle(c)
	local speed = CFG.Speed + math.max(c.AssemblyLinearVelocity:Dot(fwd), 0)
	local dir = fwd -- straight along the nose (v7)
	local part = body(CFrame.lookAt(from, from + dir))
	P.Prepare(part)
	part.Name = "FrostCannon"
	part:SetAttribute("Card", "FrostCannon")
	part:SetAttribute("Owner", kart.Name)
	local move = P.Mover(part)
	move(dir * speed, dir)
	part.Parent = P.Folder
	part:SetNetworkOwner(nil)
	ctx.fx("FrostShot", kart, from, dir, part)
	local hover = from.Y - (P.Ground(from, 4, 30) or from.Y - 1.2) -- launch height over the floor
	local b = { Kind = "FrostShot", Part = part, Owner = kart, Dir = dir, Last = from, Traveled = 0 }
	function b:Step(_dt: number): boolean
		local pos = self.Part.Position
		local prev = self.Last
		self.Last = pos
		if P.ShootMines(prev, pos, 3, self.Owner) then
			ctx.fx("FrostHit", pos, nil)
			return false
		end
		local victim = P.HitKart(prev, pos, CFG.HitRadius, self.Owner)
		if victim then
			local vc = victim:FindFirstChild("Chassis")
			local hp = vc and vc.Position or pos
			ctx.fx("FrostHit", hp, victim)
			local shielded = victim:GetAttribute("Shield") == true -- the MiniTank shield eats the freeze too
			local applied, out = P.Damage(victim, self.Owner.Parent and self.Owner or nil, CFG.Damage, "FrostCannon", { Pos = hp })
			if applied and not out and not shielded then
				ctx.Round.Status.Freeze(victim, CFG.FreezeTime)
			end
			return false
		end
		local ray = P.Cast(prev, pos + self.Dir * 0.8)
		if ray and ray.Normal.Y < 0.55 then
			ctx.fx("FrostHit", ray.Position, nil)
			return false
		end
		self.Traveled += (pos - prev).Magnitude
		if self.Traveled >= CFG.Range then
			return false
		end
		-- keep the ball at its launch height over the floor (ramps): soft vertical correction only
		local gy = P.Ground(pos, 4, 30)
		local vy = gy and math.clamp((gy + hover - pos.Y) * 8, -20, 20) or 0
		move(self.Dir * speed + Vector3.new(0, vy, 0), self.Dir)
		return true
	end
	P.Add(b)
end

function Card.Fire(kart: Model, ctx)
	kart:SetAttribute("Charging", true)
	ctx.fx("FrostCharge", kart, CFG.ChargeTime)
	task.delay(CFG.ChargeTime, function()
		kart:SetAttribute("Charging", false)
		local c = kart.Parent and ctx.Alive(kart) and kart:FindFirstChild("Chassis") :: BasePart?
		if c and ctx.Round.IsLive() then
			launch(kart, ctx, c)
		end
	end)
	return true
end

return Card
