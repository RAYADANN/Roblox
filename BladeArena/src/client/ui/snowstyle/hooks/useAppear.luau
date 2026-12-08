--!strict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/hooks/useAppear.luau, unchanged.
-- useAppear (ui-react 07.11): staggered appearance — item `index` starts index × stagger after mount (or after `key`
-- changes, e.g. a new page). Returns a 0 → 1 binding with a Back overshoot on scale:
--   local a = useAppear(i)                       -- a:map(...) for GroupTransparency / UIScale / Position
--   GroupTransparency = a:map(function(v) return 1 - math.clamp(v, 0, 1) end)
--   Scale = a:map(function(v) return 0.88 + 0.12 * v end)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local useTween = require(script.Parent.useTween)

local function useAppear(index: number, opts: { stagger: number?, time: number?, base: number?, key: any? }?)
	local a, animate = useTween(0)
	local stagger = opts and opts.stagger or 0.035
	local time = opts and opts.time or UiTheme.Motion.CardInTime
	local base = opts and opts.base or 0.05
	local key = opts and opts.key
	React.useEffect(function()
		animate(1, time, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, base + (index - 1) * stagger)
	end, { key } :: { any })
	return a
end

return useAppear
