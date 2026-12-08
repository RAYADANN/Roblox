--!nonstrict
-- EnergyWave (Legendary): 0.6 s charge (attribute Charging, Fx.EnergyWaveCharge), then a wide beam straight
-- ahead across the arena for 0.8 s: 160 damage once per kart, width 7, passes through karts, cut by walls. No recoil.
-- The beam is fixed where it was released: stepping off the line dodges it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CFG = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.EnergyWave

local Card = {}

function Card.Fire(kart: Model, ctx)
	local P = ctx.P
	kart:SetAttribute("Charging", true)
	ctx.fx("EnergyWaveCharge", kart, CFG.ChargeTime)
	task.delay(CFG.ChargeTime, function()
		kart:SetAttribute("Charging", false)
		local c = kart.Parent and ctx.Alive(kart) and kart:FindFirstChild("Chassis") :: BasePart?
		if not (c and ctx.Round.IsLive()) then
			return
		end
		local dir = P.Flat(c.CFrame.LookVector)
		local scale = kart:GetAttribute("ScaleMult") or 1
		local from = c.Position + dir * (3 * scale) + Vector3.new(0, 0.5, 0)
		local ray = P.Cast(from, from + dir * CFG.Range)
		local to = ray and ray.Position or from + dir * CFG.Range
		ctx.fx("EnergyWaveBeam", from, to, CFG.Width, CFG.BeamTime)
		ctx.PlaceholderBeam("EnergyWaveBeam", from, to, CFG.Width, CFG.BeamTime)
		local hit = {}
		local t0 = os.clock()
		local owner = kart
		while os.clock() - t0 < CFG.BeamTime and ctx.Round.IsLive() do
			P.ShootMines(from, to, CFG.Width * 0.5 + 1)
			for _, e in P.Karts() do
				local k = e.Kart
				if k ~= kart and not hit[k] then
					local p = e.Chassis.Position
					if P.SegDist(from, to, p) <= CFG.Width * 0.5 + 1.5 * (k:GetAttribute("ScaleMult") or 1) then
						hit[k] = true
						ctx.fx("CardHit", "EnergyWave", p, k)
						P.Damage(k, owner.Parent and owner or nil, CFG.Damage, "EnergyWave", { Pos = p })
					end
				end
			end
			task.wait(0.05)
		end
	end)
	return true
end

return Card
