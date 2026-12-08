--!strict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/hooks/useShine.luau, unchanged.
-- useShine (ui-react 07.11): the shop's light sweep over a pill / card / button. Returns a ref for the UIGradient
-- of a Shine overlay (components/Shine renders it). All shines run on ONE Heartbeat (util/FxClock) and only while
-- mounted (= the window is open). opts: index (stagger), half (band width), pause (extra pause, s).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local FxClock = require(script.Parent.Parent.util.FxClock)

local SH = UiTheme.ShineCfg

local function ease(x: number): number
	return if x < 0.5 then 2 * x * x else 1 - (-2 * x + 2) ^ 2 / 2
end

local function useShine(opts: { index: number?, pause: number? }?)
	local ref = React.useRef(nil :: UIGradient?)
	local index = opts and opts.index or 0
	local pause = opts and opts.pause or 0
	React.useEffect(function()
		local start = os.clock() + 0.6 + index * SH.Stagger + math.random() * 0.4
		return FxClock.add(function(now)
			local g = ref.current
			if not g or now < start then
				return
			end
			local x = (now - start) / SH.Time
			if x >= 1 then
				g.Offset = Vector2.new(-1, 0)
				start = now + SH.PauseMin + pause + math.random() * (SH.PauseMax - SH.PauseMin)
			else
				g.Offset = Vector2.new(-1 + 2 * ease(x), 0)
			end
		end)
	end, { index, pause })
	return ref
end

return useShine
