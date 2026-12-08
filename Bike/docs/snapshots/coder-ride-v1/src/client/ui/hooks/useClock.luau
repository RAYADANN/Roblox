--!strict
-- useClock (ui-react 07.11): os.time() that re-renders the component once a second (shop deal timer, rewards
-- «come back in»). Only the component that calls it re-renders — keep it in a small Timer component.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local function useClock(): number
	local now, setNow = React.useState(os.time())
	React.useEffect(function()
		local alive = true
		task.spawn(function()
			while alive do
				task.wait(1)
				if alive then
					setNow(os.time())
				end
			end
		end)
		return function()
			alive = false
		end
	end, {})
	return now
end

-- "05:42:10"
local function hms(sec: number): string
	sec = math.max(0, math.floor(sec))
	return ("%02d:%02d:%02d"):format(sec // 3600, sec % 3600 // 60, sec % 60)
end

return { use = useClock, hms = hms }
