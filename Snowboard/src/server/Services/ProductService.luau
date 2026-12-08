--!strict
-- ProductService (coder-systems, Монетизация v5): выдача Robux-товаров по ключу ProductConfig.
--   Grant(player, key) → boolean: зовёт MonetizationService из ProcessReceipt (уже оплачено, идемпотентность —
--   там, по PurchaseId) и DevService в Studio (Id = 0). false = профиль не загружен / неизвестный ключ → Roblox
--   повторит receipt. Всё содержимое пишется в профиль одним DataService.Mutate (сохранение — ProfileStore).
--   Разовый товар оплачен повторно (ui его прячет, но receipt может прийти) → Cash = PriceR × CashPerRobux
--   × DupeRefundShare, оплата не сгорает. Дубль доски/предмета внутри набора/Starter → Cash за эту вещь (dupeBoardCash/dupeItemCash).
--   GrantPass(player, "VIP"|"CashX2"|"XpX2"|"ExclusiveBoard") — флаги пропусков в профиле.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local BoardConfig = require(Shared:WaitForChild("BoardConfig"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local BundleConfig = require(Shared:WaitForChild("BundleConfig"))
local WeeklyConfig = require(Shared:WaitForChild("WeeklyConfig"))
local ProductConfig = require(Shared:WaitForChild("ProductConfig"))
local CaseConfig = require(Shared:WaitForChild("CaseConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local CaseService = require(script.Parent:WaitForChild("CaseService"))
local RunManager = require(script.Parent:WaitForChild("RunManager"))
local Analytics = require(script.Parent:WaitForChild("AnalyticsService")) -- analytics 14.11

local ProductService = {}
local sideEffects: (Player, string, number) -> ()
local R = EconomyConfig.Robux
local rng = Random.new()

type Content = { Boards: { string }?, Items: { string }?, Cash: number? }

local function robuxCash(priceR: number): number
	return math.floor(priceR * R.CashPerRobux * R.DupeRefundShare + 0.5)
end

-- Cash за дубль доски: Robux-доска — её цена в R$ × CashPerRobux, Cash-доска — половина цены.
local function dupeBoardCash(id: string): number
	local b = BoardConfig.ById[id]
	if not b then
		return 0
	end
	return if b.PriceR then robuxCash(b.PriceR) else math.floor(b.Price * 0.5)
end

-- Cash за дубль предмета: Robux-предмет — PriceR × CashPerRobux, Cash-предмет — половина цены, кейсовый — RobuxRefund
-- его кейса (как дубль из Robux-кейса), остальные (уровень/VIP/витрина) — R.DupeItemCash.
local function dupeItemCash(id: string): number
	local it = CosmeticConfig.ById[id] :: any
	if not it then
		return 0
	elseif it.PriceR then
		return robuxCash(it.PriceR)
	elseif it.Cash then
		return math.floor(it.Cash * 0.5)
	end
	local case = it.Case and CaseConfig.ById[it.Case]
	return if case and case.RobuxRefund then case.RobuxRefund else R.DupeItemCash
end

-- Внутри Mutate: выдать содержимое. Возвращает Cash, начисленный (бонус + компенсация дублей).
local function giveContent(d: any, c: Content): number
	local cash = c.Cash or 0
	for _, id in c.Boards or {} do
		if BoardConfig.ById[id] == nil then
			warn("[Product] unknown board", id)
		elseif id == BoardConfig.Default or d.OwnedBoards[id] then
			cash += dupeBoardCash(id)
		else
			d.OwnedBoards[id] = true
		end
	end
	for _, id in c.Items or {} do
		if CosmeticConfig.ById[id] then
			if d.Cosmetics.Owned[id] then -- дубль предмета в наборе/Starter → Cash (оплачено — не сгорает)
				cash += dupeItemCash(id)
			end
			d.Cosmetics.Owned[id] = true
		else
			warn("[Product] unknown item", id)
		end
	end
	d.Cash += cash
	return cash
end

function ProductService.GrantPass(player: Player, key: string): boolean
	return DataService.Mutate(player, function(d: any)
		if key == "CashX2" then
			d.CashX2 = true
		elseif key == "XpX2" then
			d.XpX2 = true
		elseif key == "VIP" then
			d.Vip = true
			d.OwnedBoards[R.Passes.VIP.Board] = true
			for _, id in CosmeticConfig.VipItems() do -- Scarf_Aurora + VIP-след TrailGold
				d.Cosmetics.Owned[id] = true
			end
		elseif key == "ExclusiveBoard" then -- устаревший пропуск (прежние владельцы)
			d.OwnedBoards[R.Passes.ExclusiveBoard.Board] = true
		end
	end)
end

-- Разовый товар: owned(d) = уже куплен → компенсация Cash, иначе give(d) → Cash.
local function oneTime(player: Player, key: string, owned: (any) -> boolean, give: (any) -> number): (boolean, number)
	local p = ProductConfig.ByKey[key]
	local cash = 0
	local ok = DataService.Mutate(player, function(d: any)
		if owned(d) then
			cash = robuxCash(p and p.PriceR or 0)
			d.Cash += cash
			warn(("[Product] %s already owns %s → +%d Cash"):format(player.Name, key, cash))
		else
			cash = give(d)
		end
	end)
	return ok, cash
end

local function grant(player: Player, key: string): (boolean, number)
	local kind, rest = string.match(key, "^(%w+)%.?(.*)$")
	if kind == "Pass" then
		return ProductService.GrantPass(player, rest), 0
	elseif kind == "Board" then
		return oneTime(player, key, function(d)
			return d.OwnedBoards[rest] == true
		end, function(d)
			return giveContent(d, { Boards = { rest } })
		end)
	elseif kind == "Bundle" then
		local b = BundleConfig.ById[rest]
		if not b then
			return false, 0
		end
		return oneTime(player, key, function(d)
			return d.Bundles[b.Id] == true
		end, function(d)
			d.Bundles[b.Id] = true
			return giveContent(d, { Boards = b.Boards, Items = b.Items, Cash = b.Cash })
		end)
	elseif kind == "Offer" then -- offers_onboarding: Limited Offer (оплачено — выдаём, даже если таймер уже кончился)
		if rest ~= R.LimitedOffer.Board then
			return false, 0
		end
		return oneTime(player, key, function(d)
			return d.OwnedBoards[rest] == true
		end, function(d)
			return giveContent(d, { Boards = { rest } })
		end)
	elseif kind == "Starter" then
		local sp = R.StarterPack
		return oneTime(player, key, function(d)
			return d.StarterPack == true
		end, function(d)
			d.StarterPack = true
			local free = {}
			for _, id in sp.BoardPool do
				if not d.OwnedBoards[id] then
					table.insert(free, id)
				end
			end
			local boards = if #free > 0 then { free[rng:NextInteger(1, #free)] } else {}
			local extra = if #free > 0 then 0 else robuxCash(sp.PriceR)
			return giveContent(d, { Boards = boards, Items = sp.Items, Cash = sp.Cash + extra })
		end)
	elseif kind == "Cash" then
		local pack = R.CashPacks[tonumber(rest) or 0]
		if not pack then
			return false, 0
		end
		return DataService.AddCash(player, pack.Cash), pack.Cash
	elseif kind == "Weekly" then
		local e = WeeklyConfig.ById[rest]
		if not e then
			return false, 0
		end
		return oneTime(player, key, function(d)
			return if e.Kind == "Board" then d.OwnedBoards[e.Id] == true else d.Cosmetics.Owned[e.Id] == true
		end, function(d)
			return giveContent(d, if e.Kind == "Board" then { Boards = { e.Id } } else { Items = { e.Id } })
		end)
	elseif kind == "Case" then
		local id, n = string.match(rest, "^(%w+)%.(%d+)$")
		if not id then
			return false, 0
		end
		return CaseService.GrantRobuxCase(player, id, tonumber(n) :: number), 0
	elseif kind == "Item" then
		return oneTime(player, key, function(d)
			return d.Cosmetics.Owned[rest] == true
		end, function(d)
			return giveContent(d, { Items = { rest } })
		end)
	elseif kind == "Revive" then
		return RunManager.GrantRevive(player), 0
	end
	return false, 0
end

-- Выдать товар (оплачен или Studio). Ответ ui: ShopReply{action = Robux, id = key, amount = Cash}.
function ProductService.Grant(player: Player, key: string): boolean
	if ProductConfig.ByKey[key] == nil and key ~= "Pass.ExclusiveBoard" then
		warn("[Product] unknown key", key)
		return false
	end
	local ok, cash = grant(player, key)
	if ok then
		print(("[Product] %s ← %s (+%d Cash)"):format(player.Name, key, cash))
		-- Аналитика и ответ ui — в отдельном потоке: выдача уже в профиле; ошибка/yield здесь не должны
		-- разрывать «выдача → PurchaseId» в ProcessReceipt (иначе повтор receipt выдал бы второй раз).
		task.spawn(sideEffects, player, key, cash)
	end
	return ok
end

sideEffects = function(player: Player, key: string, cash: number)
	do
		Analytics.Purchased(player, key) -- analytics: RobuxPurchase (custom + воронка + онбординг)
		Analytics.Cash(player, "Source", cash, "IAP", if string.match(key, "^Cash%.") then key else "RobuxBonus", key)
		local caseId, n = string.match(key, "^Case%.(%w+)%.(%d+)$")
		if caseId then
			Analytics.CaseOpened(player, caseId, tonumber(n) or 1, "Robux")
		end
		if key ~= "Revive" and not string.match(key, "^Case%.") then -- у кейса свой CaseResult, у Revive — ReviveGo
			EconomyService.Reply(player, "Robux", true, nil, key, math.clamp(cash, 0, 4294967295))
		end
	end
end

return ProductService
