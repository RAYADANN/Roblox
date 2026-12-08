--!nonstrict
-- CaseCard (ui-react 07.11, BucksShop): the case of the active tab, wide card under the deal of the day.
-- Left: case name + the case plate (bobbing art). Right: POSSIBLE REWARDS — 5 rarity cards (components/Card: model or
-- glyph, name, rarity, chance pill) appearing one by one; under them the OPEN x1 / x3 / x10 price buttons (bucks icon).
-- x10 carries the red BEST VALUE ribbon. Not enough bucks → grey button (press prints, no purchase).
-- Props: case (BucksShopConfig entry), bucks, onBuy(case, amount, price).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local ui = script.Parent.Parent.Parent
local Style = require(ui.util.Style)
local useTheme = require(ui.hooks.useTheme)
local useWindows = require(ui.hooks.useWindows)
local Panel = require(ui.components.Panel)
local Card = require(ui.components.Card)
local StrokeText = require(ui.components.StrokeText)
local Badge = require(ui.components.Badge)
local PriceButton = require(ui.components.PriceButton)
local ItemViewport = require(ui.components.ItemViewport)
local RarityPlate = require(ui.components.RarityPlate)
local CaseIcon = require(script.Parent.CaseIcon)
local Info = require(script.Parent.Info)

local e = React.createElement
local BLACK = Color3.new(0, 0, 0)
local W, H = 1235, 420
local CARD = Vector2.new(155, 212)

local function Reward(props)
	local r = props.reward
	return e(Card, {
		size = CARD,
		margin = 10,
		rarity = r.rarity,
		index = props.index,
		still = true,
		dotsTile = 230, -- window dim dots are 140 design px; item dots stay larger on screen
		fade = props.fade,
		layoutOrder = props.index,
	}, {
		View = e(ItemViewport, {
			kind = r.model or "None",
			id = r.id,
			glyph = r.name,
			glyphSize = 52,
			fill = 1.05,
			needIcon = r.id,
			size = UDim2.fromOffset(CARD.X - 16, 116),
			position = UDim2.fromOffset(8, 8),
		}),
		Name = e(StrokeText, {
			text = r.name,
			scaled = true,
			textSize = 21,
			thickness = 2,
			size = UDim2.fromOffset(CARD.X - 14, 26),
			position = UDim2.fromOffset(7, 124),
		}),
		Rarity = e(RarityPlate, { -- name + rarity big on every card (Daniil 07.11)
			rarity = r.rarity,
			textSize = 20,
			size = UDim2.fromOffset(CARD.X - 24, 24),
			position = UDim2.fromOffset(12, 151),
		}),
		Chance = e("Frame", {
			Size = UDim2.fromOffset(80, 24),
			Position = UDim2.new(0.5, 0, 1, -7),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = UiTheme.Color.InkDeep,
			BackgroundTransparency = 0.25,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = Style.RarityEdge(r.rarity), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Label = e(StrokeText, { text = tostring(props.chance) .. "%", textSize = 17, thickness = 1.5 }),
		}),
	})
end

local AMOUNTS = { 1, 3, 10 }

local function CaseCard(props)
	local accent = useTheme().accent
	local windows = useWindows()
	local c = props.case
	local bucks = props.bucks or 0
	local deep = { accent.Panel[3]:Lerp(BLACK, 0.5), accent.Panel[3]:Lerp(BLACK, 0.72) }

	local rewards = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 0),
		}),
	}
	for i, rw in c.rewards do
		rewards["R" .. i] = e(Reward, {
			reward = Info.reward(c.kind, rw.id),
			chance = rw.chance,
			index = i + 1,
			appearKey = c.id,
			fade = windows.fade,
		})
	end

	local buttons = {}
	for i, n in AMOUNTS do
		local price = c.prices["x" .. n]
		local enough = bucks >= price
		local x = 352 + (i - 1) * 290 + 135
		buttons["Tag" .. n] = e(StrokeText, {
			text = "OPEN x" .. n,
			textSize = 24,
			color = accent.Title,
			thickness = 2,
			size = UDim2.fromOffset(270, 28),
			position = UDim2.fromOffset(x, 314),
			anchor = Vector2.new(0.5, 0.5),
			zIndex = 3,
		})
		buttons["Buy" .. n] = e(PriceButton, {
			price = price,
			currency = "Bucks",
			look = enough and "buy" or "locked",
			size = UDim2.fromOffset(262, 64),
			position = UDim2.fromOffset(x, 368),
			textSize = 30,
			corner = 16,
			shine = enough and n == 10,
			shineIndex = 2,
			zIndex = 3,
			popIndex = i,
			popKey = c.id,
			onActivated = function()
				if props.onBuy then
					props.onBuy(c, n, price)
				end
			end,
		})
		if n == 10 then
			buttons.Best = e(Badge, {
				text = "BEST VALUE",
				size = UDim2.fromOffset(140, 30),
				position = UDim2.fromOffset(x + 104, 400),
				rotation = -6,
				textSize = 18,
				zIndex = 6,
			})
		end
	end

	return e(Panel, {
		size = UDim2.fromOffset(W, H),
		fill = deep,
		edge = accent.Edge,
		corner = 26,
		dotsTile = 150,
	}, {
		Title = e(StrokeText, {
			text = string.upper(c.name),
			textSize = 38,
			color = accent.Title,
			thickness = 2.5,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(300, 44),
			position = UDim2.fromOffset(30, 18),
		}),
		Icon = e(CaseIcon, { case = c, size = Vector2.new(290, 300), position = UDim2.fromOffset(30, 82), glyphSize = 110 }),
		Hint = e(StrokeText, {
			text = "POSSIBLE REWARDS",
			textSize = 24,
			color = UiTheme.Text.Muted,
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(400, 30),
			position = UDim2.fromOffset(354, 22),
		}),
		Rewards = e("Frame", {
			Size = UDim2.fromOffset(5 * (CARD.X + 20), CARD.Y + 20),
			Position = UDim2.fromOffset(344, 52),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, rewards),
		Buttons = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, buttons),
	})
end

return CaseCard
