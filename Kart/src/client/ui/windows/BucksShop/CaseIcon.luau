--!nonstrict
-- CaseIcon (ui-react 07.11, BucksShop): plate of a case — rarity fill + rim, dots, the case art spot
-- (NEED_ICON_<caseId>: no art yet → initials), soft bob. Props: case (BucksShopConfig entry), size (Vector2), position,
-- anchor, glyphSize, zIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local ui = script.Parent.Parent.Parent
local Style = require(ui.util.Style)
local useFx = require(ui.hooks.useFx)
local StrokeText = require(ui.components.StrokeText)
local Dots = require(ui.components.Dots)
local RarityFrame = require(ui.components.RarityFrame)

local e = React.createElement

local function initials(name: string): string
	local s = ""
	for w in name:gmatch("%a+") do
		s ..= w:sub(1, 1):upper()
	end
	return s:sub(1, 2)
end

local function CaseIcon(props)
	local c = props.case
	local size = props.size or Vector2.new(170, 170)
	local bob = useFx.pulse(-1, 1, 2.4)
	return e("Frame", {
		Size = UDim2.fromOffset(size.X, size.Y),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = props.zIndex,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 22) }),
		Fill = e("UIGradient", { Color = UiTheme.Seq(Style.RarityFill(c.rarity)), Rotation = 90 }),
		Rim = e(RarityFrame, { rarity = c.rarity, thickness = 3 }),
		Dots = e(Dots, { tile = 230, corner = 22, zIndex = 0 }),
		Spot = e("Frame", {
			Size = UDim2.fromScale(0.8, 0.8),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.8,
			ZIndex = 1,
		}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		Art = e("Frame", { -- NEED_ICON_<caseId>: the case picture
			Name = "NEED_ICON_" .. c.id,
			Size = UDim2.fromScale(0.7, 0.7),
			Position = bob:map(function(b)
				return UDim2.new(0.5, 0, 0.5, b * 5)
			end),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			Glyph = e(StrokeText, { text = initials(c.name), textSize = props.glyphSize or 72, thickness = 3 }),
		}),
	})
end

return CaseIcon
