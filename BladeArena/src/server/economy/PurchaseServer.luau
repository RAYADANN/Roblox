--!strict
-- Покупки за Robux (UI v4 этап 5): Developer Products (гемы, Limited, Sets, бандлы, подарок пасса) и Game Passes.
-- Поток: клиент ShopPurchase{offer, giftTo?} → проверка → намерение в профиль shop.pending[productId] → окно Roblox →
-- ProcessReceipt: идемпотентно (PurchaseId в профиле), выдача, ждём сохранения профиля с этим PurchaseId → Granted.
-- Подарок: получатель на этом сервере — сразу в его профиль; иначе ProfileStore:MessageAsync (доставка при входе).
-- Повторная доставка подарка отсекается по "g:<PurchaseId>" в профиле получателя.

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EconomyConfig = require(ReplicatedStorage.shared.config.EconomyConfig)
local LeaderStats = require(ReplicatedStorage.shared.lobbyhub.LeaderStats) -- coder-lb 30.11: TOP SPENDERS
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Catalog = require(script.Parent.Catalog)
local EconomyServer = require(script.Parent.EconomyServer)
local Zap = require(script.Parent.Parent.net.NetServer)

export type Deps = { profileManager: any }

local PurchaseServer = {}
-- coder-lb 30.11: после учёта потраченных Robux (лидерборд TOP SPENDERS) — LeaderboardServer.refresh.
PurchaseServer.onSpent = nil :: ((player: Player) -> ())?

local pm: any = nil

local function pushId(list: { string }, id: string)
	table.insert(list, id)
	while #list > EconomyConfig.PurchaseCacheSize do
		table.remove(list, 1)
	end
end

local function productId(key: string?): number
	local p = if key then EconomyConfig.DevProducts[key] else nil
	return if p then p.id else 0
end

-- Выдать подарок в загруженный профиль data получателя (дедуп по g:PurchaseId). true — выдано или уже было.
local function deliverGift(recipient: Player?, data: any, offer: string, purchaseId: string): boolean
	local tag = "g:" .. purchaseId
	if table.find(data.purchaseIds, tag) then
		return true
	end
	local o = Catalog.resolve(offer, os.time(), true)
	if not o then
		Logger.warn("Purchase", `gift offer {offer} unknown — dropped`)
		pushId(data.purchaseIds, tag)
		return true
	end
	local vip = data.passes and data.passes.VIP == true
	if recipient then
		vip = vip or EconomyServer.hasPass(recipient, "VIP")
	end
	Catalog.grant(data, o, vip)
	pushId(data.purchaseIds, tag)
	return true
end

local function notifyGift(recipient: Player, offer: string, fromUserId: number, fromName: string)
	task.defer(function()
		if recipient.Parent then
			EconomyServer.applyAttributes(recipient)
			EconomyServer.refresh(recipient)
			Zap.GiftReceived.Fire(recipient, { offer = offer, fromUserId = fromUserId, fromName = fromName })
		end
	end)
end

-- Ждём, пока сохранённая версия профиля содержит PurchaseId (иначе Roblox повторит чек — выдачи второй раз не будет).
local function waitSaved(profile: any, purchaseId: string): boolean
	local done = false
	local conn = profile.OnAfterSave:Connect(function(last: any)
		if last and last.purchaseIds and table.find(last.purchaseIds, purchaseId) then
			done = true
		end
	end)
	profile:Save()
	local t0 = os.clock()
	while not done and profile:IsActive() and os.clock() - t0 < EconomyConfig.SaveConfirmTimeout do
		task.wait(0.2)
	end
	conn:Disconnect()
	return done
end

