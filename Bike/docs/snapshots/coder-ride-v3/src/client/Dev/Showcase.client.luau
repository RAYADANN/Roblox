--!nonstrict
-- Dev/Showcase (owner: vfx) — Studio only. In Play:
--   * runs the VfxShowcase driver on the client (effects on the showcase are visible in Play);
--   * F7 — teleport to the showcase (workspace.VfxShowcase, far from the lobby) and back to where you were.
-- Never runs in a live server (RunService:IsStudio()).
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Driver = require(script.Parent:WaitForChild("ShowcaseDriver"))

-- view point: south of the cosmetic rows (Landing z −113, Uber −98, Finisher −83), on the old SnowSlab
local VIEW = CFrame.lookAt(Vector3.new(-341, 6, -146), Vector3.new(-341, 6, -100))

task.spawn(function()
	local vs = workspace:WaitForChild("VfxShowcase", 30)
	if vs then
		print("[Showcase] " .. Driver.Run() .. " — F7: to the showcase / back")
	end
end)

local back: CFrame? = nil
local busy = false

local function waitGround(pos: Vector3, timeout: number): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local t = os.clock()
	while os.clock() - t < timeout do
		if workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -40, 0), params) then
			return true
		end
		task.wait(0.1)
	end
	return false
end

local function go(target: CFrame)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	busy = true
	root.Anchored = true -- hold still while the destination streams in (streaming focus = the character)
	char:PivotTo(target)
	root.AssemblyLinearVelocity = Vector3.zero
	waitGround(target.Position, 6)
	root.Anchored = false
	busy = false
end

UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe or busy or input.KeyCode ~= Enum.KeyCode.F7 then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if char:GetAttribute("RideActive") == true then
		warn("[Showcase] F7: finish/leave the run first")
		return
	end
	if back then
		local to = back
		back = nil
		task.spawn(go, to)
	else
		back = root.CFrame
		task.spawn(go, VIEW)
	end
end)
