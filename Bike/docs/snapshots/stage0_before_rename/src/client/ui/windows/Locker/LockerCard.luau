--!nonstrict
-- LockerCard (Snowboard ui v4, 10.11; = BoardCard / Kart Inventory ItemCard look): rarity card with the 3D item
-- (components/ItemView, static), NAME and RARITY big (studio rule), status line at the bottom:
-- EQUIPPED | OWNED | Cash price | Robux price | LV n | CASE | VIP | NONE. Click = select (preview on the left).
-- Props: entry = { key, name, rarity, build, status = { text, icon?, color?, stroke? }, owned, equipped, swatch (Color3?) },
-- size, index, selected, onSelect.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Card = require(ui.components.Card)
local StrokeText = require(ui.components.StrokeText)
local RarityPlate = require(ui.components.RarityPlate)
local ItemView = require(ui.components.ItemView)

local e = React.createElement

local function Status(props)
	local st = props.status
	local tw = Style.TextWidth(st.text, 22)
	local w = tw + (st.icon and 32 or 0)
	return e("Frame", {
		Size = UDim2.new(1, -16, 0, 32),
		Position = UDim2.new(0, 8, 1, -40),
		BackgroundColor3 = Theme.Color.InkDeep,
		BackgroundTransparency = 0.45,
		ZIndex = 3,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Group = e("Frame", { Size = UDim2.new(0, w, 1, 0), Position = UDim2.fromScale(0.5, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1 }, {
			Icon = st.icon and e("ImageLabel", {
				Image = st.icon,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(28, 28),
				Position = UDim2.new(0, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				ZIndex = 4,
			}) or nil,
			T = e(StrokeText, {
				text = st.text,
				textSize = 22,
				color = st.color or Color3.new(1, 1, 1),
				stroke = st.stroke or Theme.Color.Ink,
				thickness = 2,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.new(0, tw + 4, 1, 0),
				position = UDim2.fromOffset(st.icon and 32 or 0, 0),
				zIndex = 4,
			}),
		}),
	})
end

local function LockerCard(props)
	local it = props.entry
	local size = props.size
	return e(Card, {
		size = size,
		rarity = it.rarity,
		equipped = it.equipped,
		owned = it.owned,
		lockY = (size.Y - 120) / 2 + 8,
		selected = props.selected,
		index = props.index,
		layoutOrder = props.index,
		appearKey = props.appearKey,
		fade = props.fade,
		onActivated = function()
			props.onSelect(it.key)
		end,
	}, {
		Stage = e("Frame", {
			Size = UDim2.fromOffset(size.X - 16, size.Y - 120),
			Position = UDim2.fromOffset(8, 8),
			BackgroundColor3 = Theme.Color.InkDeep,
			BackgroundTransparency = 0.72,
			ClipsDescendants = true,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			View = it.build and e(ItemView, { key = it.viewKey or it.key, image = it.image, build = it.build, fill = 0.8, dir = it.dir, empty = it.name }) or nil,
			Swatch = it.swatch and e("Frame", {
				Size = UDim2.new(1, -24, 0, 14),
				Position = UDim2.new(0, 12, 1, -22),
				BackgroundColor3 = it.swatch,
				ZIndex = 3,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Edge = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }),
			}) or nil,
			None = it.none and e(StrokeText, { text = "NONE", textSize = 34, color = Theme.Text.Muted, thickness = 2.5 }) or nil,
		}),
		Name = e(StrokeText, {
			text = string.upper(it.name),
			textSize = 26,
			scaled = true,
			minSize = 13,
			thickness = 2.5,
			size = UDim2.fromOffset(size.X - 12, 30),
			position = UDim2.fromOffset(6, size.Y - 110),
		}),
		Rarity = e(RarityPlate, {
			rarity = it.rarity,
			textSize = 20,
			zIndex = 2,
			size = UDim2.fromOffset(size.X - 24, 24),
			position = UDim2.fromOffset(12, size.Y - 76),
		}),
		Status = e(Status, { status = it.status }),
	})
end

return LockerCard
