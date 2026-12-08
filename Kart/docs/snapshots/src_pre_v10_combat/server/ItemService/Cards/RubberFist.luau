--!nonstrict
-- RubberFist "Rubber Fist" (Legendary, v8 skills v6): Fx.RubberFistLaunch(kart, Range); the fist inflates (Inflate s),
-- shoots out to Range along the kart's CURRENT nose (Shoot s), holds (Hold s) and snaps back (Back s), riding the kart
-- like its visual. While it is out, the first rival (nearest the bumper) whose chassis box is within HitRadius of the
-- arm takes Damage (a kill) and Fx.RubberFistHit(contact) plays. One victim per punch. No knockback, no stun.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CardConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig"))
local CFG = CardConfig.Cards.RubberFist

local Card = {}

-- how far the fist is from the bumper t s after the launch (0 before it leaves, 0 again when it is back)
local function reachAt(t: number): number
	local out0 = CFG.Inflate
	local out1 = out0 + CFG.Shoot
	local hold1 = out1 + CFG.Hold
	if t < out0 then
		return 0
	elseif t < out1 then
		return CFG.Range * (t - out0) / CFG.Shoot
	elseif t < hold1 then
		return CFG.Range
	end
	return CFG.Range * math.max(1 - (t - hold1) / CFG.Back, 0)
end
Card.ReachAt = reachAt

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if not c then
		return false
	end
	ctx.fx("RubberFistLaunch", kart, CFG.Range)
	local t0 = os.clock()
	local done = false
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		-- the fist only hits on the way out and while held (on the way back it is already past its target)
		if done or t > CFG.Inflate + CFG.Shoot + CFG.Hold or not (ctx.Round.IsLive() and ctx.Alive(kart) and c.Parent) then
			conn:Disconnect()
			return
		end
		local len = reachAt(t)
		if len <= 0 then
			return
		end
		local a, dir = CardConfig.Muzzle(c, 0.2)
		local b = a + dir * len
		P.ShootMines(a, b, CFG.HitRadius, kart)
		local best, bestAlong = nil, math.huge
		for _, e in P.Karts() do
			local k = e.Kart
			if k ~= kart and k.Name ~= kart.Name and P.SegBoxDist(a, b, e.Chassis) <= CFG.HitRadius then
				local along = (e.Chassis.Position - a):Dot(dir)
				if along < bestAlong then
					best, bestAlong = e, along
				end
			end
		end
		if best then
			done = true
			conn:Disconnect()
			local p = best.Chassis.Position
			local contact = a + dir * math.clamp(bestAlong - best.Chassis.Size.Z * 0.5, 0, len)
			contact = Vector3.new(contact.X, p.Y + 1, contact.Z)
			ctx.fx("RubberFistHit", contact)
			ctx.fx("CardHit", "RubberFist", p, best.Kart)
			P.Damage(best.Kart, kart, CFG.Damage, "RubberFist", { Pos = p })
		end
	end)
	return true
end

return Card
