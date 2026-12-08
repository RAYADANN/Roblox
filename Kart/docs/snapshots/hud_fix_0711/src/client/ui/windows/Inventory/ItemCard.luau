--!nonstrict
-- ItemCard (ui-react 07.11): one inventory card = components/Card + model / glyph, name, rarity, small button
-- (EQUIP / EQUIPPED / LOCKED). Props: item, size (Vector2 body), index, appearKey, selected, fade, onSelect(item),
-- onEquip(item), small (Skills grid: smaller text).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local ui = script.Parent.Parent.Parent
local Style = require(ui.util.Style)
local Card = require(ui.components.Card)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local ItemViewport = require(ui.components.ItemViewport)

local e = React.createElement

local function ItemCard(props)
	local it = props.item
	local size = props.size
	local small = props.small == true
	local stageH = math.floor(size.Y * (small and 0.48 or 0.54))
	local btnH = small and 30 or 36
	local look = it.equipped and "equipped" or it.owned and "equip" or "locked"
	return e(Card, {
		size = size,
		rarity = it.rarity,
		owned = it.owned,
		equipped = it.equipped,
		selected = props.selected,
		index = props.index,
		appearKey = props.appearKey,
		fade = props.fade,
		layoutOrder = props.index,
		lockY = 10 + stageH / 2,
		onActivated = function()
			props.onSelect(it)
		end,
	}, {
		Stage = e("Frame", {
			Size = UDim2.fromOffset(size.X - 20, stageH),
			Position = UDim2.fromOffset(10, 10),
			BackgroundColor3 = UiTheme.Color.InkDeep,
			BackgroundTransparency = 0.72,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Model = e(ItemViewport, { kind = it.kind, id = it.id, glyph = it.name, glyphSize = small and 48 or 64 }),
		}),
		Name = e(StrokeText, {
			text = it.name, textSize = small and 18 or 22, scaled = true, minSize = 12, thickness = 2,
			size = UDim2.fromOffset(size.X - 12, small and 20 or 26), position = UDim2.fromOffset(6, (small and 16 or 14) + stageH),
		}),
		Rarity = e(StrokeText, {
			text = Style.RarityName(it.rarity), textSize = small and 14 or 16, thickness = 1.5,
			size = UDim2.fromOffset(size.X - 12, small and 14 or 20), position = UDim2.fromOffset(6, (small and 36 or 40) + stageH),
		}),
		Button = e(ActionButton, {
			look = look,
			size = UDim2.fromOffset(size.X - 30, btnH),
			position = UDim2.new(0.5, 0, 1, -(btnH / 2 + 8)),
			textSize = small and 17 or 22,
			corner = 11,
			disabled = not it.owned or it.equipped,
			zIndex = 3,
			onActivated = function()
				props.onEquip(it)
			end,
		}),
	})
end

return ItemCard
