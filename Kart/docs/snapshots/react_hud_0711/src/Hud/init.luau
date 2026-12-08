--!nonstrict
-- Hud v2 (client, ui): combat HUD by GDD v2 §7 — timer + ranking #1–#8 + boss plate (Board), kill feed (Feed),
-- HP + coins on board (Vitals), round card button (CardSlot), end-of-match podium (Podium), centre words.
-- Display only: reads kart/workspace attributes (contracts.md «v2 (03.11)»), never decides gameplay.
-- Public API (ItemClient v2 of coder-combat): Start, Roll(card), Feed(text, data), Flash, HitConfirm(name, out,
-- amount, shield), Hurt(shield), KnockedOut(byName, card), Countdown, Spectate, Podium(top, time); v1 Winner kept.
-- Style (05.11, Daniil): 1:1 AnimeTycoon UI — tokens in Theme.AT, builders Ui.Label/Chip/Stud/Window (see Theme/Ui).
-- Layout = AnimeTycoon ViewportLayout: one root Frame in design px (1280×720 base) under a UIScale, scale =
-- clamp(min(w/1280, h/720) × tier mult); the tier (phone/tablet/desktop) only moves blocks. The centre of the
-- screen stays free; on narrow screens the feed moves under the ranking row. No centre «KILL! +25» (Daniil: no). Dev: workspace attribute HudPreview =
-- "phone" | "tablet" (Studio) renders the HUD in a phone/tablet-sized box with touch layout.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Theme)
local Ui = require(script.Ui)
local Board = require(script.Board)
local FeedView = require(script.Feed)
local Vitals = require(script.Vitals)
local CardSlot = require(script.CardSlot)
local Podium = require(script.Podium)
local World = require(script.World) -- workspace (game) or MockData (Hoarcekat story, Hud.Mount)

local Hud = {}
local player = Players.LocalPlayer
local KartInput = nil
local gui, root, rootScale, play, previewFrame
local center, countLbl, deathBox, deathTitle, deathTimer, specLbl, vignette, hitLbl
local touchMode = false
local tier = "desktop"
local AT = Theme.AT
local lastKiller: string? = nil -- kart name
local lastKillerName: string? = nil -- display name (KnockedOut)
local podiumOrder = nil

local PREVIEW = { phone = Vector2.new(844, 390), tablet = Vector2.new(1024, 768) }
local ROW_W = 568 -- Board row width (design px)

local function karts(): { Instance }
	return World.Karts()
end

local function myKart(): Model?
	return World.MyKart() :: Model?
end

local function displayName(kartName: string?): string
	local k = World.Kart(kartName)
	return tostring(k and (k:GetAttribute("DisplayName") or k.Name) or kartName or "?")
end

local function ranked(list)
	table.sort(list, function(a, b)
		local ka, kb = a:GetAttribute("Kills") or 0, b:GetAttribute("Kills") or 0
		if ka ~= kb then
			return ka > kb
		end
		local ca, cb = a:GetAttribute("MatchCoins") or 0, b:GetAttribute("MatchCoins") or 0
		if ca ~= cb then
			return ca > cb
		end
		return a.Name < b.Name
	end)
	return list
end

local function deck(): { string }
	local src = World.PlayerAttr("Deck") or (myKart() and myKart():GetAttribute("Deck"))
	if type(src) == "string" and src ~= "" then
		local d = string.split(src, ",")
		if #d > 0 then
			return d
		end
	end
	return Theme.CardOrder
end

-- Layout ------------------------------------------------------------------------------------------------------

local function layout()
	local preview = RunService:IsStudio() and PREVIEW[workspace:GetAttribute("HudPreview") or ""]
	local full = gui.AbsoluteSize
	local size = preview or full
	touchMode = preview ~= nil or UserInputService.TouchEnabled
		or (KartInput and KartInput.TouchGui ~= nil and KartInput.TouchGui.Enabled) or false
	local scale
	scale, tier = AT.uiScale(size)
	rootScale.Scale = scale
	local dw, dh = size.X / scale, size.Y / scale
	root.Size = UDim2.fromOffset(dw, dh)
	previewFrame.Visible = preview ~= nil
	if preview then
		previewFrame.Size = UDim2.fromOffset(size.X + 8, size.Y + 8)
	end
	-- structure only (tier / width): feed under the ranking row when it does not fit beside it
	local compact = dw < ROW_W + 2 * (FeedView.Width + 24)
	if compact then
		FeedView.Place(UDim2.new(1, -12, 0, Board.Height() + 4), 3)
	else
		FeedView.Place(UDim2.new(1, -16, 0, 12), 5)
	end
	CardSlot.SetSize(touchMode and 120 or 112)
	Podium.Layout(dw, dh, tier)
	root:SetAttribute("Compact", compact)
	root:SetAttribute("Touch", touchMode)
	root:SetAttribute("Tier", tier)
