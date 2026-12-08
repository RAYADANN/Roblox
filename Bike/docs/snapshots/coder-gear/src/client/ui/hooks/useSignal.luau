--!nonstrict
-- useSignal (Snowboard ui 09.11): connect to a Signal while mounted. The latest fn is always called (ref), so the
-- caller does not need deps.   useSignal(Bridge.Run.BoneBroken, function(info) ... end)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local function useSignal(signal, fn)
	local ref = React.useRef(fn)
	ref.current = fn
	React.useEffect(function()
		if not signal then
			return nil
		end
		local c = signal:Connect(function(...)
			ref.current(...)
		end)
		return function()
			c:Disconnect()
		end
	end, { signal })
end

return useSignal
