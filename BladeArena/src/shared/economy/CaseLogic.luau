--!strict
-- Чистая логика кейсов: пулы по редкостям, бросок с гарантией (pity), лента рулетки, выдача и дубликаты.
-- Без Roblox API — гоняется под Lune (tests/CaseLogic.test.luau). Случайность — функция rng() -> [0, 1),
-- на сервере криптостойкая (server/economy/SecureRandom), в тестах — детерминированная.

export type Entry = { kind: string, id: string, rarity: string }
export type Pools = { [string]: { Entry } }
export type Rng = () -> number
export type CaseLike = {
	odds: { [string]: number },
	pity: { rarity: string, after: number }?,
}
export type ItemLike = {
	id: string,
	rarity: string,
	default: boolean?,
	event: boolean?,
	knife: string?,
	source: { kind: string },
}
export type Grant = { duplicate: boolean, coins: number, knifeUnlocked: string? }

local CaseLogic = {}

CaseLogic.Rarities = { "Common", "Rare", "Epic", "Legendary", "Mythic" }
CaseLogic.Rank = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5 } :: { [string]: number }

local function isEvent(item: ItemLike?): boolean
	return item ~= nil and (item.event == true or item.source.kind == "Unobtainable")
end

-- Пулы по редкостям из каталога { [kind]: { item } }. Пропуск: предметы по умолчанию, ивентовые, скины ивентовых ножей.
-- Порядок внутри редкости — по id (одинаковый на всех серверах).
function CaseLogic.buildPools(catalog: { [string]: { ItemLike } }, kinds: { string }, knifeLookup: (id: string) -> ItemLike?): Pools
	local pools: Pools = {}
	for _, kind in kinds do
		for _, item in catalog[kind] or {} do
			if item.default or isEvent(item) then
				continue
			end
			if kind == "Skin" and item.knife and isEvent(knifeLookup(item.knife)) then
				continue
			end
			local list = pools[item.rarity]
			if not list then
				list = {}
				pools[item.rarity] = list
			end
			table.insert(list, { kind = kind, id = item.id, rarity = item.rarity })
		end
	end
	for _, list in pools do
		table.sort(list, function(a: Entry, b: Entry): boolean
			return if a.kind == b.kind then a.id < b.id else a.kind < b.kind
		end)
	end
	return pools
end

-- Шансы по редкостям с учётом пустых пулов и нижней границы minRank: { {rarity, weight} }, сумма весов.
function CaseLogic.effectiveOdds(odds: { [string]: number }, pools: Pools, minRank: number?): ({ { rarity: string, weight: number } }, number)
	local out = {}
	local total = 0
	for _, rarity in CaseLogic.Rarities do
		local w = odds[rarity] or 0
		local pool = pools[rarity]
		if w > 0 and pool and #pool > 0 and (minRank == nil or CaseLogic.Rank[rarity] >= minRank) then
			table.insert(out, { rarity = rarity, weight = w })
			total += w
		end
	end
	return out, total
end

-- Проценты для «What's inside» (нормированы после выпадения пустых редкостей), сумма 100.
function CaseLogic.displayOdds(case: CaseLike, pools: Pools): { [string]: number }
	local list, total = CaseLogic.effectiveOdds(case.odds, pools, nil)
	local out = {}
	for _, e in list do
		out[e.rarity] = e.weight / total * 100
	end
	return out
end

function CaseLogic.rollRarity(odds: { [string]: number }, pools: Pools, rng: Rng, minRank: number?): string?
	local list, total = CaseLogic.effectiveOdds(odds, pools, minRank)
	if total <= 0 then
		return nil
	end
	local x = rng() * total
	for _, e in list do
		x -= e.weight
		if x < 0 then
			return e.rarity
		end
	end
	return list[#list].rarity -- защита от погрешности
end

function CaseLogic.pick(pool: { Entry }, rng: Rng): Entry
	local i = math.clamp(math.floor(rng() * #pool) + 1, 1, #pool)
	return pool[i]
end

-- Бросок одного кейса. pityCount — открытий подряд без pity-редкости. Возвращает (предмет, новый pityCount).
function CaseLogic.roll(case: CaseLike, pools: Pools, rng: Rng, pityCount: number?): (Entry?, number)
	local count = pityCount or 0
	local pity = case.pity
	local minRank: number? = nil
	if pity and count + 1 >= pity.after then
		minRank = CaseLogic.Rank[pity.rarity]
	end
	local rarity = CaseLogic.rollRarity(case.odds, pools, rng, minRank)
	if not rarity and minRank then
		rarity = CaseLogic.rollRarity(case.odds, pools, rng, nil) -- гарантированной редкости в пуле нет
	end
	if not rarity then
		return nil, count
	end
	local entry = CaseLogic.pick(pools[rarity], rng)
	if pity then
		count = if CaseLogic.Rank[entry.rarity] >= CaseLogic.Rank[pity.rarity] then 0 else count + 1
	end
	return entry, count
end

-- Лента рулетки: tiles плиток, win на позиции winIndex, остальные — по шансам кейса (без pity).
function CaseLogic.strip(case: CaseLike, pools: Pools, win: Entry, rng: Rng, tiles: number, winIndex: number): { Entry }
	local out: { Entry } = table.create(tiles) :: any
	for i = 1, tiles do
		if i == winIndex then
			out[i] = win
		else
			local rarity = CaseLogic.rollRarity(case.odds, pools, rng, nil)
			out[i] = if rarity then CaseLogic.pick(pools[rarity], rng) else win
		end
	end
	return out
end

-- Нож скина: "Kunai@Grave" -> "Kunai".
function CaseLogic.knifeOf(skinId: string): string?
	local at = string.find(skinId, "@", 1, true)
	return if at then string.sub(skinId, 1, at - 1) else nil
end

-- Выдать предмет в loadout.owned. Уже есть → дубликат: монеты dupCoins[rarity] (зачисляет вызывающий).
-- grantKnife: скин ножа, которого нет, открывает и нож (knifeIsFree — нож по умолчанию, отмечать не нужно).
function CaseLogic.grantItem(
	loadout: { owned: { [string]: { [string]: boolean } } },
	entry: Entry,
	dupCoins: { [string]: number },
	grantKnife: boolean?,
	knifeIsFree: ((id: string) -> boolean)?
): Grant
	local owned = loadout.owned[entry.kind]
	if not owned then
		owned = {}
		loadout.owned[entry.kind] = owned
	end
	if owned[entry.id] then
		return { duplicate = true, coins = dupCoins[entry.rarity] or 0, knifeUnlocked = nil }
	end
	owned[entry.id] = true
	local unlocked: string? = nil
	if grantKnife and entry.kind == "Skin" then
		local knife = CaseLogic.knifeOf(entry.id)
		if knife and not (knifeIsFree and knifeIsFree(knife)) then
			local knives = loadout.owned.Knife
			if not knives then
				knives = {}
				loadout.owned.Knife = knives
			end
			if not knives[knife] then
				knives[knife] = true
				unlocked = knife
			end
		end
	end
	return { duplicate = false, coins = 0, knifeUnlocked = unlocked }
end

-- Сутки Daily Case (UTC, граница resetUtcHour): номер дня и время следующей границы.
function CaseLogic.dailyDay(now: number, resetUtcHour: number): (number, number)
	local shifted = now - resetUtcHour * 3600
	local day = math.floor(shifted / 86400)
	return day, (day + 1) * 86400 + resetUtcHour * 3600
end

return CaseLogic
