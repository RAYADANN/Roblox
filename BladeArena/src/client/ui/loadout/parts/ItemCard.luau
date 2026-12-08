--!nonstrict
-- Карточка предмета Loadout в стиле Snowboard (ui-snowstyle 20.11) = Snowboard windows/Locker/LockerCard:
-- карточка редкости (snowstyle Card: градиент, рамка, точки, блик, наведение/нажатие, появление по очереди),
-- сверху «сцена» с 3D-ножом (ItemViewport) / миниатюрой Kill FX, ИМЯ крупно, плашка РЕДКОСТИ, строка статуса:
-- EQUIPPED | OWNED | цена в монетах | CASE | EVENT. Закрытая — вуаль + замок; надетая — зелёное кольцо + EQUIPPED;
-- выбранная (превью) — белое кольцо. Клик = actions.select (купленная — сразу надеть, как раньше).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local snow = script.Parent.Parent.Parent.snowstyle
local Theme = require(snow.Theme)
local Style = require(snow.util.Style)
local Card = require(snow.components.Card)
local StrokeText = require(snow.components.StrokeText)
local RarityPlate = require(snow.components.RarityPlate)

local LoadoutView = require(script.Parent.Parent.LoadoutView)
local Strings = require(script.Parent.Parent.LoadoutStrings)
local T = require(script.Parent.Parent.LoadoutTokens)
local ItemViewport = require(script.Parent.ItemViewport)

local e = React.createElement
local rgb = Color3.fromRGB

export type Props = {
	card: LoadoutView.Card,
	kind: string,
	knifeId: string,
	coins: number,
	order: number,
	appearKey: any?,
	onPress: () -> (),
}

-- строка статуса (как LockerCard.Status): тёмная подложка, иконка + текст по центру
local function Status(props)
	local st = props.status
	local tw = Style.TextWidth(st.text, 22)
	local w = tw + (if st.icon then 32 else 0)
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
				Name = "Icon",
				Image = st.icon,
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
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
				position = UDim2.fromOffset(if st.icon then 32 else 0, 0),
				zIndex = 4,
			}),
		}),
	})
end

local function status(card, coins: number)
	local item = card.item
	if card.equipped then
		return { text = Strings.t("loadout.equipped"), color = Style.Equipped.glow, stroke = Style.Equipped.edge }
	elseif card.owned then
		return { text = Strings.t("loadout.status.owned") }
	end
	local src = item.source or {}
	if src.kind == "Shop" then
		local price = src.coins or 0
		local can = coins >= price
		return {
			text = Strings.num(price),
			icon = T.Icons.Coin,
			color = if can then rgb(150, 255, 120) else rgb(255, 120, 110),
			stroke = if can then Theme.Hud.Money.stroke else rgb(70, 0, 0),
		}
	elseif src.kind == "Case" then
		return { text = Strings.t("loadout.status.case"), color = rgb(225, 180, 255), stroke = rgb(60, 20, 100) }
	end
	return { text = Strings.t("loadout.status.event"), color = Theme.Color.Gold, stroke = rgb(110, 55, 10) }
end

local function ItemCard(props: Props)
	local card = props.card
	local item = card.item
	local size = T.L.card
	local stageH = size.Y - 120
	local view
	if props.kind == "KillFx" then
		view = e("ImageLabel", {
			Name = "KillFxThumb",
			Image = T.KillFxThumbs[item.id] or "",
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(0.9, 0.9),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 2,
		})
	else
		view = e(ItemViewport, {
			knifeId = item.id,
			size = Vector2.new(size.X - 16, stageH),
			pos = UDim2.fromScale(0.5, 0.5),
			anchor = Vector2.new(0.5, 0.5),
			fill = 0.86,
			z = 2,
		})
	end
	return e(Card, {
		size = size,
		margin = T.L.margin,
		rarity = item.rarity,
		equipped = card.equipped,
		owned = card.owned,
		lockY = stageH / 2 + 8,
		selected = card.selected and not card.equipped,
		index = props.order,
		layoutOrder = props.order,
		appearKey = props.appearKey,
		onActivated = props.onPress,
	}, {
		Stage = e("Frame", {
			Name = "Card_" .. item.id,
			Size = UDim2.fromOffset(size.X - 16, stageH),
			Position = UDim2.fromOffset(8, 8),
			BackgroundColor3 = Theme.Color.InkDeep,
			BackgroundTransparency = 0.72,
			ClipsDescendants = true,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			View = view,
		}),
		Name = e(StrokeText, {
			text = string.upper(item.name),
			textSize = 26,
			scaled = true,
			minSize = 13,
			thickness = 2.5,
			size = UDim2.fromOffset(size.X - 12, 30),
			position = UDim2.fromOffset(6, size.Y - 110),
		}),
		Rarity = e(RarityPlate, {
			rarity = item.rarity,
			textSize = 20,
			zIndex = 2,
			size = UDim2.fromOffset(size.X - 24, 24),
			position = UDim2.fromOffset(12, size.Y - 76),
		}),
		Status = e(Status, { status = status(card, props.coins) }),
	})
end

return ItemCard
