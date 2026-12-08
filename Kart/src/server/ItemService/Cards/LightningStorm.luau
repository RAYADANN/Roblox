--!nonstrict
-- LightningStorm "Lightning Storm" (Epic, v12 skills v6, arena-wide): Fx.StormStart(kart, Duration), then for Duration
-- ~Rate strikes a second on random rivals anywhere on the arena (never the caster, not respawn-protected; whoever
-- waited longest goes next, so strikes spread out). Each strike: Fx.StormWarn(spot, Warn) at the rival's spot + a light
-- lead (Lead × velocity × Warn), after Warn Fx.StormStrike(spot) and Damage to every rival whose chassis box is within
-- Radius (flat). Turning / braking out of the circle dodges it. Bots see the circle as a Danger.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.LightningStorm

local Card = {}

local function isCaster(k: Model, kart: Model): boolean
	return k == kart or k.Name == kart.Name
end

-- the rival who has waited longest for a strike (ties: random)
local function pickRival(P, kart: Model, last: { [string]: number }): any
	local best, bt = nil, math.huge
	for _, e in P.Karts() do
		local k = e.Kart
		if not isCaster(k, kart) and k:GetAttribute("Invulnerable") ~= true then
			local t = (last[k.Name] or 0) + math.random() * 0.3
			if t < bt then
				best, bt = e, t
			end
		end
	end
	return best
end

local function hit(ctx, kart: Model, pos: Vector3)
	local P = ctx.P
	ctx.fx("StormStrike", pos)
	ctx.Placeholder("StormStrike", pos, CFG.Radius, 0.2, Color3.fromRGB(143, 220, 255))
	P.BlastMines(pos, CFG.Radius, kart)
	for _, e in P.Karts() do
		local k = e.Kart
		if not isCaster(k, kart) then
			local dy = e.Chassis.Position.Y - pos.Y
			if P.FlatBoxDist(e.Chassis, pos) <= CFG.Radius and dy > -4 and dy < 12 then
				P.Damage(k, kart.Parent and kart or nil, CFG.Damage, "LightningStorm", { Pos = e.Chassis.Position })
			end
		end
	end
end

local function bolt(ctx, kart: Model, last: { [string]: number })
	local P = ctx.P
	local e = pickRival(P, kart, last)
	if not e then
		return
	end
	last[e.Kart.Name] = os.clock()
	local v = e.Chassis.AssemblyLinearVelocity
	local spot = e.Chassis.Position + Vector3.new(v.X, 0, v.Z) * CFG.Warn * CFG.Lead
	local gy = P.Ground(spot, 20, 60)
	if not gy then
		return
	end
	local pos = Vector3.new(spot.X, gy, spot.Z)
	ctx.fx("StormWarn", pos, CFG.Warn)
	ctx.Placeholder("StormWarn", pos, CFG.Radius, CFG.Warn, Color3.fromRGB(143, 220, 255))
	ctx.Danger(pos, CFG.Radius + 2, CFG.Warn)
	task.delay(CFG.Warn, function()
		if ctx.Round.IsLive() then
			hit(ctx, kart, pos)
		end
	end)
end

function Card.Fire(kart: Model, ctx)
	ctx.fx("StormStart", kart, CFG.Duration)
	kart:SetAttribute("StormUntil", workspace:GetServerTimeNow() + CFG.Duration)
	task.spawn(function()
		local last = {}
		local t0 = os.clock()
		local gap = 1 / CFG.Rate
		task.wait(0.3) -- the clouds gather first
		while os.clock() - t0 < CFG.Duration - CFG.Warn and ctx.Round.IsLive() and kart.Parent do
			local ok, err = pcall(bolt, ctx, kart, last)
			if not ok then
				warn("[Card] LightningStorm", err)
			end
			task.wait(gap * (0.8 + math.random() * 0.4))
		end
	end)
	return true
end

return Card
