--!nonstrict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/components/RarityPlate.luau, unchanged.
-- RarityPlate (vfx 07.11, Daniil: «на каждой карточке пишется название и редкость» — docs/style-guide.md): a plate in
-- the rarity colour with the rarity name in big white letters, put on every item card (inventory, deck, case rewards,
-- case roulette). Mythic: #FF3B5C (v6). Props: rarity, size, position, anchor, textSize (max, scaled), corner, zIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local Style = require(script.Parent.Parent.util.Style)
local StrokeText = require(script.Parent.StrokeText)

local useFx = require(script.Parent.Parent.hooks.useFx)

local e = React.createElement
local BLACK = Color3.new(0, 0, 0)

-- v7: Secret plate — black plate, black-rainbow rim turning, rainbow letters sliding
local function SecretPlate(props)
	local rim, txt = React.useRef(nil), React.useRef(nil)
	useFx.rotate(rim, 90)
	useFx.slide(txt, 0.45)
	return e("Frame", {
		Size = props.size,
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundColor3 = Color3.fromRGB(10, 6, 18),
		BorderSizePixel = 0,
		ZIndex = props.zIndex,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, props.corner or 8) }),
		Edge = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, {
			Sweep = e("UIGradient", { ref = rim, Color = Style.SecretSweep }),
		}),
		Label = e("TextLabel", {
			Text = "SECRET",
			FontFace = Style.Font,
			TextScaled = true,
			TextColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0.94, 0.86),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = props.zIndex,
		}, {
			Max = e("UITextSizeConstraint", { MaxTextSize = props.textSize or 20, MinTextSize = 10 }),
			Grad = e("UIGradient", { ref = txt, Color = Style.SecretText }),
			Stroke = e("UIStroke", { Color = BLACK, Thickness = 2 }),
		}),
	})
end

local function RarityPlate(props)
	local r = props.rarity or "Common"
	if r == "Secret" then
		return e(SecretPlate, props)
	end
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
			Color = UiTheme.Seq({ c:Lerp(Color3.new(1, 1, 1), 0.1), c:Lerp(BLACK, 0.25) }), -- v6: Mythic = plain #FF3B5C plate like the others
			Rotation = 90,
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
