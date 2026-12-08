local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared.Util.Logger)
local Signal = require(Shared.Util.Signal)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local ProductService = {
	Name = "ProductService",

	-- fired once a purchase has actually been GRANTED, never on the prompt.
	-- listeners are decoupled deliberately: a notification that errors must not be
	-- able to fail a receipt and cost somebody their robux
	Purchased = Signal.new(),
}

local productHandlers: { [number]: (player: Player, profile: any) -> boolean? } = {}
local passHandlers: { [number]: (player: Player) -> () } = {}
local passOwnership: { [Player]: { [number]: boolean } } = {}

function ProductService:Init()
	self._log = Logger.new("Product")

	-- there can only be ONE ProcessReceipt in a game, so it is claimed here and
	-- every product routes through the registration table rather than each service
	-- reaching for the callback and silently replacing another's
	MarketplaceService.ProcessReceipt = function(receipt)
		return self:_receipt(receipt)
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
		if not bought then
			return
		end
		self:_recordPass(player, passId)
	end)

	Players.PlayerRemoving:Connect(function(player)
		passOwnership[player] = nil
	end)
end

function ProductService:Start()
	self._data = ServiceLoader:Get("DataService")

	-- passes are applied on load rather than on purchase alone, because a player who
	-- bought one yesterday owns it today and nothing would have told us
	self._data.ProfileLoaded:Connect(function(player)
		task.spawn(function()
			for passId in passHandlers do
				if self:OwnsPass(player, passId) then
					task.spawn(passHandlers[passId], player)
				end
			end
		end)
	end)
end

-- a zero id means the thing is not on sale yet, so registering it would put a
-- handler on product 0 and catch every unconfigured purchase in the game
local function sellable(id: number?): boolean
	return type(id) == "number" and id > 0
end

ProductService.Sellable = sellable

function ProductService:RegisterProduct(productId: number?, handler: (player: Player, profile: any) -> boolean?)
	if not sellable(productId) then
		return false
	end
	productHandlers[productId :: number] = handler
	return true
end

function ProductService:RegisterPass(passId: number?, handler: (player: Player) -> ())
	if not sellable(passId) then
		return false
	end
	passHandlers[passId :: number] = handler
	return true
end

-- SESSION ONLY, and it cannot be otherwise. gamepass ownership belongs to Roblox --
-- there is nothing on our side to make permanent -- so this writes the answer into the
-- same per-session cache the real check fills, and a rejoin asks Roblox again.
--
-- it exists so a pass can be TESTED without buying one. the admin panel is the only
-- caller; pass nil to forget the override and let the real answer back in.
function ProductService:SetPassOverride(player: Player, passId: number, owns: boolean?)
	if not sellable(passId) then
		return false
	end

	passOwnership[player] = passOwnership[player] or {}
	passOwnership[player][passId] = owns

	-- the handler is what actually turns the pass on, and it only ever ran at load
	if owns and passHandlers[passId] then
		task.spawn(passHandlers[passId], player)
	end

	return true
end

-- ownership, cached per player for the session.
--
-- UserOwnsGamePassAsync is a web call. it is asked once and remembered, then
-- corrected by PromptGamePassPurchaseFinished the moment they buy one.
function ProductService:OwnsPass(player: Player, passId: number): boolean
	if not sellable(passId) then
		return false
	end

	local cache = passOwnership[player]
	if cache and cache[passId] ~= nil then
		return cache[passId]
	end

	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	if not ok then
		-- NOT cached on failure. a web error is not evidence they do not own it, and
		-- caching the false would keep the pass switched off for the whole session
		self._log:Warn(`ownership check failed for pass {passId}, will retry`)
		return false
	end

	passOwnership[player] = passOwnership[player] or {}
	passOwnership[player][passId] = owns == true
	return owns == true
end

function ProductService:_recordPass(player: Player, passId: number)
	passOwnership[player] = passOwnership[player] or {}
	passOwnership[player][passId] = true

	local data = self._data and self._data:GetData(player)
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(passId, Enum.InfoType.GamePass)
	end)
	if ok and info and info.PriceInRobux and data then
		self._data:Set(player, { "Stats", "RobuxSpent" }, (data.Stats.RobuxSpent or 0) + info.PriceInRobux)
	end

	local handler = passHandlers[passId]
	if handler then
		task.spawn(handler, player)
	end
	self.Purchased:Fire(player, passId, Enum.InfoType.GamePass, if ok and info then info.PriceInRobux else 0)
end

-- every receipt, for every developer product.
--
-- the return value is a promise to Roblox, not a status: PurchaseGranted means "the
-- player has it, never send this again", and anything else means "ask me later".
-- so every path that has NOT granted must return NotProcessedYet, including the ones
-- that look like failures -- a player who left mid purchase gets it on their next
-- join instead of losing it.
function ProductService:_receipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local profile = self._data and self._data:GetProfile(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- the same receipt can arrive more than once. PurchaseId is recorded on the
	-- PROFILE rather than in memory, so a retry after a rejoin is still recognised
	-- and nobody is granted twice for one payment
	local purchased = profile.Data.Products.Purchased
	local key = tostring(receipt.PurchaseId)
	if purchased[key] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local handler = productHandlers[receipt.ProductId]
	if not handler then
		self._log:Warn(`no handler for product {receipt.ProductId}, holding the receipt`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local ok, granted = pcall(handler, player, profile)
	if not ok then
		self._log:Warn(`handler for product {receipt.ProductId} errored: {tostring(granted)}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if granted == false then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	purchased[key] = true

	local spent = receipt.CurrencySpent or 0
	if spent > 0 then
		self._data:Set(player, { "Stats", "RobuxSpent" }, (profile.Data.Stats.RobuxSpent or 0) + spent)
	end

	self.Purchased:Fire(player, receipt.ProductId, Enum.InfoType.Product, spent)
	self._log:Info(`{player.Name} bought product {receipt.ProductId} for {spent} robux`)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

return ProductService
