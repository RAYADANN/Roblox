--!nonstrict
-- useWave (ui v1): a binding of os.clock() (Heartbeat) for idle motion — rainbow gradient sway, bobbing, pulses.
--   local t = useWave()   t:map(function(x) return math.sin(x * 2) end)
-- on = false → no connection (static).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local function useWave(on: boolean?)
	local t, setT = React.useBinding(0)
	React.useEffect(function()
		if on == false then
			return nil
		end
		local c = RunService.Heartbeat:Connect(function()
			setT(os.clock())
		end)
		return function()
			c:Disconnect()
		end
	end, { on })
	return t
end

return useWave
