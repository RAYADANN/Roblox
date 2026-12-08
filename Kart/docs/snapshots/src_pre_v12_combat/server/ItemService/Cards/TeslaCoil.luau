--!nonstrict
-- TeslaCoil "Tesla Coil" (Rare, v10 skills v6, deploys itself): a coil BackGap studs behind the kart for Life s. From
-- FirstZap on, every ZapEvery s it strikes the nearest rival whose chassis box is within Radius (flat) and in sight of
-- the orb (OrbY): Damage per zap (2 = a kill). Never the owner or a respawn-protected car. It has HP like the Turret:
-- it sits in Projectiles.Mines with Kind "Turret" (= "a placed object with HP": rivals' bullets / blasts call Pop(true)
-- = −HitDamage, the owner's own shots never hit it; Card = "TeslaCoil" tells them apart).
-- Server object = an anchored stub part, pivot at its centre (FxCards.TeslaCoil hides it locally and finds the floor
-- with a ray). Fx: TeslaSpawn(model), TeslaZap(model, targetKart) per zap, TeslaEnd(model) (expired / broken); the stub
-- is removed EndDelay s after TeslaEnd so the event still finds it on the clients.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.TeslaCoil

local Card = {}
local END_DELAY = 1.0

-- nearest rival within Radius of the coil (flat, from the chassis box) with a clear line from the orb
local function pick(P, base: Vector3, orb: Vector3, owner: Model): (Model?, BasePart?)
	local best, bc, bd = nil, nil, math.huge
	for _, e in P.Karts() do
		local k = e.Kart
		if k ~= owner and k.Name ~= owner.Name and k:GetAttribute("Invulnerable") ~= true then
			local d = P.FlatBoxDist(e.Chassis, base)
			if d <= CFG.Radius and d < bd and math.abs(e.Chassis.Position.Y - base.Y) < CFG.Radius
				and not P.Cast(orb, e.Chassis.Position) then
				best, bc, bd = k, e.Chassis, d
			end
		end
	end
	return best, bc
end

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if not c then
		return false
	end
	local fwd = P.Flat(c.CFrame.LookVector)
	local spot = c.Position - fwd * (c.Size.Z * 0.5 + CFG.BackGap)
	local gy = P.Ground(spot, 6, 30) or (c.Position.Y - c.Size.Y)
	local base = Vector3.new(spot.X, gy, spot.Z)
	local stub = Instance.new("Part")
	stub.Name = "TeslaCoil"
	stub.Size = CFG.Size
	stub.CFrame = CFrame.lookAt(base, base + fwd) + Vector3.new(0, CFG.Size.Y * 0.5, 0)
	stub.Anchored = true
	stub.CanCollide, stub.CanQuery, stub.CanTouch, stub.CastShadow = false, false, false, false
	stub.Material = Enum.Material.Neon
	stub.Color = Color3.fromRGB(120, 220, 255)
	stub.Transparency = 0.4 -- placeholder look if FxCards.TeslaCoil is missing (it hides the stub)
	stub:SetAttribute("Card", "TeslaCoil")
	stub:SetAttribute("Owner", kart.Name)
	stub:SetAttribute("HP", CFG.HP)
	stub.Parent = P.Folder
	ctx.fx("TeslaSpawn", stub)
	local orb = base + Vector3.new(0, CFG.OrbY, 0)

	local t = { Kind = "Turret", Card = "TeslaCoil", Part = stub, Owner = kart, HP = CFG.HP, HitRadius = CFG.HitRadius,
		NextZap = os.clock() + CFG.FirstZap, Zaps = 0 }
	local function die(reason: string)
		if t.Dead then
			return
		end
		t.Dead = true
		t.Part = nil -- Projectiles must not destroy it at once: TeslaEnd has to reach the clients first
		ctx.fx("TeslaEnd", stub)
		Debris:AddItem(stub, END_DELAY)
		print(("[Card] tesla of %s gone (%s), zaps %d"):format(kart.Name, reason, t.Zaps))
	end
	function t:Pop(shot: boolean)
		if self.Dead then
			return
		end
		if not shot then
			die("removed")
			return
		end
		self.HP -= CFG.HitDamage
		stub:SetAttribute("HP", math.max(self.HP, 0))
		ctx.fx("CardHit", "MachineGun", stub.Position, nil)
		if self.HP <= 0 then
			die("destroyed")
		end
	end
	function t:Step(_dt: number): boolean
		if self.Dead then
			return false
		end
		if os.clock() - self.Born > CFG.Life or not ctx.Round.IsLive() or not stub.Parent then
			die("expired")
			return false
		end
		local now = os.clock()
		if now < self.NextZap then
			return true
		end
		local target, tc = pick(P, base, orb, kart)
		if not target then
			return true -- nobody in range: zap as soon as someone comes in
		end
		self.NextZap = now + CFG.ZapEvery
		self.Zaps += 1
		ctx.fx("TeslaZap", stub, target)
		P.Damage(target, kart.Parent and kart or nil, CFG.Damage, "TeslaCoil", { Pos = tc.Position })
		return true
	end
	P.Add(t)
	table.insert(P.Mines, t)
	return true
end

return Card
