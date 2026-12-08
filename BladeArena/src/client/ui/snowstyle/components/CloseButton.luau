--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/CloseButton.luau, unchanged.
-- CloseButton (ui-phone v3, 12.11 — Daniil 19:08: «кнопка закрытия не круглая, верни квадрат»): a red ROUNDED SQUARE
-- like the game's other buttons (corner 12 design px), geometric X — two white bars crossed at 45° exactly in the
-- centre with a dark outline. Look: Theme.Button.Close gradient, dark edge, white rim highlight inside; press squeeze
-- (useHoverPress). The invisible touch area is hitPad × the size (phone ≥ 44 pt). Default 68 design px.
-- Props: position, anchor (default 0.5, 0.5), size (UDim2, square), onActivated, zIndex, hitPad, corner.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)

local e = React.createElement
local C = UiTheme.Button.Close

local function Bar(rot: number, color: Color3, w: number, z: number)
	return e("Frame", {
		Size = UDim2.new(0.56 + w, 0, 0.13 + w, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = rot,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = z,
	}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) })
end

local function CloseButton(props)
	local scale, events = useHoverPress()
	local function activated()
		if props.onActivated then
			props.onActivated()
		end
	end
	local p = {
		Name = "Close",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = props.size or UDim2.fromOffset(68, 68),
		Position = props.position,
		AnchorPoint = props.anchor or Vector2.new(0.5, 0.5),
		ZIndex = props.zIndex,
		[React.Event.Activated] = activated,
	}
	local hit = {
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(props.hitPad or 1.7, props.hitPad or 1.7),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 10,
		[React.Event.Activated] = activated,
	}
	for k, v in events do
		p[k] = v
		hit[k] = v
	end
	local ink = C.Edge
	local corner = UDim.new(0, props.corner or 12)
	return e("TextButton", p, {
		Scale = e("UIScale", { Scale = scale }),
		Corner = e("UICorner", { CornerRadius = corner }),
		Fill = e("UIGradient", { Color = UiTheme.Seq(C.Fill), Rotation = 90 }),
		Edge = e("UIStroke", { Color = ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Rim = e("Frame", { -- thin light ring inside the edge (the button's top light)
			Size = UDim2.new(1, -6, 1, -6),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, math.max(2, corner.Offset - 3)) }),
			S = e("UIStroke", { Color = C.Light, Thickness = 2, Transparency = 0.35 }),
		}),
		Glyph = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, {
			-- dark outline under the white bars = the game's stroked-text look
			A0 = Bar(45, ink, 0.07, 3),
			B0 = Bar(-45, ink, 0.07, 3),
			A = Bar(45, Color3.new(1, 1, 1), 0, 4),
			B = Bar(-45, Color3.new(1, 1, 1), 0, 4),
		}),
		Hit = e("TextButton", hit),
	})
end

return CloseButton
