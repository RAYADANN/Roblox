--!nonstrict
-- useNow (ui v1): server time (Bridge.Now, same clock as *At / readyAt in the data) that re-renders the component
-- every `period` s (default 0.25). Keep it in small timer components.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Bridge = require(script.Parent.Parent.Bridge)

local function useNow(period: number?): number
	local now, setNow = React.useState(Bridge.Now())
	React.useEffect(function()
		local alive = true
		task.spawn(function()
			while alive do
				task.wait(period or 0.25)
				if alive then
					setNow(Bridge.Now())
				end
			end
		end)
		return function()
			alive = false
		end
	end, { period })
	return now
end

return useNow