end

-- Build -------------------------------------------------------------------------------------------------------

local function word(name: string, text: string, y: number, color: Color3, size: number, w: number?)
	local t = Ui.Label(root, name, text, UDim2.fromOffset(w or 700, size + 16), UDim2.new(0.5, 0, y, 0), color, size, true)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Visible = false
	t.ZIndex = 8
	return t
end

local buildConns = {}
-- parent: nil = game (ScreenGui CombatHud in PlayerGui); a GuiObject = Hoarcekat story (a full-size Frame in it)
local function build(parent: Instance?)
	table.clear(buildConns)
	if parent then
		gui = Instance.new("Frame")
		gui.Name = "CombatHud"
		gui.BackgroundTransparency = 1
		gui.Size = UDim2.fromScale(1, 1)
		gui.Parent = parent
	else
		gui = Instance.new("ScreenGui")
		gui.Name = "CombatHud"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.DisplayOrder = 5
		gui.Parent = player:WaitForChild("PlayerGui")
	end

	previewFrame = Ui.Frame(gui, "PreviewBox", UDim2.fromOffset(100, 100), UDim2.fromScale(0.5, 0.5), AT.Colors.black, 1)
	previewFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	Ui.Stroke(previewFrame, 4, AT.Colors.primary)
	previewFrame.Visible = false

	root = Ui.Frame(gui, "Root", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), nil, 1)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	rootScale = Instance.new("UIScale")
	rootScale.Parent = root

	-- hurt: red screen-edge stroke
	vignette = Ui.Frame(root, "Hurt", UDim2.fromScale(1, 1), UDim2.new(), nil, 1)
	local vs = Ui.Stroke(vignette, 28, AT.Hud.saleRed, 1)
	vs.Name = "Edge"

	Board.Build(root)
	play = Ui.Frame(root, "Play", UDim2.fromScale(1, 1), UDim2.new(), nil, 1)
	FeedView.Build(play)
	Vitals.Build(play)
	CardSlot.Build(play, KartInput)
	Podium.Build(root)

	center = word("Center", "", 0.27, AT.Hud.valueYellow, AT.Text.Huge)
	countLbl = word("Count", "", 0.34, AT.Hud.titleWhite, 100, 300) -- display numeral 3-2-1 (the one size outside the scale)
	hitLbl = word("Hit", "", 0.42, AT.Hud.valueYellow, AT.Text.Mid, 300)

	-- knocked out: AnimeTycoon window «KNOCKED OUT» + «BY X» + respawn countdown
	local body
	deathBox, body, deathTitle = Ui.Window(root, "Death", UDim2.fromOffset(440, 150), UDim2.new(0.5, 0, 0.6, 0), "KNOCKED OUT", 50)
	deathBox.AnchorPoint = Vector2.new(0.5, 0.5)
	deathBox.ZIndex = 8
	local by = Ui.Label(body, "By", "", UDim2.new(1, -24, 0, 34), UDim2.fromOffset(12, 10), AT.Hud.saleRed, AT.Text.Mid, true)
	by.ZIndex = 9
	deathTimer = Ui.Label(body, "Timer", "", UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 50), AT.Hud.titleWhite, AT.Text.Small, true)
	deathTimer.ZIndex = 9
	deathBox.Visible = false
	Hud._deathBy = by

	specLbl = Ui.Label(root, "Spectate", "", UDim2.fromOffset(400, 28), UDim2.new(0.5, -200, 1, -84), AT.Colors.textSub, AT.Text.Small, true)
	specLbl.Visible = false

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	table.insert(buildConns, workspace:GetAttributeChangedSignal("HudPreview"):Connect(layout))
	layout()
end

-- Public API --------------------------------------------------------------------------------------------------

-- v1 item roulette (ItemClient); v2 rolling is read from the kart's CardRolling attribute
function Hud.Roll(item: string)
	CardSlot.Roll(deck(), item, 0.8)
end

-- v2 (coder-combat): Feed(text, data) — data = { Killer?, Victim, Card } for a KO, { Boss } for a new
-- boss (the boss plate shows it), nil for system text. A bare table / v1 "A → B (Item)" string also works.
function Hud.Feed(text, data)
	local kart = myKart()
	local me = kart and kart.Name or tostring(player.UserId)
	if type(text) == "table" and data == nil then
		text, data = nil, text
	end
	if type(data) == "table" then
		if data.Victim then
			FeedView.Push(data, me)
			if data.Victim == me and data.Killer then
				lastKiller = data.Killer
			end
		end
		return
	end
	if type(text) == "string" then
		if text:find("→", 1, true) then
			FeedView.Push(text, me)
		else
			FeedView.PushText(text)
		end
	end
