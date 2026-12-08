--!nonstrict
-- ChainLightning "Chain Lightning" (Epic, v9 skills v6, homing): instant. Target 1 = the shared CardTarget pick (the
-- lock frame's car: nearest rival in the ±ConeDeg/2 cone, ≤ Range). Then the bolt jumps Jumps times, each time to the
-- rival nearest the LAST one (flat ≤ JumpRange, not already in the chain, never the caster / dead / Invulnerable).
-- Every car in the chain takes Damage (a kill); the damage lands with the visual hop (i × Hop s).
-- Fx.ChainLightning(kart, targets) (ordered list of Models; nobody ahead → one Vector3 on the ground, no damage).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CFG = require(Shared:WaitForChild("CardConfig")).Cards.ChainLightning
local CardTarget = require(Shared:WaitForChild("CardTarget"))

local Card = {}

local function ok(kart: Model, k: Model): boolean
	return k ~= kart and k.Name ~= kart.Name and k:GetAttribute("Invulnerable") ~= true
		and k:GetAttribute("Dead") ~= true and k:GetAttribute("Alive") == true
end

-- ordered chain starting at `first` (Models)
function Card.Chain(kart: Model, first: Model, list): { Model }
	local chain = { first }
	local used = { [first] = true }
	local last = first:FindFirstChild("Chassis") :: BasePart?
	for _ = 1, CFG.Jumps do
		if not last then
			break
		end
		local best, bd, bc = nil, CFG.JumpRange, nil
		for _, e in list do
			if not used[e.Kart] and ok(kart, e.Kart) then
				local d = e.Chassis.Position - last.Position
				local flat = Vector3.new(d.X, 0, d.Z).Magnitude
				if flat <= bd and math.abs(d.Y) < 30 then
					best, bd, bc = e.Kart, flat, e.Chassis
				end
			end
		end
		if not best then
			break
		end
		used[best] = true
		table.insert(chain, best)
		last = bc
	end
	return chain
end

function Card.Fire(kart: Model, ctx, aim: Model?)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if not c then
		return false
	end
	local list = P.Karts()
	local first = aim or CardTarget.Pick("ChainLightning", kart, c, list)
	if not first then
		local fwd = P.Flat(c.CFrame.LookVector)
		local q = c.Position + fwd * CFG.Ahead
		local gy = P.Ground(q, 6, 30)
		ctx.fx("ChainLightning", kart, { Vector3.new(q.X, gy or (c.Position.Y - 1), q.Z) })
		return true
	end
	local chain = Card.Chain(kart, first, list)
	ctx.fx("ChainLightning", kart, chain)
	for i, v in chain do
		task.delay((i - 1) * CFG.Hop + 0.03, function()
			local vc = v.Parent and v:FindFirstChild("Chassis")
			if vc and ctx.Round.IsLive() then
				P.Damage(v, kart.Parent and kart or nil, CFG.Damage, "ChainLightning", { Pos = vc.Position })
			end
		end)
	end
	print(("[Card] chain %s -> %d"):format(kart.Name, #chain))
	return true
end

return Card
