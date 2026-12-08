--!strict
-- Витрины лобби (Stand_<n>): что за предмет и как он продаётся. Один источник для клиента (табличка, промпт)
-- и сервера (Robux-оффер "stand:<SkinKey>"). Цены — только из конфигов (LoadoutConfig / CasesConfig /
-- EconomyConfig / ShopConfig), на витрине ничего не захардкожено.
-- Атрибуты витрины (builder): SkinKey "Knife@Skin"; PriceKind больше не решает (economy_v1, 30.11) — способ продажи
-- берётся из EconomyConfig.RobuxSkins / LoadoutConfig; список витрин — EconomyConfig.LobbyStands.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CasesConfig = require(ReplicatedStorage.shared.config.CasesConfig)
local EconomyConfig = require(ReplicatedStorage.shared.config.EconomyConfig)
local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local ShopConfig = require(ReplicatedStorage.shared.config.ShopConfig)

export type PriceKind = "Robux" | "Coins" | "Gems" | "Case" | "None"
export type Info = {
	key: string, -- id предмета-скина ("Kunai@Grave") или ножа
	kind: string, -- LoadoutConfig Kind: Skin | Knife; "Case" — витрина кейса ("case:<id>")
	name: string,
	rarity: string,
	priceKind: PriceKind,
	coins: number?,
	gems: number?,
	robux: number?, -- подпись цены (настоящая — в Creator Hub)
	product: string?, -- ключ EconomyConfig.DevProducts
	productId: number?, -- 0 — продукт не заведён (Daniil не утвердил цену)
	caseId: string?, -- кейс, из которого падает (первый по порядку с этой редкостью)
	caseName: string?,
	note: string?, -- подпись источника (ивент и т.п.)
}

local StandLogic = {}

StandLogic.OfferKind = "stand" -- Catalog.registerKind: "stand:<key>"

local function norm(s: any): string?
	if type(s) ~= "string" or s == "" then
		return nil
	end
	local l = s:lower()
	if l == "robux" or l == "r$" then
		return "Robux"
	elseif l == "coins" or l == "coin" then
		return "Coins"
	elseif l == "gems" or l == "gem" then
		return "Gems"
	elseif l == "case" or l == "cases" then
		return "Case"
	end
	return nil
end

-- Robux-продукт витрины: свой "Skin_<Knife>_<Skin>" в DevProducts, иначе продукт Limited по редкости.
function StandLogic.productFor(key: string, rarity: string): string?
	local own = EconomyConfig.skinProduct(key)
	if EconomyConfig.DevProducts[own] then
		return own
	end
	return ShopConfig.Limited.Products[rarity]
end

function StandLogic.caseFor(rarity: string): (string?, string?)
	local best: any = nil
	for _, c in CasesConfig.List do
		if (c.odds[rarity] or 0) > 0 and (not best or c.order < best.order) then
			best = c
		end
	end
	if best then
		return best.id, best.name
	end
	return nil, nil
end

function StandLogic.item(key: string): (any, string?)
	-- "Tactical" — это и нож, и его базовая модель в Skin: витрина продаёт нож (economy_v1)
	local it = LoadoutConfig.get("Knife", key)
	if it then
		return it, "Knife"
	end
	it = LoadoutConfig.get("Skin", key)
	if it then
		return it, "Skin"
	end
	return nil, nil
end

-- attrKind — атрибут PriceKind витрины, attrCase — атрибут CaseId (оба могут быть nil; CaseId берётся, только если
-- такой кейс есть в CasesConfig и в нём выпадает редкость предмета).
function StandLogic.info(key: string, attrKind: any, attrCase: any): Info?
	-- "case:<id>" (EconomyConfig.LobbyStands) — витрина кейса: открывает страницу Cases, цена — из CasesConfig
	local caseId = string.match(key, "^case:(.+)$")
	if caseId then
		local c = CasesConfig.get(caseId)
		if not c then
			return nil
		end
		return {
			key = key, kind = "Case", name = c.name, rarity = c.rarity, priceKind = "Case",
			coins = c.coins, gems = c.gems, caseId = c.id, caseName = c.name,
		}
	end
	local item, kind = StandLogic.item(key)
	if not item or not kind then
		return nil
	end
	local src = item.source or {}
	-- economy_v1 (30.11): способ продажи — только из конфига экономики. Robux-скин (EconomyConfig.RobuxSkins) — Robux,
	-- скин из кейсов — «Case», нож — монеты (attrKind "Gems" — гемы), остальное (финал пасса, бесплатное) — «None».
	-- Атрибут PriceKind витрины больше не решает. Что стоит на витринах — EconomyConfig.LobbyStands.
	local want = norm(attrKind)
	local pk: PriceKind
	if kind == "Skin" and EconomyConfig.isRobuxSkin(key) then
		pk = "Robux"
	elseif src.kind == "Unobtainable" or item.default then
		pk = "None"
	elseif kind == "Skin" and src.kind == "Case" then
		pk = "Case"
	elseif want == "Gems" then
		pk = "Gems"
	else
		pk = "Coins"
	end
	local info: Info = { key = key, kind = kind, name = item.name, rarity = item.rarity, priceKind = pk, note = src.note }
	if kind == "Skin" and item.knife and item.name == "Default" then
		info.name = item.knife
	end
	if pk == "Coins" or pk == "Gems" then
		info.coins, info.gems = src.coins, src.gems
	elseif pk == "Robux" then
		local product = StandLogic.productFor(key, item.rarity)
		local p = product and EconomyConfig.DevProducts[product]
		info.product = product
		info.robux = p and p.robux or nil
		info.productId = p and p.id or 0
	elseif pk == "Case" then
		local c = if type(attrCase) == "string" then CasesConfig.get(attrCase) else nil
		if c and (c.odds[item.rarity] or 0) > 0 then
			info.caseId, info.caseName = c.id, c.name
		else
			info.caseId, info.caseName = StandLogic.caseFor(item.rarity)
		end
	end
	return info
end

return StandLogic
