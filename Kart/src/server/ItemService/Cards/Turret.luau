--!nonstrict
-- Turret (Rare, Daniil 04.11 14:59; rarity: lead): deploys a static turret beside / behind the kart for Life s. It
-- turns to the nearest rival in Range with a clear line and fires MachineGun bullets (Damage, FireRate per s, light
-- homing). It has HP: any shot / blast crossing it (Projectiles.ShootMines, hammer, meteors) takes HitDamage off;
-- the owner's own shots never hit it. Body: template Assets.Cards.Turret if vfx made one, else a part-built placeholder.
-- Fx: TurretSpawn(turret), MachineGunShot(nil, from, dir, speed) per bullet, TurretDestroyed(pos) (HP 0 or expired).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CardConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig"))
local CFG = CardConfig.Cards.Turret
local MachineGun = require(script.Parent:WaitForChild("MachineGun"))

local Card = {}

local rgb = Color3.fromRGB

local function part(parent: Instance?, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, true
	p.Parent = parent
	return p
end

-- placeholder in the roster's toy style: dark base, coloured body, a "Head" (turns) with a barrel
local function placeholder(cf: CFrame): BasePart
	local base = part(nil, Vector3.new(1.2, 3.6, 3.6), cf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(45, 45, 60), nil, Enum.PartType.Cylinder)
	part(base, Vector3.new(1.6, 1.4, 1.6), cf * CFrame.new(0, 1.7, 0), rgb(70, 160, 255))
	local head = part(base, Vector3.new(1.8, 1.2, 2), cf * CFrame.new(0, CFG.MuzzleHeight, 0), rgb(240, 240, 250))
	head.Name = "Head"
	local barrel = part(head, Vector3.new(0.5, 0.5, 1.8), cf * CFrame.new(0, CFG.MuzzleHeight, -1.8), rgb(30, 30, 40), Enum.Material.Metal)
	barrel.Name = "Barrel"
	part(barrel, Vector3.new(0.3, 0.3, 0.2), cf * CFrame.new(0, CFG.MuzzleHeight, -2.75), rgb(255, 200, 60), Enum.Material.Neon)
	return base
end

-- nearest rival in Range with a clear line from the muzzle
local function pick(P, pos: Vector3, owner: Model): Model?
	local best, bd = nil, CFG.Range
	for _, e in P.Karts() do
		if e.Kart ~= owner then
			local d = (e.Chassis.Position - pos).Magnitude
			if d < bd and not P.Cast(pos, e.Chassis.Position) then
				best, bd = e.Kart, d
			end
		end
	end
	return best
end

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart
	local fwd = P.Flat(c.CFrame.LookVector)
	local right = fwd:Cross(Vector3.yAxis)
	-- beside the kart on the right, a little behind its centre (sizes from the real chassis: karts rescale)
	local spot = c.Position + right * (c.Size.X * 0.5 + CFG.SideGap + 1.8) - fwd * CFG.BackGap
	local gy = P.Ground(spot, 6, 30) or (c.Position.Y - c.Size.Y)
	local at = Vector3.new(spot.X, gy, spot.Z)
	local root = P.Body("Turret", CFrame.lookAt(at, at + fwd), placeholder)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
	root.Anchored = true
	root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
	root:SetAttribute("Card", "Turret")
	root:SetAttribute("Owner", kart.Name)
	root:SetAttribute("HP", CFG.HP)
	root.Parent = P.Folder
	ctx.fx("TurretSpawn", root)
	local head = root:FindFirstChild("Head", true) :: BasePart?
	local headOffset = head and root.CFrame:ToObjectSpace(head.CFrame) or nil
	local headParts = {}
	if head then
		for _, d in head:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(headParts, { d, head.CFrame:ToObjectSpace(d.CFrame) })
			end
		end
	end
	local muzzleY = at.Y + CFG.MuzzleHeight

	local t = { Kind = "Turret", Part = root, Owner = kart, HP = CFG.HP, NextShot = 0, HitRadius = 1 }
	local function die(pos: Vector3, reason: string)
		t.Dead = true
		ctx.fx("TurretDestroyed", pos)
		print(("[Card] turret of %s gone (%s)"):format(kart.Name, reason))
		if root.Parent then
			root:Destroy()
		end
	end
	function t:Pop(shot: boolean)
		if self.Dead then
			return
		end
		if not shot then
			die(root.Position, "removed")
			return
		end
		self.HP -= CFG.HitDamage
		root:SetAttribute("HP", math.max(self.HP, 0))
		ctx.fx("CardHit", "MachineGun", root.Position + Vector3.new(0, 1.5, 0), nil)
		if self.HP <= 0 then
			die(root.Position, "destroyed")
		end
	end
	function t:Step(_dt: number): boolean
		if self.Dead then
			return false
		end
		if os.clock() - self.Born > CFG.Life or not ctx.Round.IsLive() then
			die(root.Position, "expired")
			return false
		end
		local muzzle = Vector3.new(at.X, muzzleY, at.Z)
		local target = pick(P, muzzle, kart)
		if not target then
			return true
		end
		local tc = target:FindFirstChild("Chassis") :: BasePart
		local aim = P.LeadDir(muzzle, target, CFG.Speed, true) or (tc.Position - muzzle).Unit
		local flat = P.Flat(aim)
		if head and headOffset then
			local hcf = CFrame.lookAt(root.CFrame:ToWorldSpace(headOffset).Position, root.CFrame:ToWorldSpace(headOffset).Position + flat)
			head.CFrame = hcf
			for _, e in headParts do
				e[1].CFrame = hcf * e[2]
			end
		end
		local now = os.clock()
		if now >= self.NextShot then
			self.NextShot = now + 1 / CFG.FireRate
			local from = muzzle + flat * 2.8
			ctx.fx("MachineGunShot", nil, from, aim, CFG.Speed)
			MachineGun.Bullet(ctx, kart, from, aim, CFG.Speed, target, {
				Damage = CFG.Damage, Card = "Turret", HomingDeg = CFG.HomingDeg, Range = CFG.Range * 1.3,
			})
		end
		return true
	end
	P.Add(t)
	table.insert(P.Mines, t)
	return true
end

return Card
