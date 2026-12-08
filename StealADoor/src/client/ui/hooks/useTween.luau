--!nonstrict
-- useTween (ui v1): a number binding animated with TweenService easing (Back / Quad / Quint …), for eased moves
-- (open / close, slides). Springs (pops, wobble) — hooks/useSpring (Flipper).
--   local v, animate, set = useTween(0)
--   animate(1, 0.28, Enum.EasingStyle.Back)          -- from the current value
--   animate(0, 0.14, nil, Enum.EasingDirection.In, nil, 0, done)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local function useTween(initial: number)
	local binding, set = React.useBinding(initial)
	local conn = React.useRef(nil)

	React.useEffect(function()
		return function()
			if conn.current then
				conn.current:Disconnect()
				conn.current = nil
			end
		end
	end, {})

	local animate = React.useCallback(function(to, time, style, dir, from, delay, done)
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
