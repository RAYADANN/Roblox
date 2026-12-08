--!strict
-- CaseConfig (coder-systems, Монетизация v5): ВСЕ кейсы игры для ui («что внутри + шансы») и для CaseService (ролл).
--   Кейсы косметики — из CosmeticConfig.Cases (Kind = "Item", пул = предметы с Case = Id).
--   v5 «Secret Case» — кейс досок за Robux (Kind = "Bike"): 2 Legendary, 2 Mythic, 1 Secret.
-- Шанс предмета = вес его редкости (Odds) / число предметов этой редкости в пуле; редкости без предметов выпадают
-- из суммы (шансы на экране = реальные). Chance — проценты (сумма 100). Защита от невезения: PityEvery открытий
-- подряд без PityMin+ → следующее гарантированно PityMin+ (Data.CasePity[PityKey]).
-- v10 (Daniil 16:44) Secret Case: гарантия конкретной доски Guarantee (Prism Seraph) каждые PityEvery открытий:
--   9 открытий без Seraph → 10-е = Seraph 100 %; выпал раньше по шансу → счётчик 0. Seraph уже есть → гарантия
--   даёт самую редкую недостающую доску пула; есть всё → Seraph-дубль → Cash (RobuxRefund). Шансы (Odds) не менялись.
local CosmeticConfig = require(script.Parent:WaitForChild("CosmeticConfig"))
local BikeConfig = require(script.Parent:WaitForChild("BikeConfig"))

export type CaseItem = { Id: string, Kind: "Item" | "Bike", Name: string, Rarity: string, Weight: number, Chance: number }
export type Price = { Id: number, PriceR: number }
export type Case = {
	Id: string,
	Name: string,
	Kind: "Item" | "Bike",
	Cash: { x1: number, x3: number, x10: number }?, -- nil = только Robux
	Robux: { x1: Price, x3: Price, x10: Price },
	Odds: { [string]: number },
	PityEvery: number,
	PityMin: string, -- редкость гарантии (кейсы косметики — Epic, Secret Case — Secret)
	Guarantee: string?, -- v10: Id предмета гарантии (Secret Case — "Seraph"); nil = гарантия по редкости PityMin+
	PityKey: string, -- ключ счётчика в Data.CasePity (v10 Secret Case — "SecretSeraph": новый смысл → новый ключ, старт 0)
	RefundShare: number, -- дубль за Cash: × цена x1
	RobuxRefund: number, -- дубль из Robux-кейса: Cash
	Items: { CaseItem },
	Order: number,
	Icon: string?, -- fx-icons 12.11: иконка кейса ("rbxassetid://…"); nil → подарок
}

local CaseConfig = {}

CaseConfig.Rarities = CosmeticConfig.Rarities -- Common … Mythic, Secret
CaseConfig.Rank = {} :: { [string]: number }
for i, r in CaseConfig.Rarities do
	CaseConfig.Rank[r] = i
end

-- v5 Secret Case. Велосипеды BikeConfig (Source = "Case"), docs/bikes_catalog.md #31–35.
-- stylua: ignore
CaseConfig.Secret = {
	Id = "Secret",
	Icon = "rbxassetid://115369479429756",
	Name = "Secret Case",
	Robux = { x1 = { Id = 0, PriceR = 99 }, x3 = { Id = 0, PriceR = 279 }, x10 = { Id = 0, PriceR = 849 } }, -- заполнит Daniil
	Odds = { Legendary = 84, Mythic = 15, Secret = 1 }, -- 42 / 42 / 7.5 / 7.5 / 1 %
	PityEvery = 10, -- v10: каждые 10 открытий — гарантированно Prism Seraph (9 без Seraph → 10-е = Seraph)
	PityMin = "Secret", -- v10 (было Mythic): для ui и IsPityHit; сами шансы Odds не тронуты
	Guarantee = "PrismSeraph",
	PityKey = "SecretSeraph",
	RobuxRefund = 80000, -- дубль доски → Cash (≈ 99 R$ × CashPerRobux)
	Bikes = { "MechaCore", "VikingLongride", "BoneRider", "StormBringer", "PrismSeraph" }, -- Bike v1: каталог #31–35
}

