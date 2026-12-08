--!nonstrict
-- BoardCard (Snowboard ui 09.11, = Kart Inventory ItemCard look): rarity card with the board in a viewport, NAME and
-- RARITY big on every card (Daniil's rule), price / OWNED / EQUIPPED at the bottom. Click = select (preview right).
-- Props: board (BoardConfig entry), size (Vector2), index, owned, equipped, selected, cash, onSelect.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Card = require(ui.components.Card)
local StrokeText = require(ui.components.StrokeText)
local RarityPlate = require(ui.components.RarityPlate)
local BoardView = require(ui.components.BoardView)

local e = React.createElement
local rgb = Color3.fromRGB

local function Price(props)
	local b = props.board
	local text, icon, color, stroke
	if props.equipped then
		text, color, stroke = "EQUIPPED", Style.Equipped.glow, Style.Equipped.edge
	elseif props.owned then
		text, color, stroke = "OWNED", Color3.new(1, 1, 1), Theme.Color.Ink
	elseif b.RobuxOnly then
		text, icon, color, stroke = if b.Source == "VIP" then "VIP" else "SHOP", Theme.Img.Robux, Color3.new(1, 1, 1), Theme.Color.Ink
	else
		local can = props.cash >= b.Price
		text, icon = Style.Commas(b.Price), Theme.Img.Cash
		color = if can then rgb(150, 255, 120) else rgb(255, 120, 110)
		stroke = if can then Theme.Hud.Money.stroke else rgb(70, 0, 0)
	end
	local tw = Style.TextWidth(text, 24)
	local w = tw + (icon and 34 or 0)
	return e("Frame", {
		Size = UDim2.new(1, -16, 0, 34),
		Position = UDim2.new(0, 8, 1, -42),
		BackgroundColor3 = Theme.Color.InkDeep,
		BackgroundTransparency = 0.45,
		ZIndex = 3,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Group = e("Frame", { Size = UDim2.new(0, w, 1, 0), Position = UDim2.fromScale(0.5, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1 }, {
			Icon = icon and e("ImageLabel", {
				Image = icon,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(30, 30),
				Position = UDim2.new(0, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				ZIndex = 4,
			}) or nil,
			T = e(StrokeText, {
				text = text,
				textSize = 24,
				color = color,
				stroke = stroke,
				thickness = 2,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.new(0, tw + 4, 1, 0),
				position = UDim2.fromOffset(icon and 34 or 0, 0),
				zIndex = 4,
			}),
		}),
	})
end

local function BoardCard(props)
	local b = props.board
	local size = props.size
	return e(Card, {
		size = size,
		rarity = b.Rarity,
		equipped = props.equipped,
		selected = props.selected,
		index = props.index,
		layoutOrder = b.Order,
		still = false,
		onActivated = function()
			props.onSelect(b.Id)
		end,
	}, {
		Stage = e("Frame", {
			Size = UDim2.fromOffset(size.X - 16, size.Y - 128),
			Position = UDim2.fromOffset(8, 8),
			BackgroundColor3 = Theme.Color.InkDeep,
			BackgroundTransparency = 0.72,
			ClipsDescendants = true,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Board = e(BoardView, { id = b.Id, fill = 0.82 }),
		}),
		Name = e(StrokeText, {
			text = string.upper(b.Name),
			textSize = 30,
			scaled = true,
			minSize = 14,
			thickness = 2.5,
			size = UDim2.fromOffset(size.X - 12, 32),
			position = UDim2.fromOffset(6, size.Y - 116),
		}),
		Rarity = e(RarityPlate, {
			rarity = b.Rarity,
			textSize = 22,
			zIndex = 2,
			size = UDim2.fromOffset(size.X - 24, 26),
			position = UDim2.fromOffset(12, size.Y - 80),
		}),
		Price = e(Price, { board = b, owned = props.owned, equipped = props.equipped, cash = props.cash }),
	})
end

return BoardCard
