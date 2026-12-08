--!nonstrict
-- KartLobby (client, ui, 05.11): lobby HUD 1:1 with Kart Arena (docs/references/lobby/ka_lobby_hud.png,
-- docs/reports/ui_lobby_hud.md). The look lives in the place: StarterGui.KartLobby {Root{Timer, Players{Slot_Template},
-- Feed{Row_Template}, Menu{Inventory, Shop, Settings, Rewards}, Offers{Offer1..3}, Coins, Level, Play}} — Daniil
-- edits it by hand (Ctrl+S); rebuild: tools/lobby_hud_build.luau. This code changes ONLY data: Enabled, Text,
-- Visible, slot/row clones (LayoutOrder, place colours from Players attributes), Level Fill X size, arrow bob offset.
-- Shown when: workspace MatchPhase == "Lobby" (no such phase yet), LocalPlayer attribute InLobby == true, or
-- workspace attribute LobbyPreview == true (Studio preview). While shown, PlayerGui.KartHUD (combat HUD) is disabled.
-- Look: shop-video palette from Shared.UiTheme (05.11, tools/lobby_hud_build.luau palette pass).
-- Buttons: no windows yet — they print to Output. PLAY fires Remotes.JoinMatch if it ever exists, else prints.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudFolder = script.Parent:WaitForChild("Hud")
local Tpl = require(HudFolder:WaitForChild("Tpl"))
local Icons = require(HudFolder:WaitForChild("Icons"))
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme")) -- shop palette + motion (05.11)

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local gui = Tpl.Screen("KartLobby")
local root = Tpl.Find(gui, "Root")
local timerLbl = Tpl.Find(root, "Timer.Label")
local row = Tpl.Find(root, "Players")
local slotTpl = Tpl.Find(row, "Slot_Template")
local feed = Tpl.Find(root, "Feed")
local rowTpl = Tpl.Find(feed, "Row_Template")
local menu = Tpl.Find(root, "Menu")
local offers = Tpl.Find(root, "Offers")
local coinsLbl = Tpl.Find(root, "Coins.Amount")
local level = Tpl.Find(root, "Level")
local levelFill = level:FindFirstChild("Fill", true)
local play = Tpl.Find(root, "Play")
local playBtn = Tpl.Find(play, "Button")
local arrow = play:FindFirstChild("Arrow") or play:FindFirstChild("NEED_ICON_PlayArrow")
slotTpl.Visible, rowTpl.Visible = false, false
gui.Enabled = false

local MATCH_TIME = 300

-- show / hide ------------------------------------------------------------------------------------------------
local function wantShown(): boolean
	return workspace:GetAttribute("MatchPhase") == "Lobby"
		or player:GetAttribute("InLobby") == true
		or workspace:GetAttribute("LobbyPreview") == true
end

-- 05.11 (Daniil): timer, player portraits and kill feed must look the SAME in the lobby and in the match.
-- So the lobby no longer has its own copies: the combat HUD (CombatHud) stays on and shows its Top board + Feed
-- (it hides its own HP / coins / card while in the lobby, see Hud/init.luau). The lobby's Timer / Players / Feed
-- instances stay in the place but are hidden.
for _, n in { "Timer", "Players", "Feed" } do
	local f = root:FindFirstChild(n)
	if f and f:IsA("GuiObject") then
		f.Visible = false
	end
end

local shown = false
local function apply()
	local s = wantShown()
	if s ~= shown then
		shown = s
		gui.Enabled = s
	end
end

-- data ---------------------------------------------------------------------------------------------------------
local function karts(): { Model }
	local f = workspace:FindFirstChild("Karts")
	local list = {}
	if f then
		for _, k in f:GetChildren() do
			if k:IsA("Model") then
				table.insert(list, k)
			end
		end
	end
	table.sort(list, function(a, b)
		local ra, rb = a:GetAttribute("Rank"), b:GetAttribute("Rank")
		if ra and rb and ra ~= rb then
			return ra < rb
		end
		local ka, kb = a:GetAttribute("Kills") or 0, b:GetAttribute("Kills") or 0
		if ka ~= kb then
			return ka > kb
		end
		return a.Name < b.Name
	end)
	return list
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local slots = {} -- [kartName] = slot clone
local function updatePlayers()
	local alive = {}
	local me = tostring(player.UserId)
	for i, k in karts() do
		if i > 8 then
			break
		end
		alive[k.Name] = true
		local s = slots[k.Name]
		if not s then
			s = Tpl.Clone(slotTpl, row, "Slot_" .. k.Name)
			slots[k.Name] = s
		end
		s.LayoutOrder = i
		Icons.SetAvatar(s.Ring.Avatar, k)
		local col = row:GetAttribute("Place" .. i .. "Color")
		s.Place.Text = "#" .. i
		s.Place.TextColor3 = col or slotTpl.Place.TextColor3
		s.Ring.BackgroundColor3 = col or slotTpl.Ring.BackgroundColor3
		if k.Name == me and not col then
			s.Ring.BackgroundColor3 = Tpl.Attr(row, "MeStrokeColor", slotTpl.Ring.BackgroundColor3)
		end
		s.Kills.Text = tostring(k:GetAttribute("Kills") or 0)
	end
	for name, s in slots do
		if not alive[name] then
			s:Destroy()
			slots[name] = nil
		end
	end
end

