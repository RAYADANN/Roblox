--!nonstrict
-- Hud v2 (client, ui): combat HUD by GDD v2 §7 — timer + ranking #1–#8 + boss plate (Board), kill feed (Feed),
-- HP + coins on board (Vitals), round card button (CardSlot), end-of-match podium (Podium), centre words.
-- Display only: reads kart/workspace attributes (contracts.md «v2 (03.11)»), never decides gameplay.
-- Public API (ItemClient v2 of coder-combat): Start, Roll(card), Feed(text, data), Flash, HitConfirm(name, out,
-- amount, shield), Hurt(shield), KnockedOut(byName, card), Countdown, Spectate, Podium(top, time); v1 Winner kept.
-- Layout: one root Frame in design px under a UIScale (PC ≈ 1000 px tall, touch ≈ 560 px tall). The centre of the
-- screen stays free; on phones the feed moves under the ranking row. Dev: workspace attribute HudPreview =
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

local Hud = {}
local player = Players.LocalPlayer
local KartInput = nil
local gui, root, rootScale, play, previewFrame
local center, countLbl, koBox, koName, koReward, deathBox, deathTitle, deathTimer, specLbl, vignette, hitLbl
local touchMode = false
local pendingKO = { Victim = nil, Reward = nil, At = 0 }
local lastKills: number? = nil
local lastKiller: string? = nil -- kart name
local lastKillerName: string? = nil -- display name (KnockedOut)
local podiumOrder = nil

local PREVIEW = { phone = Vector2.new(844, 390), tablet = Vector2.new(1024, 768) }
local ROW_W = 630

local function karts(): { Instance }
	local f = workspace:FindFirstChild("Karts")
	local list = {}
	if f then
		for _, k in f:GetChildren() do
			if k:IsA("Model") then
				table.insert(list, k)
			end
		end
	end
	return list
end

local function myKart(): Model?
	local f = workspace:FindFirstChild("Karts")
	return f and f:FindFirstChild(tostring(player.UserId)) :: Model?
end

local function displayName(kartName: string?): string
	local f = workspace:FindFirstChild("Karts")
	local k = kartName and f and f:FindFirstChild(kartName)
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
	local src = player:GetAttribute("Deck") or (myKart() and myKart():GetAttribute("Deck"))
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
	local h = math.max(size.Y, 200)
	local scale = touchMode and math.clamp(h / 560, 0.5, 1.3) or math.clamp(h / 1000, 0.6, 1.6)
	rootScale.Scale = scale
	local dw, dh = size.X / scale, size.Y / scale
	root.Size = UDim2.fromOffset(dw, dh)
	previewFrame.Visible = preview ~= nil
	if preview then
		previewFrame.Size = UDim2.fromOffset(size.X + 8, size.Y + 8)
	end
	local compact = dw < ROW_W + 2 * (FeedView.Width + 32)
	if compact then
		FeedView.Place(UDim2.new(1, -12, 0, Board.Height() + 8), 3)
	else
		FeedView.Place(UDim2.new(1, -16, 0, 60), 5)
	end
	CardSlot.SetSize(touchMode and 176 or 176)
	Podium.Layout(dh)
	root:SetAttribute("Compact", compact)
	root:SetAttribute("Touch", touchMode)
end

-- Build -------------------------------------------------------------------------------------------------------