-- Выдача по чеку. fake = Studio без продукта (без ожидания сохранения).
local function grantReceipt(player: Player, receipt: any, fake: boolean): Enum.ProductPurchaseDecision
	local profile = pm:getProfile(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = profile.Data
	EconomyServer.sanitize(data)
	local purchaseId = tostring(receipt.PurchaseId)
	if table.find(data.purchaseIds, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local idKey = tostring(receipt.ProductId)
	local pending = data.shop.pending[idKey]
	if pending and os.time() - (pending.at or 0) > EconomyConfig.PendingTtl then
		pending = nil
	end
	local key = if fake then receipt.ProductKey else Catalog.productKey(receipt.ProductId)
	local offer = if pending then pending.offer else Catalog.defaultOffer(key)
	local giftTo: number? = if pending then pending.giftTo else nil
	local o = if offer then Catalog.resolve(offer, os.time(), true) else nil
	if o and o.product ~= key then
		o = nil -- намерение не от этого продукта
	end
	-- coder-lb: потраченные Robux — в той же мутации, что PurchaseId (повтор чека не задвоит)
	local spent = tonumber(receipt.CurrencySpent) or 0
	if fake and spent <= 0 then
		local p = if key then EconomyConfig.DevProducts[key] else nil
		spent = if p then p.robux else 0
	end

	if o and giftTo then
		local recipient = Players:GetPlayerByUserId(giftTo)
		local rdata = recipient and pm:get(recipient)
		if recipient and rdata then
			pm:mutate(recipient, function(d: any)
				deliverGift(recipient, d, o.offer, purchaseId)
			end)
			notifyGift(recipient, o.offer, player.UserId, player.Name)
		elseif not pm:messageAsync(giftTo, { kind = "gift", offer = o.offer, from = player.UserId, fromName = player.Name, purchaseId = purchaseId }) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		pm:mutate(player, function(d: any)
			d.shop.pending[idKey] = nil
			pushId(d.purchaseIds, purchaseId)
			LeaderStats.add(d, "robux", spent)
		end)
		EconomyServer.result(player, "gift", true, nil, o.offer, giftTo)
	else
		pm:mutate(player, function(d: any)
			if o then
				Catalog.grant(d, o, EconomyServer.hasPass(player, "VIP"))
			else
				-- чек без понятного товара: компенсация гемами за потраченные Robux
				local gems = math.max(1, math.floor((receipt.CurrencySpent or 0) * EconomyConfig.FallbackGemsPerRobux))
				d.gems = (d.gems or 0) + gems
				Logger.warn("Purchase", `{player.Name}: receipt {receipt.ProductId} without known offer → {gems} gems`)
			end
			d.shop.pending[idKey] = nil
			pushId(d.purchaseIds, purchaseId)
			LeaderStats.add(d, "robux", spent)
		end)
		if o then
			EconomyServer.result(player, "purchase", true, nil, o.offer, nil)
		end
		EconomyServer.applyAttributes(player)
		EconomyServer.refresh(player)
	end
	if PurchaseServer.onSpent and spent > 0 then
		task.spawn(PurchaseServer.onSpent, player)
	end
	Logger.info("Purchase", `{player.Name}: {purchaseId} {if o then o.offer else "fallback"}{if giftTo then " → gift " .. giftTo else ""}`)
	if fake or waitSaved(profile, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, decision = pcall(grantReceipt, player, receipt, false)
	if not ok then
		Logger.error("Purchase", `ProcessReceipt failed: {tostring(decision)}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return decision
end

-- Проверка подарка: число, не себе, друг (по настройке), у получателя на сервере ещё нет.
local function checkGift(player: Player, giftTo: number, o: Catalog.Offer): string?
	if giftTo ~= math.floor(giftTo) or giftTo <= 0 then
		return "unknown"
	end
	if giftTo == player.UserId then
		return "self"
	end
	if EconomyConfig.GiftRequiresFriend then
		local ok, friends = pcall(player.IsFriendsWith, player, giftTo)
		if not ok or not friends then
			return "notFriend"
		end
	end
	local recipient = Players:GetPlayerByUserId(giftTo)
	local rdata = recipient and pm:get(recipient)
	if recipient and rdata then
		if (o.pass and EconomyServer.hasPass(recipient, o.pass)) or Catalog.ownsAll(rdata, o) or Catalog.soldOut(rdata, o) then
			return "owned"
		end
	end
	return nil
end

local function onPurchase(player: Player, msg: { offer: string, giftTo: number? })
	local o, why = Catalog.resolve(msg.offer, os.time(), false)
	if not o then
		EconomyServer.result(player, "purchase", false, why, msg.offer, msg.giftTo)
		return
	end
	local data = pm:get(player)
	if not data then
		return
	end
	local giftTo = msg.giftTo
	if giftTo then
		local bad = checkGift(player, giftTo, o)
		if bad then
			EconomyServer.result(player, "gift", false, bad, o.offer, giftTo)
			return
		end
	elseif o.pass then
		if EconomyServer.hasPass(player, o.pass) then
			EconomyServer.result(player, "purchase", false, "owned", o.offer, nil)
			return
		end
		local passId = EconomyConfig.GamePasses[o.pass].id
		if passId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, passId)
			return
		end
		-- id = 0: дальше как продукт-подарок самому себе (только Studio fake)
	elseif Catalog.ownsAll(data, o) then
		EconomyServer.result(player, "purchase", false, "owned", o.offer, nil)
		return
	elseif Catalog.soldOut(data, o) then
		EconomyServer.result(player, "purchase", false, "soldOut", o.offer, nil)
		return
	end

	local id = productId(o.product)
	if id <= 0 then
		if RunService:IsStudio() and EconomyConfig.StudioFakePurchases then
			pm:mutate(player, function(d: any)
				d.shop.pending["0"] = { offer = o.offer, giftTo = giftTo, at = os.time() }
			end)
			local receipt = { PlayerId = player.UserId, ProductId = 0, ProductKey = o.product, PurchaseId = "studio-" .. HttpService:GenerateGUID(false), CurrencySpent = 0 }
			grantReceipt(player, receipt, true)
		else
			EconomyServer.result(player, "purchase", false, "notConfigured", o.offer, giftTo)
		end
		return
	end
	pm:mutate(player, function(d: any)
		d.shop.pending[tostring(id)] = { offer = o.offer, giftTo = giftTo, at = os.time() }
	end)
	MarketplaceService:PromptProductPurchase(player, id)
end

-- То же, что ShopPurchase от клиента (EconomyDev / будущие кнопки сервера).
function PurchaseServer.purchase(player: Player, offer: string, giftTo: number?)
	onPurchase(player, { offer = offer, giftTo = giftTo })
end

local function checkOwnedPasses(player: Player)
	for name, p in EconomyConfig.GamePasses do
		if p.id > 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, p.id)
			if ok and owns and player.Parent then
				EconomyServer.setPassBought(player, name)
			end
		end
	end
end

function PurchaseServer.start(deps: Deps)
	pm = deps.profileManager
	MarketplaceService.ProcessReceipt = processReceipt

	-- подарки с других серверов (ProfileStore:MessageAsync)
	pm:setMessageHandler(function(player: Player, data: any, message: any): boolean
		if type(message) ~= "table" or message.kind ~= "gift" or type(message.offer) ~= "string" or type(message.purchaseId) ~= "string" then
			return true -- чужое/битое — убрать
		end
		EconomyServer.sanitize(data)
		deliverGift(player, data, message.offer, message.purchaseId)
		notifyGift(player, message.offer, tonumber(message.from) or 0, tostring(message.fromName or ""))
		return true
	end)

	pm:onLoaded(function(player: Player)
		checkOwnedPasses(player)
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if not purchased then
			return
		end
		for name, p in EconomyConfig.GamePasses do
			if p.id > 0 and p.id == passId then
				-- coder-lb: цена пасса — из Roblox (запасной — EconomyConfig.GamePasses[name].robux)
				local okInfo, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, passId, Enum.InfoType.GamePass)
				local price = if okInfo and type(info) == "table" and type(info.PriceInRobux) == "number" then info.PriceInRobux else p.robux
				pm:mutate(player, function(d: any)
					LeaderStats.add(d, "robux", price)
				end)
				if PurchaseServer.onSpent then
					task.spawn(PurchaseServer.onSpent, player)
				end
				EconomyServer.setPassBought(player, name)
				EconomyServer.result(player, "purchase", true, nil, "pass:" .. name, nil)
			end
		end
	end)

	local busy: { [Player]: boolean } = {}
	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
	end)
	Zap.ShopPurchase.SetCallback(function(player: Player, msg)
		if busy[player] then
			EconomyServer.result(player, "purchase", false, "busy", msg.offer, msg.giftTo)
			return
		end
		busy[player] = true
		local ok, err = pcall(onPurchase, player, msg)
		busy[player] = nil
		if not ok then
			Logger.error("Purchase", `ShopPurchase failed: {tostring(err)}`)
			EconomyServer.result(player, "purchase", false, "failed", msg.offer, msg.giftTo)
		end
	end)
end

return PurchaseServer
