--!strict
-- CaseService (coder-systems v3): кейсы косметики (по образцу Kart ShopService). Единственный, кто роллит кейсы.
--   OpenCase (Zap, Cash): x1/x3/x10 по ценам CosmeticConfig.Cases[].Cash, списание и выдача в одном Mutate.
--   GrantRobuxCase(player, caseId, count): вызывает MonetizationService из ProcessReceipt (уже оплачено).
--   Ролл: редкость по весам Odds → случайный предмет этой редкости из пула (нет такой — ближайшая ниже/выше).
--   Защита от невезения: PityEvery открытий подряд без Epic+ → следующее гарантированно Epic+ (Data.CasePity).
--   Дубль → isNew = false, возврат Cash: x1 × RefundShare (за Cash) или RobuxRefund (Robux-кейс).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local CaseService = {}
CaseService.MinGap = 0.4 -- с между OpenCase одного игрока

local rng = Random.new()
local last: { [Player]: number } = {}
local RANK: { [string]: number } = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }

type Item = { id: string, rarity: string, isNew: boolean, refund: number }

local function byRarity(pool: { CosmeticConfig.Item }, rarity: string): { CosmeticConfig.Item }
	local out = {}
	for _, it in pool do
		if it.Rarity == rarity then
			table.insert(out, it)
		end
	end
	return out
end

local function rollRarity(case: CosmeticConfig.Case, minRank: number): string
	local total = 0
	for r, w in case.Odds do
		if (RANK[r] or 0) >= minRank then
			total += w
		end
	end
	local x = rng:NextNumber() * total
	for _, r in CosmeticConfig.Rarities do
		local w = case.Odds[r] or 0
		if RANK[r] >= minRank and w > 0 then
			x -= w
			if x <= 0 then
				return r
			end
		end
	end
	return "Common"
end

local function rollOne(case: CosmeticConfig.Case, pool: { CosmeticConfig.Item }, pity: boolean): CosmeticConfig.Item
	local rarity = rollRarity(case, if pity then RANK.Epic else 1)
	local rank = RANK[rarity]
	for step = 0, 4 do -- нет предметов этой редкости → ближайшая (сначала ниже, потом выше)
		for _, r in { rank - step, rank + step } do
			local name = CosmeticConfig.Rarities[r]
			local list = if name then byRarity(pool, name) else {}
			if #list > 0 then
				return list[rng:NextInteger(1, #list)]
			end
		end
	end
	return pool[rng:NextInteger(1, #pool)]
end

-- Внутри Mutate (без yield): ролл count предметов в профиль d.
local function rollInto(d: any, case: CosmeticConfig.Case, count: number, refundEach: number): ({ Item }, number)
	local pool = CosmeticConfig.Pool(case.Id)
	local items: { Item } = {}
	local refund = 0
	if #pool == 0 then
		return items, 0
	end
	for _ = 1, count do
		local streak = tonumber(d.CasePity[case.Id]) or 0
		local it = rollOne(case, pool, streak + 1 >= case.PityEvery)
		d.CasePity[case.Id] = if RANK[it.Rarity] >= RANK.Epic then 0 else streak + 1
		local isNew = d.Cosmetics.Owned[it.Id] ~= true
		local back = if isNew then 0 else refundEach
		d.Cosmetics.Owned[it.Id] = true
		d.Cash += back
		refund += back
		table.insert(items, { id = it.Id, rarity = it.Rarity, isNew = isNew, refund = back })
	end
	return items, refund
end

local function fail(player: Player, caseId: string, source: string, err: string)
	Net.CaseResult.Fire(player, { caseId = caseId, source = source :: any, ok = false, error = err :: any, spent = 0, refund = 0, items = {} })
end

local function onOpenCase(player: Player, v: { caseId: string, count: number })
	local case = CosmeticConfig.CaseById[v.caseId]
	local count = v.count
	if not case or not (count == 1 or count == 3 or count == 10) then
		return fail(player, v.caseId, "Cash", "BadCase")
	end
	local now = os.clock()
	if last[player] and now - last[player] < CaseService.MinGap then
		return fail(player, v.caseId, "Cash", "Busy")
	end
	last[player] = now
	local d = DataService.Get(player)
	local price = (case.Cash :: any)["x" .. count] :: number
	if not d then
		return fail(player, v.caseId, "Cash", "NotLoaded")
	elseif d.Cash < price then
		return fail(player, v.caseId, "Cash", "NoCash")
	end
	local items, refund = {}, 0
	DataService.Mutate(player, function(data)
		data.Cash -= price
		items, refund = rollInto(data, case, count, math.floor(case.Cash.x1 * case.RefundShare))
	end)
	print(("[Case] %s %s x%d: -%d Cash, %d items, refund %d"):format(player.Name, case.Id, count, price, #items, refund))
	Net.CaseResult.Fire(player, { caseId = case.Id, source = "Cash", ok = true, spent = price, refund = refund, items = items })
end

-- Robux-кейс (уже оплачен). false = профиль не загружен (ProcessReceipt повторит).
function CaseService.GrantRobuxCase(player: Player, caseId: string, count: number): boolean
	local case = CosmeticConfig.CaseById[caseId]
	if not case then
		return false
	end
	count = math.clamp(math.floor(count), 1, 10)
	local items, refund = {}, 0
	local ok = DataService.Mutate(player, function(data)
		items, refund = rollInto(data, case, count, case.RobuxRefund)
	end)
	if ok then
		Net.CaseResult.Fire(player, { caseId = case.Id, source = "Robux", ok = true, spent = 0, refund = refund, items = items })
		print(("[Case] %s Robux %s x%d: %d items, refund %d"):format(player.Name, case.Id, count, #items, refund))
	end
	return ok
end

function CaseService.Start()
	Net.OpenCase.On(onOpenCase)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	for _, case in CosmeticConfig.Cases do
		if #CosmeticConfig.Pool(case.Id) == 0 then
			warn("[Case] empty pool:", case.Id)
		end
	end
end

return CaseService
