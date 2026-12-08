--!nonstrict
-- CountUp (ui v1): a number that rolls to its new value (0.45 s, ease-out) and pulses when it grows (studio-ui §4).
-- Props: value, format (fn number → string), + all Text props (textSize, color, stroke, size, xAlign …).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Text = require(script.Parent.Text)
local useTween = require(script.Parent.Parent.hooks.useTween)
local useSpring = require(script.Parent.Parent.hooks.useSpring)
local join = require(script.Parent.Parent.util.join)

local e = React.createElement

local function CountUp(props)
	local v, animate = useTween(props.value or 0)
	local pulse, go, jump = useSpring(1)
	local prev = React.useRef(props.value or 0)
	React.useEffect(function()
		local to = props.value or 0
		if to ~= prev.current then
			if to > prev.current then
				jump(1.14)
				go(1, { frequency = 4, dampingRatio = 0.4 })
			end
			prev.current = to
			animate(to, 0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		end
		return nil
	end, { props.value })
	local fmt = props.format or tostring
	local text = v:map(function(x)
		return fmt(x)
	end)
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchor,
		LayoutOrder = props.layoutOrder,
		AutomaticSize = if props.autoX then Enum.AutomaticSize.X else nil,
	}, {
		Scale = e("UIScale", { Scale = pulse }),
		Label = e(Text, join(props, { text = text, size = if props.autoX then UDim2.fromScale(0, 1) else UDim2.fromScale(1, 1), position = UDim2.new(), anchor = Vector2.zero, layoutOrder = 0 })),
	})
end

return CountUp
