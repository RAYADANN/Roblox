--!nonstrict
-- SpeedShop (ui v1): Speed the Steal An Egg way (GDD §15, docs/references/ui/StealAnEgg_speed_shop.png). Tabs:
--   Treadmill — level «before → after» (Speed/s), green Cash button (UpgradeTreadmill); x2 Speed pass hint;
--               free +10K Speed for the J-inx Games group (ClaimGroupReward) until claimed;
--   Trails    — 10 trails (multiplier of treadmill gain): Buy for Cash / Equip / Equipped (BuyTrail / EquipTrail);
--   Packs     — Robux Speed packs 3 × 2 grid like Steal An Egg (Buy "Speed.150K" …).
-- Args: { tab }.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Format = require(ui.util.Format)
local Window = require(ui.components.Window)
local Tabs = require(ui.components.Tabs)
local Card = require(ui.components.Card)
local Scroll = require(ui.components.Scroll)
local Button = require(ui.components.Button)
local Panel = require(ui.components.Panel)
local Text = require(ui.components.Text)
local Icon = require(ui.components.Icon)
local BeforeAfter = require(ui.components.BeforeAfter)
local C = require(ui.components.Corner)
local useData = require(ui.hooks.useData)

local e = React.createElement

local TABS = {
	{ id = "Treadmill", label = "Treadmill", style = "Orange" },
	{ id = "Trails", label = "Trails", style = "Purple" },
	{ id = "Packs", label = "Speed Packs", style = "Cyan" },
}

local function Treadmill(d)
	local S = Bridge.Cfg.Speed
	local lvl = d and d.treadmillLevel or 1
	local cash = d and d.cash or 0
	local mult = S.TrailMult(d and d.trail) * (if d and d.speedX2 then S.SpeedX2Mult else 1)
	local nextPrice = S.TreadmillPrice(lvl + 1)
	local now = S.TreadmillRate(lvl) * mult
	local after = S.TreadmillRate(lvl + 1) * mult
	local out = {
		Main = e(Panel, { kind = "Card", size = UDim2.new(1, -8, 0, 300), layoutOrder = 1 }, {
			List = C.list(Enum.FillDirection.Vertical, 12),
			Title = e(Text, {
				text = if nextPrice then ("Treadmill Level %d"):format(lvl) else ("Treadmill Level %d - MAX"):format(lvl),
				textSize = Theme.Size.Title,
				size = UDim2.new(1, 0, 0, 48),
				layoutOrder = 1,
			}),
			Level = nextPrice and e(BeforeAfter, {
				label = "Level",
				before = tostring(lvl),
				after = tostring(lvl + 1),
				style = "Orange",
				width = 820,
				layoutOrder = 2,
			}) or nil,
			Rate = e(BeforeAfter, {
				label = "Speed",
				before = "+" .. Format.Short(now) .. "/s",
				after = if nextPrice then "+" .. Format.Short(after) .. "/s" else "MAX",
				style = "Blue",
				icon = "Speed",
				width = 820,
				layoutOrder = 3,
			}),
			Buy = e(Button, {
				text = if nextPrice then Format.Money(nextPrice) else "MAX LEVEL",
				icon = if nextPrice then "Cash" else nil,
				style = "Green",
				disabled = nextPrice == nil or cash < nextPrice,
				shine = nextPrice ~= nil and cash >= nextPrice,
				size = UDim2.fromOffset(320, 76),
				layoutOrder = 4,
				onClick = function()
					Bridge.Systems.UpgradeTreadmill()
				end,
			}),
		}),
	}
	if d and not d.speedX2 then
		out.X2 = e(Card, {
			title = "x2 Speed",
			icon = "SpeedX2",
			height = 150,
			layoutOrder = 2,
			lines = { { text = "Double treadmill Speed forever!" } },
			action = e(Button, {
				text = tostring(Bridge.Cfg.Money.ByKey.SpeedX2 and Bridge.Cfg.Money.ByKey.SpeedX2.Price or 0),
				icon = "Robux",
				size = UDim2.fromOffset(200, 70),
				onClick = function()
					Bridge.Systems.Buy("SpeedX2")
				end,
			}),
		})
	end
	if d and not d.groupReward then
		out.Group = e(Card, {
			title = "FREE Speed!",
			icon = "Group",
			height = 150,
			layoutOrder = 3,
			lines = { { text = ("Join J-inx Games: +%s Speed"):format(Format.Short(S.GroupReward)) } },
			action = e(Button, {
				text = "Claim",
				style = "Blue",
				size = UDim2.fromOffset(200, 70),
				onClick = function()
					Bridge.Systems.ClaimGroupReward()
				end,
			}),
		})
	end
	return out
