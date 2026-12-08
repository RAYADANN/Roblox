--!nonstrict
-- Featured (ui-react 07.11, BucksShop): «DEAL OF THE DAY» showcase on top of the bucks shop — wide plate in the window
-- accent (green → gold) with the idle shine, red DEAL OF THE DAY ribbon, the case plate, «<CASE> x3», the timer to the
-- next deal (00:00 UTC, BucksShopConfig.featured), a red -30% sticker that wobbles, the old price struck out and the
-- BUY button (shine). Props: bucks (player's), onBuy(case, amount, price).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local BucksShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BucksShopConfig"))
local ui = script.Parent.Parent.Parent
local useTheme = require(ui.hooks.useTheme)
local useFx = require(ui.hooks.useFx)
local useClock = require(ui.hooks.useClock)
local Panel = require(ui.components.Panel)
local StrokeText = require(ui.components.StrokeText)
local Badge = require(ui.components.Badge)
local PriceButton = require(ui.components.PriceButton)
local CaseIcon = require(script.Parent.CaseIcon)
local Info = require(script.Parent.Info)

local e = React.createElement
local W, H = 1235, 236

local function Timer(props)
	local now = useClock.use()
	local _, left = BucksShopConfig.featured(now)
	return e(StrokeText, {
		text = "NEW DEAL IN " .. useClock.hms(left),
		textSize = 24,
		color = props.color,
		thickness = 2,
		xAlign = Enum.TextXAlignment.Left,
		size = UDim2.new(1, -20, 1, 0),
		position = UDim2.fromOffset(16, 0),
	})
end

local function Featured(props)
	local accent = useTheme().accent
	local case = BucksShopConfig.featured(os.time())
	local f = BucksShopConfig.Featured
	local price, full = BucksShopConfig.featuredPrice(case)
	local wobble = useFx.pulse(-6, 6, 1.8)
	local enough = (props.bucks or 0) >= price
	local dark = accent.Edge

	return e(Panel, {
		size = UDim2.fromOffset(W, H),
		shine = true,
		shineIndex = 1,
		corner = 26,
		dotsTile = 150,
	}, {
		Ribbon = e(Badge, {
			text = "DEAL OF THE DAY",
			size = UDim2.fromOffset(230, 40),
			position = UDim2.fromOffset(150, 24),
			rotation = -5,
			textSize = 22,
			zIndex = 10,
		}),
		Icon = e(CaseIcon, { case = case, size = Vector2.new(180, 180), position = UDim2.fromOffset(28, 34), zIndex = 3 }),
		Name = e(StrokeText, {
			text = string.upper(case.name) .. "  x" .. f.amount,
			textSize = 50,
			thickness = 3,
			stroke = dark,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(560, 60),
			position = UDim2.fromOffset(236, 40),
			zIndex = 3,
		}),
		Sub = e(StrokeText, {
			text = ("Save %s bucks — today only"):format(Info.commas(full - price)),
			textSize = 24,
			thickness = 2,
			stroke = dark,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(600, 30),
			position = UDim2.fromOffset(238, 102),
			zIndex = 3,
		}),
		TimerPill = e("Frame", {
			Size = UDim2.fromOffset(330, 44),
			Position = UDim2.fromOffset(236, 152),
			BackgroundColor3 = UiTheme.Color.InkDeep,
			BackgroundTransparency = 0.45,
			ZIndex = 3,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Timer = e(Timer, { color = accent.Glow }),
		}),
		Sticker = e("Frame", {
			Size = UDim2.fromOffset(104, 104),
			Position = UDim2.fromOffset(862, 70),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = UiTheme.Color.RibbonRed,
			Rotation = wobble,
			ZIndex = 4,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = UiTheme.Color.RibbonEdge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Label = e(StrokeText, {
				text = "-" .. math.floor(f.discount * 100 + 0.5) .. "%",
				textSize = 38,
				color = UiTheme.Color.RibbonText,
				stroke = UiTheme.Color.RibbonEdge,
				thickness = 2.5,
			}),
		}),
		Old = e("Frame", {
			Size = UDim2.fromOffset(150, 40),
			Position = UDim2.fromOffset(1090, 70),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, {
			Text = e(StrokeText, { text = Info.commas(full), textSize = 34, color = UiTheme.Text.Muted, stroke = dark, thickness = 2 }),
			Strike = e("Frame", {
				Size = UDim2.new(0.82, 0, 0, 5),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Rotation = -10,
				BackgroundColor3 = UiTheme.Color.Red,
				ZIndex = 2,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		}),
		Buy = e(PriceButton, {
			price = price,
			currency = "Bucks",
			look = enough and "buy" or "locked",
			size = UDim2.fromOffset(260, 76),
			position = UDim2.fromOffset(1090, 162),
			textSize = 36,
			corner = 18,
			shine = enough,
			zIndex = 4,
			onActivated = function()
				if props.onBuy then
					props.onBuy(case, f.amount, price, true)
				end
			end,
		}),
	})
end

return Featured
