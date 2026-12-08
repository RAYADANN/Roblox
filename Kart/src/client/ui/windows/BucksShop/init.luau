--!nonstrict
-- BucksShop (ui-react 07.11): the bucks shop — green → gold accent (UiTheme.Windows.BucksShop). Layout of its own (Daniil
-- 07.11: «same style, but different»): tabs ON TOP (Skills / Kill FX / Karts), the bucks balance with «+» next to them
-- (+ → Robux shop, Bucks section), «DEAL OF THE DAY» showcase on top (timer to the next deal), under it the case of the
-- active tab: 5 possible rewards with rarity + chance, OPEN x1 / x3 / x10 for bucks.
-- Content / prices / chances: Shared.BucksShopConfig (mock). Buying = Info.buy → prints (no Net.BuyCase yet — coder).
-- Props (from App): args = { tab = "Skills" | "KillFx" | "Karts" }, visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local BucksShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BucksShopConfig"))
local ui = script.Parent.Parent
local Window = require(ui.components.Window)
local Tabs = require(ui.components.Tabs)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local useTheme = require(ui.hooks.useTheme)
local useHoverPress = require(ui.hooks.useHoverPress)
local usePlayerData = require(ui.hooks.usePlayerData)
local useWindows = require(ui.hooks.useWindows)
local Featured = require(script.Featured)
local CaseCard = require(script.CaseCard)
local Info = require(script.Info)

local e = React.createElement

-- bucks balance pill with the green «+» (opens the Robux shop on Bucks — game only; story: prints)
local function Balance(props)
	local accent = useTheme().accent
	local scale, events = useHoverPress()
	local plus = {
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromOffset(46, 46),
		Position = UDim2.new(1, -4, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
		[React.Event.Activated] = props.onPlus,
	}
	for k, v in events do
		plus[k] = v
	end
	return e("Frame", {
		Size = UDim2.fromOffset(180, 54),
		Position = props.position,
		BackgroundColor3 = UiTheme.Color.InkDeep,
		BackgroundTransparency = 0.25,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Edge = e("UIStroke", { Color = accent.Glow, Thickness = 2.5, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Icon = e("ImageLabel", { -- BUCKS bill (UiTheme.Assets.Bucks)
			Name = "BucksIcon",
			Image = UiTheme.Assets.Bucks,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(46, 46),
			Position = UDim2.new(0, 4, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			ZIndex = 2,
		}),
		Amount = e(StrokeText, {
			text = Info.commas(props.bucks or 0),
			scaled = true,
			textSize = 28,
			thickness = 2,
			size = UDim2.fromOffset(84, 34),
			position = UDim2.fromOffset(50, 10),
			zIndex = 2,
		}),
		Plus = e("TextButton", plus, {
			Scale = e("UIScale", { Scale = scale }),
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Fill = e("UIGradient", { Color = UiTheme.Seq(UiTheme.Button.Buy.Fill), Rotation = 90 }),
			Edge = e("UIStroke", { Color = UiTheme.Button.Buy.Edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Label = e(StrokeText, { text = "+", textSize = 40, stroke = UiTheme.Button.Buy.TextStroke, thickness = 2.5, position = UDim2.fromOffset(0, -2) }),
		}),
	})
end

local function Body(props)
	local pd = usePlayerData()
	local windows = useWindows()
	local bucks = pd.data.bucks or 0
	local tab, setTab = React.useState(props.tab or BucksShopConfig.Tabs[1].id)
	local case
	for _, c in BucksShopConfig.Cases do
		if c.tab == tab then
			case = c
		end
	end

	local function buy(c, amount, price, deal)
		Info.buy(c.id, amount, price, bucks, deal)
	end
	local function plus()
		if windows.openLegacy then
			windows.close("BucksShop")
			task.delay(UiTheme.Motion.CloseTime + 0.05, windows.openLegacy, "KartShop", "Bucks")
		else
			print("[BucksShop] + pressed → Robux shop, Bucks (game only)")
		end
	end

	return e(React.Fragment, nil, {
		Tabs = e(Tabs, {
			tabs = BucksShopConfig.Tabs,
			active = tab,
			onSelect = setTab,
			tabSize = Vector2.new(170, 58),
			gap = 12,
			position = UDim2.fromOffset(446, 34),
		}),
		Balance = e(Balance, { bucks = bucks, position = UDim2.fromOffset(1000, 36), onPlus = plus }),
		Featured = e(FadeIn, { size = UDim2.fromOffset(1235, 236), position = UDim2.fromOffset(30, 120), index = 1 }, {
			Body = e(Featured, { bucks = bucks, onBuy = buy }),
		}),
		-- New key per tab remounts the case. Item cards stay put (CaseCard `still`); OPEN buttons pop in place.
		["Case_" .. tab] = case and e("Frame", {
			Size = UDim2.fromOffset(1235, 420),
			Position = UDim2.fromOffset(30, 376),
			BackgroundTransparency = 1,
		}, {
			Body = e(CaseCard, { case = case, bucks = bucks, onBuy = buy }),
		}) or nil,
	})
end

local function BucksShop(props)
	local windows = useWindows()
	local args = props.args or {}
	return e(Window, {
		id = "BucksShop",
		title = "BUCKS SHOP",
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("BucksShop")
		end,
	}, {
		Body = e(Body, { tab = args.tab }),
	})
end

return BucksShop
