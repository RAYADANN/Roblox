--!nonstrict
-- Shop (ui v1): Robux shop, Be a Lucky Block style (docs/references/ui/LuckyBlock_shop_featured.png). Tabs:
--   Featured — x2 Luck for the whole server (live timer if active) + Skip Unpack;
--   Gamepasses — x2 Speed, VIP (Owned when bought);
--   Pets — exclusive pets (MonetizationConfig "Pet.*", PetConfig rarity / income).
-- Buy → Systems.Buy(key) (server: MarketplaceService prompt). Args: { tab }.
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
local RarityTag = require(ui.components.RarityTag)
local useData = require(ui.hooks.useData)
local useNow = require(ui.hooks.useNow)

local e = React.createElement

local TABS = {
	{ id = "Featured", label = "Featured", style = "Pink" },
	{ id = "Passes", label = "Gamepasses", style = "Cyan" },
	{ id = "Pets", label = "Pets", style = "Green" },
}

local function price(key: string): number
	local it = Bridge.Cfg.Money.ByKey[key]
	return it and it.Price or 0
end

local function buyButton(key: string, opts)
	opts = opts or {}
	return e(Button, {
		text = if opts.owned then "Owned" else tostring(price(key)),
		icon = if opts.owned then nil else "Robux",
		style = "Green",
		disabled = opts.owned,
		shine = opts.shine,
		size = UDim2.fromOffset(220, 74),
		onClick = function()
			Bridge.Systems.Buy(key)
		end,
	})
end

local function LuckCard(props)
	local now = useNow(1)
	local untilAt, buyer = Bridge.ServerLuck()
	local active = untilAt > now
	local mins = math.floor(Bridge.Cfg.Money.ServerLuck.Seconds / 60)
	return e(Card, {
		title = "x2 Server Luck",
		icon = "Luck",
		layoutOrder = props.order,
		ribbon = if active then nil else "Everyone gets lucky!",
		badge = if active then ("ACTIVE %s"):format(Format.Clock(untilAt - now)) else nil,
		lines = {
			{ text = ("x2 rare pets & mutations for the WHOLE server for %d min."):format(mins) },
			{ text = if active and buyer ~= "" then ("Bought by %s - buy again to add time!"):format(buyer) else "Your name is shown to everyone!", color = Theme.Color.Muted },
		},
		action = buyButton("ServerLuck", { shine = true }),
	})
end

local function Featured()
	return {
		Luck = e(LuckCard, { order = 1 }),
		Skip = e(Card, {
			title = "Instant Unpack",
			icon = "SkipUnpack",
			layoutOrder = 2,
			lines = {
				{ text = "Unpack your longest lootbox right now." },
				{ text = "Works even on Mythic doors!", color = Theme.Color.Muted },
			},
			action = buyButton("SkipUnpack"),
		}),
	}
end

local function Passes(d)
	return {
		SpeedX2 = e(Card, {
			title = "x2 Speed",
			icon = "SpeedX2",
			layoutOrder = 1,
			lines = {
				{ text = "Double Speed from your treadmill. Forever!" },
				{ text = "Outrun guardians in rarer worlds sooner.", color = Theme.Color.Muted },
			},
			action = buyButton("SpeedX2", { owned = d and d.speedX2 }),
		}),
		Vip = e(Card, {
			title = "VIP",
			icon = "Vip",
			layoutOrder = 2,
			lines = {
				{ text = "VIP door on the conveyor + 10s longer protection." },
				{ text = "Golden VIP tag over your name.", color = Theme.Color.Muted },
			},
			action = buyButton("VIP", { owned = d and d.vip }),
		}),
	}
end

local function Pets()
	local out = {}
	for i, it in Bridge.Cfg.Money.List do
		if it.Pet then
			local p = Bridge.Cfg.Pet.ById[it.Pet]
			if p then
				out[it.Key] = e(Card, {
					title = p.Name,
					icon = "Pet",
					layoutOrder = i,
					tag = e(RarityTag, { rarity = p.Rarity }),
					lines = {
						{ text = ("%s on your base"):format(Format.PerSec(p.Income)), color = Theme.Color.Cash },
						{ text = "Exclusive - never used in rebirths.", color = Theme.Color.Muted },
					},
					action = buyButton(it.Key),
				})
			end
		end
	end
	return out
end

local function Shop(props)
	local d = useData.player()
	local tab, setTab = React.useState(props.args and props.args.tab or "Featured")
	local list
	if tab == "Passes" then
		list = Passes(d)
	elseif tab == "Pets" then
		list = Pets()
	else
		list = Featured()
	end
	return e(Window, {
		title = "Shop!",
		size = Vector2.new(1040, 640),
		visible = props.visible,
		onClose = props.onClose,
		onClosed = props.onClosed,
		header = e(Tabs, { tabs = TABS, selected = tab, onSelect = setTab }),
	}, {
		[tab] = e(Scroll, {}, list),
	})
end

return Shop
