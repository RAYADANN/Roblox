--!strict
-- Чистая логика магазина: ротация Limited (одинакова на всех серверах), Featured, предложения, выдача содержимого.
-- Без Roblox API — гоняется под Lune (tests/ShopLogic.test.luau).

-- Без require: CaseLogic.grantItem приходит в opts.grantItem (модуль грузится и в Roblox, и в Lune одинаково).
export type Entry = { kind: string, id: string, rarity: string }
export type Contents = {
	items: { { kind: string, id: string } }?,
	coins: number?,
	gems: number?,
	cases: { [string]: number }?,
}
export type Summary = {
	coins: number, -- всего монет (содержимое + компенсация дубликатов)
	gems: number,
	cases: { [string]: number },
	items: { { kind: string, id: string, duplicate: boolean, coins: number, knifeUnlocked: string? } },
}
export type GrantOpts = {
	rarityOf: (kind: string, id: string) -> string?,
	dupCoins: { [string]: number },
	grantKnife: boolean?,
	knifeIsFree: ((id: string) -> boolean)?,
	maxStack: number?,
	grantItem: (loadout: any, entry: Entry, dupCoins: { [string]: number }, grantKnife: boolean?, knifeIsFree: ((id: string) -> boolean)?) -> { duplicate: boolean, coins: number, knifeUnlocked: string? },
}

local ShopLogic = {}

local MOD = 2147483647 -- 2^31 - 1 (Park–Miller): произведение < 2^53, точно в double — одинаково везде

-- Детерминированный ГПСЧ по сиду (только для ротации витрины, не для кейсов).
function ShopLogic.prng(seed: number): () -> number
	local state = math.floor(math.abs(seed)) % (MOD - 1) + 1
	local function nextValue(): number
		state = (state * 48271) % MOD
		return (state - 1) / (MOD - 1)
	end
	for _ = 1, 3 do
		nextValue() -- разогнать близкие сиды
	end
	return nextValue
end

-- Эпоха ротации и конец текущей (UTC-секунды).
function ShopLogic.limitedEpoch(now: number, period: number): (number, number)
	local epoch = math.floor(now / period)
	return epoch, (epoch + 1) * period
end

-- Пул Limited: скины заданных редкостей из пулов кейсов (уже без ивентовых), отсортированы по id.
function ShopLogic.limitedPool(pools: { [string]: { Entry } }, rarities: { string }, kind: string?): { Entry }
	local out: { Entry } = {}
	for _, rarity in rarities do
		for _, e in pools[rarity] or {} do
			if kind == nil or e.kind == kind then
				table.insert(out, e)
			end
		end
	end
	table.sort(out, function(a: Entry, b: Entry): boolean
		return a.id < b.id
	end)
	return out
end

-- Предметы ротации эпохи: count разных из пула (частичный Фишер–Йейтс по ГПСЧ от эпохи и соли).
function ShopLogic.limitedItems(epoch: number, pool: { Entry }, count: number, salt: number): { Entry }
	local rng = ShopLogic.prng(epoch * 7919 + salt)
	local copy = table.clone(pool)
	local out = {}
	for i = 1, math.min(count, #copy) do
		local j = i + math.floor(rng() * (#copy - i + 1))
		copy[i], copy[j] = copy[j], copy[i]
		table.insert(out, copy[i])
	end
	return out
end

function ShopLogic.parseOffer(offer: string): (string?, string?)
	local colon = string.find(offer, ":", 1, true)
	if not colon then
		return nil, nil
	end
	return string.sub(offer, 1, colon - 1), string.sub(offer, colon + 1)
end

-- Гемы пакета с VIP-бонусом (округление вниз).
function ShopLogic.gemPackAmount(gems: number, vip: boolean, vipBonus: number): number
	return if vip then math.floor(gems * (1 + vipBonus)) else gems
end

-- Все предметы набора уже есть (Featured пропускает такой набор, Sets показывает «OWNED»).
function ShopLogic.ownsAll(contents: Contents, isOwned: (kind: string, id: string) -> boolean): boolean
	local items = contents.items
	if not items or #items == 0 then
		return false
	end
	for _, it in items do
		if not isOwned(it.kind, it.id) then
			return false
		end
	end
	return true
end

-- Featured: первые count доступных предложений по порядку кандидатов.
function ShopLogic.featured(candidates: { string }, available: (offer: string) -> boolean, count: number): { string }
	local out = {}
	for _, offer in candidates do
		if #out >= count then
			break
		end
		if available(offer) then
			table.insert(out, offer)
		end
	end
	return out
end

-- Выдать содержимое в профиль data (coins, gems, cases.owned, loadout.owned). Мутирует data.
function ShopLogic.grant(data: any, contents: Contents, opts: GrantOpts): Summary
	local summary: Summary = { coins = 0, gems = 0, cases = {}, items = {} }
	for _, it in contents.items or {} do
		local rarity = opts.rarityOf(it.kind, it.id) or "Common"
		local g = opts.grantItem(data.loadout, { kind = it.kind, id = it.id, rarity = rarity }, opts.dupCoins, opts.grantKnife, opts.knifeIsFree)
		summary.coins += g.coins
		table.insert(summary.items, { kind = it.kind, id = it.id, duplicate = g.duplicate, coins = g.coins, knifeUnlocked = g.knifeUnlocked })
	end
	summary.coins += contents.coins or 0
	summary.gems += contents.gems or 0
	local owned = data.cases.owned
	for caseId, n in contents.cases or {} do
		owned[caseId] = math.min((owned[caseId] or 0) + n, opts.maxStack or math.huge)
		summary.cases[caseId] = n
	end
	data.coins += summary.coins
	data.gems = (data.gems or 0) + summary.gems
	return summary
end

return ShopLogic
