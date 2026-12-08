--!nonstrict
-- CloseButton (ui v1): the red square X of Lucky Block windows (always visible, top-right of the header).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Button = require(script.Parent.Button)

local function CloseButton(props)
	return React.createElement(Button, {
		text = "X",
		style = "Red",
		textSize = 40,
		size = props.size or UDim2.fromOffset(68, 68),
		position = props.position,
		anchor = props.anchor,
		zIndex = props.zIndex,
		onClick = props.onClick,
	})
end

return CloseButton
