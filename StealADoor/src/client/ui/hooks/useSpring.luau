--!nonstrict
-- useSpring (ui v1): Flipper spring as a React binding (popups, «You got X!», counters' pulse).
--   local v, go, jump = useSpring(0)
--   go(1, { frequency = 3, dampingRatio = 0.45 })   -- springs to 1 (bouncy)
--   jump(0)                                        -- instant
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage:WaitForChild("Packages")
local React = require(Packages.React)
local Flipper = require(Packages.Flipper)

local function useSpring(initial: number)
	local motor = React.useMemo(function()
		return Flipper.SingleMotor.new(initial)
	end, {})
	local binding, set = React.useBinding(initial)

	React.useEffect(function()
		local c = motor:onStep(set)
		return function()
			c:disconnect()
			motor:destroy()
		end
	end, {})

	local go = React.useCallback(function(to: number, opts)
		motor:setGoal(Flipper.Spring.new(to, opts or { frequency = 4, dampingRatio = 0.6 }))
	end, {})
	local jump = React.useCallback(function(to: number)
		motor:setGoal(Flipper.Instant.new(to))
	end, {})

	return binding, go, jump
end

return useSpring