end

local function TrailCard(props)
	local t, d = props.trail, props.d
	local owned = d and table.find(d.trails, t.Id) ~= nil
	local equipped = d and d.trail == t.Id
	local cash = d and d.cash or 0
	local action
	if equipped then
		action = e(Button, { text = "Equipped", style = "Gray", disabled = true, size = UDim2.fromOffset(196, 60), textSize = 24 })
	elseif owned then
		action = e(Button, {
			text = "Equip",
			style = "Blue",
			size = UDim2.fromOffset(196, 60),
			textSize = 26,
			onClick = function()
				Bridge.Systems.EquipTrail(t.Id)
			end,
		})
	else
		action = e(Button, {
			text = Format.Money(t.Price),
			style = "Green",
			disabled = cash < t.Price,
			size = UDim2.fromOffset(196, 60),
			textSize = 26,
			onClick = function()
				Bridge.Systems.BuyTrail(t.Id)
			end,
		})
	end
	return e(Panel, { kind = "Card", layoutOrder = props.order, top = if equipped then Theme.Color.HeaderTop else nil }, {
		Icon = e(Icon, { id = "Trail", size = UDim2.fromOffset(84, 84), position = UDim2.new(0.5, 0, 0, 14), anchor = Vector2.new(0.5, 0) }),
		Name = e(Text, { text = t.Name, textSize = Theme.Size.Big, size = UDim2.new(1, -12, 0, 34), position = UDim2.fromOffset(6, 104) }),
		Mult = e(Text, {
			text = Format.Mult(t.Mult) .. " Speed",
			textSize = Theme.Size.Body,
			color = Theme.Color.SpeedBlue,
			size = UDim2.new(1, -12, 0, 28),
			position = UDim2.fromOffset(6, 138),
		}),
		Action = e("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 70), Position = UDim2.new(0, 0, 1, -76) }, {
			List = C.list(),
			Item = action,
		}),
	})
end

local function Trails(d)
	local out = {}
	for i, t in Bridge.Cfg.Speed.Trails do
		out[t.Id] = e(TrailCard, { trail = t, d = d, order = i })
	end
	return out
end

local function Packs()
	local out = {}
	for i, it in Bridge.Cfg.Money.List do
		if it.Speed then
			out[it.Key] = e(Panel, { kind = "Card", layoutOrder = i, top = Theme.Button.Cyan.Top, bot = Theme.Button.Blue.Bot, edge = Theme.Button.Blue.Edge }, {
				Icon = e(Icon, { id = "Speed", size = UDim2.fromOffset(110, 110), position = UDim2.new(0.5, 0, 0, 12), anchor = Vector2.new(0.5, 0) }),
				Amount = e(Text, {
					text = "+" .. Format.Short(it.Speed) .. " SPEED",
					textSize = Theme.Size.Big,
					color = Theme.Color.Cash,
					stroke = Theme.Color.CashStroke,
					size = UDim2.new(1, -12, 0, 36),
					position = UDim2.fromOffset(6, 128),
				}),
				Buy = e(Button, {
					text = tostring(it.Price),
					icon = "Robux",
					size = UDim2.new(1, -40, 0, 64),
					position = UDim2.new(0.5, 0, 1, -12),
					anchor = Vector2.new(0.5, 1),
					textSize = 28,
					onClick = function()
						Bridge.Systems.Buy(it.Key)
					end,
				}),
			})
		end
	end
	return out
end

local function SpeedShop(props)
	local d = useData.player()
	local tab, setTab = React.useState(props.args and props.args.tab or "Treadmill")
	local body
	if tab == "Trails" then
		body = e(Scroll, { grid = Vector2.new(220, 250) }, Trails(d))
	elseif tab == "Packs" then
		body = e(Scroll, { grid = Vector2.new(290, 250), gap = 18 }, Packs())
	else
		body = e(Scroll, {}, Treadmill(d))
	end
	return e(Window, {
		title = "Speed Shop",
		size = Vector2.new(1040, 640),
		visible = props.visible,
		onClose = props.onClose,
		onClosed = props.onClosed,
		header = e(Tabs, { tabs = TABS, selected = tab, onSelect = setTab }),
	}, {
		Stat = e(Text, {
			text = ("Your Speed: %s"):format(Format.Short(d and d.speed or 0)),
			textSize = Theme.Size.Body,
			color = Theme.Color.SpeedBlue,
			size = UDim2.new(1, 0, 0, 30),
			xAlign = Enum.TextXAlignment.Right,
		}),
		[tab] = e("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 34) }, {
			Body = body,
		}),
	})
end

return SpeedShop
