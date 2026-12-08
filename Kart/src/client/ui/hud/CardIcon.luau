--!nonstrict
-- CardIcon (ui-hud): a skill's 2D picture (Shared.CardIcons). A skill with no picture is a yellow NO ICON
-- highlight. Props: card, size, position, anchor, zIndex, transparency.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local CardIcons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardIcons"))

local e = React.createElement

local function CardIcon(props)
	local id = props.card
	local image = id and id ~= "" and CardIcons[id] or nil
	local common = {
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchor,
		ZIndex = props.zIndex or 3,
	}
	if type(image) == "string" then
		common.BackgroundTransparency = 1
		common.ScaleType = Enum.ScaleType.Fit
		common.Image = image
		common.ImageTransparency = props.transparency or 0
		return e("ImageLabel", common)
	end
	if id and id ~= "" then
		common.Name = "MISSING_ICON_" .. id
		common.BackgroundColor3 = Color3.fromRGB(255, 48, 64)
		common.BackgroundTransparency = 0.45
		common.BorderSizePixel = 0
		return e("Frame", common, {
			Ring = e("UIStroke", { Color = Color3.fromRGB(255, 220, 40), Thickness = 3 }),
			Tag = e("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(0.92, 0.34),
				Position = UDim2.fromScale(0.04, 0.33),
				Font = Enum.Font.GothamBold,
				Text = "NO ICON",
				TextColor3 = Color3.fromRGB(255, 236, 120),
				TextScaled = true,
				ZIndex = (props.zIndex or 3) + 1,
			}),
		})
	end
	return nil
end

return CardIcon
