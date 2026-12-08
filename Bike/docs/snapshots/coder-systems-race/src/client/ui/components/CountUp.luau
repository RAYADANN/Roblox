--!nonstrict
-- CountUp (Snowboard ui 09.11): a number that ticks from 0 up to `value` (ease-out, `time` s, after `delay`) and pulses
-- at the end (UI kit: «numbers never change instantly»). Renders StrokeText; props = StrokeText props + value, time,
-- delay, format(n) → string (default commas), prefix.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Style = require(ui.util.Style)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(script.Parent.StrokeText)

local e = React.createElement

local function CountUp(props)
	local v, animV = useTween(0)
	local pulse, animPulse = useTween(1)
	React.useEffect(function()
		animV(props.value or 0, props.time or 0.9, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, props.delay or 0, function()
			animPulse(1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.2)
		end)
	end, { props.value })
	local fmt = props.format or function(n)
		return Style.Commas(n)
	end
	local p = table.clone(props)
	p.text = v:map(function(n)
		return (props.prefix or "") .. fmt(n)
	end)
	p.value, p.time, p.delay, p.format, p.prefix = nil, nil, nil, nil, nil
	return e("Frame", {
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, {
		Scale = e("UIScale", { Scale = pulse }),
		Text = e(StrokeText, (function()
			p.size = UDim2.fromScale(1, 1)
			p.position = nil
			p.anchor = nil
			return p
		end)()),
	})
end

return CountUp
