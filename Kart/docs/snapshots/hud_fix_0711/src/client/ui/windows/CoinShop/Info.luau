--!nonstrict
-- Info (ui-react 07.11, CoinShop): what the windows need to draw a case / a reward from Shared configs.
--   Info.reward(kind, id) → { kind, id, name, rarity, model = "Skill" | "Kart" | nil (nil → glyph + NEED_ICON) }
--   Info.commas(n) → "1,250"
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local KillFxConfig = require(Shared:WaitForChild("KillFxConfig"))
local CoinShopConfig = require(Shared:WaitForChild("CoinShopConfig"))

local Info = {}

function Info.reward(kind: string, id: string)
	if kind == "Skill" then
		local c = CardConfig.Cards[id]
		return { kind = kind, id = id, name = c and c.Name or id, rarity = c and c.Rarity or "Common", model = "Skill" }
	elseif kind == "KillFx" then
		local f = KillFxConfig.ById[id]
		return { kind = kind, id = id, name = f and f.name or id, rarity = f and f.rarity or "Common" }
	end
	-- coin-only kart: no model yet (placeholder ids) → glyph
	local k = CoinShopConfig.CoinCarById[id]
	return { kind = kind, id = id, name = k and k.name or id, rarity = k and k.rarity or "Common" }
end

function Info.commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- one place where a purchase goes (Net.BuyCase does not exist yet — coder, see docs/reports/ui_react_windows.md)
function Info.buy(caseId: string, amount: number, price: number, coins: number, deal: boolean?)
	if coins < price then
		print(("[CoinShop] not enough coins for %s x%d: %d < %d"):format(caseId, amount, coins, price))
		return false
	end
	print(("[CoinShop] BuyCase %s x%d for %d coins%s — Net.BuyCase not made yet (coder)"):format(
		caseId, amount, price, deal and " (deal of the day)" or ""))
	return true
end

return Info