local function build(def: any, kind: "Item" | "Bike", src: { any }): Case
	local count: { [string]: number } = {}
	for _, it in src do
		if (def.Odds[it.Rarity] or 0) > 0 then
			count[it.Rarity] = (count[it.Rarity] or 0) + 1
		end
	end
	local total = 0
	for r in count do
		total += def.Odds[r]
	end
	local items: { CaseItem } = {}
	for _, it in src do
		local n = count[it.Rarity]
		if n then
			local w = def.Odds[it.Rarity] / n
			table.insert(items, { Id = it.Id, Kind = kind, Name = it.Name, Rarity = it.Rarity, Weight = w, Chance = w / total * 100 })
		end
	end
	table.sort(items, function(a, b) -- редкие сверху (ui)
		if a.Rarity ~= b.Rarity then
			return CaseConfig.Rank[a.Rarity] > CaseConfig.Rank[b.Rarity]
		end
		return a.Id < b.Id
	end)
	return {
		Id = def.Id,
		Name = def.Name,
		Kind = kind,
		Cash = def.Cash,
		Robux = def.Robux,
		Odds = def.Odds,
		PityEvery = def.PityEvery,
		PityMin = def.PityMin or "Epic",
		Guarantee = def.Guarantee,
		PityKey = def.PityKey or def.Id,
		RefundShare = def.RefundShare or 0,
		RobuxRefund = def.RobuxRefund,
		Items = items,
		Order = def.Order or 0,
		Icon = def.Icon,
	}
end

CaseConfig.List = {} :: { Case }
for i, c in CosmeticConfig.Cases do
	local d = table.clone(c) :: any
	d.Order = i
	table.insert(CaseConfig.List, build(d, "Item", CosmeticConfig.Pool(c.Id)))
end
do
	local bikes = {}
	for _, id in CaseConfig.Secret.Bikes do
		local b = BikeConfig.ById[id]
		assert(b, "CaseConfig: unknown bike " .. id)
		table.insert(bikes, b)
	end
	local d = table.clone(CaseConfig.Secret) :: any
	d.Order = #CaseConfig.List + 1
	table.insert(CaseConfig.List, build(d, "Bike", bikes))
end

CaseConfig.ById = {} :: { [string]: Case }
for _, c in CaseConfig.List do
	CaseConfig.ById[c.Id] = c
end

-- Ролл одного предмета: x ∈ [0, 1) (Random:NextNumber()), pity = только PityMin+.
function CaseConfig.Roll(case: Case, x: number, pity: boolean): CaseItem?
	local min = if pity then CaseConfig.Rank[case.PityMin] or 1 else 1
	local total = 0
	for _, it in case.Items do
		if CaseConfig.Rank[it.Rarity] >= min then
			total += it.Weight
		end
	end
	if total <= 0 then -- нет предметов гарантии → обычный ролл
		return if pity then CaseConfig.Roll(case, x, false) else nil
	end
	local acc = x * total
	local last: CaseItem? = nil
	for _, it in case.Items do
		if CaseConfig.Rank[it.Rarity] >= min then
			acc -= it.Weight
			last = it
			if acc < 0 then
				return it
			end
		end
	end
	return last
end

-- v10: предмет гарантии кейса с Guarantee. owns(id) — есть ли у игрока. Guarantee не куплен → он; иначе самый редкий
-- недостающий предмет пула (Items отсортированы редкие → обычные, при равенстве по Id); есть всё → Guarantee (дубль → Cash).
function CaseConfig.GuaranteeItem(case: Case, owns: (string) -> boolean): CaseItem?
	local g: CaseItem? = nil
	for _, it in case.Items do
		if it.Id == case.Guarantee then
			g = it
		end
	end
	if g and not owns(g.Id) then
		return g
	end
	for _, it in case.Items do
		if not owns(it.Id) then
			return it
		end
	end
	return g or case.Items[1]
end

-- Одно открытие с учётом гарантии (единственная логика pity; CaseService зовёт в Mutate, тест — в Studio/luau).
-- streak = открытий подряд без гарантии, x ∈ [0, 1), owns(id). Возвращает предмет и новый streak.
function CaseConfig.Next(case: Case, streak: number, x: number, owns: (string) -> boolean): (CaseItem, number)
	local pity = streak + 1 >= case.PityEvery
	if case.Guarantee then
		-- v10 Secret Case: 10-е открытие без Seraph = Seraph (или самая редкая недостающая доска); Seraph по шансу → 0
		local it = (if pity then CaseConfig.GuaranteeItem(case, owns) else CaseConfig.Roll(case, x, false)) :: CaseItem
		return it, if pity or it.Id == case.Guarantee then 0 else streak + 1
	end
	local it = CaseConfig.Roll(case, x, pity) :: CaseItem
	return it, if CaseConfig.IsPityHit(case, it.Rarity) then 0 else streak + 1
end

function CaseConfig.IsPityHit(case: Case, rarity: string): boolean
	return (CaseConfig.Rank[rarity] or 0) >= (CaseConfig.Rank[case.PityMin] or 99)
end

return table.freeze(CaseConfig)
