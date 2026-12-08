--!strict
-- Верх RA: слева иконка + «Loadout» + подзаголовок; по центру монеты и гемы (число, цветное подчёркивание, «+»).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Strings = require(script.Parent.Parent.LoadoutStrings)
local T = require(script.Parent.Parent.LoadoutTokens)
local Prims = require(script.Parent.Prims)

local e = React.createElement
local L = T.L

local function Title(): React.Node
	local ti = L.titleIcon
	return e("Frame", { Name = "Title", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		Icon = Prims.Icon({ key = "TitleLoadout", size = Vector2.new(ti.s, ti.s), pos = UDim2.fromOffset(ti.x, ti.y) }),
		Title = Prims.Text({
			text = Strings.t("loadout.title"),
			size = L.titleSize,
			font = T.Font.heavy,
			stroke = 2,
			shadow = true,
			pos = UDim2.fromOffset(L.titleX, L.titleY),
			anchor = Vector2.new(0, 0.5),
		}),
		Sub = Prims.Text({
			text = Strings.t("loadout.subtitle"),
			size = L.subSize,
			font = T.Font.semi,
			color = T.Colors.textDim,
			stroke = 1,
			pos = UDim2.fromOffset(L.titleX + 1, L.subY),
			anchor = Vector2.new(0, 0.5),
		}),
	})
end

local function Currency(props: { coins: number, gems: number, onPlus: () -> () }): React.Node
	local y = L.currencyY
	local s = L.currencyIcon
	local function line(x0: number, x1: number, color: Color3): React.Node
		return e("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(x1 - x0, 2),
			Position = UDim2.new(0.5, x0, 0, y + 14),
		}, { Corner = Prims.corner(1) })
	end
	return e("Frame", { Name = "Currency", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		CoinLine = line(L.coinLine.x0, L.coinLine.x1, T.Colors.coinLine),
		Coin = Prims.Icon({ key = "Coin", size = Vector2.new(s, s), pos = UDim2.new(0.5, L.coinIconX, 0, y), anchor = Vector2.new(0.5, 0.5), z = 2 }),
		Coins = Prims.Text({
			text = Strings.num(props.coins),
			size = L.currencySize,
			font = T.Font.heavy,
			stroke = 1,
			pos = UDim2.new(0.5, L.coinNumX, 0, y),
			anchor = Vector2.new(0, 0.5),
			z = 2,
		}),
		GemLine = line(L.gemLine.x0, L.gemLine.x1, T.Colors.gemLine),
		Gem = Prims.Icon({ key = "Gem", size = Vector2.new(s, s), pos = UDim2.new(0.5, L.gemIconX, 0, y), anchor = Vector2.new(0.5, 0.5), z = 2 }),
		-- число гемов и «+» в строку: «+» сдвигается за длинным числом
		GemRow = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, L.plusS),
			AutomaticSize = Enum.AutomaticSize.X,
			Position = UDim2.new(0.5, L.gemNumX, 0, y),
			AnchorPoint = Vector2.new(0, 0.5),
			ZIndex = 2,
		}, {
			List = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 12),
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			}),
			Gems = Prims.Text({
				text = Strings.num(props.gems),
				size = L.currencySize,
				font = T.Font.heavy,
				stroke = 1,
				order = 1,
				z = 2,
			}),
			Plus = e(Prims.Button, {
				name = "AddGems",
				size = Vector2.new(L.plusS, L.plusS),
				color = T.Colors.plus,
				hi = Color3.fromRGB(140, 236, 100),
				radius = 4,
				order = 2,
				onPress = props.onPlus,
				children = { Label = Prims.Text({ text = "+", size = 15, font = T.Font.heavy, box = UDim2.fromScale(1, 1), z = 2 }) },
			}),
		}),
	})
end

return {
	Title = Title,
	Currency = Currency,
}
