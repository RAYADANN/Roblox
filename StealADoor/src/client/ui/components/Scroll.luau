--!nonstrict
-- Scroll (ui v1): vertical scrolling list / grid inside a window body. Props: size, position, layoutOrder, gap,
-- grid (Vector2 cell size → UIGridLayout), padding, children.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)
local C = require(script.Parent.Corner)

local e = React.createElement

local function Scroll(props)
	local children = {
		Pad = C.pad(props.padding or 8, props.padding or 8, (props.padding or 8) + 10, props.padding or 8),
		Layout = if props.grid
			then e("UIGridLayout", {
				CellSize = UDim2.fromOffset(props.grid.X, props.grid.Y),
				CellPadding = UDim2.fromOffset(props.gap or 14, props.gap or 14),
				SortOrder = Enum.SortOrder.LayoutOrder,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			})
			else C.list(Enum.FillDirection.Vertical, props.gap or 14, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top),
	}
	for k, v in props.children or {} do
		children[k] = v
	end
	return e("ScrollingFrame", {
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		LayoutOrder = props.layoutOrder,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 10,
		ScrollBarImageColor3 = Theme.Color.HeaderBot,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = props.zIndex,
	}, children)
end

return Scroll
