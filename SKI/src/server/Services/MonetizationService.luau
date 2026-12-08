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
-- v6 (coder-products 14.11): все 34 товара созданы (Id в конфигах). Замок PurchaseId (параллельный повтор), ожидание
--   сохранения с таймаутом, ретраи UserOwnsGamePassAsync, pendingPass. Тест-хук MonetizationTest — только Studio, необязательный.
-- Id = 0 → товар не зарегистрирован; в Studio выдача бесплатно через DevAction "Buy.<ключ>" (только при Id = 0).
-- Покупку открывает клиент (RunClient.BuyProduct(key) → PromptProductPurchase / PromptGamePassPurchase).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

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

-- Ждать, пока PurchaseId окажется в СОХРАНЁННЫХ данных (LastSavedData). Без бесконечного ожидания: опрос с таймаутом,
-- сессия кончилась (вышел) → финальное сохранение ProfileStore, проверяем его же. true = гарантированно сохранено.
local function waitSaved(profile: any, id: string): boolean
	for _ = 1, R.SaveTries do
		if isSaved(profile, id) then
			return true
		end
		if profile:IsActive() then
			profile:Save()
		end
		local t0 = os.clock()
		while not isSaved(profile, id) and os.clock() - t0 < R.SaveWait do
			task.wait(0.2)
		end
	end
	return isSaved(profile, id)
end

local inFlight: { [string]: boolean } = {} -- PurchaseId в обработке: параллельный повтор того же receipt ждёт

local function processInner(receipt: any, id: string): Enum.ProductPurchaseDecision
	local handler = handlers[receipt.ProductId]
	if not handler then
		warn("[Robux] no handler for product", receipt.ProductId, "(NotProcessedYet)")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- вышел: Roblox повторит при следующем входе
	end
	local profile = DataService.WaitForProfile(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local history = profile.Data.PurchaseHistory
	if not table.find(history, id) then
		-- Выдача и запись PurchaseId — в одном и том же profile.Data без yield между ними (handler не уступает поток),
		-- поэтому сохранение ProfileStore либо содержит обе, либо ни одну. Ошибка выдачи → ничего не записано.
		local ok, granted = pcall(handler, player)
		if not ok or granted ~= true then
			warn("[Robux] grant failed:", player.Name, receipt.ProductId, granted)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if DataService.Profile(player) ~= profile then -- профиль сменился во время выдачи (не должно быть) → повтор
			warn("[Robux] profile changed during grant:", player.Name, receipt.ProductId)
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
	if waitSaved(profile, id) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	warn("[Robux] not saved yet:", receipt.PlayerId, receipt.ProductId, id, "(NotProcessedYet, retry will not grant twice)")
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

local PASS_KEYS = { "CashX2", "VIP", "XpX2", "ExclusiveBoard" }

-- UserOwnsGamePassAsync; в Studio тест подменяет (MonetizationTest). Только чтение.
local ownsPass = function(userId: number, passId: number): boolean
	return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
end

-- Владение пропусками при входе: pcall + ретраи (сбой API не теряет пропуск; флаги и так в профиле).
local function checkPasses(player: Player)
	for _, key in PASS_KEYS do
		local pass = (R.Passes :: any)[key]
		if pass.Id ~= 0 then
			for attempt = 1, R.PassCheckTries do
				local ok, owns = pcall(ownsPass, player.UserId, pass.Id)
				if ok then
					if owns and not ProductService.GrantPass(player, key) then
						warn("[Robux] pass grant failed (profile):", player.Name, key)
					end
					break
				end
				warn(("[Robux] UserOwnsGamePassAsync failed (%s, try %d): %s"):format(key, attempt, tostring(owns)))
				if player.Parent ~= Players then
					return
				end
				task.wait(2 ^ attempt)
			end
		end
	end
end

-- Купил пропуск в игре → выдать сразу (без перезахода). Профиль ещё не готов → ждём; не дождались → при загрузке.
local pendingPass: { [number]: { string } } = {}

local function onPassFinished(player: Player, passId: number, purchased: boolean)
	if not purchased then
		return
	end
	for _, key in PASS_KEYS do
		local pass = (R.Passes :: any)[key]
		if pass.Id ~= 0 and pass.Id == passId then
			DataService.WaitForProfile(player)
			if ProductService.GrantPass(player, key) then
				EconomyService.Reply(player, "Robux", true, nil, "Pass." .. key)
				print("[Robux] pass", key, "bought by", player.Name)
			else
				warn("[Robux] pass bought, profile not ready — grant on load:", player.Name, key)
				pendingPass[player.UserId] = pendingPass[player.UserId] or {}
				table.insert(pendingPass[player.UserId], key)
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
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPassFinished)
	DataService.OnLoaded:Connect(function(player: Player)
		local pend = pendingPass[player.UserId]
		pendingPass[player.UserId] = nil
		for _, key in pend or {} do
			ProductService.GrantPass(player, key)
		end
		task.spawn(checkPasses, player)
	end)
	if RunService:IsStudio() then -- тест-хук (ServerStorage.__MonetizationTest), только Studio
		local testMod = script.Parent:FindFirstChild("MonetizationTest") -- не ждём: Boot не должен висеть
		if not testMod then
			warn("[Robux] MonetizationTest not synced — Studio test hook off")
			return
		end
		require(testMod :: ModuleScript).Install({
			ProcessReceipt = processReceipt,
			PassFinished = onPassFinished,
			CheckPasses = checkPasses,
			SetOwnsPass = function(fn: (number, number) -> boolean)
				ownsPass = fn
			end,
		})
	end
end

return MonetizationService
