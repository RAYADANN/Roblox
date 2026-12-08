--!strict
-- Правая панель RA: колонка вкладок (KNIVES / SKINS / KILL FX — миниатюра, подпись, надетый предмет зелёным,
-- галочка; у выбранной — белый фон и стрелка вправо; под ними клавиши Q / E) + заголовок, «N / M owned»,
-- фильтры (All / … / Event) и сетка карточек 4 в ряд с прокруткой.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local LoadoutTypes = require(script.Parent.Parent.LoadoutTypes)
local LoadoutView = require(script.Parent.Parent.LoadoutView)
local Strings = require(script.Parent.Parent.LoadoutStrings)
local T = require(script.Parent.Parent.LoadoutTokens)
local ItemCard = require(script.Parent.ItemCard)
local ItemViewport = require(script.Parent.ItemViewport)
local Prims = require(script.Parent.Prims)

local e = React.createElement
local L = T.L

export type Props = {
	state: LoadoutTypes.State,
	actions: LoadoutTypes.Actions,
}

local function TabCard(props: { kind: string, state: LoadoutTypes.State, actions: LoadoutTypes.Actions, index: number }): React.Node
	local tc = L.tabCard
	local kind = props.kind
	local on = props.state.kind == kind
	local equippedId = if kind == "Skin" then LoadoutView.equippedSkin(props.state) else (props.state.equipped[kind] or LoadoutConfig.Defaults[kind])
	local item = LoadoutConfig.get(kind, equippedId)
	local style = T.Rarity[if item then item.rarity else "Common"] or T.Rarity.Common
	local thumbW = tc.w - 10
	local thumb: any
	if kind == "KillFx" then
		thumb = Prims.Icon({ key = "TabKillFx", size = Vector2.new(thumbW - 6, tc.thumbH - 6), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 3 })
	else
		thumb = e(ItemViewport, {
			knifeId = if kind == "Skin" then equippedId else (props.state.equipped.Knife or LoadoutConfig.Defaults.Knife),
			size = Vector2.new(thumbW - 2, tc.thumbH - 2),
			pos = UDim2.fromScale(0.5, 0.5),
			anchor = Vector2.new(0.5, 0.5),
			fill = 0.92,
			z = 3,
		})
	end
	return e(Prims.Button, {
		name = "Tab_" .. kind,
		size = Vector2.new(tc.w, tc.h),
		pos = UDim2.fromOffset(tc.x, tc.y + (props.index - 1) * tc.step),
		color = if on then T.Colors.tabOn else T.Colors.tab,
		edge = if on then T.Colors.tabOn else T.Colors.tab,
		radius = 7,
		hover = 1.02,
		onPress = function()
			props.actions.setKind(kind :: any)
		end,
		children = {
			Thumb = e("Frame", {
				BackgroundColor3 = style.top,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(thumbW, tc.thumbH),
				Position = UDim2.fromOffset(5, 5),
				ZIndex = 2,
			}, {
				Corner = Prims.corner(5),
				Gradient = e("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.78, 0.78, 0.78)),
				}),
				Img = thumb,
			}),
			Label = Prims.Text({
				text = Strings.t("loadout.tab." .. kind),
				size = tc.labelSize,
				font = T.Font.heavy,
				color = if on then T.Colors.ink else T.Colors.white,
				pos = UDim2.new(0.5, 0, 0, 73),
				anchor = Vector2.new(0.5, 0.5),
				z = 2,
			}),
			Equipped = Prims.Text({
				text = if item then item.name else "",
				size = tc.nameSize,
				font = T.Font.bold,
				color = if on then T.Colors.greenText else T.Colors.green,
				pos = UDim2.new(0.5, 0, 0, 88),
				anchor = Vector2.new(0.5, 0.5),
				z = 2,
			}),
			Check = Prims.Icon({ key = "Check", size = Vector2.new(16, 16), pos = UDim2.new(1, 1, 0, -1), anchor = Vector2.new(1, 0), z = 4 }),
			Arrow = if on
				then Prims.Icon({ key = "TabArrow", size = Vector2.new(7, 12), pos = UDim2.new(1, 3, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 4 })
				else nil,
		},
	})
end

