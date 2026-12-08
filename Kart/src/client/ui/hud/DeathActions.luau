--!nonstrict
-- DeathActions (ui-hud 07.11): what the death screen's buttons do in the game — the logic of the old
-- KartDeath.client.luau (coder 05.11), unchanged:
--   respawn(): only after RespawnAt; the RespawnFx curtain closes first, then Zap RespawnRequest (the camera jump back
--     to my kart happens under it). The server also respawns by itself after ItemConfig.Health.AutoRespawn s.
--   revenge(): Developer Product ProductConfig.Revenge.ProductId (the server kills my killer and respawns me);
--     id 0 → Studio: free test through Zap RevengeTest, live: REVENGE hidden (revengeOn = false).
-- One press per death (reset() when a new death starts). Not used by stories (they only print).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Client = script.Parent.Parent.Parent
local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig"))
local RespawnFx = require(Client:WaitForChild("RespawnFx"))
local Net = require(Client:WaitForChild("net"):WaitForChild("NetClient"))

local player = Players.LocalPlayer
local REVENGE_ID = ProductConfig.Revenge.ProductId
local REVENGE_TEST = REVENGE_ID == 0 and RunService:IsStudio()

local DeathActions = {}
DeathActions.revengeOn = REVENGE_ID ~= 0 or REVENGE_TEST

local sent = false
local prompting = false

local function myKart(): Model?
	local f = workspace:FindFirstChild("Karts")
	return f and f:FindFirstChild(tostring(player.UserId))
end

local function killerOf(kart: Model): Model?
	local name = kart:GetAttribute("KilledBy")
	local f = workspace:FindFirstChild("Karts")
	local k = type(name) == "string" and name ~= "" and f and f:FindFirstChild(name)
	return k and k ~= kart and k or nil
end

function DeathActions.reset()
	sent = false
end

function DeathActions.respawn()
	local kart = myKart()
	if sent or not kart or kart:GetAttribute("Dead") ~= true then
		return
	end
	if workspace:GetServerTimeNow() < (kart:GetAttribute("RespawnAt") or 0) then
		return -- countdown still running (RESPAWN is dimmed)
	end
	sent = true
	RespawnFx.Close(function()
		Net.RespawnRequest.Fire()
	end)
end

function DeathActions.revenge()
	local kart = myKart()
	if sent or prompting or not kart or kart:GetAttribute("Dead") ~= true or not killerOf(kart) then
		return
	end
	if REVENGE_TEST then
		sent = true
		RespawnFx.Close(function()
			Net.RevengeTest.Fire()
		end)
	elseif REVENGE_ID ~= 0 then
		prompting = true
		MarketplaceService:PromptProductPurchase(player, REVENGE_ID)
	end
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, productId: number, bought: boolean)
	if userId ~= player.UserId or productId ~= REVENGE_ID then
		return
	end
	prompting = false
	local kart = myKart()
	if bought and kart and kart:GetAttribute("Dead") == true then
		sent = true
		RespawnFx.Close() -- the server grant (ProcessReceipt) respawns me in a moment
	end
end)

return DeathActions
