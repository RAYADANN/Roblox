--!strict
-- Карточка предмета в сетке (RA): верх — картинка на фоне цвета редкости (закрытая — темнее, замок по центру),
-- низ — тёмная полоса с редкостью и именем. Рамка цвета редкости (Mythic — радуга), выбранная — белая,
-- надетая — зелёная + ярлык EQUIPPED. Наведение: карточка чуть крупнее, вокруг замка кольцо.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local LoadoutView = require(script.Parent.Parent.LoadoutView)
local Strings = require(script.Parent.Parent.LoadoutStrings)
local T = require(script.Parent.Parent.LoadoutTokens)
local ItemViewport = require(script.Parent.ItemViewport)
local Prims = require(script.Parent.Prims)

local e = React.createElement
local C = T.L.card

export type Props = {
	card: LoadoutView.Card,
	kind: string,
	knifeId: string, -- для SKINS — нож, на котором показываем
	order: number,
	onPress: () -> (),
}

local function ItemCard(props: Props): React.Node
	local card = props.card
	local item = card.item
	local style = T.Rarity[item.rarity] or T.Rarity.Common
	local hover, setHover = React.useState(false)
	local scaleRef = React.useRef(nil :: UIScale?)
	local w, h = T.L.grid.w, T.L.grid.h
	local topH = h - C.stripH

	local edgeColor = if card.selected then T.Colors.white elseif card.equipped then T.Colors.green else style.edge
	local edgeW = if card.selected or card.equipped then C.edge + 1 else C.edge

	local image: any
	if props.kind == "KillFx" then
		image = Prims.Icon({
			image = T.KillFxThumbs[item.id] or "",
			key = "KillFx_" .. item.id,
			size = Vector2.new(w - 8, topH - 6),
			pos = UDim2.new(0.5, 0, 0, 3),
			anchor = Vector2.new(0.5, 0),
			z = 2,
		})
	else
		image = e(ItemViewport, {
			knifeId = if props.kind == "Knife" or props.kind == "Skin" then item.id else props.knifeId, -- скин: id = ключ модели
			size = Vector2.new(w - 4, topH - 4),
			pos = UDim2.new(0.5, 0, 0, 2),
			anchor = Vector2.new(0.5, 0),
			fill = 0.9,
			z = 2,
		})
	end

	return e("TextButton", {
		Name = "Card_" .. item.id,
		Text = "",
		AutoButtonColor = false,
		Modal = true,
		BackgroundColor3 = style.strip,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(w, h),
		LayoutOrder = props.order,
		ZIndex = if hover then 3 else 1,
		[React.Event.Activated] = props.onPress,
		[React.Event.MouseEnter] = function()
			setHover(true)
			Prims.press(scaleRef.current, 1.05)
		end,
		[React.Event.MouseLeave] = function()
			setHover(false)
			Prims.press(scaleRef.current, 1)
		end,
		[React.Event.MouseButton1Down] = function()
			Prims.press(scaleRef.current, 0.95)
		end,
		[React.Event.MouseButton1Up] = function()
			Prims.press(scaleRef.current, 1.05)
		end,
	}, {
		Scale = e("UIScale", { ref = scaleRef }),
		Corner = Prims.corner(C.radius),
		Edge = e("UIStroke", {
			Color = if style.rainbow and not (card.selected or card.equipped) then T.Colors.white else edgeColor,
			Thickness = edgeW,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, {
			Rainbow = if style.rainbow and not (card.selected or card.equipped)
				then e("UIGradient", { Color = T.Rainbow, Rotation = 90 })
				else nil,
		}),
		Top = e("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, topH),
			ZIndex = 1,
		}, {
			Corner = Prims.corner(C.radius),
			-- верх светлее, низ темнее (как подложки RA)
			Gradient = e("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(
					if card.owned then style.top else style.topLocked,
					(if card.owned then style.top else style.topLocked):Lerp(Color3.new(0, 0, 0), 0.25)
				),
			}),
			Image = image,
			Dim = if not card.owned
				then e("Frame", { -- закрытый предмет — притушен
					BackgroundColor3 = style.topLocked,
					BackgroundTransparency = 0.45,
					BorderSizePixel = 0,
					Size = UDim2.fromScale(1, 1),
					ZIndex = 3,
				}, { Corner = Prims.corner(C.radius) })
				else nil,
			Lock = if not card.owned
				then Prims.Icon({
					key = "Lock",
					size = Vector2.new(C.lock, C.lock),
					pos = UDim2.fromScale(0.5, 0.5),
					anchor = Vector2.new(0.5, 0.5),
					z = 5,
				})
				else nil,
			LockRing = if not card.owned and hover
				then Prims.Icon({
					key = "LockRing",
					size = Vector2.new(C.lock * 1.9, C.lock * 1.9),
					pos = UDim2.fromScale(0.5, 0.5),
					anchor = Vector2.new(0.5, 0.5),
					z = 4,
				})
				else nil,
			-- нижний край картинки: прямой (скругление только у карточки)
			Square = e("Frame", {
				BackgroundColor3 = (if card.owned then style.top else style.topLocked):Lerp(Color3.new(0, 0, 0), 0.25),
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, C.radius),
				Position = UDim2.new(0, 0, 1, -C.radius),
				ZIndex = 1,
			}),
		}),
		Rarity = Prims.Text({
			text = Strings.t("loadout.rarity." .. item.rarity),
			size = C.raritySize,
			font = T.Font.heavy,
			color = style.text,
			pos = UDim2.new(0.5, 0, 0, topH + 12),
			anchor = Vector2.new(0.5, 0.5),
			z = 2,
		}),
		Name = Prims.Text({
			text = item.name,
			size = C.nameSize,
			font = T.Font.heavy,
			color = T.Colors.white,
			pos = UDim2.new(0.5, 0, 0, topH + 26),
			anchor = Vector2.new(0.5, 0.5),
			z = 2,
		}),
		Equipped = if card.equipped
			then e("Frame", {
				BackgroundColor3 = T.Colors.green,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(52, 14),
				Position = UDim2.fromOffset(-2, 2),
				Rotation = -4,
				ZIndex = 6,
			}, {
				Corner = Prims.corner(3),
				Label = Prims.Text({
					text = Strings.t("loadout.equipped"),
					size = 7.5,
					font = T.Font.heavy,
					color = Color3.fromRGB(226, 255, 210),
					box = UDim2.fromScale(1, 1),
					z = 7,
				}),
			})
			else nil,
	})
end

return ItemCard
