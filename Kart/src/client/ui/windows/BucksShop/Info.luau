--!nonstrict
-- Info (ui-react 07.11, BucksShop): what the windows need to draw a case / a reward from Shared configs.
--   Info.reward(kind, id) → { kind, id, name, rarity, model = "Skill" | "Kart" | nil (nil → glyph + NEED_ICON) }
--   Info.commas(n) → "1,250"
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local KillFxConfig = require(Shared:WaitForChild("KillFxConfig"))
local BucksShopConfig = require(Shared:WaitForChild("BucksShopConfig"))

local Info = {}

function Info.reward(kind: string, id: string)
	if kind == "Skill" then
		local c = CardConfig.Cards[id]
		return { kind = kind, id = id, name = c and c.Name or id, rarity = c and c.Rarity or "Common", model = "Skill" }
	elseif kind == "KillFx" then
		local f = KillFxConfig.ById[id]
		return { kind = kind, id = id, name = f and f.name or id, rarity = f and f.rarity or "Common" }
	end
	-- bucks-only kart: no model yet (placeholder ids) → glyph
	local k = BucksShopConfig.BucksCarById[id]
	return { kind = kind, id = id, name = k and k.name or id, rarity = k and k.rarity or "Common" }
end

function Info.commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- one place where a purchase goes: Zap BuyCase through Client.ShopClient (coder-shop 07.11). The server re-checks the
-- price / balance and answers CaseResult (→ CaseOpening.Play). Story (no game): prints only.
local function shopClient()
	local client = script:FindFirstAncestor("Client")
	local m = client and client:FindFirstChild("ShopClient")
	return m and require(m) or nil
end

function Info.buy(caseId: string, amount: number, price: number, bucks: number, deal: boolean?)
	if bucks < price then
		print(("[BucksShop] not enough bucks for %s x%d: %d < %d"):format(caseId, amount, bucks, price))
		return false
	end
	local sc = shopClient()
	if sc and sc.buyCase(caseId, amount, deal) then
		return true
	end
	print(("[BucksShop] BuyCase %s x%d for %d bucks%s (story: no server)"):format(
		caseId, amount, price, deal and " (deal of the day)" or ""))
	return true
end

return Info
