--!nonstrict
-- Monetization (server, coder 05.11): THE single MarketplaceService.ProcessReceipt of the project. Add new
-- products to `handlers` (productId → function(player, receipt) -> boolean). Idempotent: every granted
-- PurchaseId is written to DataStore ProductConfig.PurchaseStore inside UpdateAsync (the Roblox sample pattern),
-- so a retried receipt is never granted twice. If the DataStore fails → NotProcessedYet (Roblox retries later).
--
-- REVENGE (9 R$): kills the buyer's last killer. Server memory: lastKiller[victim] = { Kart, T } on every KO.
--   killer alive and in the match → Health.Damage(killer, buyer, 9999, "Revenge", { Force, Feed }) right now
--     (credit + coins to the buyer, feed "X took REVENGE on Y"); invulnerability / shield are ignored;
--   killer dead / left → one-shot mark pending[killer.Name]: he dies PendingDelay s after his next respawn
--     (also after a rejoin, same kart name = UserId); the marks are cleared when a new match starts.
--   Either way the buyer respawns at once (like RESPAWN) and the receipt is PurchaseGranted.
-- Studio test while ProductId == 0: Remotes.RevengeTest (C→S) runs the same grant without a purchase.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig"))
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

local purchaseStore = nil
local function store()
	if not purchaseStore then
		purchaseStore = DataStoreService:GetDataStore(ProductConfig.PurchaseStore)
	end
	return purchaseStore
end

local function processReceipt(receipt)
	local handler = handlers[receipt.ProductId]
	if not handler then
		warn("[Shop] no handler for product", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, recorded = pcall(function()
		return store():UpdateAsync(tostring(receipt.PurchaseId), function(done)
			if done then
				return true -- already granted earlier: keep the record
			end
			local player = Players:GetPlayerByUserId(receipt.PlayerId)
			if not player then
				return nil -- player left: abort the write, Roblox retries on his next join
			end
			-- the transform must not yield: the grant runs in its own thread (game code may yield in Fx etc.)
			task.spawn(function()
				local okGrant, err = pcall(handler, player, receipt)
				if not okGrant then
					warn("[Shop] grant error (receipt recorded):", err)
				end
			end)
			return true
		end)
	end)
	if not ok then
		warn("[Shop] ProcessReceipt failed:", recorded)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not recorded then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Monetization.Start(roundService)
	Round, Health = roundService, roundService.Health

	if R.ProductId ~= 0 then
		handlers[R.ProductId] = grantRevenge
	end
	MarketplaceService.ProcessReceipt = processReceipt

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

	if RunService:IsStudio() and R.ProductId == 0 then
		local remotes = ReplicatedStorage:WaitForChild("Remotes")
		local test = remotes:FindFirstChild("RevengeTest") or Instance.new("RemoteEvent")
		test.Name = "RevengeTest" -- C→S (): Studio-only free REVENGE while the product id is 0
		test.Parent = remotes
		test.OnServerEvent:Connect(function(player: Player)
			local kart = kartOfPlayer(player)
			if kart and kart:GetAttribute("Dead") == true then
				print("[Shop] Studio test REVENGE (no purchase) for", player.Name)
				grantRevenge(player)
			end
		end)
	end
end

return Monetization
