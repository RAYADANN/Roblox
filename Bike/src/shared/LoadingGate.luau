--!strict
-- LoadingGate (loading-screen, 11.11): client scripts that show UI or start music wait here until the player has
-- left the loading screen (ReplicatedFirst/Loading sets the LocalPlayer attribute LoadingState = "Done").
-- No loading screen at all (attribute never set within NO_SCREEN s, e.g. Studio stories) → go on.
local Players = game:GetService("Players")

local LoadingGate = {}
local NO_SCREEN = 3

function LoadingGate.IsDone(): boolean
	local p = Players.LocalPlayer
	return p == nil or p:GetAttribute("LoadingState") == "Done"
end

function LoadingGate.Wait()
	local p = Players.LocalPlayer
	if not p then
		return
	end
	local t0 = os.clock()
	while true do
		local s = p:GetAttribute("LoadingState")
		if s == "Done" or (s == nil and os.clock() - t0 > NO_SCREEN) then
			return
		end
		if s == nil then
			task.wait(0.1) -- the screen may not have started yet
		else
			p:GetAttributeChangedSignal("LoadingState"):Wait()
		end
	end
end

return LoadingGate