local function word(name: string, text: string, y: number, color: Color3, size: number, w: number?)
	local t = Ui.Text(root, name, text, UDim2.fromOffset(w or 900, size + 20), UDim2.new(0.5, 0, y, 0), color, size, true)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Visible = false
	t.ZIndex = 8
	return t
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "CombatHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	previewFrame = Ui.Frame(gui, "PreviewBox", UDim2.fromOffset(100, 100), UDim2.fromScale(0.5, 0.5), Theme.Ink, 1)
	previewFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	Ui.Stroke(previewFrame, 4, Theme.Cyan)
	previewFrame.Visible = false

	root = Ui.Frame(gui, "Root", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), nil, 1)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	rootScale = Instance.new("UIScale")
	rootScale.Parent = root

	-- hurt: thick red screen-edge stroke
	vignette = Ui.Frame(root, "Hurt", UDim2.fromScale(1, 1), UDim2.new(), nil, 1)
	local vs = Ui.Stroke(vignette, 40, Theme.Red, 1)
	vs.Name = "Edge"

	Board.Build(root)
	play = Ui.Frame(root, "Play", UDim2.fromScale(1, 1), UDim2.new(), nil, 1)
	FeedView.Build(play)
	Vitals.Build(play)
	CardSlot.Build(play, KartInput)
	Podium.Build(root)

	center = word("Center", "", 0.27, Theme.Yellow, Theme.Size.Huge)
	countLbl = word("Count", "", 0.34, Theme.White, 140, 400)
	hitLbl = word("Hit", "", 0.42, Theme.Yellow, Theme.Size.Mid, 400)

	-- «YOU KNOCKED OUT X! +25»
	koBox = Ui.Frame(root, "KO", UDim2.fromOffset(700, 120), UDim2.new(0.5, 0, 0.3, 0), nil, 1)
	koBox.AnchorPoint = Vector2.new(0.5, 0.5)
	koBox.ZIndex = 8
	koName = Ui.Text(koBox, "T", "", UDim2.new(1, 0, 0, 70), UDim2.new(), Theme.Yellow, Theme.Size.Huge, true)
	local rw = Ui.Panel(koBox, "Reward", UDim2.fromOffset(0, 44), UDim2.new(0.5, 0, 0, 74), Theme.Ink, 22)
	rw.AnchorPoint = Vector2.new(0.5, 0)
	rw.AutomaticSize = Enum.AutomaticSize.X
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	rl.Padding = UDim.new(0, 8)
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Parent = rw
	local rp = Instance.new("UIPadding")
	rp.PaddingLeft, rp.PaddingRight = UDim.new(0, 12), UDim.new(0, 16)
	rp.Parent = rw
	Ui.Coin(rw, 32, UDim2.new()).LayoutOrder = 1
	koReward = Ui.Text(rw, "T", "+25", UDim2.fromOffset(0, 44), UDim2.new(), Theme.Coin, Theme.Size.Mid)
	koReward.AutomaticSize = Enum.AutomaticSize.X
	koReward.LayoutOrder = 2
	koBox.Visible = false

	-- «KNOCKED OUT BY X» + respawn countdown
	deathBox = Ui.Frame(root, "Death", UDim2.fromOffset(800, 150), UDim2.new(0.5, 0, 0.58, 0), nil, 1)
	deathBox.AnchorPoint = Vector2.new(0.5, 0.5)
	deathTitle = Ui.Text(deathBox, "T", "", UDim2.new(1, 0, 0, 64), UDim2.new(), Theme.Red, Theme.Size.Big, true)
	deathTimer = Ui.Text(deathBox, "Timer", "", UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 70), Theme.White, Theme.Size.Mid, true)
	deathBox.Visible = false

	specLbl = Ui.Text(root, "Spectate", "", UDim2.fromOffset(500, 36), UDim2.new(0.5, -250, 1, -110), Theme.Muted, Theme.Size.Small, true)
	specLbl.Visible = false

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	workspace:GetAttributeChangedSignal("HudPreview"):Connect(layout)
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
	center.TextColor3 = color or Theme.Yellow
	Ui.ShowWord(center)
	Ui.Pop(center, 1.7, 0.25)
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

local function showKO(victimName: string, reward: number?)
	koName.Text = ("YOU KNOCKED OUT %s!"):format(string.upper(victimName))
	koReward.Text = "+" .. tostring(reward or 25)
	koBox.Visible = true
	Ui.Pop(koBox, 1.8, 0.3)
	local token = os.clock()
	Hud._koToken = token
	task.delay(1.4, function()
		if Hud._koToken == token then
			koBox.Visible = false
		end
	end)
