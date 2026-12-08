--!strict
-- MonetizationService (coder-systems): ЕДИНСТВЕННЫЙ MarketplaceService.ProcessReceipt проекта (образец Kart).
-- Товары — EconomyConfig.Robux (ID = 0 → не зарегистрирован; заполнит Daniil).
--   Game passes: CashX2 (×2 Cash за заезды), VIP (доска Aurora + ×1.2 + атрибут Vip для тега/следа),
--     ExclusiveBoard (Legendary Comet). Проверка владения при входе (UserOwnsGamePassAsync) + покупка в игре
--     (PromptGamePassPurchaseFinished). Флаги хранятся в профиле — пропуск не теряется при сбое API.
--   Developer products: CashPacks — идемпотентно (PurchaseId в Data.PurchaseHistory, PurchaseGranted только
--     после подтверждённого сохранения, как в Kart).
-- v3: VIP = +25% Cash, доска Aurora, тег [VIP] (атрибут Vip → RunClient/ChatTag), предметы Source="VIP".
--   Developer products v3: Revive (EconomyConfig.Revive.Products[n] → RunManager.GrantRevive), кейсы
--   (CosmeticConfig.Cases[].Robux x1/x3/x10 → CaseService.GrantRobuxCase), предметы Source="Robux" (RobuxId).
-- Studio при ID = 0: бесплатная выдача через DevAction (Robux.X2 / Robux.VIP / Robux.Comet / Robux.Pack1..3,
--   Case.<Id>.<n>, Revive.Token).
-- Покупку открывает UI: MarketplaceService:PromptGamePassPurchase / PromptProductPurchase с ID из EconomyConfig.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EconomyConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local CosmeticConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CosmeticConfig"))
local CosmeticService = require(script.Parent:WaitForChild("CosmeticService"))
local CaseService = require(script.Parent:WaitForChild("CaseService"))
local RunManager = require(script.Parent:WaitForChild("RunManager"))

local MonetizationService = {}
local R = EconomyConfig.Robux

local handlers: { [number]: (Player) -> boolean } = {}

function MonetizationService.GrantPass(player: Player, key: "CashX2" | "VIP" | "ExclusiveBoard"): boolean
	return DataService.Mutate(player, function(d)
		if key == "CashX2" then
			d.CashX2 = true
		elseif key == "VIP" then
			d.Vip = true
			d.OwnedBoards[R.Passes.VIP.Board] = true
			for _, id in CosmeticConfig.VipItems() do
				d.Cosmetics.Owned[id] = true
			end
		elseif key == "ExclusiveBoard" then
			d.OwnedBoards[R.Passes.ExclusiveBoard.Board] = true
		end
	end)
end

function MonetizationService.GrantPack(player: Player, i: number): boolean
	local pack = R.CashPacks[i]
	if not pack then
		return false
	end
	local ok = DataService.AddCash(player, pack.Cash)
	if ok then
		EconomyService.Reply(player, "Robux", true, nil, "Pack" .. i, pack.Cash)
	end
	return ok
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

local PASS_KEYS = { "CashX2", "VIP", "ExclusiveBoard" }

local function checkPasses(player: Player)
	for _, key in PASS_KEYS do
		local pass = (R.Passes :: any)[key]
		if pass.Id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
			if ok and owns then
				MonetizationService.GrantPass(player, key :: any)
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
	for i, pack in R.CashPacks do
		register(pack.Id, function(player)
			return MonetizationService.GrantPack(player, i)
		end)
	end
	-- v3: возрождение (любой из Products — цена по номеру возрождения, выдача одна и та же)
	for _, p in EconomyConfig.Revive.Products do
		register(p.Id, RunManager.GrantRevive)
	end
	-- v3: Robux-кейсы x1/x3/x10
	for _, case in CosmeticConfig.Cases do
		for _, n in { 1, 3, 10 } do
			local prod = (case.Robux :: any)["x" .. n]
			register(prod.Id, function(player)
				return CaseService.GrantRobuxCase(player, case.Id, n)
			end)
		end
	end
	-- v3: отдельные Robux-предметы
	for _, it in CosmeticConfig.List do
		if it.Source == "Robux" and it.RobuxId and it.RobuxId ~= 0 then
			register(it.RobuxId, function(player)
				local ok = CosmeticService.Grant(player, { it.Id })
				if ok then
					EconomyService.Reply(player, "Robux", true, nil, it.Id)
				end
				return ok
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
				MonetizationService.GrantPass(player, key :: any)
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