end

function Hud.Flash(text: string, color: Color3?, hold: number?)
	if Podium.IsShown() then
		return
	end
	center.Text = text
	center.TextColor3 = color or AT.Hud.valueYellow
	Ui.ShowWord(center)
	Ui.Pop(center, 1.6, AT.Motion.POP.Time * 0.8)
	local token = os.clock()
	Hud._flashToken = token
	local function current()
		return Hud._flashToken == token
	end
	task.delay(hold or 0.7, function()
		if current() then
			Ui.FadeWord(center, 0.3, current)
		end
	end)
end

-- v2: HitConfirm(victimName, out, amount, shield) for the shooter
function Hud.HitConfirm(victimName: string, out: boolean, amount: number?, shield: boolean?)
	if out then
		return -- KO: no centre banner (Daniil 05.11); the kill feed and the +coins on the money counter show it
	end
	hitLbl.Text = shield and "SHIELD!" or (amount and amount > 0 and ("-" .. amount) or "HIT!")
	hitLbl.TextColor3 = shield and AT.Colors.primaryHi or AT.Hud.valueYellow
	Ui.ShowWord(hitLbl)
	Ui.Pop(hitLbl, 1.5, 0.15)
	local token = os.clock()
	Hud._hitToken = token
	task.delay(0.35, function()
		if Hud._hitToken == token then
			Ui.FadeWord(hitLbl, 0.15, function()
				return Hud._hitToken == token
			end)
		end
	end)
end

function Hud.Hurt(shield: boolean?)
	local edge = vignette.Edge
	edge.Color = shield and AT.Colors.primaryHi or AT.Hud.saleRed
	edge.Transparency = 0.2
	Ui.Tween(edge, 0.45, { Transparency = 1 })
end

-- v2: I was knocked out by `byName` (display name) with `card`
function Hud.KnockedOut(byName: string?, _card: string?)
	lastKillerName = byName
end

function Hud.Countdown(n: number)
	countLbl.Text = n > 0 and tostring(n) or "GO!"
	countLbl.TextColor3 = n > 0 and AT.Hud.titleWhite or AT.Colors.sell
	Ui.ShowWord(countLbl)
	Ui.Pop(countLbl, 2.2, 0.3)
	local token = os.clock()
	Hud._countToken = token
	local function current()
		return Hud._countToken == token
	end
	task.delay(n > 0 and 0.75 or 0.7, function()
		if current() then
			Ui.FadeWord(countLbl, n > 0 and 0.2 or 0.3, current)
		end
	end)
end

function Hud.Spectate(name: string?)
	specLbl.Visible = name ~= nil
	specLbl.Text = name and ("Spectating: " .. name) or ""
end

-- v1 round winner → short centre word (v2 uses the podium)
function Hud.Winner(name: string?, isMe: boolean, _time: number)
	Hud.Flash(isMe and "YOU WIN!" or (name and ("WINNER: " .. name) or "DRAW"), AT.Colors.gold, 2.5)
end

-- v2: Podium(top, time) — top = { { Kart, Name, Kills, Coins (paid out), Car }, … } best first (RoundState Podium).
-- Without a call the podium still opens on MatchPhase == "Podium" from kart attributes.
function Hud.Podium(top, _time: number?)
	podiumOrder = type(top) == "table" and #top > 0 and top or nil
end

-- Update ------------------------------------------------------------------------------------------------------

