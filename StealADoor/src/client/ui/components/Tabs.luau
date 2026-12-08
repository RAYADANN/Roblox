--!nonstrict
-- Tabs (ui v1): Lucky Block pill tabs (pink / cyan / green …). The selected one is full colour and a bit bigger, the
-- others are dimmed. Props: tabs = { { id, label, style? } }, selected, onSelect(id), height (52), position, anchor,
-- zIndex, layoutOrder.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)
local C = require(script.Parent.Corner)
local Text = require(script.Parent.Text)
local usePress = require(script.Parent.Parent.hooks.usePress)
local join = require(script.Parent.Parent.util.join)

local e = React.createElement

local function Pill(props)
	local scale, events = usePress()
	local st = Theme.Button[props.style] or Theme.Button.Pink
	local on = props.selected
	return e(
		"TextButton",
		join(events, {
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, props.height),
			LayoutOrder = props.order,
			ZIndex = props.zIndex,
			[React.Event.Activated] = function()
				props.onSelect(props.id)
			end,
		}),
		{
			Scale = e("UIScale", {
				Scale = scale:map(function(s)
					return s * (if on then 1.06 else 0.94)
				end),
			}),
			Corner = C.corner(Theme.Radius.M),
			Stroke = C.stroke(Theme.Darken(st.Edge, 0.3), if on then 4 else 3),
			Gradient = C.gradient(
				if on then st.Top else Theme.Darken(st.Top, 0.35),
				if on then st.Bot else Theme.Darken(st.Bot, 0.35)
			),
			Pad = C.pad(22, 0, 22, 0),
			Label = e(Text, {
				text = props.label,
				textSize = Theme.Size.Body + 2,
				autoX = true,
				size = UDim2.fromScale(0, 1),
				transparency = if on then 0 else 0.15,
				zIndex = props.zIndex,
			}),
		}
	)
end

local function Tabs(props)
	local children = { List = C.list(Enum.FillDirection.Horizontal, 12) }
	for i, t in props.tabs do
		children[t.id] = e(Pill, {
			id = t.id,
			label = t.label,
			style = t.style or Theme.TabColors[(i - 1) % #Theme.TabColors + 1],
			selected = props.selected == t.id,
			onSelect = props.onSelect,
			height = props.height or 52,
			order = i,
			zIndex = props.zIndex,
		})
	end
	return e("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, (props.height or 52) + 8),
		Position = props.position,
		AnchorPoint = props.anchor,
		LayoutOrder = props.layoutOrder,
		ZIndex = props.zIndex,
	}, children)
end

return Tabs
