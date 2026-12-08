--!strict
-- ProductService (coder-systems, Монетизация v5): выдача Robux-товаров по ключу ProductConfig.
--   Grant(player, key) → boolean: зовёт MonetizationService из ProcessReceipt (уже оплачено, идемпотентность —
--   там, по PurchaseId) и DevService в Studio (Id = 0). false = профиль не загружен / неизвестный ключ → Roblox
--   повторит receipt. Всё содержимое пишется в профиль одним DataService.Mutate (сохранение — ProfileStore).
--   Разовый товар оплачен повторно (ui его прячет, но receipt может прийти) → Cash = PriceR × CashPerRobux
--   × DupeRefundShare, оплата не сгорает. Дубль доски внутри набора/Starter → Cash за эту доску (DupeBikeCash).
--   GrantPass(player, "VIP"|"CashX2"|"XpX2"|"ExclusiveBike") — флаги пропусков в профиле.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local BikeConfig = require(Shared:WaitForChild("BikeConfig"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local BundleConfig = require(Shared:WaitForChild("BundleConfig"))
local WeeklyConfig = require(Shared:WaitForChild("WeeklyConfig"))
local ProductConfig = require(Shared:WaitForChild("ProductConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local CaseService = require(script.Parent:WaitForChild("CaseService"))
local RunManager = require(script.Parent:WaitForChild("RunManager"))

local ProductService = {}
local R = EconomyConfig.Robux
local rng = Random.new()

type Content = { Bikes: { string }?, Items: { string }?, Cash: number? }

local function robuxCash(priceR: number): number
	return math.floor(priceR * R.CashPerRobux * R.DupeRefundShare + 0.5)
end

-- Cash за дубль доски: Robux-доска — её цена в R$ × CashPerRobux, Cash-доска — половина цены.
local function dupeBikeCash(id: string): number
	local b = BikeConfig.ById[id]
	if not b then
		return 0
	end
	return if b.PriceR then robuxCash(b.PriceR) else math.floor(b.Price * 0.5)
end

-- Внутри Mutate: выдать содержимое. Возвращает Cash, начисленный (бонус + компенсация дублей).
local function giveContent(d: any, c: Content): number
	local cash = c.Cash or 0
	for _, id in c.Bikes or {} do
		if BikeConfig.ById[id] == nil then
			warn("[Product] unknown bike", id)
		elseif id == BikeConfig.Default or d.OwnedBikes[id] then
			cash += dupeBikeCash(id)
		else
			d.OwnedBikes[id] = true
		end
	end
	for _, id in c.Items or {} do
		if CosmeticConfig.ById[id] then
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
			d.OwnedBikes[R.Passes.VIP.Bike] = true
			for _, id in CosmeticConfig.VipItems() do -- Scarf_Aurora + VIP-след TrailStars
				d.Cosmetics.Owned[id] = true
			end
		elseif key == "ExclusiveBike" then -- устаревший пропуск (прежние владельцы)
			d.OwnedBikes[R.Passes.ExclusiveBike.Bike] = true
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
	elseif kind == "Bike" then
		return oneTime(player, key, function(d)
			return d.OwnedBikes[rest] == true
		end, function(d)
			return giveContent(d, { Bikes = { rest } })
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
			return giveContent(d, { Bikes = b.Bikes, Items = b.Items, Cash = b.Cash })
		end)
	elseif kind == "Offer" then -- offers_onboarding: Limited Offer (оплачено — выдаём, даже если таймер уже кончился)
		if rest ~= R.LimitedOffer.Bike then
			return false, 0
		end
		return oneTime(player, key, function(d)
			return d.OwnedBikes[rest] == true
		end, function(d)
			return giveContent(d, { Bikes = { rest } })
		end)
	elseif kind == "Starter" then
		local sp = R.StarterPack
		return oneTime(player, key, function(d)
			return d.StarterPack == true
		end, function(d)
			d.StarterPack = true
			local free = {}
			for _, id in sp.BikePool do
				if not d.OwnedBikes[id] then
					table.insert(free, id)
				end
			end
			local bikes = if #free > 0 then { free[rng:NextInteger(1, #free)] } else {}
			local extra = if #free > 0 then 0 else robuxCash(sp.PriceR)
			return giveContent(d, { Bikes = bikes, Items = sp.Items, Cash = sp.Cash + extra })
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
			return if e.Kind == "Bike" then d.OwnedBikes[e.Id] == true else d.Cosmetics.Owned[e.Id] == true
		end, function(d)
			return giveContent(d, if e.Kind == "Bike" then { Bikes = { e.Id } } else { Items = { e.Id } })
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
	if ProductConfig.ByKey[key] == nil and key ~= "Pass.ExclusiveBike" then
		warn("[Product] unknown key", key)
		return false
	end
	local ok, cash = grant(player, key)
	if ok then
		print(("[Product] %s ← %s (+%d Cash)"):format(player.Name, key, cash))
		if key ~= "Revive" and not string.match(key, "^Case%.") then -- у кейса свой CaseResult, у Revive — ReviveGo
			EconomyService.Reply(player, "Robux", true, nil, key, math.clamp(cash, 0, 4294967295))
		end
	end
	return ok
end

return ProductService
