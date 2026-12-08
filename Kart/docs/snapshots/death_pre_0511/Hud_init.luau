--!nonstrict
-- Hud v3 (client, ui, 05.11 «templates»): the HUD is NOT built by code any more. Every element is a real instance in
-- the place that Daniil edits by hand in Studio (Ctrl+S saves it):
--   StarterGui.KartHUD    — timer, ranking row, KING plate, kill feed, HP, coins, card button, centre words, spectate
--   StarterGui.KartDeath  — knocked-out window + respawn countdown
--   StarterGui.KartPodium — end-of-match podium
--   ReplicatedStorage.UI.TargetLock_Template — lock frame on the target car (ItemClient/TargetLock clones it)
-- Code finds them by name (Tpl.Find), clones *_Template and changes only data + explicitly dynamic properties
-- (list per element: docs/reports/ui.md «Шаблоны в Studio 05.11»). Rebuild: tools/hud_templates_build.luau.
-- Layout = AnimeTycoon ViewportLayout: each ScreenGui has Root (design px, 1280×720 base) + RootScale; the code sets
-- RootScale.Scale = clamp(min(w/1280, h/720) × tier mult) and Root.Size = screen / scale. Positions/sizes inside Root
-- are Daniil's. Dev: workspace attribute HudPreview = "phone" | "tablet" (Studio) previews a phone/tablet box.
-- Public API (ItemClient): Start, Roll(card), Feed(text, data), Flash, HitConfirm(name, out, amount, shield),
-- Hurt(shield), KnockedOut(byName, card), Countdown, Spectate, Podium(top, time), Winner (v1).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Theme)
local Ui = require(script.Ui)
local Tpl = require(script.Tpl)
local Board = require(script.Board)
local FeedView = require(script.Feed)
local Vitals = require(script.Vitals)
local CardSlot = require(script.CardSlot)
local Podium = require(script.Podium)

local Hud = {}
local player = Players.LocalPlayer
local KartInput = nil
local gui, root, play, previewFrame, deathRoot, podiumRoot
local center, countLbl, hitLbl, specLbl, vignette, edge
local deathBox, deathTitle, deathBy, deathTimer
local touchMode = false
local tier = "desktop"
local AT = Theme.AT
local lastKiller: string? = nil
local lastKillerName: string? = nil
local podiumOrder = nil

local PREVIEW = { phone = Vector2.new(844, 390), tablet = Vector2.new(1024, 768) }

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

local function fitRoot(r: Frame, scale: number, dw: number, dh: number)
	r.RootScale.Scale = scale
	r.Size = UDim2.fromOffset(dw, dh)
end

local function layout()
	local preview = RunService:IsStudio() and PREVIEW[workspace:GetAttribute("HudPreview") or ""]
	local size = preview or gui.AbsoluteSize
	touchMode = preview ~= nil or UserInputService.TouchEnabled
		or (KartInput and KartInput.TouchGui ~= nil and KartInput.TouchGui.Enabled) or false
	local scale
	scale, tier = AT.uiScale(size)
	local dw, dh = size.X / scale, size.Y / scale
	fitRoot(root, scale, dw, dh)
	fitRoot(deathRoot, scale, dw, dh)
	fitRoot(podiumRoot, scale, dw, dh)
	previewFrame.Visible = preview ~= nil
	if preview then
		previewFrame.Size = UDim2.fromOffset(size.X + 8, size.Y + 8)
	end
	-- structure only: the feed goes under the ranking row when it does not fit beside it
	local compact = dw < root.Top.Size.X.Offset + 2 * (FeedView.Width() + 24)
	FeedView.SetCompact(compact, Board.Height())
	CardSlot.SetTouch(touchMode)
	Podium.Layout(dw, dh, tier)
	root:SetAttribute("Compact", compact)
	root:SetAttribute("Touch", touchMode)
	root:SetAttribute("Tier", tier)
end

-- Bind (find the templates) -----------------------------------------------------------------------------------

