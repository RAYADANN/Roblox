--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/ActionButton.luau, unchanged.
-- ActionButton (ui-react 07.11): the game's gradient button (shop BUY look) with hover / press / release feel.
-- Props: look = "buy" | "equip" | "equipped" | "locked" | "shop" | "close" | "gift" (util/Style.Button) or a table
-- { fill = {Color3}, edge, ts, text }; text (overrides the look's), size, position, anchor (default 0.5,0.5 — scales
-- from the centre), textSize, corner, shine (bool: idle sweep — only the MAIN button of a screen), onActivated,
-- disabled (no press feel, still visible), zIndex, layoutOrder, icon (child element left of the label, e.g. a price icon),
-- popIndex / popKey (optional): replay a scale pop without moving the button, e.g. when the shop tab changes.
-- v8 shop: extra (element placed inside the button, outside the centred icon+label row — e.g. the «x3» chip of a case
-- button), padLeft (px kept free on the left of that row for the extra element). name (instance Name, onboarding v3).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local Style = require(script.Parent.Parent.util.Style)
local useHoverPress = require(script.Parent.Parent.hooks.useHoverPress)
local useAppear = require(script.Parent.Parent.hooks.useAppear)
local StrokeText = require(script.Parent.StrokeText)
local Shine = require(script.Parent.Shine)

local e = React.createElement

-- Scale-only pop when a shop section changes. Position stays on the button. Mounted only if popIndex / popKey is set,
-- so other buttons keep a single hover scale. Stacks with the hover UIScale (Roblox multiplies UIScales).
local function PopScale(props)
	local a = useAppear(props.index or 1, { key = props.key, stagger = 0.045 })
	return e("UIScale", {
		Scale = a:map(function(v)
			return 0.88 + 0.12 * math.clamp(v, 0, 1)
		end),
	})
end

local function ActionButton(props)
	local look = type(props.look) == "table" and props.look or Style.Button[props.look or "buy"] or Style.Button.buy
	local scale, events = useHoverPress({ disabled = props.disabled })
	local corner = props.corner or 14
	local p = {
		Name = props.name, -- onboarding v3 (17.11): instance name, so the spotlight can find the real button (e.g. GoButton)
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
	-- ui-phone-audit (12.11): hitPad = invisible touch area × hitPad around the button (phone: the X of a window is
	-- ~29 pt on screen → ×1.6 ≈ 46 pt); same press feel + Activated as the button itself
	local hit = nil
	if props.hitPad then
		hit = {
			Text = "",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(props.hitPad, props.hitPad),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 10,
			[React.Event.Activated] = p[React.Event.Activated],
		}
		for k, v in events do
			hit[k] = v
		end
	end
	return e("TextButton", p, {
		Scale = e("UIScale", { Scale = scale }),
		Corner = e("UICorner", { CornerRadius = UDim.new(0, corner) }),
		Fill = e("UIGradient", { Color = UiTheme.Seq(look.fill), Rotation = 90 }),
		Edge = e("UIStroke", { Color = look.edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Extra = props.extra,
		Content = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, {
			Pad = props.padLeft and e("UIPadding", { PaddingLeft = UDim.new(0, props.padLeft) }) or nil,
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
		Pop = (props.popIndex ~= nil or props.popKey ~= nil) and e(PopScale, { index = props.popIndex, key = props.popKey }) or nil,
		Hit = props.hitPad and e("TextButton", hit) or nil,
	})
end

return ActionButton
