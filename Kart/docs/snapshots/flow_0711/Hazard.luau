--!nonstrict
-- Hazard: lava pits (tag Hazard). Calls onHazard(kart) once per entry. Karts with attribute Hover=true
-- (UFOHover perk) float over lava and are skipped. Falling out of the world comes from KartService "Fell".
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ItemConfig"))

local Hazard = {}

local function inside(part: BasePart, pos: Vector3): boolean
	local lp = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size * 0.5
	return math.abs(lp.X) <= h.X and math.abs(lp.Z) <= h.Z and lp.Y <= h.Y + Config.Hazard.Height and lp.Y >= -h.Y - 4
end

function Hazard.Start(getKarts: () -> { Model }, onHazard: (Model) -> ())
	local zones = CollectionService:GetTagged("Hazard")
	CollectionService:GetInstanceAddedSignal("Hazard"):Connect(function(p)
		table.insert(zones, p)
	end)
	task.spawn(function()
		while true do
			task.wait(Config.Hazard.CheckInterval)
			for _, kart in getKarts() do
				local c = kart:FindFirstChild("Chassis") :: BasePart?
				if c and kart:GetAttribute("Hover") ~= true then
					for _, z in zones do
						if z:IsA("BasePart") and z.Parent and inside(z, c.Position) then
							onHazard(kart)
							break
						end
					end
				end
			end
		end
	end)
end

-- nearest RespawnPoint as a ground CFrame (KartService.ResetTo adds the hover height)
function Hazard.RespawnCF(pos: Vector3): CFrame?
	local best, bd = nil, math.huge
	for _, p in CollectionService:GetTagged("RespawnPoint") do
		if p:IsA("BasePart") then
			local d = (p.Position - pos).Magnitude
			if d < bd then
				best, bd = p, d
			end
		end
	end
	if not best then
		return nil
	end
	return CFrame.new(best.Position - Vector3.new(0, best.Size.Y * 0.5, 0)) * best.CFrame.Rotation
end

return Hazard
