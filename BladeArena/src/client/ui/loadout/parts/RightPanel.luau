--!nonstrict
-- Правая часть Loadout в стиле Snowboard (ui-snowstyle 20.11) = раскладка окна LOCKER Snowboard:
-- вкладки-пилюли KNIVES / SKINS / KILL FX в шапке (snowstyle Tabs, едущая пилюля цвета акцента), счётчик N/M,
-- второй ряд — фильтры All / Knife(Skin) / Event (те же Tabs поменьше, как слоты LOCKER), страница карточек
-- 4 в ряд с прокруткой (появление по очереди при смене вкладки/фильтра, сдвиг страницы 16 px → 0).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local snow = script.Parent.Parent.Parent.snowstyle
local Tabs = require(snow.components.Tabs)
local StrokeText = require(snow.components.StrokeText)
local useTween = require(snow.hooks.useTween)

local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local LoadoutTypes = require(script.Parent.Parent.LoadoutTypes)
local LoadoutView = require(script.Parent.Parent.LoadoutView)
local Strings = require(script.Parent.Parent.LoadoutStrings)
local T = require(script.Parent.Parent.LoadoutTokens)
local ItemCard = require(script.Parent.ItemCard)

local e = React.createElement
local L = T.L

export type Props = {
	state: LoadoutTypes.State,
	actions: LoadoutTypes.Actions,
}

local function Page(props)
	local slide, animate = useTween(0)
	React.useEffect(function()
		animate(1, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0)
	end, { props.pageKey })
	local state, actions = props.state, props.actions
	local kind = state.kind
	local cards = LoadoutView.cards(state, kind)
	local cell = Vector2.new(L.card.X + L.margin * 2, L.card.Y + L.margin * 2)
	local kids: { [string]: any } = {
		Grid = e("UIGridLayout", {
			CellSize = UDim2.fromOffset(cell.X, cell.Y),
			CellPadding = UDim2.fromOffset(0, 0),
			FillDirectionMaxCells = L.cols,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i, card in cards do
		kids["C_" .. card.item.id] = e(ItemCard, {
			card = card,
			kind = kind,
			knifeId = state.equipped.Knife or LoadoutConfig.Defaults.Knife,
			coins = state.coins,
			order = i,
			appearKey = props.pageKey,
			onPress = function()
				actions.select(card.item.id)
			end,
		})
	end
	local rows = math.ceil(#cards / L.cols)
	return e("Frame", {
		Name = "Page",
		Size = UDim2.fromOffset(L.pageW, L.pageH),
		Position = slide:map(function(s)
			return UDim2.fromOffset(L.pageX + (1 - s) * 16, L.pageY)
		end),
		BackgroundTransparency = 1,
	}, {
		Scroll = e("ScrollingFrame", {
			Name = "Grid",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = Color3.new(1, 1, 1),
			ScrollBarImageTransparency = 0.5,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			CanvasSize = UDim2.fromOffset(0, rows * cell.Y + 8),
		}, kids),
	})
end

local function RightPanel(props: Props)
	local state, actions = props.state, props.actions
	local kind = state.kind
	local filter = state.filter[kind] or "All"
	local owned, total = LoadoutView.ownedCount(state, kind)

	local tabs = {}
	for _, k in LoadoutConfig.Kinds do
		table.insert(tabs, { id = k, label = Strings.t("loadout.tab." .. k) })
	end
	local filters = {}
	for _, f in LoadoutConfig.Filters[kind] or { "All" } do
		table.insert(filters, { id = f, label = string.upper(Strings.t("loadout.filter." .. f)) })
	end

	return e(React.Fragment, nil, {
		Tabs = e(Tabs, {
			tabs = tabs,
			active = kind,
			onSelect = function(id)
				actions.setKind(id)
			end,
			position = L.tabsPos,
			tabSize = L.tabSize,
			gap = L.tabGap,
		}),
		Count = e(StrokeText, {
			text = ("%d/%d"):format(owned, total),
			textSize = 26,
			thickness = 2.5,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(110, 40),
			position = L.countPos,
		}),
		Filters = e("Frame", {
			Name = "Filters",
			Size = UDim2.fromOffset(#filters * (L.filterSize.X + L.filterGap), L.filterSize.Y + 6),
			Position = L.filtersPos,
			BackgroundTransparency = 1,
		}, {
			T = e(Tabs, {
				key = kind, -- новая вкладка — пилюля фильтра без проезда
				tabs = filters,
				active = filter,
				onSelect = function(id)
					actions.setFilter(id)
				end,
				tabSize = L.filterSize,
				gap = L.filterGap,
			}),
		}),
		["Page_" .. kind .. "_" .. filter] = e(Page, { state = state, actions = actions, pageKey = kind .. filter }),
	})
end

return RightPanel
