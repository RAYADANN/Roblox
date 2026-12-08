--!nonstrict
-- Shotgun "Shotgun" (Common, v10 skills v6, shot forward): a fan of Pellets rays (±SpreadDeg + a little Jitter) along
-- the kart's CURRENT nose, no auto-aim. Each pellet stops at the first rival's chassis box (≤ HitRadius) or wall within
-- Range; nothing past Range. All pellets on one car are summed into ONE Damage call (6 of 9 = 102 = a kill), applied
-- when the tracer gets there (distance / PelletSpeed). Mines / turrets on a pellet's path take a hit.
-- Fx: ShotgunFire(kart, dirs, range) once, ShotgunHit(pos) per pellet that hit a car.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CardConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig"))
local CFG = CardConfig.Cards.Shotgun

local Card = {}
local rng = Random.new()

-- first rival along the pellet a→b: (kart, distance along) or nil
local function firstOnRay(P, kart: Model, list, a: Vector3, dir: Vector3, len: number)
	local b = a + dir * len
	local best, bestAlong = nil, math.huge
	for _, e in list do
		local k = e.Kart
		if k ~= kart and k.Name ~= kart.Name then
			local along = (e.Chassis.Position - a):Dot(dir)
			if along > -e.Chassis.Size.Magnitude and along < len + e.Chassis.Size.Magnitude
				and P.SegDist(a, b, e.Chassis.Position) < CFG.HitRadius + e.Chassis.Size.Magnitude * 0.5 + 0.5
				and P.SegBoxDist(a, b, e.Chassis) <= CFG.HitRadius and along < bestAlong then
				best, bestAlong = e, along
			end
		end
	end
	return best, math.max(bestAlong, 0)
end

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if not c then
		return false
	end
	local top, fwd = CardConfig.Muzzle(c)
	local a = top - Vector3.new(0, c.Size.Y * 0.5, 0) -- hit test at the chassis' centre height (box ±Size.Y/2)
	local n = CFG.Pellets
	local dirs = {}
	for i = 1, n do
		local ang = (n > 1 and (-CFG.SpreadDeg + (i - 1) * (2 * CFG.SpreadDeg / (n - 1))) or 0)
			+ rng:NextNumber(-CFG.Jitter, CFG.Jitter)
		table.insert(dirs, CFrame.Angles(0, math.rad(ang), 0):VectorToWorldSpace(fwd))
	end
	ctx.fx("ShotgunFire", kart, dirs, CFG.Range)
	local list = P.Karts()
	local per = {} -- [Model] = { Chassis, Hits = { pos }, Near = along }
	for _, d in dirs do
		local ray = P.Cast(a, a + d * CFG.Range)
		local len = ray and (ray.Position - a).Magnitude or CFG.Range
		local e, along = firstOnRay(P, kart, list, a, d, len)
		local stop = e and (a + d * along) or (a + d * len)
		P.ShootMines(a, stop, 1, kart)
		if e then
			local rec = per[e.Kart]
			if not rec then
				rec = { Chassis = e.Chassis, Hits = {}, Near = along }
				per[e.Kart] = rec
			end
			-- contact point: where the pellet line meets the box, roughly (a bit inside the near face)
			table.insert(rec.Hits, a + d * math.max(along - e.Chassis.Size.Z * 0.25, 0))
			rec.Near = math.min(rec.Near, along)
		end
	end
	for victim, rec in per do
		task.delay(rec.Near / CFG.PelletSpeed, function()
			for _, pos in rec.Hits do
				ctx.fx("ShotgunHit", pos)
			end
			local amount = CFG.Damage * #rec.Hits
			P.Damage(victim, kart.Parent and kart or nil, amount, "Shotgun", { Pos = rec.Chassis.Position })
			print(("[Card] shotgun %s -> %s %d pellets (%d)"):format(kart.Name, victim.Name, #rec.Hits, amount))
		end)
	end
	return true
end

return Card
