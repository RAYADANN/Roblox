--!nonstrict
-- BalloonView (client, local only): gentle bob + lean back with speed for every kart's balloons, and the driver's
-- own balloons moved to the OwnSlots layout so the chase camera never looks through them (ItemConfig.Balloon).
-- Edits Weld "Hold".C0 locally; the server keeps its own C0, nothing replicates.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ItemConfig")).Balloon

local BalloonView = {}
local player = Players.LocalPlayer
local ownScale = Vector3.new(1, Cfg.Stretch, 1) * Cfg.OwnScale

local function step()
	local folder = workspace:FindFirstChild("Karts")
	if not folder then
		return
	end
	local t = os.clock()
	local myName = tostring(player.UserId)
	for _, kart in folder:GetChildren() do
		local m = kart:FindFirstChild("Balloons")
		local c = kart:FindFirstChild("Chassis")
		if not (m and c) then
			continue
		end
		local own = kart.Name == myName
		local slots = own and Cfg.OwnSlots or Cfg.Slots
		local speed01 = math.clamp(c.AssemblyLinearVelocity.Magnitude / 70, 0, 1)
		for _, b in m:GetChildren() do
			local w = b:FindFirstChild("Hold")
			local i = b:GetAttribute("Slot")
			if not (w and i) or b:GetAttribute("Popped") == true then
				continue
			end
			local off = slots[(i - 1) % #slots + 1]
			local ph = t * Cfg.BobHz * math.pi * 2 + i * 2.1
			local bob = Vector3.new(math.sin(ph * 0.7) * Cfg.Bob * 0.6, math.sin(ph) * Cfg.Bob, speed01 * Cfg.SpeedLean)
			w.C0 = CFrame.new(off + bob) * CFrame.Angles(math.rad(speed01 * 12), 0, math.sin(ph * 0.7) * 0.08)
			-- absolute scale, no "done" table: weak-keyed Instance tables lose entries in Luau and the mesh shrank to 0
			if own then
				local mesh = b:FindFirstChildOfClass("SpecialMesh")
				if mesh then
					mesh.Scale = ownScale
				end
			end
		end
	end
end

function BalloonView.Start()
	RunService.RenderStepped:Connect(step)
end

return BalloonView
