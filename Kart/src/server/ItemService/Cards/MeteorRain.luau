--!nonstrict
-- MeteorRain (Mythic): for 6 s ~3 meteors a second fall across the arena, never on the caster. Most are aimed at
-- spots near rivals (predicted 0.5 s ahead + scatter), the rest at random arena points. Shadow 0.7 s
-- (Fx.MeteorWarn), then 45 damage in radius 7 (Fx.MeteorImpact), then a fire patch for PatchTime: a kart driving
-- through catches a short Burn (Status.Burn). The patch has no own VFX yet (Daniil: existing effects only) — a
-- placeholder disc + attribute Burning on the kart for vfx later.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.MeteorRain

-- flow 07.11: only the live arena in workspace (maps waiting in ServerStorage.Maps carry the same tags)
local function arenaTagged(tag: string): { Instance }
	local out = {}
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsDescendantOf(workspace) then
			table.insert(out, p)
		end
	end
	return out
end

local Card = {}

-- the caster is never hurt (Daniil 04.11): compare by name too, in case the kart model was rebuilt mid-rain
local function isCaster(k: Model, kart: Model): boolean
	return k == kart or k.Name == kart.Name
end

-- too close to where the caster is now or will be when this meteor lands
local function nearCaster(spot: Vector3, kart: Model): boolean
	local kc = kart:FindFirstChild("Chassis")
	if not kc then
		return false
	end
	local v = kc.AssemblyLinearVelocity
	local keep = CFG.Radius + CFG.CasterGap
	for _, p in { kc.Position, kc.Position + Vector3.new(v.X, 0, v.Z) * CFG.WarnTime } do
		if Vector3.new(spot.X - p.X, 0, spot.Z - p.Z).Magnitude < keep then
			return true
		end
	end
	return false
end

local function aimPoint(P, kart: Model): Vector3?
	local rivals = {}
	for _, e in P.Karts() do
		if not isCaster(e.Kart, kart) then
			table.insert(rivals, e)
		end
	end
	if #rivals > 0 and math.random() < CFG.NearRival then
		local e = rivals[math.random(1, #rivals)]
		local v = e.Chassis.AssemblyLinearVelocity
		local a = math.random() * math.pi * 2
		local r = math.random() * CFG.Scatter
		return e.Chassis.Position + Vector3.new(v.X, 0, v.Z) * CFG.Lead + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
	end
	local wps = arenaTagged("BotWaypoint")
	if #wps > 0 then
		return wps[math.random(1, #wps)].Position
	end
	return nil
end

local function meteor(ctx, kart: Model)
	local P = ctx.P
	-- never on the caster: a few tries for a spot away from him, else skip this meteor
	local spot = nil
	for _ = 1, 4 do
		local s = aimPoint(P, kart)
		if s and not nearCaster(s, kart) then
			spot = s
			break
		end
	end
	if not spot then
		return
	end
	local gy = P.Ground(spot, 20, 60)
	if not gy then
		return
	end
	local pos = Vector3.new(spot.X, gy, spot.Z)
	ctx.fx("MeteorWarn", pos, CFG.WarnTime)
	ctx.Placeholder("MeteorWarn", pos, CFG.Radius, CFG.WarnTime, Color3.fromRGB(255, 120, 40))
	ctx.Danger(pos, CFG.Radius, CFG.WarnTime)
	task.delay(CFG.WarnTime, function()
		if not ctx.Round.IsLive() then
			return
		end
		ctx.fx("MeteorImpact", pos)
		ctx.Placeholder("MeteorImpact", pos, CFG.Radius, 0.2, Color3.fromRGB(255, 200, 90))
		for _, m in P.Mines do
			if not m.Dead and m.Part and not (m.Kind == "Turret" and m.Owner == kart) and (m.Part.Position - pos).Magnitude < CFG.Radius + 1 then
				m:Pop(true)
			end
		end
		for _, e in P.Karts() do
			local k = e.Kart
			if not isCaster(k, kart) then
				local d = e.Chassis.Position - pos
				if ctx.P.FlatBoxDist(e.Chassis, pos) <= CFG.Radius and d.Y > -4 and d.Y < 12 then -- v7: chassis box
					ctx.fx("CardHit", "MeteorRain", e.Chassis.Position, k)
					P.Damage(k, kart.Parent and kart or nil, CFG.Damage, "MeteorRain", { Pos = e.Chassis.Position })
				end
			end
		end
		ctx.Placeholder("MeteorBurn", pos, CFG.PatchRadius, CFG.PatchTime, Color3.fromRGB(255, 90, 20))
		ctx.Danger(pos, CFG.PatchRadius, CFG.PatchTime)
		local t0 = os.clock()
		while os.clock() - t0 < CFG.PatchTime and ctx.Round.IsLive() do
			for _, e in P.Karts() do
				local k = e.Kart
				local d = e.Chassis.Position - pos
				if not isCaster(k, kart) and (k:GetAttribute("Burning") or 0) < workspace:GetServerTimeNow()
					and Vector3.new(d.X, 0, d.Z).Magnitude <= CFG.PatchRadius and math.abs(d.Y) < 6 and k:GetAttribute("Invulnerable") ~= true then
					ctx.Round.Status.Burn(k, kart.Parent and kart or nil, "MeteorRain", CFG.BurnTick, CFG.BurnTicks, CFG.BurnInterval)
				end
			end
			task.wait(0.2)
		end
	end)
end

function Card.Fire(kart: Model, ctx)
	ctx.fx("MeteorRainStart", kart, CFG.Duration)
	kart:SetAttribute("MeteorRainUntil", workspace:GetServerTimeNow() + CFG.Duration)
	task.spawn(function()
		local t0 = os.clock()
		local gap = 1 / CFG.Rate
		while os.clock() - t0 < CFG.Duration and ctx.Round.IsLive() and kart.Parent do
			pcall(meteor, ctx, kart)
			task.wait(gap * (0.7 + math.random() * 0.6))
		end
	end)
	return true
end

return Card