local inLobby = false
local function update()
	local now = workspace:GetServerTimeNow()
	local list = karts()
	local kart = myKart()
	local me = kart and kart.Name or nil

	Board.Update(list, me, now)

	-- 05.11 lobby: same timer / portraits / feed as in the match; HP, coins and card are hidden
	local lobby = World.Attr("MatchPhase") == "Lobby" or World.PlayerAttr("InLobby") == true
		or World.Attr("LobbyPreview") == true
	if lobby ~= inLobby then
		inLobby = lobby
		for _, c in play:GetChildren() do
			if c:IsA("GuiObject") and c.Name ~= "Feed" then
				if lobby then
					c:SetAttribute("LobbyWasVisible", c.Visible)
					c.Visible = false
				else
					c.Visible = c:GetAttribute("LobbyWasVisible") ~= false
				end
			end
		end
	end
	if lobby then
		return
	end
	Vitals.Update(kart, now)
	CardSlot.Update(kart, now, touchMode, deck())

	-- dead: who knocked me out + respawn countdown
	-- 05.11: death screen moved to StarterGui.KartDeath (src/client/KartDeath.client.luau); old window disabled
	local dead = false and kart and kart:GetAttribute("Dead") == true
	if dead then
		if not deathBox.Visible then
			deathBox.Visible = true
			local by = lastKillerName or (lastKiller and displayName(lastKiller))
			deathTitle.Text = "KNOCKED OUT"
			Hud._deathBy.Text = by and by ~= "?" and ("BY " .. string.upper(by)) or "BY A RIVAL"
			Ui.Appear(deathBox)
		end
		local at = kart:GetAttribute("RespawnAt")
		deathTimer.Text = at and ("RESPAWN IN %.1f"):format(math.max(0, at - now)) or "RESPAWNING…"
	elseif deathBox.Visible then
		deathBox.Visible = false
		lastKiller, lastKillerName = nil, nil
	end

	-- podium
	local phase = World.Attr("MatchPhase")
	if phase == "Podium" then
		if not Podium.IsShown() then
			local order = {}
			if podiumOrder then
				for _, e in podiumOrder do
					table.insert(order, { Kart = World.Kart(tostring(e.Kart)), Name = e.Name, Kills = e.Kills, Coins = e.Coins })
				end
			else
				for _, k in ranked(list) do
					table.insert(order, { Kart = k, Name = k:GetAttribute("DisplayName") or k.Name, Kills = k:GetAttribute("Kills") or 0, Coins = k:GetAttribute("MatchCoins") or 0 })
				end
			end
			local myPlace = kart and kart:GetAttribute("Rank")
			if not myPlace then
				for i, k in ranked(karts()) do
					if k == kart then
						myPlace = i
					end
				end
			end
			Podium.Show(order, kart, myPlace)
			play.Visible = false
			root.Top.Visible = false -- the podium title takes the top
			center.Visible, countLbl.Visible, deathBox.Visible = false, false, false
		end
	elseif Podium.IsShown() then
		Podium.Hide()
		podiumOrder = nil
		play.Visible = true
		root.Top.Visible = true
		Vitals.Reset()
	end

	-- touch mode may switch at runtime (KartInput toggles its touch gui by last input type)
	local t = UserInputService.TouchEnabled or (KartInput and KartInput.TouchGui ~= nil and KartInput.TouchGui.Enabled)
		or (RunService:IsStudio() and PREVIEW[workspace:GetAttribute("HudPreview") or ""] ~= nil) or false
	if t ~= touchMode then
		layout()
	end
end

function Hud.Start()
	local ok, ki = pcall(function()
		return require(script.Parent:WaitForChild("KartInput"))
	end)
	KartInput = ok and ki or nil
	build()
	-- Heartbeat, not RenderStepped: RenderStepped can stall in MCP Play (lessons-inbox)
	RunService.Heartbeat:Connect(update)
end

-- Hoarcekat story / preview (ReplicatedStorage.UI.stories.CombatHud*): builds the same HUD into `parent` and drives
-- it from `mock` (World.Use format, see World.luau) instead of the match; mock.feed = { {Killer, Victim, Card} }
-- rows pushed at once (and again when they have faded). Returns cleanup. One mount at a time (module state).
function Hud.Mount(parent: Instance, mock)
	KartInput = nil
	touchMode, tier, inLobby, podiumOrder = false, "desktop", false, nil
	lastKiller, lastKillerName = nil, nil
	World.Use(mock)
	build(parent)
	local function pushFeed()
		for i = #(mock.feed or {}), 1, -1 do
			FeedView.Push(mock.feed[i], mock.me)
			task.wait(0.02) -- LayoutOrder = clock: keep the given order (first = top)
		end
	end
	local alive = true
	task.spawn(function()
		while alive do
			if gui.Parent and #(mock.feed or {}) > 0 then
				local feedBox = play:FindFirstChild("Feed")
				local rows = 0
				for _, r in feedBox and feedBox:GetChildren() or {} do
					if r:IsA("Frame") then
						rows += 1
					end
				end
				if rows == 0 then
					pushFeed()
				end
			end
			task.wait(0.5)
		end
	end)
	local conn = RunService.Heartbeat:Connect(update)
	return function()
		alive = false
		conn:Disconnect()
		for _, c in buildConns do
			c:Disconnect()
		end
		table.clear(buildConns)
		if gui then
			gui:Destroy()
		end
		World.Use(nil)
	end
end

return Hud
