--!nonstrict
-- Firework "Firework Show" (Common, v12 skills v6, arena-wide): Fx.FireworkStart(kart, shells) — rockets fly from the
-- kart's roof to sky bursts (one above each chosen rival, the rest around the caster). After StartDelay a mini rocket
-- dives on each of CountMin..CountMax random rivals anywhere on the arena (never the caster, not respawn-protected):
-- Fx.FireworkStrike(spot, Fall) at the spot the rival will be in Fall s (Lead × velocity), and Fall s later Damage to
-- every rival whose chassis box is within Radius (flat). The marker shows the spot: turning / braking dodges it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.Firework

local Card = {}

local function isCaster(k: Model, kart: Model): boolean
	return k == kart or k.Name == kart.Name
end

local function rivals(P, kart: Model)
	local out = {}
	for _, e in P.Karts() do
		if not isCaster(e.Kart, kart) and e.Kart:GetAttribute("Invulnerable") ~= true then
			table.insert(out, e)
		end
	end
	return out
end

-- CountMin..CountMax random rivals (all of them if fewer)
local function pickTargets(P, kart: Model)
	local list = rivals(P, kart)
	local n = math.min(#list, math.random(CFG.CountMin, CFG.CountMax))
	local out = {}
	for _ = 1, n do
		table.insert(out, table.remove(list, math.random(1, #list)))
	end
	return out
end

local function hit(ctx, kart: Model, pos: Vector3)
	local P = ctx.P
	P.BlastMines(pos, CFG.Radius, kart)
	for _, e in P.Karts() do
		local k = e.Kart
		if not isCaster(k, kart) then
			local dy = e.Chassis.Position.Y - pos.Y
			if P.FlatBoxDist(e.Chassis, pos) <= CFG.Radius and dy > -4 and dy < 12 then
				P.Damage(k, kart.Parent and kart or nil, CFG.Damage, "Firework", { Pos = e.Chassis.Position })
			end
		end
	end
end

local function strike(ctx, kart: Model, e)
	local P = ctx.P
	if not (e.Kart.Parent and e.Kart:GetAttribute("Dead") ~= true and e.Chassis.Parent) then
		return
	end
	local v = e.Chassis.AssemblyLinearVelocity
	local spot = e.Chassis.Position + Vector3.new(v.X, 0, v.Z) * CFG.Fall * CFG.Lead
	local gy = P.Ground(spot, 20, 60)
	if not gy then
		return -- over a pit / outside the arena
	end
	local pos = Vector3.new(spot.X, gy, spot.Z)
	ctx.fx("FireworkStrike", pos, CFG.Fall)
	ctx.Placeholder("FireworkStrike", pos, CFG.Radius, CFG.Fall, Color3.fromRGB(255, 70, 185))
	ctx.Danger(pos, CFG.Radius + 2, CFG.Fall)
	task.delay(CFG.Fall, function()
		if ctx.Round.IsLive() then
			hit(ctx, kart, pos)
		end
	end)
end

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if not c then
		return false
	end
	local targets = pickTargets(P, kart)
	-- sky bursts: one above each target (the mini rockets dive from the nearest burst), the rest around the caster
	local shells = {}
	for _, e in targets do
		local p = e.Chassis.Position
		local gy = P.Ground(p, 6, 40) or (p.Y - 2)
		table.insert(shells, Vector3.new(p.X, gy + CFG.SkyY, p.Z))
	end
	local gy0 = P.Ground(c.Position, 6, 40) or (c.Position.Y - 2)
	for i = #shells + 1, CFG.Shells do
		local a = math.random() * math.pi * 2
		local r = 18 + math.random() * 18
		table.insert(shells, Vector3.new(c.Position.X + math.cos(a) * r, gy0 + CFG.SkyY * (0.85 + math.random() * 0.3), c.Position.Z + math.sin(a) * r))
	end
	ctx.fx("FireworkStart", kart, shells)
	task.spawn(function()
		task.wait(CFG.StartDelay)
		for _, e in targets do
			if not ctx.Round.IsLive() then
				return
			end
			local ok, err = pcall(strike, ctx, kart, e)
			if not ok then
				warn("[Card] Firework", err)
			end
			task.wait(CFG.Stagger)
		end
	end)
	print(("[Card] firework of %s: %d targets"):format(kart.Name, #targets))
	return true
end

return Card
