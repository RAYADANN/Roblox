--!nonstrict
-- SkyHammer (Epic) — HOMING since 04.11 (Daniil: "a shooter, not an RPG"). On use the nearest rival in the cone
-- ahead (ConeDeg / Range; else the nearest rival anywhere in front, FallbackDeg / FallbackRange) is locked on.
-- Its shadow follows the target for TrackTime (clients move it locally: Fx.SkyHammerWarn gets the target), then
-- freezes for LockTime on the spot the server picked (Fx.SkyHammerLock) and the hammer drops: 150 damage in
-- radius 9. A sharp swerve during the freeze saves you. Nobody in front: slam 25 studs ahead (old behaviour).
-- Never hits the shooter. Pops mines in the radius.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.SkyHammer
local CardTarget = require(ReplicatedStorage.Shared:WaitForChild("CardTarget"))

local Card = {}

-- nearest rival ahead for this shooter, or nil. Also used by bots (BotService.Shoot). v7: the rule lives in
-- shared/CardTarget (the client's lock frame uses the same one).
function Card.Pick(kart: Model, c: BasePart, karts): Model?
	return CardTarget.Pick("SkyHammer", kart, c, karts)
end

local function groundAt(P, at: Vector3, fallbackY: number): Vector3
	local gy = P.Ground(at, 12, 40)
	return Vector3.new(at.X, gy or fallbackY, at.Z)
end

local function slam(ctx, kart: Model, pos: Vector3)
	local P = ctx.P
	local radius = CFG.Radius
	ctx.fx("SkyHammerSlam", pos, radius)
	ctx.Placeholder("SkyHammerSlam", pos, radius, 0.25, Color3.fromRGB(255, 220, 120))
	for _, m in P.Mines do
		if not m.Dead and m.Part and not (m.Kind == "Turret" and m.Owner == kart) and (m.Part.Position - pos).Magnitude < radius + 2 then
			m:Pop(true)
		end
	end
	local owner = kart.Parent and kart or nil
	for _, e in P.Karts() do
		local k = e.Kart
		if k ~= kart and k.Name ~= kart.Name then
			local d = e.Chassis.Position - pos
			if P.FlatBoxDist(e.Chassis, pos) <= radius and d.Y > -4 and d.Y < 14 then -- v7: chassis box, not a 1.5 sphere
				ctx.fx("CardHit", "SkyHammer", e.Chassis.Position, k)
				P.Damage(k, owner, CFG.Damage, "SkyHammer", { Pos = e.Chassis.Position })
			end
		end
	end
end

-- no target: fixed point ahead of where the shooter will be at the slam
local function fireFixed(ctx, kart: Model, c: BasePart)
	local P = ctx.P
	local fwd = P.Flat(c.CFrame.LookVector)
	local v = c.AssemblyLinearVelocity
	local lead = CFG.LeadWithShooter and Vector3.new(v.X, 0, v.Z) * CFG.WarnTime or Vector3.zero
	local pos = groundAt(P, c.Position + fwd * (CFG.Ahead * (kart:GetAttribute("ScaleMult") or 1)) + lead, c.Position.Y - 2)
	ctx.fx("SkyHammerWarn", pos, CFG.Radius, CFG.WarnTime)
	ctx.Placeholder("SkyHammerWarn", pos, CFG.Radius, CFG.WarnTime, Color3.fromRGB(255, 60, 60))
	ctx.Danger(pos, CFG.Radius, CFG.WarnTime)
	task.delay(CFG.WarnTime, function()
		if ctx.Round.IsLive() then
			slam(ctx, kart, pos)
		end
	end)
end

local function fireHoming(ctx, kart: Model, c: BasePart, target: Model)
	local P = ctx.P
	local tc = target:FindFirstChild("Chassis") :: BasePart
	local last = groundAt(P, tc.Position, tc.Position.Y - 2)
	ctx.fx("SkyHammerWarn", last, CFG.Radius, CFG.WarnTime, target, CFG.TrackTime)
	ctx.Placeholder("SkyHammerWarn", last, CFG.Radius, CFG.WarnTime, Color3.fromRGB(255, 60, 60))
	task.spawn(function()
		-- follow: the server keeps the live spot (bots read it as a Danger zone that moves with them)
		local t0, nextDanger = os.clock(), 0
		while os.clock() - t0 < CFG.TrackTime do
			if tc.Parent and target.Parent and target:GetAttribute("Dead") ~= true then
				last = groundAt(P, tc.Position, last.Y)
			end
			if os.clock() >= nextDanger then
				nextDanger = os.clock() + 0.1
				ctx.Danger(last, CFG.Radius, 0.12)
			end
			RunService.Heartbeat:Wait()
		end
		-- freeze on the last spot: everyone's shadow snaps to the same point the damage uses
		ctx.fx("SkyHammerLock", target, last)
		ctx.Danger(last, CFG.Radius, CFG.LockTime)
		task.wait(CFG.LockTime)
		if ctx.Round.IsLive() then
			slam(ctx, kart, last)
		end
	end)
end

function Card.Fire(kart: Model, ctx, aim: Model?)
	local c = kart:FindFirstChild("Chassis") :: BasePart
	if not c then
		return false
	end
	local target = aim or Card.Pick(kart, c, ctx.P.Karts()) -- v7: aim = the lock frame's car (ItemService)
	if target and target:FindFirstChild("Chassis") then
		fireHoming(ctx, kart, c, target)
	else
		fireFixed(ctx, kart, c)
	end
	return true
end

return Card
