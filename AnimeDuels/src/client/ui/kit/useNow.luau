--!strict
-- Серверное время (workspace:GetServerTimeNow), перерисовка раз в period секунд — для таймеров.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local function useNow(period: number?, enabled: boolean?): number
	local now, setNow = React.useState(workspace:GetServerTimeNow())
	React.useEffect(function()
		if enabled == false then
			return
		end
		local alive = true
		task.spawn(function()
			while alive do
				setNow(workspace:GetServerTimeNow())
				task.wait(period or 0.25)
			end
		end)
		return function()
			alive = false
		end
	end, { enabled })
	return now
end

return useNow
