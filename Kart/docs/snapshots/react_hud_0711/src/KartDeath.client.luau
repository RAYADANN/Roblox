--!nonstrict
-- KartDeath (client, ui 05.11 + coder 05.11): death screen 1:1 with Kart Arena (docs/references/death,
-- docs/reports/ui_death.md, docs/reports/revenge_respawn.md).
-- The look lives in the place: StarterGui.KartDeath {Buttons{Revenge{Fill, Icon, Label}, Respawn{Fill, Label, Dim,
-- Countdown}}} — Daniil edits it by hand (Ctrl+S); rebuild: tools/ui_death_build.luau. This code changes ONLY:
-- Buttons.Visible, Revenge.Visible, Respawn.Dim.Visible, Respawn.Countdown.Visible/Text, Respawn.Active and
-- HoverScale.Scale (attribute HoverScale on the button).
-- Flow: my kart Dead → show; REVENGE only if KilledBy (server attribute) names a kart; Countdown = RespawnAt − now
-- ("%.3f", as on the frames), RESPAWN dimmed; at 0 → bright RESPAWN, the player presses it → Zap RespawnRequest.
-- The server respawns by itself after ItemConfig.Health.AutoRespawn s.
-- REVENGE (Daniil 05.11) = Developer Product (ProductConfig.Revenge.ProductId, 9 R$) that kills my killer; the
-- server (Monetization) kills him and respawns me. Id 0: Studio → free test via Zap RevengeTest, live → hidden.
-- Respawn transition: RespawnFx (StarterGui.KartRespawnFx).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig"))
local RespawnFx = require(script.Parent:WaitForChild("RespawnFx"))
local View = require(script.Parent:WaitForChild("KartDeathView")) -- 05.11: shared with the Hoarcekat story

local player = Players.LocalPlayer
-- network: Zap (net.zap → src/client/net/NetClient.luau)
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local REVENGE_ID = ProductConfig.Revenge.ProductId
local REVENGE_TEST = REVENGE_ID == 0 and RunService:IsStudio()
local REVENGE_ON = REVENGE_ID ~= 0 or REVENGE_TEST

-- PlayerGui copy of StarterGui.KartDeath. coder 06.11, bug «two KartDeath in PlayerGui»: the old local screen() cloned
-- its own copy when the engine copy was late (>6 s before the first character spawn, slow Studio start) and the
-- engine copy arrived afterwards — two screens, the second never hidden. Hud/Tpl.Screen keeps one copy and destroys
-- any later one (same helper as KartLobby / KartShop / KartInventory).
local Tpl = require(script.Parent:WaitForChild("Hud"):WaitForChild("Tpl"))
local gui = Tpl.Screen("KartDeath")
local v = View.Bind(gui)
-- ui-fix 06.11 (Daniil): dots on the buttons as big as in the shop
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme")).FitDots(gui)
local row, revenge, respawn = v.row, v.revenge, v.respawn
row.Visible = false

local shownFor: Model? = nil -- the kart whose death is on screen (one press per death)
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

local function pressRespawn()
	local kart = myKart()
	if sent or not kart or kart:GetAttribute("Dead") ~= true then
		return
	end
	if workspace:GetServerTimeNow() < (kart:GetAttribute("RespawnAt") or 0) then
		return -- countdown still running (RESPAWN is dimmed)
	end
	sent = true
	-- the curtain closes first, then the request: the camera jump back to my kart happens under it
	RespawnFx.Close(function()
		Net.RespawnRequest.Fire()
	end)
end

-- REVENGE: no countdown wait (it is a purchase); the server respawns me when the purchase is granted
local function pressRevenge()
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

respawn.Activated:Connect(pressRespawn)
revenge.Activated:Connect(pressRevenge)

View.Hover(respawn)
View.Hover(revenge)

RunService.Heartbeat:Connect(function()
	local kart = myKart()
	local dead = kart ~= nil and kart:GetAttribute("Dead") == true and workspace:GetAttribute("MatchPhase") ~= "Podium"

	if dead then
		if shownFor ~= kart or not row.Visible then
			shownFor, sent = kart, false
			revenge.Visible = REVENGE_ON and killerOf(kart) ~= nil
			row.Visible = true
		end
		-- 05.11 Daniil: REVENGE hides 3 s before the match ends (a purchase after the end would have no one to kill)
		local endsAt = workspace:GetAttribute("MatchEndsAt")
		local late = workspace:GetAttribute("MatchPhase") == "Play" and endsAt ~= nil
			and endsAt - workspace:GetServerTimeNow() < (revenge:GetAttribute("HideBeforeEnd") or 3)
		if late and revenge.Visible then
			revenge.Visible = false
		end
		View.SetCountdown(v, (kart:GetAttribute("RespawnAt") or 0) - workspace:GetServerTimeNow())
	elseif row.Visible then
		row.Visible = false
		shownFor = nil
		View.ResetHover(v)
	end
end)
