--!nonstrict
-- KartDeath (client, ui, 05.11): death screen 1:1 with Kart Arena (docs/references/death, docs/reports/ui_death.md).
-- The look lives in the place: StarterGui.KartDeath {Buttons{Revenge{Fill, Icon, Label}, Respawn{Fill, Label, Dim,
-- Countdown}}} and ReplicatedStorage.UI.RevengeMark_Template — Daniil edits them by hand (Ctrl+S); rebuild:
-- tools/ui_death_build.luau. This code changes ONLY: Buttons.Visible, Revenge.Visible, Respawn.Dim.Visible,
-- Respawn.Countdown.Visible/Text, Respawn.Active and HoverScale.Scale (attribute HoverScale on the button).
-- Flow: my kart Dead → show; REVENGE only if KilledBy (server attribute) names a kart; Countdown = RespawnAt − now
-- ("%.3f", as on the frames), RESPAWN dimmed; at 0 → bright RESPAWN, the player presses it → Remotes.RespawnRequest.
-- The server respawns by itself after ItemConfig.Health.AutoRespawn s. REVENGE = the same respawn + a skull over
-- the killer for me only until he dies (our proposal, not on the frames). Camera on the killer: CameraDirector.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tpl = require(script.Parent:WaitForChild("Hud"):WaitForChild("Tpl"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local RespawnRequest = remotes:WaitForChild("RespawnRequest") :: RemoteEvent

local gui = Tpl.Screen("KartDeath")
local row = Tpl.Find(gui, "Buttons")
local revenge = Tpl.Find(row, "Revenge")
local respawn = Tpl.Find(row, "Respawn")
local dim = Tpl.Find(respawn, "Dim")
local countdown = Tpl.Find(respawn, "Countdown")
row.Visible = false

local shownFor: Model? = nil -- the kart whose death is on screen (one press per death)
local sent = false
local mark: BillboardGui? = nil
local markTarget: Model? = nil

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

local function clearMark()
	if mark then
		mark:Destroy()
	end
	mark, markTarget = nil, nil
end

local function setMark(target: Model?)
	clearMark()
	local c = target and target:FindFirstChild("Chassis")
	local tpl = ReplicatedStorage:FindFirstChild("UI") and ReplicatedStorage.UI:FindFirstChild("RevengeMark_Template")
	if not (c and tpl) then
		return
	end
	local m = tpl:Clone()
	m.Name = "RevengeMark"
	m.Adornee = c
	m.Enabled = true
	m.Parent = player:WaitForChild("PlayerGui")
	mark, markTarget = m, target
end

local function press(isRevenge: boolean)
	local kart = myKart()
	if sent or not kart or kart:GetAttribute("Dead") ~= true then
		return
	end
	if workspace:GetServerTimeNow() < (kart:GetAttribute("RespawnAt") or 0) then
		return -- countdown still running (RESPAWN is dimmed); REVENGE waits for it too
	end
	sent = true
	if isRevenge then
		setMark(killerOf(kart))
	end
	RespawnRequest:FireServer()
end

respawn.Activated:Connect(function()
	press(false)
end)
revenge.Activated:Connect(function()
	press(true)
end)

-- hover: the frames with the cursor on RESPAWN show it 296 → 304 px (×1.027)
local function hover(btn: GuiButton)
	local s = btn:FindFirstChild("HoverScale")
	if not s then
		return
	end
	btn.MouseEnter:Connect(function()
		s.Scale = btn:GetAttribute("HoverScale") or 1
	end)
	btn.MouseLeave:Connect(function()
		s.Scale = 1
	end)
end
hover(respawn)
hover(revenge)

RunService.Heartbeat:Connect(function()
	local kart = myKart()
	local dead = kart ~= nil and kart:GetAttribute("Dead") == true and workspace:GetAttribute("MatchPhase") ~= "Podium"

	if dead then
		if shownFor ~= kart or not row.Visible then
			shownFor, sent = kart, false
			revenge.Visible = killerOf(kart) ~= nil
			row.Visible = true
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

	-- revenge mark: until the killer dies / leaves / the match ends
	if mark and (not markTarget or not markTarget.Parent or markTarget:GetAttribute("Dead") == true
		or workspace:GetAttribute("MatchPhase") ~= "Play") then
		clearMark()
	end
end)
