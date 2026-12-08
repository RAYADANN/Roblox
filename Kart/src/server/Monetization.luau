--!nonstrict
-- Monetization (server, coder 05.11): THE single MarketplaceService.ProcessReceipt of the project. Add new
-- products to `handlers` (productId → function(player, receipt) -> boolean; may yield). Idempotent (stack stage 1,
-- 05.11): every granted PurchaseId goes into the player's profile Data.PurchaseHistory (PlayerData / ProfileStore),
-- and PurchaseGranted is returned only after that id is confirmed saved (profile.LastSavedData), so a retried
-- receipt is never granted twice. Profile not loaded / session lost → NotProcessedYet (Roblox retries later).
-- The old DataStore PurchaseHistory_v1 is no longer used (no product was live, nothing to migrate).
--
-- REVENGE (9 R$): kills the buyer's last killer. Server memory: lastKiller[victim] = { Kart, T } on every KO.
--   killer alive and in the match → Health.Damage(killer, buyer, 9999, "Revenge", { Force, Feed }) right now
--     (credit + coins to the buyer, feed "X took REVENGE on Y"); invulnerability / shield are ignored;
--   killer dead / left → one-shot mark pending[killer.Name]: he dies PendingDelay s after his next respawn
--     (also after a rejoin, same kart name = UserId); the marks are cleared when a new match starts.
--   Either way the buyer respawns at once (like RESPAWN) and the receipt is PurchaseGranted.
-- Studio test while ProductId == 0: Zap event RevengeTest (C→S) runs the same grant without a purchase.
--
-- Shop (coder-shop 07.11): Robux case ShopCases[i] → ShopService.GrantRobuxCase(Count) (CaseResult to the client),
-- bucks packs ShopBucks[i] → ShopService.GrantBucksPack(Bucks), VIP Game Pass → PromptGamePassPurchaseFinished +
-- UserOwnsGamePassAsync on join (ShopService.CheckVip) → ShopService.GrantVip. Products with id 0 are not registered;
-- in Studio Zap ShopTest(key) runs the same grant without a purchase ("Cases.1..3" / "Coins.1..3" / "VIP.1" +
-- service keys "Daily.Reset", "Bucks.Add", "Playtime.Skip").
-- Playtime Skip All (Rewards window): ProductConfig.PlaytimeSkip → ShopService.SkipPlaytime. Id 0 is Studio-only
-- via ShopTest "Playtime.Skip"; a real id is granted from ProcessReceipt.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local ShopService = require(script.Parent:WaitForChild("ShopService"))
local R = ProductConfig.Revenge

local Monetization = {}
local Round = nil -- RoundService
local Health = nil

local lastKiller: { [Model]: { Kart: Model, T: number } } = {}
local pending: { [string]: { Model } } = {} -- killer kart name → buyer karts (one kill each)

local function kartOfPlayer(player: Player): Model?
	local f = workspace:FindFirstChild("Karts")
	return f and f:FindFirstChild(tostring(player.UserId)) or nil
end

local function inMatch(kart: Model?): boolean
	return kart ~= nil and kart.Parent ~= nil and Round.Participants[kart] ~= nil
end

local function revengeKill(killer: Model, buyer: Model?): boolean
	local credit = inMatch(buyer) and buyer or nil
	local text = R.FeedText:format(credit and Health.NameOf(credit) or "?", Health.NameOf(killer))
	local _, out = Health.Damage(killer, credit, R.Damage, "Revenge", { Force = true, IgnoreShield = true, Feed = text })
	print(("[Shop] revenge %s → %s: %s"):format(credit and credit.Name or "?", killer.Name, out and "killed" or "missed"))
	return out
end

-- REVENGE grant. Returns true when handled (the purchase is consumed even if the kill has to wait).
local function grantRevenge(player: Player): boolean
	local buyer = kartOfPlayer(player)
	local rec = buyer and lastKiller[buyer]
	local killer = rec and rec.Kart
	if not killer and buyer then -- fallback: the server credit attribute
		local name = buyer:GetAttribute("KilledBy")
		local f = workspace:FindFirstChild("Karts")
		killer = type(name) == "string" and name ~= "" and f and f:FindFirstChild(name) or nil
	end
	-- the buyer comes back first (as with RESPAWN), so the kill credit lands on a living kart
	if buyer and inMatch(buyer) and buyer:GetAttribute("Dead") == true then
		Health.Respawn(buyer)
	end
	if not killer then
		warn("[Shop] revenge: no killer known for", player.Name)
		return true
	end
	if Round.IsLive() and inMatch(killer) and Health.IsAlive(killer) and revengeKill(killer, buyer) then
		return true
	end
	local list = pending[killer.Name] or {}
	table.insert(list, buyer)
	pending[killer.Name] = list
	print(("[Shop] revenge pending on %s (dead / away) for %s"):format(killer.Name, player.Name))
	return true
end

local handlers: { [number]: (Player, any) -> boolean } = {}

