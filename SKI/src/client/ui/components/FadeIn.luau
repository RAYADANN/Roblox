--!nonstrict
-- FadeIn (ui-react 07.11, windows BucksShop / Settings / Rewards): a block that appears in its turn (useAppear: fade +
-- slide `dx`/`dy` px + scale 0.96 → 1, Back) and fades out with the window (WindowContext fade). Change `key` of the
-- element (or props.appearKey) to replay it, e.g. on a tab switch.
-- Props: size (UDim2 offset), position, index (order), dx, dy (start offset, default 0 / 18), pad (room around the
-- block for outer strokes / ribbons that stick out — a CanvasGroup clips, default 10), zIndex, children.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local useAppear = require(script.Parent.Parent.hooks.useAppear)
local useWindows = require(script.Parent.Parent.hooks.useWindows)

local e = React.createElement

local function FadeIn(props)
	local a = useAppear(props.index or 1, { key = props.appearKey, stagger = props.stagger or 0.06 })
	local fade = useWindows().fade
	local pad = props.pad or 10
	local size = props.size or UDim2.new()
	local pos = (props.position or UDim2.new()) - UDim2.fromOffset(pad, pad)
	local dx, dy = props.dx or 0, props.dy or 18
	local t = if fade
		then React.joinBindings({ a = a, f = fade }):map(function(v)
			return 1 - math.clamp(v.a, 0, 1) * v.f
		end)
		else a:map(function(v)
			return 1 - math.clamp(v, 0, 1)
		end)
	return e("CanvasGroup", {
		Size = size + UDim2.fromOffset(pad * 2, pad * 2),
		Position = a:map(function(v)
			local k = 1 - v
			return pos + UDim2.fromOffset(dx * k, dy * k)
		end),
		BackgroundTransparency = 1,
		GroupTransparency = t,
		ZIndex = props.zIndex,
	}, {
		Scale = e("UIScale", {
			Scale = a:map(function(v)
				return 0.96 + 0.04 * v
			end),
		}),
		Body = e("Frame", {
			Size = size,
			Position = UDim2.fromOffset(pad, pad),
			BackgroundTransparency = 1,
		}, props.children),
	})
end

return FadeIn
