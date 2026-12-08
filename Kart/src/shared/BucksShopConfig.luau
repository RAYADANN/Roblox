--!strict
-- BucksShopConfig (shared, ui-react 07.11): the BUCKS shop (React window src/client/ui/windows/BucksShop). ALL numbers are
-- a MOCK — prices / chances / the bucks-only karts wait for Daniil. The future server roll (Net BuyCase, coder) must read
-- THIS table, so the chances the window shows are the chances the server uses.
-- Lead-log 07.11: bucks shop = skill case, kill-effect case, case of karts sold ONLY for bucks. Robux karts
-- (KartConfig.CarOrder / the Robux case in KartShop) never appear here, and bucks-only karts never appear in KartShop.
local BucksShopConfig = {}

-- karts sold ONLY for bucks — PLACEHOLDERS (no models / no KartConfig.Cars entries yet: 3d + coder task).
-- Ids must stay out of KartConfig.CarOrder (Robux karts) — checked by BucksShopConfig.check() below.
BucksShopConfig.BucksCars = {
	{ id = "StreetRacer", name = "Street Racer", rarity = "Common" },
	{ id = "IceCreamVan", name = "Ice Cream Van", rarity = "Common" },
	{ id = "DuneBuggy", name = "Dune Buggy", rarity = "Rare" },
	{ id = "MonsterTruck", name = "Monster Truck", rarity = "Epic" },
	{ id = "RocketSled", name = "Rocket Sled", rarity = "Legendary" },
}

-- cases. kind = "Skill" (id → CardConfig.Cards) | "KillFx" (id → KillFxConfig) | "Kart" (id → BucksCars above).
-- rewards: exactly 5 shown in the card, chance in % (sum 100). prices: bucks for x1 / x3 / x10.
BucksShopConfig.Cases = {
	{
		id = "SkillCase",
		name = "Skill Case",
		tab = "Skills",
		kind = "Skill",
		rarity = "Epic", -- colour of the case icon plate
		prices = { x1 = 400, x3 = 1100, x10 = 3400 },
		rewards = {
			{ id = "Shotgun", chance = 50 },
			{ id = "LaserRifle", chance = 30 },
			{ id = "SkyHammer", chance = 14 },
			{ id = "SpiritWave", chance = 5 },
			{ id = "SwordRain", chance = 1 },
		},
	},
	{
		id = "KillFxCase",
		name = "Kill Effect Case",
		tab = "KillFx",
		kind = "KillFx",
		rarity = "Legendary",
		prices = { x1 = 600, x3 = 1650, x10 = 5000 },
		rewards = {
			{ id = "ConfettiPop", chance = 48 },
			{ id = "IceShatter", chance = 30 },
			{ id = "GhostRise", chance = 15 },
			{ id = "DragonFlame", chance = 6 },
			{ id = "GalaxyRift", chance = 1 },
		},
	},
	{
		id = "BucksCarCase",
		name = "Kart Case",
		tab = "Karts",
		kind = "Kart",
		rarity = "Rare",
		prices = { x1 = 900, x3 = 2500, x10 = 7600 },
		rewards = {
			{ id = "StreetRacer", chance = 45 },
			{ id = "IceCreamVan", chance = 30 },
			{ id = "DuneBuggy", chance = 16 },
			{ id = "MonsterTruck", chance = 7 },
			{ id = "RocketSled", chance = 2 },
		},
	},
}

-- deal of the day (top showcase): one case, x3 at a discount; the case rotates every day at 00:00 UTC
-- (index = day number % #Cases + 1 — the server must compute the same, see docs/reports/ui_react_windows.md)
BucksShopConfig.Featured = { amount = 3, discount = 0.3 }

-- [Решение lead 07.11, Daniil может поменять] duplicate: the player already owns the dropped item → he keeps the item
-- slot in the result (isNew = false) and gets back this share of the price paid PER ITEM (price / count), in bucks.
-- Daily-reward case: share of prices.x1. Robux case: RobuxCase.refundBucks per duplicate.
BucksShopConfig.DuplicateRefund = 0.3

-- the Robux case (KartShop Section_Cases, Developer Products ProductConfig.ShopCases x10/x3/x1). Separate pool: karts sold
-- ONLY for Robux (KartConfig.CarOrder; never in the bucks shop). MOCK chances (the 5 slots of the card: blue / purple /
-- gold / red / rainbow 1%) — wait for Daniil. Server roll: ShopService (same code as the bucks cases).
BucksShopConfig.RobuxCase = {
	id = "DemonicCase",
	name = "Demonic Case",
	kind = "Kart",
	refundBucks = 300, -- [mock] bucks back per duplicate kart
	rewards = {
		{ id = "OldTaxi", chance = 45 },
		{ id = "PoliceCruiser", chance = 30 },
		{ id = "MiniTank", chance = 16 },
		{ id = "UFOHover", chance = 7 },
		{ id = "OfficeChairRacer", chance = 2 },
	},
}

BucksShopConfig.Tabs = {
	{ id = "Skills", label = "Skills" },
	{ id = "KillFx", label = "Kill FX" },
	{ id = "Karts", label = "Karts" },
}

BucksShopConfig.ById = {} :: { [string]: any }
for _, c in BucksShopConfig.Cases do
	BucksShopConfig.ById[c.id] = c
end
BucksShopConfig.BucksCarById = {} :: { [string]: any }
for _, k in BucksShopConfig.BucksCars do
	BucksShopConfig.BucksCarById[k.id] = k
end

function BucksShopConfig.featured(now: number?): (any, number)
	local t = now or os.time()
	local day = t // 86400
	local case = BucksShopConfig.Cases[day % #BucksShopConfig.Cases + 1]
	return case, (day + 1) * 86400 - t -- case, seconds until the next deal
end

function BucksShopConfig.featuredPrice(case): (number, number)
	local f = BucksShopConfig.Featured
	local full = case.prices["x" .. f.amount] or case.prices.x1 * f.amount
	return math.floor(full * (1 - f.discount) / 10 + 0.5) * 10, full -- deal price (rounded to 10), full price
end

return BucksShopConfig
