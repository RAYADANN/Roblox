--!strict
-- MonetizationTest (coder-products, 14.11): тест-хук покупок ТОЛЬКО для Studio (MonetizationService ставит его при
-- RunService:IsStudio()). ServerStorage.__MonetizationTest (BindableFunction): Invoke(op, ...) →
--   "receipt", {PlayerId, ProductId, PurchaseId, CurrencySpent}  → имя решения ProcessReceipt (настоящий обработчик)
--   "passFinished", userId, passId, purchased                    → PromptGamePassPurchaseFinished (настоящий обработчик)
--   "mockOwns", { passId, ... }                                   → подмена UserOwnsGamePassAsync (nil = вернуть настоящий)
--   "checkPasses", userId                                         → проверка пропусков «как при входе»
--   "snapshot", userId / "restore", userId                        → копия profile.Data до тестов и возврат после
--   "wipe", userId                                                → чистый профиль для теста (после — "restore")
--   "state", userId                                               → нужные тесту поля профиля
-- Реальных покупок нет, Robux не тратятся.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local DataService = require(script.Parent:WaitForChild("DataService"))

local MonetizationTest = {}

local function deepCopy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local t = {}
	for k, x in v do
		t[k] = deepCopy(x)
	end
	return t
end

local function keys(t: any): { string }
	local out = {}
	for k, v in t or {} do
		if v then
			table.insert(out, tostring(k))
		end
	end
	table.sort(out)
	return out
end

function MonetizationTest.Install(api: any)
	if not RunService:IsStudio() then
		return
	end
	local old = ServerStorage:FindFirstChild("__MonetizationTest")
	if old then
		old:Destroy()
	end
	local snaps: { [number]: any } = {}
	local bf = Instance.new("BindableFunction")
	bf.Name = "__MonetizationTest"
	bf.Archivable = false
	bf.OnInvoke = function(op: string, a: any, b: any, c: any): any
		if op == "receipt" then
			return api.ProcessReceipt(a).Name
		elseif op == "passFinished" then
			api.PassFinished(Players:GetPlayerByUserId(a), b, c)
			return true
		elseif op == "mockOwns" then
			if a == nil then
				api.SetOwnsPass(function(userId: number, passId: number): boolean
					return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
				end)
			else -- a = массив passId (Bindable не передаёт словари с числовыми ключами)
				api.SetOwnsPass(function(_userId: number, passId: number): boolean
					return table.find(a, passId) ~= nil
				end)
			end
			return true
		elseif op == "checkPasses" then
			api.CheckPasses(Players:GetPlayerByUserId(a))
			return true
		end
		local player = Players:GetPlayerByUserId(a)
		local profile = player and DataService.Profile(player)
		if not profile then
			return nil
		end
		local d = profile.Data
		if op == "snapshot" then
			snaps[a] = deepCopy(d)
			return true
		elseif op == "wipe" then -- чистый профиль (шаблон, PurchaseHistory сохраняется) — до "restore"
			DataService.DevReset(player)
			return true
		elseif op == "restore" then
			local s = snaps[a]
			if not s then
				return false
			end
			DataService.Mutate(player, function(data: any)
				for k in data do
					data[k] = nil
				end
				for k, v in deepCopy(s) do
					data[k] = v
				end
			end)
			return true
		elseif op == "state" then
			return {
				Cash = d.Cash,
				Boards = keys(d.OwnedBoards),
				Items = keys(d.Cosmetics.Owned),
				Bundles = keys(d.Bundles),
				StarterPack = d.StarterPack == true,
				ReviveTokens = d.ReviveTokens,
				Vip = d.Vip == true,
				CashX2 = d.CashX2 == true,
				XpX2 = (d :: any).XpX2 == true,
				History = #d.PurchaseHistory,
				LastSaved = profile.LastSavedData ~= nil and #(profile.LastSavedData.PurchaseHistory or {}) or -1,
				Pity = deepCopy(d.CasePity),
			}
		end
		return nil
	end
	bf.Parent = ServerStorage
	print("[Robux] Studio test hook ServerStorage.__MonetizationTest ready")
end

return MonetizationTest
