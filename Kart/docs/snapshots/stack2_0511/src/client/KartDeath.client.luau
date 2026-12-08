--!nonstrict
-- KartDeath (client, ui 05.11 + coder 05.11): death screen 1:1 with Kart Arena (docs/references/death,
-- docs/reports/ui_death.md, docs/reports/revenge_respawn.md).
-- The look lives in the place: StarterGui.KartDeath {Buttons{Revenge{Fill, Icon, Label}, Respawn{Fill, Label, Dim,
-- Countdown}}} — Daniil edits it by hand (Ctrl+S); rebuild: tools/ui_death_build.luau. This code changes ONLY:
-- Buttons.Visible, Revenge.Visible, Respawn.Dim.Visible, Respawn.Countdown.Visible/Text, Respawn.Active and
-- HoverScale.Scale (attribute HoverScale on the button). Look + motion: Shared.UiTheme (05.11 palette pass).
-- Flow: my kart Dead → show; REVENGE only if KilledBy (server attribute) names a kart; Countdown = RespawnAt − now
-- ("%.3f", as on the frames), RESPAWN dimmed; at 0 → bright RESPAWN, the player presses it → Remotes.RespawnRequest.
-- The server respawns by itself after ItemConfig.Health.AutoRespawn s.
-- REVENGE (Daniil 05.11) = Developer Product (ProductConfig.Revenge.ProductId, 9 R$) that kills my killer; the
-- server (Monetization) kills him and respawns me. Id 0: Studio → free test via Remotes.RevengeTest, live → hidden.
-- Respawn transition: RespawnFx (StarterGui.KartRespawnFx).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig"))
local RespawnFx = require(script.Parent:WaitForChild("RespawnFx"))
local UiTheme = require(ReplicatedStorage.Shared:WaitForChild("UiTheme")) -- shop palette + motion (05.11)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local RespawnRequest = remotes:WaitForChild("RespawnRequest") :: RemoteEvent
local REVENGE_ID = ProductConfig.Revenge.ProductId
local REVENGE_TEST = REVENGE_ID == 0 and RunService:IsStudio()
local REVENGE_ON = REVENGE_ID ~= 0 or REVENGE_TEST

-- PlayerGui copy of StarterGui.<name> (was Hud/Tpl, which is gone from the place since 05.11)
local function screen(name: string): ScreenGui
	local pg = player:WaitForChild("PlayerGui")
	local g = pg:FindFirstChild(name) or pg:WaitForChild(name, 6)
	if not g then
		local src = game:GetService("StarterGui"):WaitForChild(name, 4)
		assert(src, ("[Death] StarterGui.%s template is missing (rebuild: tools/ui_death_build.luau)"):format(name))
		g = src:Clone()
		g.Parent = pg
	end
	return g
end
local function find(root: Instance, name: string): any
	local n = root:FindFirstChild(name)
	assert(n, ("[Death] template part missing: %s.%s"):format(root:GetFullName(), name))
	return n
end

local gui = screen("KartDeath")
local row = find(gui, "Buttons")
local revenge = find(row, "Revenge")
local respawn = find(row, "Respawn")
local dim = find(respawn, "Dim")
local countdown = find(respawn, "Countdown")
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
		RespawnRequest:FireServer()
	end)
end

-- REVENGE: no countdown wait (it is a purchase); the server respawns me when the purchase is granted
local function pressRevenge()
	local kart = myKart()
	if sent or prompting or not kart or kart:GetAttribute("Dead") ~= true or not killerOf(kart) then
		return
	end
	if REVENGE_TEST then
		local test = remotes:FindFirstChild("RevengeTest")
		if not test then
			warn("[Death] Remotes.RevengeTest is missing (server Monetization not started?)")
			return
		end
		sent = true
		RespawnFx.Close(function()
			test:FireServer()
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

-- 05.11 shop feel (UiTheme): hover grows (attribute HoverScale on the button, default 1.05), press squeezes,
-- release bounces; shine sweeps while the buttons are up; the row pops in like the shop window
local function hover(btn: GuiButton)
	local s = btn:FindFirstChild("HoverScale")
	if not (s and s:IsA("UIScale")) then
		return
	end
	UiTheme.HoverPress(btn, btn, s, function(name, default)
		local v = btn:GetAttribute(name)
		return typeof(v) == "number" and v or default
	end)
end
hover(respawn)
hover(revenge)
local shines = {}
for _, b in { revenge, respawn } do
	local sh = b:FindFirstChild("Shine")
	local gr = sh and sh:FindFirstChildOfClass("UIGradient")
	if gr then
		table.insert(shines, gr)
	end
end
UiTheme.ShineLoop(shines, nil, function()
	return row.Visible
end)

RunService.Heartbeat:Connect(function()
	local kart = myKart()
	local dead = kart ~= nil and kart:GetAttribute("Dead") == true and workspace:GetAttribute("MatchPhase") ~= "Podium"

	if dead then
		if shownFor ~= kart or not row.Visible then
			shownFor, sent = kart, false
			revenge.Visible = REVENGE_ON and killerOf(kart) ~= nil
			row.Visible = true
			UiTheme.Appear(row)
		end
		-- 05.11 Daniil: REVENGE hides 3 s before the match ends (a purchase after the end would have no one to kill)
		local endsAt = workspace:GetAttribute("MatchEndsAt")
		local late = workspace:GetAttribute("MatchPhase") == "Play" and endsAt ~= nil
			and endsAt - workspace:GetServerTimeNow() < (revenge:GetAttribute("HideBeforeEnd") or 3)
		if late and revenge.Visible then
			revenge.Visible = false
		end
		local left = (kart:GetAttribute("RespawnAt") or 0) - workspace:GetServerTimeNow()
		local waiting = left > 0
		dim.Visible = waiting
		countdown.Visible = waiting
		respawn.Active = not waiting
		if waiting then
			countdown.Text = ("%.3f"):format(left)
		end
	elseif row.Visible then
		row.Visible = false
		shownFor = nil
		for _, b in { respawn, revenge } do
			local s = b:FindFirstChild("HoverScale")
			if s then
				s.Scale = 1
			end
		end
	end
end)
