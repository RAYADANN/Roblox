--!strict
-- MonetizationService (coder-systems): ЕДИНСТВЕННЫЙ MarketplaceService.ProcessReceipt проекта (образец Snowboard/Kart).
-- Товары — MonetizationConfig (GDD §9): пропуска SpeedX2, VIP; продукты ServerLuck (x2 удача серверу, имя видно всем),
-- SkipUnpack (мгновенная распаковка), Pet.* (эксклюзивы витрины → на свободное место или в очередь Pending),
-- Speed.* (Speed Shop v1.1: паки стата Speed → SpeedService.AddSpeed).
-- Покупка: клиент → RobuxPurchase{key, slot} → сервер проверяет и открывает окно Roblox (PromptProductPurchase /
-- PromptGamePassPurchase) → ProcessReceipt → выдача → PurchaseResult. Идемпотентно: PurchaseId в Data.PurchaseHistory,
-- PurchaseGranted только после подтверждённого сохранения. Id = 0 (заглушка) → в Studio выдаётся бесплатно (тест).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local PetConfig = require(Shared:WaitForChild("PetConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local BaseService = require(script.Parent:WaitForChild("BaseService"))
local LootboxService = require(script.Parent:WaitForChild("LootboxService"))
local SpeedService = require(script.Parent:WaitForChild("SpeedService"))
local Notifier = require(script.Parent:WaitForChild("Notifier"))
local RateLimit = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("RateLimit"))

type Item = MonetizationConfig.Item

local MonetizationService = {}

local targets: { [Player]: number } = {} -- SkipUnpack: какой слот ускорить
local inFlight: { [string]: boolean } = {}
local byId: { [number]: Item } = {}

local function result(player: Player, key: string, ok: boolean)
	if player.Parent == Players then
		Net.PurchaseResult.Fire(player, { key = key, ok = ok })
	end
end

-- ── выдача (без yield: выдача и PurchaseId попадают в одно сохранение) ──

local function grantPass(player: Player, key: string): boolean
	return DataService.Mutate(player, function(d)
		if key == "SpeedX2" then
			d.SpeedX2 = true
		elseif key == "VIP" then
			d.Vip = true
		end
	end)
end

local function grantProduct(player: Player, it: Item): boolean
	if it.Key == "ServerLuck" then
		local t = workspace:GetServerTimeNow()
		local cur = math.max(tonumber(workspace:GetAttribute("ServerLuckUntil")) or 0, t)
		local untilAt = cur + MonetizationConfig.ServerLuck.Seconds
		workspace:SetAttribute("ServerLuckUntil", untilAt)
		workspace:SetAttribute("ServerLuckBuyer", player.DisplayName)
		Notifier.Announce("Luck", player, nil, nil, untilAt)
		return true
	elseif it.Key == "SkipUnpack" then
		if not LootboxService.Skip(player, targets[player] or 0) then
			-- окно открывали только при наличии лутбокса; если он успел распаковаться — деньги не теряем молча
			warn("[Robux] SkipUnpack: nothing to skip for", player.Name)
			Notifier.Tell(player, "Info", "Your lootbox was already unpacked!")
		end
		return true
	elseif it.Speed then -- Speed Shop (GDD §15)
		return SpeedService.AddSpeed(player, it.Speed)
	elseif it.Pet and PetConfig.ById[it.Pet] then
		BaseService.PlaceItem(player, { Kind = "Pet", Pet = it.Pet, Level = 1, Mutation = "None", Robux = true, World = "", Door = "", ReadyAt = 0 })
		return true
	end
	return false
end

-- ── ProcessReceipt ──

local function isSaved(profile: any, id: string): boolean
	local saved = profile.LastSavedData and profile.LastSavedData.PurchaseHistory
	return saved ~= nil and table.find(saved, id) ~= nil
end

local function waitSaved(profile: any, id: string): boolean
	for _ = 1, EconomyConfig.SaveTries do
		if isSaved(profile, id) then
			return true
		end
		if profile:IsActive() then
			profile:Save()
		end
		local t0 = os.clock()
		while not isSaved(profile, id) and os.clock() - t0 < EconomyConfig.SaveWait do
			task.wait(0.2)
		end
	end
	return isSaved(profile, id)
end

local function processInner(receipt: any, id: string): Enum.ProductPurchaseDecision
	local it = byId[receipt.ProductId]
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not it or not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = DataService.WaitForProfile(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local history = profile.Data.PurchaseHistory
	if not table.find(history, id) then
		local ok, granted = pcall(grantProduct, player, it)
		if not ok or granted ~= true then
			warn("[Robux] grant failed:", player.Name, it.Key, granted)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		while #history >= EconomyConfig.PurchaseCacheSize do
			table.remove(history, 1)
		end
		table.insert(history, id)
		result(player, it.Key, true)
	end
	if waitSaved(profile, id) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	warn("[Robux] not saved yet:", receipt.PlayerId, it.Key, id)
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local id = tostring(receipt.PurchaseId)
	if inFlight[id] then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	inFlight[id] = true
	local ok, res = pcall(processInner, receipt, id)
	inFlight[id] = nil
	if not ok then
		warn("[Robux] ProcessReceipt error:", res)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return res
end

-- ── пропуска ──

local function owns(d: DataService.Data, key: string): boolean
	return (key == "SpeedX2" and d.SpeedX2) or (key == "VIP" and d.Vip)
end

local function checkPasses(player: Player, d: DataService.Data)
	for _, it in MonetizationConfig.List do
		if it.Kind == "Pass" and it.Id ~= 0 and not owns(d, it.Key) then
			for attempt = 1, 3 do
				local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, it.Id)
				if ok then
					if has then
						grantPass(player, it.Key)
					end
					break
				end
				if player.Parent ~= Players then
					return
				end
				task.wait(2 ^ attempt)
			end
		end
	end
	SpeedService.Refresh(player)
end

local function onPassFinished(player: Player, passId: number, purchased: boolean)
	local it = byId[passId]
	if not it or it.Kind ~= "Pass" then
		return
	end
	if purchased and DataService.WaitForProfile(player) and grantPass(player, it.Key) then
		result(player, it.Key, true)
		Notifier.Tell(player, "Success", "Thank you for your purchase!")
	else
		result(player, it.Key, false)
	end
end

-- ── запрос покупки от клиента ──

local function onRequest(player: Player, v: { key: string, slot: number })
	if not RateLimit.Allow(player, "Robux", 1) then
		return
	end
	local it = MonetizationConfig.ByKey[v.key]
	local d = DataService.Get(player)
	if not it or not d then
		return
	end
	if it.Kind == "Pass" and owns(d, it.Key) then
		Notifier.Tell(player, "Info", "You already own this!")
		return result(player, it.Key, false)
	end
	if it.Key == "SkipUnpack" then
		if not LootboxService.HasPending(player) then
			Notifier.Tell(player, "Info", "No lootbox to unpack!")
			return result(player, it.Key, false)
		end
		targets[player] = v.slot
	end
	if it.Id == 0 then
		if RunService:IsStudio() then -- тест без товара в Creator Hub
			local ok = if it.Kind == "Pass" then grantPass(player, it.Key) else grantProduct(player, it)
			SpeedService.Refresh(player)
			return result(player, it.Key, ok)
		end
		Notifier.Tell(player, "Info", "Coming soon!")
		return result(player, it.Key, false)
	end
	if it.Kind == "Pass" then
		MarketplaceService:PromptGamePassPurchase(player, it.Id)
	else
		MarketplaceService:PromptProductPurchase(player, it.Id)
	end
end

function MonetizationService.Start()
	for _, it in MonetizationConfig.List do
		if it.Id ~= 0 then
			if byId[it.Id] then
				warn("[Robux] id used twice:", it.Id)
			end
			byId[it.Id] = it
		end
	end
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPassFinished)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, productId: number, purchased: boolean)
		local player = Players:GetPlayerByUserId(userId)
		local it = byId[productId]
		if player and it and not purchased then
			result(player, it.Key, false)
		end
	end)
	Net.RobuxPurchase.On(onRequest)
	DataService.OnLoaded:Connect(function(player, d)
		task.spawn(checkPasses, player, d)
	end)
	Players.PlayerRemoving:Connect(function(p)
		targets[p] = nil
	end)
end

return MonetizationService
