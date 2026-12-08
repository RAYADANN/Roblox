--!nonstrict
-- Rays (ui v1): spinning sunburst behind a reward (pure frames, no images): `count` light wedges from the centre with
-- a transparent→colour gradient, slow rotation. Props: color, size (design px), count (12), speed (deg/s, 20),
-- transparency (number | binding), zIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local useWave = require(script.Parent.Parent.hooks.useWave)

local e = React.createElement

local function Rays(props)
	local t = useWave(true)
	local n = props.count or 12
	local size = props.size or 700
	local children = {}
	for i = 1, n do
		children["R" .. i] = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, size * 0.09, 1, 0),
			Rotation = (i - 1) * 180 / n,
			BackgroundColor3 = props.color or Color3.new(1, 1, 1),
			BackgroundTransparency = props.transparency or 0.35,
			BorderSizePixel = 0,
			ZIndex = props.zIndex,
		}, {
			Fade = e("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0.1),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	return e("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = props.position or UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Rotation = t:map(function(x)
			return (x * (props.speed or 20)) % 360
		end),
		ZIndex = props.zIndex,
	}, children)
end

return Rays
