--!nonstrict
-- ActionButton (ui-react 07.11): the game's gradient button (shop BUY look) with hover / press / release feel.
-- Props: look = "buy" | "equip" | "equipped" | "locked" | "shop" | "close" | "gift" (util/Style.Button) or a table
-- { fill = {Color3}, edge, ts, text }; text (overrides the look's), size, position, anchor (default 0.5,0.5 — scales
-- from the centre), textSize, corner, shine (bool: idle sweep — only the MAIN button of a screen), onActivated,
-- disabled (no press feel, still visible), zIndex, layoutOrder, icon (child element left of the label, e.g. a price icon).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local Style = require(script.Parent.Parent.util.Style)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)
local StrokeText = require(script.Parent.StrokeText)
local Shine = require(script.Parent.Shine)

local e = React.createElement

local function ActionButton(props)
	local look = type(props.look) == "table" and props.look or Style.Button[props.look or "buy"] or Style.Button.buy
	local scale, events = useHoverPress({ disabled = props.disabled })
	local corner = props.corner or 14
	local p = {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = props.size or UDim2.fromOffset(160, 44),
		Position = props.position,
		AnchorPoint = props.anchor or Vector2.new(0.5, 0.5),
		ZIndex = props.zIndex,
		LayoutOrder = props.layoutOrder,
		Visible = props.visible,
		[React.Event.Activated] = function()
			if not props.disabled and props.onActivated then
				props.onActivated()
			end
		end,
	}
	for k, v in events do
		p[k] = v
	end
	return e("TextButton", p, {
		Scale = e("UIScale", { Scale = scale }),
		Corner = e("UICorner", { CornerRadius = UDim.new(0, corner) }),
		Fill = e("UIGradient", { Color = UiTheme.Seq(look.fill), Rotation = 90 }),
		Edge = e("UIStroke", { Color = look.edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Content = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, {
			List = props.icon and e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}) or nil,
			Icon = props.icon,
			Label = e(StrokeText, {
				text = props.text or look.text,
				textSize = props.textSize or 22,
				stroke = look.ts,
				thickness = 2,
				size = props.icon and UDim2.new(0, 0, 1, 0) or UDim2.fromScale(1, 1),
				layoutOrder = 2,
				autoX = props.icon ~= nil,
			}),
		}),
		Shine = props.shine and e(Shine, { corner = corner, half = UiTheme.ShineCfg.HalfButton, index = props.shineIndex, zIndex = 3 }) or nil,
	})
end

return ActionButton
