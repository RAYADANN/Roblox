--!strict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/hooks/useTween.luau, unchanged.
-- useTween (ui-react 07.11): a number binding animated with TweenService easing (Back / Quad / Quint …).
--   local v, animate, set = useTween(0)
--   animate(1, 0.34, Enum.EasingStyle.Back)            -- from the current value
--   animate(1, 0.3, nil, nil, 0, 0.2)                  -- from 0, after 0.2 s
--   animate(1, 0.3, nil, nil, nil, nil, done)          -- done() when finished
-- Map it in props: Scale = v, GroupTransparency = v:map(function(a) return 1 - a end).
-- A running tween is replaced by the next animate(); everything stops on unmount.
-- ui-hud 07.11: runs on the shared util/FxClock (one Heartbeat for the whole UI) instead of its own connection.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local FxClock = require(script.Parent.Parent.util.FxClock)

local function useTween(initial: number)
	local binding, set = React.useBinding(initial)
	local stop = React.useRef(nil :: (() -> ())?)

	React.useEffect(function()
		return function()
			if stop.current then
				stop.current()
				stop.current = nil
			end
		end
	end, {})

	local animate = React.useCallback(function(to: number, time: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, from: number?, delay: number?, done: (() -> ())?)
		if stop.current then
			stop.current()
			stop.current = nil
		end
		local a0 = if from ~= nil then from else binding:getValue()
		set(a0)
		local st, sd = style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out
		local t0 = os.clock() + (delay or 0)
		local s: (() -> ())? = nil
		s = FxClock.add(function(now)
			local x = (now - t0) / math.max(time, 1e-3)
			if x < 0 then
				return
			end
			if x >= 1 then
				set(to)
				if s then
					s()
				end
				if stop.current == s then
					stop.current = nil
				end
				if done then
					done()
				end
				return
			end
			set(a0 + (to - a0) * TweenService:GetValue(x, st, sd))
		end)
		stop.current = s
	end, {})

	return binding, animate, set
end

return useTween