-- ProfileStore "caching PurchaseId" pattern (docs/devproducts): grant once, store the PurchaseId in
-- Data.PurchaseHistory, return PurchaseGranted only when that id is in profile.LastSavedData (really saved).
local function isSaved(profile, id: string): boolean
	local saved = profile.LastSavedData and profile.LastSavedData.PurchaseHistory
	return saved ~= nil and table.find(saved, id) ~= nil
end

local function processReceipt(receipt)
	local handler = handlers[receipt.ProductId]
	if not handler then
		warn("[Shop] no handler for product", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox retries on his next join
	end
	local profile = PlayerData.WaitForProfile(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local id = tostring(receipt.PurchaseId)
	local history = profile.Data.PurchaseHistory
	if not table.find(history, id) then
		local ok, granted = pcall(handler, player, receipt)
		if not ok or granted == false then
			warn("[Shop] grant failed:", player.Name, receipt.ProductId, ok and "handler returned false" or granted)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		while #history >= PlayerData.PurchaseCacheSize do
			table.remove(history, 1)
		end
		table.insert(history, id)
	end
	while profile:IsActive() and not isSaved(profile, id) do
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

function Monetization.Start(roundService)
	Round, Health = roundService, roundService.Health

	if R.ProductId ~= 0 then
		handlers[R.ProductId] = grantRevenge
	end
	-- shop products (id 0 = not created yet → not registered)
	for _, c in ProductConfig.ShopCases do
		if c.ProductId ~= 0 then
			handlers[c.ProductId] = function(player)
				return ShopService.GrantRobuxCase(player, c.Count)
			end
		end
	end
	for _, b in ProductConfig.ShopBucks do
		if b.ProductId ~= 0 then
			handlers[b.ProductId] = function(player)
				return ShopService.GrantBucksPack(player, b.Bucks)
			end
		end
	end
	local skip = ProductConfig.PlaytimeSkip
	if skip and skip.ProductId ~= 0 then
		handlers[skip.ProductId] = function(player)
			return ShopService.SkipPlaytime(player)
		end
	end
	MarketplaceService.ProcessReceipt = processReceipt
	ShopService.Start()

	local vip = ProductConfig.VIP
	if vip.GamePassId ~= 0 then
		MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
			if purchased and passId == vip.GamePassId then
				PlayerData.WaitForProfile(player)
				print("[Shop] VIP Game Pass bought by", player.Name)
				ShopService.GrantVip(player)
			end
		end)
	end

	Round.OnKO.Event:Connect(function(victim: Model, killer: Model?)
		if killer and killer ~= victim then
			lastKiller[victim] = { Kart = killer, T = os.clock() }
		end
	end)
	Round.OnPhase.Event:Connect(function(phase: string)
		if phase == "Intro" then -- new match: marks live until the match ends
			table.clear(lastKiller)
			table.clear(pending)
		end
	end)
	Health.OnRespawn = function(kart: Model)
		local list = pending[kart.Name]
		if not list or #list == 0 then
			return
		end
		local buyer = table.remove(list, 1)
		if #list == 0 then
			pending[kart.Name] = nil
		end
		task.delay(R.PendingDelay, function()
			if Round.IsLive() and inMatch(kart) and Health.IsAlive(kart) then
				revengeKill(kart, buyer)
			end
		end)
	end

	if RunService:IsStudio() then
		-- Zap event ShopTest (C→S, key): Studio-only free grant of a shop product whose id is still 0
		local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetServer"))
		Net.ShopTest.On(function(player: Player, key: string)
			local id, n = string.match(key, "^(%a+)%.(%w+)$")
			local i = tonumber(n)
			local case = id == "Cases" and i and ProductConfig.ShopCases[i]
			local pack = id == "Coins" and i and ProductConfig.ShopBucks[i]
			print("[Shop] Studio ShopTest", key, "for", player.Name)
			if case and case.ProductId == 0 then
				ShopService.GrantRobuxCase(player, case.Count)
			elseif pack and pack.ProductId == 0 then
				ShopService.GrantBucksPack(player, pack.Bucks)
			elseif key == "VIP.1" and ProductConfig.VIP.GamePassId == 0 then
				ShopService.GrantVip(player)
			elseif key == "Daily.Reset" then
				ShopService.DevResetDaily(player)
			elseif key == "Bucks.Add" then
				PlayerData.AddBucks(player, 10000)
			elseif key == "Playtime.Skip" and ProductConfig.PlaytimeSkip.ProductId == 0 then
				ShopService.SkipPlaytime(player)
			else
				warn("[Shop] ShopTest: unknown key or the product id is set (use the real purchase):", key)
			end
		end)
	end
	if RunService:IsStudio() and R.ProductId == 0 then
		-- Zap event RevengeTest (C→S, no data): Studio-only free REVENGE while the product id is 0
		local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetServer"))
		Net.RevengeTest.On(function(player: Player)
			local kart = kartOfPlayer(player)
			if kart and kart:GetAttribute("Dead") == true then
				print("[Shop] Studio test REVENGE (no purchase) for", player.Name)
				grantRevenge(player)
			end
		end)
	end
end

return Monetization
