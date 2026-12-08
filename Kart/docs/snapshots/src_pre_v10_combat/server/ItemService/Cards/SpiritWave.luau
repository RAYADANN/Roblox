--!nonstrict
-- SpiritWave "Spirit Wave" (Legendary, v8 skills v6): Charge s (kart attribute Charging, Fx.SpiritWaveCharge), then a
-- beam Range × Width along the kart's CURRENT nose for Duration (Fx.SpiritWaveBeam(kart, Range, Width)). The beam
-- rides the kart like its visual: every Tick the line is rebuilt from the chassis and each rival whose chassis box is
-- within Width/2 + HitPad of it takes DPS × (real time since the last tick), whole HP with a per-victim carry, so
-- 0.7 s inside the beam = 105 = a kill whatever the server frame rate (rule 70%). Passes through karts, not cut by walls
-- (the visual is not cut either: what you see is what hits). Mines on the line pop. Never hurts the caster.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CardConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig"))
local CFG = CardConfig.Cards.SpiritWave

local Card = {}

-- closest distance from the beam axis (a + dir * [0, len]) to the chassis box: sample around the projection
local function lineBoxDist(P, a: Vector3, dir: Vector3, len: number, c: BasePart): number
	local t0 = math.clamp((c.Position - a):Dot(dir), 0, len)
	local reach = c.Size.Magnitude * 0.5
	local best = math.huge
	for i = -6, 6 do
		local t = math.clamp(t0 + reach * i / 6, 0, len)
		local d = P.BoxDist(c, a + dir * t)
		if d < best then
			best = d
		end
	end
	return best
end

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	kart:SetAttribute("Charging", true)
	ctx.fx("SpiritWaveCharge", kart)
	task.delay(CFG.Charge, function()
		kart:SetAttribute("Charging", false)
		local c = kart.Parent and ctx.Alive(kart) and kart:FindFirstChild("Chassis") :: BasePart?
		if not (c and ctx.Round.IsLive()) then
			return
		end
		ctx.fx("SpiritWaveBeam", kart, CFG.Range, CFG.Width)
		local touched = {} -- victim -> true (one CardHit burst per victim per beam)
		local carry = {} -- victim -> fractional damage not dealt yet
		local reach = CFG.Width * 0.5 + CFG.HitPad
		local t0 = os.clock()
		local last = t0
		while os.clock() - t0 < CFG.Duration and ctx.Round.IsLive() and ctx.Alive(kart) and c.Parent do
			local now = os.clock()
			local dt = math.min(now - last, CFG.Tick * 2)
			last = now
			local a, dir = CardConfig.Muzzle(c, 1)
			a -= Vector3.new(0, c.Size.Y * 0.2, 0) -- same origin as FxCards.SpiritWave
			P.ShootMines(a, a + dir * CFG.Range, reach, kart)
			for _, e in P.Karts() do
				local k = e.Kart
				if k ~= kart and k.Name ~= kart.Name and lineBoxDist(P, a, dir, CFG.Range, e.Chassis) <= reach then
					local p = e.Chassis.Position
					if not touched[k] then
						touched[k] = 1
						ctx.fx("CardHit", "SpiritWave", p, k)
					end
					-- the first tick counts one full Tick (the line was just drawn), later ticks the real time
					local amount = (carry[k] or 0) + CFG.DPS * (touched[k] == 1 and CFG.Tick or dt)
					touched[k] = 2
					local whole = math.floor(amount)
					carry[k] = amount - whole
					if whole > 0 then
						P.Damage(k, kart, whole, "SpiritWave", { Pos = p })
					end
				end
			end
			task.wait(CFG.Tick)
		end
	end)
	return true
end

return Card