end

-- v2: HitConfirm(victimName, out, amount, shield) for the shooter
function Hud.HitConfirm(victimName: string, out: boolean, amount: number?, shield: boolean?)
	if out then
		-- fixed KO reward (v6): server writes it to LastKOReward on the killer
		local k = myKart()
		pendingKO = { Victim = victimName, Reward = (k and k:GetAttribute("LastKOReward")) or 25, At = os.clock(), IsName = true }
		return -- the banner fires on the Kills increment
	end
	hitLbl.Text = shield and "SHIELD!" or (amount and amount > 0 and ("-" .. amount) or "HIT!")
	hitLbl.TextColor3 = shield and Theme.Cyan or Theme.Yellow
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
	edge.Color = shield and Theme.Cyan or Theme.Red
	edge.Transparency = 0.2
	Ui.Tween(edge, 0.45, { Transparency = 1 })
end

-- v2: I was knocked out by `byName` (display name) with `card`
function Hud.KnockedOut(byName: string?, _card: string?)
	lastKillerName = byName
end

function Hud.Countdown(n: number)
	countLbl.Text = n > 0 and tostring(n) or "GO!"
	countLbl.TextColor3 = n > 0 and Theme.White or Theme.Green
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
	Hud.Flash(isMe and "YOU WIN!" or (name and ("WINNER: " .. name) or "DRAW"), Theme.Gold, 2.5)
end

-- v2: Podium(top, time) — top = { { Kart, Name, Kills, Coins (paid out), Car }, … } best first (RoundState Podium).
-- Without a call the podium still opens on MatchPhase == "Podium" from kart attributes.
function Hud.Podium(top, _time: number?)
	podiumOrder = type(top) == "table" and #top > 0 and top or nil
end

-- Update ------------------------------------------------------------------------------------------------------

local function update()
	local now = workspace:GetServerTimeNow()
	local list = karts()
	local kart = myKart()
	local me = kart and kart.Name or nil

	Board.Update(list, me, now)
	Vitals.Update(kart, now)
	CardSlot.Update(kart, now, touchMode, deck())

	-- KO banner on my Kills increment
	local kills = kart and kart:GetAttribute("Kills") or 0
	if lastKills ~= nil and kills > lastKills then
		local v = pendingKO.Victim
		local name = v and os.clock() - pendingKO.At < 2 and (pendingKO.IsName and v or displayName(v)) or nil
		showKO(name or "A RIVAL", pendingKO.Reward)
		pendingKO = { Victim = nil, Reward = nil, At = 0 }
	end
	lastKills = kills

	-- dead: who knocked me out + respawn countdown
	local dead = kart and kart:GetAttribute("Dead") == true
	if dead then
		if not deathBox.Visible then
			deathBox.Visible = true
			local by = lastKillerName or (lastKiller and displayName(lastKiller))
			deathTitle.Text = by and by ~= "?" and ("KNOCKED OUT BY " .. string.upper(by)) or "KNOCKED OUT"
			Ui.Pop(deathBox, 1.4, 0.3)
		end
		local at = kart:GetAttribute("RespawnAt")
		deathTimer.Text = at and ("RESPAWN IN %.1f"):format(math.max(0, at - now)) or "RESPAWNING…"
	elseif deathBox.Visible then
		deathBox.Visible = false
		lastKiller, lastKillerName = nil, nil
	end

	-- podium
	local phase = workspace:GetAttribute("MatchPhase")
	if phase == "Podium" then
		if not Podium.IsShown() then
			local f = workspace:FindFirstChild("Karts")
			local order = {}
			if podiumOrder then
				for _, e in podiumOrder do
					table.insert(order, { Kart = f and f:FindFirstChild(tostring(e.Kart)), Name = e.Name, Kills = e.Kills, Coins = e.Coins })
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
			center.Visible, countLbl.Visible, koBox.Visible, deathBox.Visible = false, false, false, false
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

return Hud
