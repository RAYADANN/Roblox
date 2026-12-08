--!nonstrict
-- SwordRain "Sword Rain" (Mythic, v8 skills v6): Fx.SwordRainStart(kart), then for Duration ~Rate swords a second.
-- Each sword: a rival anywhere on the arena (never the caster, not a respawn-protected one; rivals take turns), the
-- spot = where he will be after the warn time (Lead × velocity) + a little scatter. Fx.SwordPortal(spot, warn) opens
-- the gold portal above it (bots see it as a Danger), after warn (WarnMin..WarnMax s) Fx.SwordStrike(spot): every
-- rival whose chassis box is within Radius (flat) takes Damage (a kill). Turning or braking under the portal dodges.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.SwordRain

local Card = {}

local function isCaster(k: Model, kart: Model): boolean
	return k == kart or k.Name == kart.Name
end

-- the rival who has waited longest for a sword (ties: random)
local function pickRival(P, kart: Model, last: { [string]: number }): any
	local best, bt = nil, math.huge
	for _, e in P.Karts() do
		local k = e.Kart
		if not isCaster(k, kart) and k:GetAttribute("Invulnerable") ~= true then
			local t = (last[k.Name] or 0) + math.random() * 0.01
			if t < bt then
				best, bt = e, t
			end
		end
	end
	return best
end

local function strike(ctx, kart: Model, pos: Vector3)
	local P = ctx.P
	ctx.fx("SwordStrike", pos)
	ctx.Placeholder("SwordStrike", pos, CFG.Radius, 0.2, Color3.fromRGB(255, 205, 40))
	for _, m in P.Mines do
		if not m.Dead and m.Part and not (m.Kind == "Turret" and m.Owner == kart) and (m.Part.Position - pos).Magnitude < CFG.Radius + 1 then
			m:Pop(true)
		end
	end
	for _, e in P.Karts() do
		local k = e.Kart
		if not isCaster(k, kart) then
			local dy = e.Chassis.Position.Y - pos.Y
			if P.FlatBoxDist(e.Chassis, pos) <= CFG.Radius and dy > -4 and dy < 12 then
				ctx.fx("CardHit", "SwordRain", e.Chassis.Position, k)
				P.Damage(k, kart.Parent and kart or nil, CFG.Damage, "SwordRain", { Pos = e.Chassis.Position })
			end
		end
	end
end

local function sword(ctx, kart: Model, last: { [string]: number })
	local P = ctx.P
	local e = pickRival(P, kart, last)
	if not e then
		return
	end
	last[e.Kart.Name] = os.clock()
	local wt = CFG.WarnMin + math.random() * (CFG.WarnMax - CFG.WarnMin)
	local v = e.Chassis.AssemblyLinearVelocity
	local a = math.random() * math.pi * 2
	local r = math.random() * CFG.Scatter
	local spot = e.Chassis.Position + Vector3.new(v.X, 0, v.Z) * wt * CFG.Lead + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
	local gy = P.Ground(spot, 20, 60)
	if not gy then
		return -- over a pit / outside the arena
	end
	local pos = Vector3.new(spot.X, gy, spot.Z)
	ctx.fx("SwordPortal", pos, wt)
	ctx.Placeholder("SwordPortal", pos, CFG.Radius, wt, Color3.fromRGB(255, 205, 40))
	ctx.Danger(pos, CFG.Radius + 2, wt)
	task.delay(wt, function()
		if ctx.Round.IsLive() then
			strike(ctx, kart, pos)
		end
	end)
end

function Card.Fire(kart: Model, ctx)
	ctx.fx("SwordRainStart", kart)
	kart:SetAttribute("SwordRainUntil", workspace:GetServerTimeNow() + CFG.Duration)
	task.spawn(function()
		local last = {}
		local t0 = os.clock()
		local gap = 1 / CFG.Rate
		while os.clock() - t0 < CFG.Duration and ctx.Round.IsLive() and kart.Parent do
			local ok, err = pcall(sword, ctx, kart, last)
			if not ok then
				warn("[Card] SwordRain", err)
			end
			task.wait(gap * (0.8 + math.random() * 0.4))
		end
	end)
	return true
end

return Card
