--!strict
-- SortItems (ui v11, Daniil 12.11): ONE ordering for every board / cosmetic list — LOCKER (BOARD / RIDER / EFFECTS),
-- CASH SHOP (Boards, Gear), ROBUX SHOP (Boards), the BOARDS window:
--   1) everything OWNED, from the LOWEST rarity up (v12, Daniil 12.11 14:54: Common → Uncommon → Rare → Epic → Legendary →
--      Mythic → Secret = Theme.RarityOrder), inside a rarity by Order, then price (Price / Cash / PriceR), then name;
--   2) then everything NOT owned, by the same rule.
-- The equipped item is not pulled out — it stays in its place and is only marked EQUIPPED.
--   SortItems.sort(list, isOwned, itemOf?) — sorts `list` in place and returns it; `itemOf(entry)` maps a list entry to
--   its config row (BoardConfig / CosmeticConfig) when the list holds UI entries, default = the entry itself.
local ui = script.Parent.Parent
local Style = require(ui.util.Style)

local SortItems = {}

local function price(x: any): number
	return (x.Price or 0) + (x.Cash or 0) + (x.PriceR or 0)
end

function SortItems.sort<T>(list: { T }, isOwned: (T) -> boolean, itemOf: ((T) -> any)?): { T }
	local owned: { [any]: boolean } = {}
	for _, v in list do
		owned[v] = isOwned(v) == true
	end
	local get = itemOf or function(v: T): any
		return v
	end
	table.sort(list, function(a: T, b: T): boolean
		local oa, ob = owned[a], owned[b]
		if oa ~= ob then
			return oa
		end
		local x, y = get(a), get(b)
		local ra, rb = Style.RarityRank[x.Rarity] or 0, Style.RarityRank[y.Rarity] or 0
		if ra ~= rb then
			return ra < rb -- v12: lowest rarity first
		end
		local da, db = x.Order or math.huge, y.Order or math.huge
		if da ~= db then
			return da < db
		end
		local pa, pb = price(x), price(y)
		if pa ~= pb then
			return pa < pb
		end
		return tostring(x.Name or x.Id) < tostring(y.Name or y.Id)
	end)
	return list
end

return SortItems
