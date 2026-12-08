--!nonstrict
-- CloseButton (ui-react 07.11): the shop's red X (63 px, corner 14). Props: position, anchor, size, onActivated, zIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ActionButton = require(script.Parent.ActionButton)

local function CloseButton(props)
	return React.createElement(ActionButton, {
		look = "close",
		text = "X",
		textSize = 46,
		size = props.size or UDim2.fromOffset(63, 63),
		position = props.position,
		anchor = props.anchor,
		corner = 14,
		hitPad = props.hitPad or 1.6, -- ui-phone-audit: phone touch area ≥ 44 pt
		zIndex = props.zIndex,
		onActivated = props.onActivated,
	})
end

return CloseButton