local function bind()
	gui = Tpl.Screen("KartHUD")
	local deathGui = Tpl.Screen("KartDeath")
	local podiumGui = Tpl.Screen("KartPodium")
	root = Tpl.Find(gui, "Root")
	previewFrame = Tpl.Find(gui, "PreviewBox")
	deathRoot = Tpl.Find(deathGui, "Root")
	podiumRoot = Tpl.Find(podiumGui, "Root")

	vignette = Tpl.Find(root, "Hurt")
	edge = Tpl.Find(vignette, "Edge")
	Tpl.Base(edge, "Color")
	Tpl.Base(edge, "Transparency")
	Board.Bind(root)
	play = Tpl.Find(root, "Play")
	FeedView.Bind(play)
	Vitals.Bind(play)
	CardSlot.Bind(play, KartInput)
	Podium.Bind(podiumRoot)

	center = Tpl.Find(root, "Center")
	countLbl = Tpl.Find(root, "Count")
	hitLbl = Tpl.Find(root, "Hit")
	specLbl = Tpl.Find(root, "Spectate")
	for _, w in { center, countLbl, hitLbl, specLbl } do
		Tpl.Base(w, "TextColor3")
		w.Visible = false
	end

	deathBox = Tpl.Find(deathRoot, "Death")
	deathTitle = Tpl.TitleSync(Tpl.Find(deathBox, "Bar.Title"))
	deathBy = Tpl.Find(deathBox, "Body.By")
	deathTimer = Tpl.Find(deathBox, "Body.Timer")
	deathBox.Visible = false

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	workspace:GetAttributeChangedSignal("HudPreview"):Connect(layout)
	layout()
end

-- Public API --------------------------------------------------------------------------------------------------

function Hud.Roll(item: string)
	CardSlot.Roll(deck(), item, 0.8)
end

-- Feed(text, data) — data = { Killer?, Victim, Card } for a KO, { Boss } for a new boss, nil for system text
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
	center.TextColor3 = color or Tpl.Base(center, "TextColor3")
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

function Hud.HitConfirm(victimName: string, out: boolean, amount: number?, shield: boolean?)
	if out then
		return -- KO: no centre banner (Daniil 05.11)
	end
	hitLbl.Text = shield and "SHIELD!" or (amount and amount > 0 and ("-" .. amount) or "HIT!")
	hitLbl.TextColor3 = shield and Tpl.Attr(hitLbl, "ShieldColor", AT.Colors.primaryHi) or Tpl.Base(hitLbl, "TextColor3")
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
	edge.Color = shield and Tpl.Attr(vignette, "ShieldColor", AT.Colors.primaryHi) or Tpl.Base(edge, "Color")
	edge.Transparency = 0.2
	Ui.Tween(edge, 0.45, { Transparency = Tpl.Base(edge, "Transparency") })
end

function Hud.KnockedOut(byName: string?, _card: string?)
	lastKillerName = byName
end

function Hud.Countdown(n: number)
	countLbl.Text = n > 0 and tostring(n) or "GO!"
	countLbl.TextColor3 = n > 0 and Tpl.Base(countLbl, "TextColor3") or Tpl.Attr(countLbl, "GoColor", AT.Colors.sell)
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

function Hud.Winner(name: string?, isMe: boolean, _time: number)
	Hud.Flash(isMe and "YOU WIN!" or (name and ("WINNER: " .. name) or "DRAW"), AT.Colors.gold, 2.5)
end

-- Podium(top, time) — top = { { Kart, Name, Kills, Coins, Car }, … } best first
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

	-- dead: who knocked me out + respawn countdown
	local dead = kart and kart:GetAttribute("Dead") == true
	if dead then
		if not deathBox.Visible then
			deathBox.Visible = true
			local by = lastKillerName or (lastKiller and displayName(lastKiller))
			deathTitle.Text = "KNOCKED OUT"
			deathBy.Text = by and by ~= "?" and ("BY " .. string.upper(by)) or "BY A RIVAL"
			Ui.Appear(deathBox)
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
			root.Top.Visible = false
			center.Visible, countLbl.Visible, deathBox.Visible = false, false, false
		end
	elseif Podium.IsShown() then
		Podium.Hide()
		podiumOrder = nil
		play.Visible = true
		root.Top.Visible = true
		Vitals.Reset()
	end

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
	bind()
	-- Heartbeat, not RenderStepped: RenderStepped can stall in MCP Play (lessons-inbox)
	RunService.Heartbeat:Connect(update)
end

return Hud
