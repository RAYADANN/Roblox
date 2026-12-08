--!nonstrict
-- RarityPlate (vfx 07.11, Daniil: «на каждой карточке пишется название и редкость» — docs/style-guide.md): a plate in
-- the rarity colour with the rarity name in big white letters, put on every item card (inventory, deck, case rewards,
-- case roulette). Mythic: rainbow fill. Props: rarity, size, position, anchor, textSize (max, scaled), corner, zIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local Style = require(script.Parent.Parent.util.Style)
local StrokeText = require(script.Parent.StrokeText)

local e = React.createElement
local BLACK = Color3.new(0, 0, 0)

local function RarityPlate(props)
	local r = props.rarity or "Common"
	local mythic = r == "Mythic"
	local c = Style.RarityColor(r)
	return e("Frame", {
		Size = props.size,
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = props.zIndex,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, props.corner or 8) }),
		Fill = e("UIGradient", {
			Color = mythic and Style.Rainbow or UiTheme.Seq({ c:Lerp(Color3.new(1, 1, 1), 0.1), c:Lerp(BLACK, 0.25) }),
			Rotation = mythic and 0 or 90,
		}),
		Edge = e("UIStroke", { Color = Style.RarityEdge(r), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Label = e(StrokeText, {
			text = string.upper(Style.RarityName(r)),
			textSize = props.textSize or 20,
			scaled = true,
			minSize = 10,
			thickness = 2,
			stroke = Style.RarityEdge(r),
			size = UDim2.fromScale(0.94, 0.86),
			position = UDim2.fromScale(0.5, 0.5),
			anchor = Vector2.new(0.5, 0.5),
			zIndex = props.zIndex,
		}),
	})
end

return RarityPlate
