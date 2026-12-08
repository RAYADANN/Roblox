--!nonstrict
-- PriceButton (ui-react 07.11): ActionButton with a currency icon + price ("1,250"). Props: price (number | string),
-- currency = "Bucks" (bill icon UiTheme.Assets.Bucks) | "Robux" (NEED_ICON disc), + ActionButton props
-- (look default "buy", size, position, onActivated …).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ActionButton = require(script.Parent.ActionButton)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))

local e = React.createElement

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function PriceButton(props)
	local robux = props.currency == "Robux"
	local text = type(props.price) == "number" and commas(props.price) or tostring(props.price or "")
	local p = table.clone(props)
	p.text = text
	p.look = props.look or "buy"
	p.icon = not robux and e("ImageLabel", { -- BUCKS bill (UiTheme.Assets.Bucks)
		Name = "BucksIcon",
		Image = UiTheme.Assets.Bucks,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(30, 30),
		LayoutOrder = 1,
	}) or e("Frame", { -- NEED_ICON_Robux
		Name = "NEED_ICON_Robux",
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = robux and Color3.fromRGB(230, 240, 255) or Color3.fromRGB(255, 205, 60),
		LayoutOrder = 1,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Edge = e("UIStroke", { Color = Color3.fromRGB(110, 70, 10), Thickness = 2 }),
	})
	-- label auto-width so icon + price centre together
	return e(ActionButton, p)
end

return PriceButton
