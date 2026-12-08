--!strict
-- Robux: VIP (gamepass), пакеты гемов и кейс за Robux (dev products). id = 0 → заглушка, товар не продаётся.
-- ProcessReceipt идемпотентен: PurchaseId хранится в профиле (последние 50).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)
local ProductIds = require(ReplicatedStorage.shared.data.ProductIds)
local EconomyConfig = require(ReplicatedStorage.shared.data.EconomyConfig)
local ProfileManager = require(script.Parent.ProfileManager)

export type Deps = {
	profileManager: ProfileManager.ProfileManager,
	economy: any,
	shop: any,
	notify: (player: Player, kind: string, payload: string) -> (),
}

local MonetizationManager = {}
MonetizationManager.__index = MonetizationManager

local RECEIPT_HISTORY = 50

function MonetizationManager.new(deps: Deps)
	return setmetatable({ _deps = deps }, MonetizationManager) :: any
end

local function keyForProduct(productId: number): string?
	if productId <= 0 then
		return nil
	end
	for key, id in ProductIds :: any do
		if id == productId then
			return key
		end
	end
	return nil
end

-- Выдать товар по ключу. true = выдано.
function MonetizationManager:_grant(player: Player, key: string): boolean
	local gems = (EconomyConfig.GemPacks :: any)[key]
	if typeof(gems) == "number" then
		return self._deps.economy:addGems(player, gems, "robux")
	end
	if key == "CaseStarterRobux" then
		local r = self._deps.shop:grantCase(player, "Starter")
		if r.success and r.itemId then
			self._deps.notify(player, "CaseResult", r.itemId)
		end
		return r.success
	end
	return false
end

function MonetizationManager:_setVip(player: Player)
	local ok = self._deps.profileManager:mutate(player, function(d)
		d.vip = true
	end)
	if ok then
		self._deps.economy:sync(player)
	end
end

-- Проверка VIP при входе (вызывать после загрузки профиля).
function MonetizationManager:checkVip(player: Player)
	if ProductIds.VIP <= 0 then
		return
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, ProductIds.VIP)
	end)
	if ok and owns then
		self:_setVip(player)
	end
end

function MonetizationManager:start()
	local pm = self._deps.profileManager
	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local data = pm:get(player)
		if data == nil then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local purchaseId = tostring(receipt.PurchaseId)
		if table.find(data.receipts, purchaseId) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local key = keyForProduct(receipt.ProductId)
		if key == nil then
			Logger.warn("Monetization", `unknown product {receipt.ProductId}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if not self:_grant(player, key) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		pm:mutate(player, function(d)
			table.insert(d.receipts, purchaseId)
			while #d.receipts > RECEIPT_HISTORY do
				table.remove(d.receipts, 1)
			end
		end)
		Logger.info("Monetization", `granted {key} to {player.Name}`)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased and ProductIds.VIP > 0 and passId == ProductIds.VIP then
			self:_setVip(player)
		end
	end)
end

function MonetizationManager.promptDevProduct(player: Player, productKey: string)
	local id = (ProductIds :: any)[productKey]
	if typeof(id) ~= "number" or id <= 0 then
		Logger.warn("Monetization", `product {productKey} has no id yet (stub)`)
		return
	end
	MarketplaceService:PromptProductPurchase(player, id)
end

return MonetizationManager
