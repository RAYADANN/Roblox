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
local RarityPlate = require(ui.components.RarityPlate)

local e = React.createElement

local function ItemCard(props)
	local it = props.item
	local size = props.size
	local small = props.small == true
	-- picture uses whatever height is left above the name. The rarity plate keeps a clear gap above the button.
	local btnH = small and 30 or 36
	local nameH = small and 18 or 22
	local rarityH = small and 20 or 22
	local gap = 14
	local buttonTop = size.Y - 8 - btnH
	local rarityY = buttonTop - gap - rarityH
	local nameY = rarityY - 4 - nameH
	local stageH = math.max(56, nameY - 14)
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
			Size = UDim2.fromOffset(size.X - 16, stageH),
			Position = UDim2.fromOffset(8, 8),
			BackgroundColor3 = UiTheme.Color.InkDeep,
			BackgroundTransparency = 0.72,
			ClipsDescendants = true,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Model = e(ItemViewport, {
				kind = it.kind, id = it.id, glyph = it.name,
				glyphSize = small and 64 or 88,
				fill = 0.74,
			}),
		}),
		Name = e(StrokeText, {
			text = it.name, textSize = small and 18 or 22, scaled = true, minSize = 12, thickness = 2,
			size = UDim2.fromOffset(size.X - 12, nameH), position = UDim2.fromOffset(6, nameY),
		}),
		Rarity = e(RarityPlate, { -- name + rarity big on every card (Daniil 07.11)
			rarity = it.rarity, textSize = small and 16 or 20, zIndex = 2,
			size = UDim2.fromOffset(size.X - 24, rarityH), position = UDim2.fromOffset(12, rarityY),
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
