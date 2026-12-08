--!strict
-- CaseService (coder-systems v3): кейсы косметики (по образцу Kart ShopService). Единственный, кто роллит кейсы.
--   OpenCase (Zap, Cash): x1/x3/x10 по ценам CosmeticConfig.Cases[].Cash, списание и выдача в одном Mutate.
--   GrantRobuxCase(player, caseId, count): вызывает MonetizationService из ProcessReceipt (уже оплачено).
--   v5: кейсы и шансы — CaseConfig (кейсы косметики + Secret Case с досками). Ролл по весам предметов CaseConfig
--   (шанс на экране = реальный). Защита от невезения: PityEvery открытий подряд без PityMin+ → следующее PityMin+.
--   v10: кейс с Guarantee (Secret Case) — каждые PityEvery открытий гарантированно Guarantee (Prism Seraph), см. CaseConfig.
--   Дубль → isNew = false, возврат Cash: x1 × RefundShare (за Cash) или RobuxRefund (Robux-кейс).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local CaseConfig = require(Shared:WaitForChild("CaseConfig"))
local BoardConfig = require(Shared:WaitForChild("BoardConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local Analytics = require(script.Parent:WaitForChild("AnalyticsService")) -- analytics 14.11

local CaseService = {}
CaseService.MinGap = 0.4 -- с между OpenCase одного игрока

local rng = Random.new()
local last: { [Player]: number } = {}

type Item = { id: string, rarity: string, isNew: boolean, refund: number }

-- Внутри Mutate (без yield): ролл count предметов в профиль d. v5: ролл по CaseConfig (шансы = те, что видит ui),
-- Kind = "Board" (Secret Case) → доски в OwnedBoards; гарантия — PityMin+ (CaseConfig.IsPityHit).
local function rollInto(d: any, case: CaseConfig.Case, count: number, refundEach: number): ({ Item }, number, number)
	local items: { Item } = {}
	local refund = 0
	local guaranteed = 0 -- analytics: сколько раз сработала гарантия (Guarantee у Secret Case)
	if #case.Items == 0 then
		return items, 0, 0
	end
	local key = case.PityKey
	local function owns(id: string): boolean
		return if case.Kind == "Board" then d.OwnedBoards[id] == true else d.Cosmetics.Owned[id] == true
	end
	for _ = 1, count do
		local streak = math.max(0, math.floor(tonumber(d.CasePity[key]) or 0))
		if case.Guarantee and streak + 1 >= case.PityEvery then
			guaranteed += 1
		end
		local it, nextStreak = CaseConfig.Next(case, streak, rng:NextNumber(), owns) -- v10: гарантия Seraph у Secret Case
		d.CasePity[key] = nextStreak
		local isNew
		if it.Kind == "Board" then
			isNew = it.Id ~= BoardConfig.Default and d.OwnedBoards[it.Id] ~= true
			d.OwnedBoards[it.Id] = true
		else
			isNew = d.Cosmetics.Owned[it.Id] ~= true
			d.Cosmetics.Owned[it.Id] = true
		end
		local back = if isNew then 0 else refundEach
		d.Cash += back
		refund += back
		table.insert(items, { id = it.Id, rarity = it.Rarity, isNew = isNew, refund = back })
	end
	return items, refund, guaranteed
end

-- analytics: возврат Cash за дубли + сработавшая гарантия Secret Case
local function logRoll(player: Player, case: CaseConfig.Case, items: { Item }, refund: number, guaranteed: number)
	Analytics.Cash(player, "Source", refund, "Gameplay", "CaseRefund", case.Id)
	if guaranteed > 0 then
		local best = items[#items]
		for _, it in items do
			if it.id == case.Guarantee then
				best = it
			end
		end
		Analytics.SecretPity(player, if best then best.id else "?", guaranteed)
	end
end

local function fail(player: Player, caseId: string, source: string, err: string)
	Net.CaseResult.Fire(player, { caseId = caseId, source = source :: any, ok = false, error = err :: any, spent = 0, refund = 0, items = {} })
end

local function onOpenCase(player: Player, v: { caseId: string, count: number })
	local case = CaseConfig.ById[v.caseId]
	local count = v.count
	if not case or not case.Cash or not (count == 1 or count == 3 or count == 10) then -- v5: Secret Case — только Robux
		return fail(player, v.caseId, "Cash", "BadCase")
	end
	local now = os.clock()
	if last[player] and now - last[player] < CaseService.MinGap then
		return fail(player, v.caseId, "Cash", "Busy")
	end
	last[player] = now
	local d = DataService.Get(player)
	local cashPrice = case.Cash :: { x1: number, x3: number, x10: number }
	local price = (cashPrice :: any)["x" .. count] :: number
	if not d then
		return fail(player, v.caseId, "Cash", "NotLoaded")
	elseif d.Cash < price then
		Analytics.NoCash(player, "OpenCase", case.Id)
		return fail(player, v.caseId, "Cash", "NoCash")
	end
	local items, refund, guaranteed = {}, 0, 0
	DataService.Mutate(player, function(data)
		data.Cash -= price
		items, refund, guaranteed = rollInto(data, case, count, math.floor(cashPrice.x1 * case.RefundShare))
	end)
	Analytics.Cash(player, "Sink", price, "Shop", "Case." .. case.Id, "x" .. count)
	Analytics.CaseOpened(player, case.Id, count, "Cash")
	logRoll(player, case, items, refund, guaranteed)
	print(("[Case] %s %s x%d: -%d Cash, %d items, refund %d"):format(player.Name, case.Id, count, price, #items, refund))
	Net.CaseResult.Fire(player, { caseId = case.Id, source = "Cash", ok = true, spent = price, refund = refund, items = items })
end

-- Robux-кейс (уже оплачен). false = профиль не загружен (ProcessReceipt повторит).
function CaseService.GrantRobuxCase(player: Player, caseId: string, count: number): boolean
	local case = CaseConfig.ById[caseId]
	if not case then
		return false
	end
	count = math.clamp(math.floor(count), 1, 10)
	local items, refund, guaranteed = {}, 0, 0
	local ok = DataService.Mutate(player, function(data)
		items, refund, guaranteed = rollInto(data, case, count, case.RobuxRefund)
	end)
	if ok then -- аналитика/ui — отдельным потоком: открытия уже в профиле, ошибка тут не должна сорвать ProcessReceipt
		task.spawn(function()
			logRoll(player, case, items, refund, guaranteed)
			Net.CaseResult.Fire(player, { caseId = case.Id, source = "Robux", ok = true, spent = 0, refund = refund, items = items })
		end)
		print(("[Case] %s Robux %s x%d: %d items, refund %d"):format(player.Name, case.Id, count, #items, refund))
	end
	return ok
end

function CaseService.Start()
	Net.OpenCase.On(onOpenCase)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	for _, case in CaseConfig.List do
		if #case.Items == 0 then
			warn("[Case] empty pool:", case.Id)
		end
	end
end

return CaseService
