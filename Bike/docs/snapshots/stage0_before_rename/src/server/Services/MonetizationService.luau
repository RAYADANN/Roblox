--!strict
-- MonetizationService (coder-systems): ЕДИНСТВЕННЫЙ MarketplaceService.ProcessReceipt проекта (образец Kart).
-- v5 (Монетизация v5, Daniil 11.11): все товары — ProductConfig (ключ → Id/цена), выдача — ProductService.Grant(key).
--   Developer products: доски за Robux, наборы, Starter Pack, Cash-наборы, витрина недели, кейсы x1/x3/x10 (вкл. Secret),
--     Robux-предметы, Revive (всегда 9 R$). Идемпотентно: PurchaseId в Data.PurchaseHistory, PurchaseGranted только после
--     подтверждённого сохранения (как в Kart). Учёт Robux для TOP SPENDERS — StatBoardService.AddSpent (progression) в
--     той же записи профиля, что PurchaseId, для КАЖДОГО developer product.
--   Game passes: VIP (+25 % Cash, Aurora, тег, VIP-след), CashX2, XpX2 (+ устаревший ExclusiveBoard у прежних владельцев).
--     Владение проверяется при входе (UserOwnsGamePassAsync) + покупка в игре (PromptGamePassPurchaseFinished; Robux
--     пропуска учитывает StatBoardService сам). Флаги в профиле — пропуск не теряется при сбое API.
-- Id = 0 → товар не зарегистрирован (заполнит Daniil); в Studio выдача бесплатно через DevAction "Buy.<ключ>".
-- Покупку открывает клиент (RunClient.BuyProduct(key) → PromptProductPurchase / PromptGamePassPurchase).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EconomyConfig"))
local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local ProductService = require(script.Parent:WaitForChild("ProductService"))

local MonetizationService = {}
local R = EconomyConfig.Robux

local handlers: { [number]: (Player) -> boolean } = {}

-- Совместимость (DevService/старые вызовы)
function MonetizationService.GrantPass(player: Player, key: string): boolean
	return ProductService.GrantPass(player, key)
end

function MonetizationService.GrantPack(player: Player, i: number): boolean
	return ProductService.Grant(player, "Cash." .. i)
end

local function isSaved(profile: any, id: string): boolean
	local saved = profile.LastSavedData and profile.LastSavedData.PurchaseHistory
	return saved ~= nil and table.find(saved, id) ~= nil
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local handler = handlers[receipt.ProductId]
	if not handler then
		warn("[Robux] no handler for product", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = DataService.WaitForProfile(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local id = tostring(receipt.PurchaseId)
	local history = profile.Data.PurchaseHistory
	if not table.find(history, id) then
		local ok, granted = pcall(handler, player)
		if not ok or granted == false then
			warn("[Robux] grant failed:", player.Name, receipt.ProductId, granted)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		while #history >= EconomyConfig.PurchaseCacheSize do
			table.remove(history, 1)
		end
		table.insert(history, id)
		pcall(function() -- progression: TOP SPENDERS (Robux в профиль вместе с PurchaseHistory)
			local SB = require(script.Parent.Parent:WaitForChild("Progression"):WaitForChild("StatBoardService")) :: any
			SB.AddSpent(player, receipt.CurrencySpent, profile.Data)
		end)
	end
	local tries = 0
	while profile:IsActive() and not isSaved(profile, id) and tries < 6 do
		tries += 1
		local last = profile.LastSavedData
		profile:Save()
		if profile.LastSavedData == last then
			profile.OnAfterSave:Wait()
		end
		if not isSaved(profile, id) and profile:IsActive() then
			task.wait(10)
		end
	end
	if isSaved(profile, id) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

local PASS_KEYS = { "CashX2", "VIP", "XpX2", "ExclusiveBoard" }

local function checkPasses(player: Player)
	for _, key in PASS_KEYS do
		local pass = (R.Passes :: any)[key]
		if pass.Id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
			if ok and owns then
				ProductService.GrantPass(player, key)
			end
		end
	end
end

local function register(id: number, fn: (Player) -> boolean)
	if id ~= 0 then
		if handlers[id] then
			warn("[Robux] product id used twice:", id)
		end
		handlers[id] = fn
	end
end

function MonetizationService.Start()
	for _, p in ProductConfig.List do
		if p.Kind == "Product" then
			register(p.Id, function(player)
				return ProductService.Grant(player, p.Key)
			end)
		end
	end
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if not purchased then
			return
		end
		for _, key in PASS_KEYS do
			local pass = (R.Passes :: any)[key]
			if pass.Id ~= 0 and pass.Id == passId then
				DataService.WaitForProfile(player)
				ProductService.GrantPass(player, key)
				EconomyService.Reply(player, "Robux", true, nil, key)
				print("[Robux] pass", key, "bought by", player.Name)
			end
		end
	end)
	DataService.OnLoaded:Connect(function(player: Player)
		task.spawn(checkPasses, player)
	end)
end

return MonetizationService
