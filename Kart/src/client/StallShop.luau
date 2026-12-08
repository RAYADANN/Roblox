--!nonstrict
-- StallShop (client): walk up to the lobby bucks stall and the Bucks shop opens. No ProximityPrompt.
-- The place only has Workspace.LobbyIsland.Stall (Counter + a 1-stud PromptAnchor, CanTouch false, no prompt).
-- Nothing else watched it, so approaching did nothing. Distance to Counter opens WindowStore "BucksShop".
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local WindowStore = require(script.Parent:WaitForChild("ui"):WaitForChild("WindowStore"))

local OPEN = 10 -- studs from the counter: standing at the stall
local LEAVE = 13 -- a little farther, so the window does not flicker on the edge

local player = Players.LocalPlayer
local near = false
local openedHere = false

local function counterPos(): Vector3?
	local island = workspace:FindFirstChild("LobbyIsland")
	local stall = island and island:FindFirstChild("Stall")
	if not stall then
		return nil
	end
	local counter = stall:FindFirstChild("Counter")
	if counter and counter:IsA("BasePart") then
		return counter.Position
	end
	if stall:IsA("Model") then
		return stall:GetPivot().Position
	end
	return nil
end

WindowStore.changed:Connect(function(id)
	if id ~= "BucksShop" then
		openedHere = false
	end
end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.2 then
		return
	end
	acc = 0
	if player:GetAttribute("InLobby") == false then
		near = false
		if openedHere then
			openedHere = false
			WindowStore.close("BucksShop")
		end
		return
	end
	local pos = counterPos()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not pos or not (root and root:IsA("BasePart")) then
		return
	end
	local dist = (root.Position - pos).Magnitude
	if not near and dist <= OPEN then
		near = true
		if WindowStore.get() ~= "BucksShop" then
			WindowStore.open("BucksShop")
			openedHere = true
		end
	elseif near and dist >= LEAVE then
		near = false
		if openedHere then
			openedHere = false
			WindowStore.close("BucksShop")
		end
	end
end)

return nil -- required by KartUI for the side effect; nothing to expose
