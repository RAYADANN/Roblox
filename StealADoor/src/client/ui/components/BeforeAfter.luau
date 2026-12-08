--!nonstrict
-- BeforeAfter (ui v1): the +1 Spider Arm row «[before] → [after]» (docs/references/ui/SpiderArm_rebirth_popup.png):
-- two coloured stud plates with an arrow between. Props: label, before, after, style ("Blue" | "Orange" | …),
-- icon (Icons id), layoutOrder, height (64), width (total, 700).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)
local C = require(script.Parent.Corner)
local Text = require(script.Parent.Text)
local Icon = require(script.Parent.Icon)

local e = React.createElement

local function Plate(props)
	local st = Theme.Button[props.style] or Theme.Button.Blue
	return e("Frame", {
		Size = UDim2.new(0.5, -40, 1, 0),
		LayoutOrder = props.order,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, {
		Corner = C.corner(Theme.Radius.S),
		Stroke = C.stroke(Theme.Darken(st.Edge, 0.2), 3),
		Gradient = C.gradient(st.Top, st.Bot),
		Icon = props.icon and e(Icon, {
			id = props.icon,
			size = UDim2.new(0, props.h - 18, 0, props.h - 18),
			position = UDim2.new(0, 10, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
		}) or nil,
		Label = e(Text, {
			text = props.text,
			textSize = Theme.Size.Big - 2,
			scaled = true,
			size = UDim2.new(1, if props.icon then -(props.h + 10) else -20, 1, -10),
			position = UDim2.new(0, if props.icon then props.h else 10, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
		}),
	})
end

local function BeforeAfter(props)
	local h = props.height or 64
	local pre = if props.label then props.label .. ": " else ""
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, props.width or 700, 0, h),
		LayoutOrder = props.layoutOrder,
	}, {
		List = C.list(Enum.FillDirection.Horizontal, 16),
		Before = e(Plate, { text = pre .. props.before, style = props.style, icon = props.icon, h = h, order = 1 }),
		Arrow = e(Text, {
			text = ">",
			textSize = 46,
			size = UDim2.fromOffset(48, h),
			layoutOrder = 2,
		}),
		After = e(Plate, { text = pre .. props.after, style = props.style, icon = props.icon, h = h, order = 3 }),
	})
end

return BeforeAfter
