--!nonstrict
-- RarityTag (ui v1): pill with the rarity colour (RarityConfig via Theme.RarityColor); Godly / Secret (and the Rainbow
-- mutation) get the swaying rainbow fill of Grow a Garden 2. Props: rarity, text (default = rarity), mutation
-- (true → the tag is a mutation tag: Gold / Rainbow / Crystal colours), size (default auto width × 34), textSize,
-- position, anchor, layoutOrder, zIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)
local C = require(script.Parent.Corner)
local Text = require(script.Parent.Text)
local useWave = require(script.Parent.Parent.hooks.useWave)

local e = React.createElement

local function RarityTag(props)
	local id = props.rarity or "Common"
	local color, rainbow
	if props.mutation then
		local m = Theme.Mutation[id]
		color = m and m.Color or Color3.new(1, 1, 1)
		rainbow = m ~= nil and m.Rainbow
	else
		color = Theme.RarityColor(id)
		rainbow = Theme.IsRainbow(id)
	end
	local t = useWave(rainbow)
	local ts = props.textSize or Theme.Size.Small + 3
	return e("Frame", {
		Size = props.size or UDim2.fromOffset(0, ts + 14),
		AutomaticSize = if props.size then nil else Enum.AutomaticSize.X,
		Position = props.position,
		AnchorPoint = props.anchor,
		LayoutOrder = props.layoutOrder,
		ZIndex = props.zIndex,
		BackgroundColor3 = if rainbow then Color3.new(1, 1, 1) else color,
		BorderSizePixel = 0,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Stroke = C.stroke(Theme.Color.Ink, 3),
		Pad = C.pad(14, 0, 14, 0),
		Rainbow = if rainbow
			then e("UIGradient", {
				Color = Theme.Rainbow,
				Offset = t:map(function(x)
					return Vector2.new(math.sin(x * 1.6) * 0.35, 0)
				end),
			})
			else nil,
		Label = e(Text, {
			text = props.text or id,
			textSize = ts,
			size = UDim2.new(0, 0, 1, 0),
			autoX = true,
			zIndex = props.zIndex,
		}),
	})
end

return RarityTag
