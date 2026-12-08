--!strict
-- Shop (coder-systems v3): действия кастомизации и Robux для ui (через RunClient). Ответы: Store.ShopReply,
-- Store.CaseResult, Store.DataChanged. Robux-покупки открывает клиент (MarketplaceService) по Id из конфигов;
-- Id = 0 (товар ещё не создан Daniil) → в Studio бесплатная выдача через DevAction, вне Studio — warn.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local CaseConfig = require(Shared:WaitForChild("CaseConfig"))
local ProductConfig = require(Shared:WaitForChild("ProductConfig"))
local WeeklyConfig = require(Shared:WaitForChild("WeeklyConfig"))
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local Analytics = require(script.Parent.Parent:WaitForChild("Analytics")) -- analytics 14.11: промпт Robux

local Shop = {}
local player = Players.LocalPlayer

local function dev(key: string)
	if RunService:IsStudio() then
		Net.DevAction.Fire({ key = key })
	else
		warn("[Shop] product id = 0 (not created yet):", key)
	end
end

function Shop.BuyItem(id: string)
	local it = CosmeticConfig.ById[id]
	if it and it.Source == "Robux" then
		Shop.BuyProduct("Item." .. id) -- одна точка: проверка «уже есть» + промпт
		return
	end
	Net.BuyItem.Fire({ id = id })
end

-- Надеть предмет; слот берётся из каталога. Слоты доски — через SetBoardCustom.
function Shop.EquipItem(id: string)
	local it = CosmeticConfig.ById[id]
	if it then
		Net.EquipItem.Fire({ slot = it.Slot, id = id })
	end
end

function Shop.UnequipSlot(slot: string)
	Net.EquipItem.Fire({ slot = slot, id = "" })
end

-- part: "Graphic" | "EdgeColor" | "Bindings" | "Sticker"; id = "" → по умолчанию
function Shop.SetBoardCustom(boardId: string, part: string, id: string)
	Net.SetBoardCustom.Fire({ board = boardId, part = part :: any, id = id })
end

-- Кейс за Cash: count 1 | 3 | 10
function Shop.OpenCase(caseId: string, count: number)
	Net.OpenCase.Fire({ caseId = caseId, count = count })
end

-- Кейс за Robux: count 1 | 3 | 10
function Shop.BuyCaseRobux(caseId: string, count: number)
	local case = CaseConfig.ById[caseId] -- v5: вкл. Secret Case
	local prod = case and (case.Robux :: any)["x" .. count]
	if not prod then
		return
	end
	Analytics.Prompt(("Case.%s.%d"):format(caseId, count))
	if prod.Id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, prod.Id)
	else
		dev(("Case.%s.%d"):format(caseId, count))
	end
end

-- key: "CashX2" | "VIP" | "XpX2" | "ExclusiveBoard" (v5: устарел → покупка доски Comet за Robux)
function Shop.BuyPass(key: string)
	if key == "ExclusiveBoard" then
		return Shop.BuyProduct("Board.Comet")
	end
	Shop.BuyProduct("Pass." .. key) -- одна точка: проверка «уже есть» + промпт
end

-- i = 1..4 (EconomyConfig.Robux.CashPacks)
function Shop.BuyCashPack(i: number)
	Shop.BuyProduct("Cash." .. i)
end

-- v5: любой Robux-товар по ключу ProductConfig ("Board.NeonViper", "Bundle.Comet", "Starter", "Cash.2",
-- "Weekly.TrailVoid", "Case.Secret.10", "Pass.XpX2"…). Id = 0 → Studio: бесплатно (DevAction), иначе warn.
-- Ответ: Store.ShopReply{action = "Robux", ok, id = key, amount = Cash} (кейсы — Store.CaseResult).
-- coder-products 14.11: разовый товар уже есть → промпт не открываем (ui показывает OWNED; сервер всё равно
-- компенсирует Cash, если оплата как-то пришла). Источник — Store.Data (PlayerDataSync).
function Shop.OwnsProduct(key: string): boolean
	local Store = require(script.Parent:WaitForChild("Store")) :: any
	local d = Store.Data
	local p = ProductConfig.Get(key)
	if not d or not p or not p.OneTime then
		return false
	end
	local kind, rest = string.match(key, "^(%w+)%.?(.*)$")
	if kind == "Pass" then
		return (rest == "VIP" and d.vip == true) or (rest == "CashX2" and d.cashX2 == true) or (rest == "XpX2" and d.xpX2 == true)
	elseif kind == "Board" or kind == "Offer" then
		return Store.Owns(rest)
	elseif kind == "Bundle" then
		return table.find(d.bundles or {}, rest) ~= nil
	elseif kind == "Starter" then
		return d.starterPack == true
	elseif kind == "Weekly" then
		local e = WeeklyConfig.ById[rest]
		return e ~= nil and (if e.Kind == "Board" then Store.Owns(rest) else Store.OwnsItem(rest))
	elseif kind == "Item" then
		return Store.OwnsItem(rest)
	end
	return false
end

function Shop.BuyProduct(key: string)
	local p = ProductConfig.Get(key)
	if not p then
		warn("[Shop] unknown product", key)
		return
	end
	if Shop.OwnsProduct(key) then
		warn("[Shop] already owned, no prompt:", key)
		return
	end
	if string.match(key, "^Offer%.") and Shop.OfferSecondsLeft() <= 0 then
		warn("[Shop] limited offer is over:", key)
		return
	end
	Analytics.Prompt(key)
	if p.Id == 0 then
		dev("Buy." .. key)
	elseif p.Kind == "Pass" then
		MarketplaceService:PromptGamePassPurchase(player, p.Id)
	else
		MarketplaceService:PromptProductPurchase(player, p.Id)
	end
end

-- v5: витрина недели сейчас: { week, items = { WeeklyConfig.Entry ×3 }, endsAt } (таймер = endsAt − ServerTimeNow).
function Shop.Weekly(): WeeklyConfig.Rotation
	return WeeklyConfig.Current(workspace:GetServerTimeNow())
end

-- offers_onboarding (11.11): Limited Offer (EconomyConfig.Robux.LimitedOffer). Секунд до конца, 0 = оффера нет
-- (истёк, доска уже есть, профиль не пришёл). Конец считает сервер (Data.OfferStart + Duration → Store offerEndsAt).
function Shop.OfferSecondsLeft(): number
	local Store = require(script.Parent:WaitForChild("Store")) :: any
	local d = Store.Data
	local ends = d and tonumber(d.offerEndsAt) or 0
	if ends <= 0 then
		return 0
	end
	local o = (EconomyConfig.Robux :: any).LimitedOffer
	if not o then
		return 0
	end
	for _, id in d.ownedBoards or {} do
		if id == o.Board then
			return 0
		end
	end
	return math.max(0, ends - workspace:GetServerTimeNow())
end

function Shop.BuyOffer()
	local o = (EconomyConfig.Robux :: any).LimitedOffer
	if o then
		Shop.BuyProduct("Offer." .. o.Board)
	end
end

function Shop.WeeklySecondsLeft(): number
	return math.max(0, Shop.Weekly().endsAt - workspace:GetServerTimeNow())
end

-- v5: купить предмет витрины: Cash → Zap BuyWeekly (ответ ShopReply{action = "Weekly"}), Robux → BuyProduct("Weekly.<Id>").
function Shop.BuyWeekly(id: string)
	local e = WeeklyConfig.ById[id]
	if not e then
		return
	end
	if e.Cash then
		Net.BuyWeekly.Fire({ id = id })
	else
		Shop.BuyProduct("Weekly." .. id)
	end
end

return Shop