local lastSec = -1
local function updateTimer(now: number)
	local phase = workspace:GetAttribute("MatchPhase")
	local endsAt = workspace:GetAttribute("MatchEndsAt")
	local left = MATCH_TIME
	if phase == "Play" and endsAt then
		left = endsAt - now
	elseif phase == "Podium" then
		left = 0
	end
	local sec = math.max(0, math.ceil(left))
	if sec ~= lastSec then
		lastSec = sec
		timerLbl.Text = ("%02d:%02d"):format(sec // 60, sec % 60)
	end
end

local function updateWallet()
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("Coins")
	if c and (c:IsA("IntValue") or c:IsA("NumberValue")) then
		coinsLbl.Text = comma(c.Value)
	end
	-- account level: player attributes Level / XP / XPNeed (none on the server yet → the template text stays)
	local lv, xp, need = player:GetAttribute("Level"), player:GetAttribute("XP"), player:GetAttribute("XPNeed")
	if lv then
		level.Number.Text = tostring(lv)
	end
	if xp and need and need > 0 then
		level.Text.Text = ("%d / %d"):format(xp, need)
		if levelFill then
			local sz = Tpl.Base(levelFill, "Size")
			levelFill.Size = UDim2.new(math.clamp(xp / need, 0, 1), 0, sz.Y.Scale, sz.Y.Offset)
		end
	end
end

-- kill feed (Remotes.Feed: text, { Killer, Victim, Card }) ------------------------------------------------------
local function nameOf(kartName: string?): string
	local f = workspace:FindFirstChild("Karts")
	local k = kartName and f and f:FindFirstChild(kartName)
	return tostring(k and (k:GetAttribute("DisplayName") or k.Name) or kartName or "?")
end

local function pushFeed(_text, data)
	if not shown or type(data) ~= "table" then
		return
	end
	local killer, victim = data.Killer or data.Attacker, data.Victim
	if not victim then
		return
	end
	local r = Tpl.Clone(rowTpl, feed)
	r.LayoutOrder = -math.floor(os.clock() * 1000)
	r.Killer.Text = nameOf(killer)
	r.Killer.Visible = killer ~= nil
	r.Victim.Text = nameOf(victim)
	pcall(Icons.SetCard, r.Icon, data.Card or data.Item)
	local list = {}
	for _, c in feed:GetChildren() do
		if c:IsA("GuiObject") and c ~= rowTpl then
			table.insert(list, c)
		end
	end
	table.sort(list, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = Tpl.Attr(feed, "MaxRows", 5) + 1, #list do
		list[i]:Destroy()
	end
	task.delay(Tpl.Attr(feed, "Life", 6), function()
		if r.Parent then
			r:Destroy()
		end
	end)
end
-- remotes.Feed → shown by the combat HUD now (05.11); pushFeed kept for reference
local _ = pushFeed

-- buttons (no windows yet) ---------------------------------------------------------------------------------------
for _, item in menu:GetChildren() do
	local tile = item:FindFirstChild("Tile")
	if tile and tile:IsA("GuiButton") then
		tile.Activated:Connect(function()
			local shop = item.Name == "Shop" and pg:FindFirstChild("KartShop") -- ui 05.11: shop window (KartShop.client)
			if shop and shop:FindFirstChild("Open") then
				shop.Open:Fire()
			else
				print(("[Lobby] %s pressed — window not made yet"):format(item.Name))
			end
		end)
	end
end
for _, o in offers:GetChildren() do
	if o:IsA("GuiObject") then
		o.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				print(("[Lobby] %s pressed — shop window not made yet"):format(o.Name))
			end
		end)
	end
end
playBtn.Activated:Connect(function()
	local join = remotes:FindFirstChild("JoinMatch")
	if join and join:IsA("RemoteEvent") then
		join:FireServer()
		print("[Lobby] PLAY → Remotes.JoinMatch")
	else
		print("[Lobby] PLAY pressed — no join-match remote yet (Remotes.JoinMatch)")
	end
end)

-- shop feel (ui 05.11, UiTheme): hover / press on tiles, offers and PLAY; shine sweeps; the lobby pops in like the
-- shop window every time it is shown (also when the shop closes and gives the screen back)
for _, item in menu:GetChildren() do
	local tile = item:FindFirstChild("Tile")
	if tile and tile:IsA("GuiButton") then
		UiTheme.HoverPress(tile, item)
	end
end
for _, o in offers:GetChildren() do
	if o:IsA("GuiObject") then
		UiTheme.HoverPress(o :: any, o)
	end
end
UiTheme.HoverPress(playBtn, play)
local shineGrads = {}
for _, d in root:GetDescendants() do
	if d.Name == "Shine" and d:FindFirstChildOfClass("UIGradient") then
		table.insert(shineGrads, d:FindFirstChildOfClass("UIGradient"))
	end
end
UiTheme.ShineLoop(shineGrads, nil, function()
	return gui.Enabled
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled then
		UiTheme.Appear(root)
	end
end)

-- loop ------------------------------------------------------------------------------------------------------------
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	apply()
	if not shown then
		return
	end
	-- arrow bob over PLAY (template position + offset; Daniil's Position stays the base)
	if arrow then
		local base = Tpl.Base(arrow, "Position")
		local bob = math.abs(math.sin(os.clock() * 4)) * -0.06
		arrow.Position = UDim2.new(base.X.Scale, base.X.Offset, base.Y.Scale + bob, base.Y.Offset)
	end
	acc += dt
	if acc < 0.1 then
		return
	end
	acc = 0
	updateWallet()
end)