local function FilterPill(props: { label: string, on: boolean, index: number, onPress: () -> () }): React.Node
	local f = L.filters
	return e(Prims.Button, {
		name = "Filter_" .. props.label,
		size = Vector2.new(f.w, f.h),
		pos = UDim2.fromOffset(f.x + (props.index - 1) * f.step, f.y),
		color = if props.on then T.Colors.tabOn else T.Colors.tab,
		edge = if props.on then T.Colors.tabOn else T.Colors.tab,
		radius = 5,
		onPress = props.onPress,
		children = {
			Label = Prims.Text({
				text = Strings.t("loadout.filter." .. props.label),
				size = f.size,
				font = T.Font.heavy,
				color = if props.on then T.Colors.ink else T.Colors.white,
				pos = UDim2.fromScale(0.5, 0.47),
				anchor = Vector2.new(0.5, 0.5),
				z = 2,
			}),
			Line = if props.on
				then e("Frame", {
					BackgroundColor3 = T.Colors.greenLine,
					BorderSizePixel = 0,
					Size = UDim2.fromOffset(24, 2),
					Position = UDim2.new(0.5, 0, 1, -3),
					AnchorPoint = Vector2.new(0.5, 1),
					ZIndex = 2,
				}, { Corner = Prims.corner(1) })
				else nil,
		},
	})
end

local function RightPanel(props: Props): React.Node
	local state, actions = props.state, props.actions
	local kind = state.kind
	local P, G = L.panel, L.grid
	local cards = LoadoutView.cards(state, kind)
	local owned, total = LoadoutView.ownedCount(state, kind)
	local filter = state.filter[kind] or "All"

	local column: { [string]: any } = {
		Corner = Prims.corner(6),
	}
	for i, k in LoadoutConfig.Kinds do
		column["Tab" .. i] = e(TabCard, { kind = k, state = state, actions = actions, index = i })
	end
	local kc = L.keyCaps
	for i, cap in { "Q", "E" } do
		column["Key" .. cap] = e("Frame", {
			BackgroundColor3 = T.Colors.tabOn,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(kc.w, kc.h),
			Position = UDim2.fromOffset(kc.x + (i - 1) * (kc.w + kc.gap), kc.y),
		}, {
			Corner = Prims.corner(3),
			Label = Prims.Text({ text = cap, size = 8.5, font = T.Font.heavy, color = T.Colors.ink, box = UDim2.fromScale(1, 1) }),
		})
	end

	local grid: { [string]: any } = {
		Layout = e("UIGridLayout", {
			CellSize = UDim2.fromOffset(G.w, G.h),
			CellPadding = UDim2.fromOffset(G.gapX, G.gapY),
			FillDirectionMaxCells = G.cols,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Pad = e("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 3) }),
	}
	for i, card in cards do
		grid[card.item.id] = e(ItemCard, {
			card = card,
			kind = kind,
			knifeId = state.equipped.Knife or LoadoutConfig.Defaults.Knife,
			order = i,
			onPress = function()
				actions.select(card.item.id)
			end,
		})
	end
	local rows = math.ceil(#cards / G.cols)

	local filters: { [string]: any } = {}
	for i, f in LoadoutConfig.Filters[kind] or { "All" } do
		filters["F" .. i] = e(FilterPill, {
			label = f,
			on = f == filter,
			index = i,
			onPress = function()
				actions.setFilter(f)
			end,
		})
	end

	return e("Frame", {
		Name = "RightPanel",
		BackgroundColor3 = T.Colors.panel,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Active = true,
		Size = UDim2.fromOffset(P.w, P.h),
		Position = UDim2.new(1, -P.right, 0, P.y),
		AnchorPoint = Vector2.new(1, 0),
	}, {
		Corner = Prims.corner(8),
		Column = e("Frame", {
			Name = "Column",
			BackgroundColor3 = T.Colors.column,
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			Size = UDim2.new(0, L.column.w, 1, -(L.column.y + L.column.bottom)),
			Position = UDim2.fromOffset(L.column.x, L.column.y),
			ZIndex = 1,
		}, column),
		Header = Prims.Text({
			text = Strings.t("loadout.head." .. kind),
			size = L.header.size,
			font = T.Font.heavy,
			pos = UDim2.fromOffset(L.header.x, L.header.y),
			anchor = Vector2.new(0, 0.5),
		}),
		Count = Prims.Text({
			text = `{owned} / {total} {Strings.t("loadout.owned")}`,
			size = L.header.countSize,
			font = T.Font.bold,
			color = T.Colors.textDim,
			pos = UDim2.new(1, -L.header.right, 0, L.header.y),
			anchor = Vector2.new(1, 0.5),
		}),
		Filters = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, filters),
		Grid = e("ScrollingFrame", {
			Name = "Grid",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(G.x, G.y),
			Size = UDim2.new(1, -(G.x + G.right), 1, -(G.y + G.bottom)),
			CanvasSize = UDim2.fromOffset(0, rows * (G.h + G.gapY) + 8),
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Color3.fromRGB(220, 220, 228),
			ScrollBarImageTransparency = 0.2,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			VerticalScrollBarInset = Enum.ScrollBarInset.None,
			ClipsDescendants = true,
		}, grid),
	})
end

return RightPanel
