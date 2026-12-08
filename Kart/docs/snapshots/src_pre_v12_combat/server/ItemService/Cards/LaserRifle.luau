--!nonstrict
-- LaserRifle "Laser Rifle" (Rare, v9 skills v6, shot forward): Charge s (kart attribute Charging, Fx.LaserCharge),
-- then ONE instant beam along the kart's CURRENT nose (no auto-aim) from CardConfig.Muzzle(chassis, MuzzleExtra) to the
-- first wall / ramp (raycast, cars are not in the ray). It passes through cars: every rival whose chassis box is within
-- HitRadius of the line takes Damage (a kill). Mines on the line pop. Fx.LaserFire(kart, endPos, hits).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CardConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig"))
local CFG = CardConfig.Cards.LaserRifle

local Card = {}

-- rivals on the segment a→b, nearest the muzzle first
local function onLine(P, kart: Model, a: Vector3, b: Vector3): { { Kart: Model, Chassis: BasePart, Along: number } }
	local out = {}
	local dir = (b - a).Unit
	for _, e in P.Karts() do
		local k = e.Kart
		if k ~= kart and k.Name ~= kart.Name and P.SegBoxDist(a, b, e.Chassis) <= CFG.HitRadius then
			table.insert(out, { Kart = k, Chassis = e.Chassis, Along = (e.Chassis.Position - a):Dot(dir) })
		end
	end
	table.sort(out, function(x, y)
		return x.Along < y.Along
	end)
	return out
end

-- SegBoxDist samples every 0.5 studs up to 32 steps: split the long beam into ≤ 16-stud pieces
local function hitsOnBeam(P, kart: Model, a: Vector3, b: Vector3)
	local len = (b - a).Magnitude
	local n = math.max(1, math.ceil(len / 16))
	local seen, out = {}, {}
	for i = 0, n - 1 do
		local p0, p1 = a:Lerp(b, i / n), a:Lerp(b, (i + 1) / n)
		for _, h in onLine(P, kart, p0, p1) do
			if not seen[h.Kart] then
				seen[h.Kart] = true
				table.insert(out, h)
			end
		end
	end
	return out
end
Card.HitsOnBeam = hitsOnBeam

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	kart:SetAttribute("Charging", true)
	ctx.fx("LaserCharge", kart)
	task.delay(CFG.Charge, function()
		kart:SetAttribute("Charging", false)
		local c = kart.Parent and ctx.Alive(kart) and kart:FindFirstChild("Chassis") :: BasePart?
		if not (c and ctx.Round.IsLive()) then
			return
		end
		local a, dir = CardConfig.Muzzle(c, CFG.MuzzleExtra)
		local ray = P.Cast(a, a + dir * CFG.Range)
		local b = ray and ray.Position or (a + dir * CFG.Range)
		P.ShootMines(a, b, CFG.HitRadius, kart)
		local hits = hitsOnBeam(P, kart, a, b)
		local list = {}
		for _, h in hits do
			table.insert(list, h.Kart)
		end
		ctx.fx("LaserFire", kart, b, list)
		for _, h in hits do
			P.Damage(h.Kart, kart, CFG.Damage, "LaserRifle", { Pos = h.Chassis.Position })
		end
		if #hits > 0 then
			print(("[Card] laser %s hit %d"):format(kart.Name, #hits))
		end
	end)
	return true
end

return Card
