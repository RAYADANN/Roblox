--!strict
-- useTween (ui-react 07.11): a number binding animated with TweenService easing (Back / Quad / Quint …).
--   local v, animate, set = useTween(0)
--   animate(1, 0.34, Enum.EasingStyle.Back)            -- from the current value
--   animate(1, 0.3, nil, nil, 0, 0.2)                  -- from 0, after 0.2 s
-- Map it in props: Scale = v, GroupTransparency = v:map(function(a) return 1 - a end).
-- A running tween is replaced by the next animate(); everything stops on unmount.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local function useTween(initial: number)
	local binding, set = React.useBinding(initial)
	local conn = React.useRef(nil :: RBXScriptConnection?)

	React.useEffect(function()
		return function()
			if conn.current then
				conn.current:Disconnect()
				conn.current = nil
			end
		end
	end, {})

	local animate = React.useCallback(function(to: number, time: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, from: number?, delay: number?, done: (() -> ())?)
		if conn.current then
			conn.current:Disconnect()
			conn.current = nil
		end
		local a0 = if from ~= nil then from else binding:getValue()
		set(a0)
		local st, sd = style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out
		local t0 = os.clock() + (delay or 0)
		local c
		c = RunService.Heartbeat:Connect(function()
			local x = (os.clock() - t0) / math.max(time, 1e-3)
			if x < 0 then
				return
			end
			if x >= 1 then
				set(to)
				c:Disconnect()
				if conn.current == c then
					conn.current = nil
				end
				if done then
					done()
				end
				return
			end
			set(a0 + (to - a0) * TweenService:GetValue(x, st, sd))
		end)
		conn.current = c
	end, {})

	return binding, animate, set
end

return useTween
