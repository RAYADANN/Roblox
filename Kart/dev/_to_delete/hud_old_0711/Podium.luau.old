--!nonstrict
-- Podium (client, ui): end-of-match screen (MatchPhase == "Podium", 6 s). Pedestals 2-1-3 rise in turn,
-- avatars pop on top, name + kills + coins; own line at the bottom; paper confetti. Display only.
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)

local Podium = {}
local AT = Theme.AT
local screen, win, winScale, stage, title, mine
local shown = false
local WIN_W, WIN_H, BAR_H = 660, 460, 56 -- design px, 720p base
local HEIGHT = { 150, 112, 86 }
local X = { 0, -175, 175 } -- 1st centre, 2nd left, 3rd right
local W = 150
local PLACE = { AT.Colors.gold, AT.Colors.silver, AT.Colors.bronze }
local CONFETTI = { AT.Colors.gold, AT.Colors.primary, AT.Hud.saleRed, AT.Colors.sell, Color3.fromRGB(180, 100, 255), AT.Colors.white }
local MODAL_FRAC = { phone = { 0.92, 0.88 }, tablet = { 0.76, 0.84 }, desktop = { 0.6, 0.8 } }

function Podium.Build(root: Frame)
	shown = false -- fresh state per build (a story may build again)
	-- dim backdrop + AnimeTycoon window (black 50 %, black outline, purple stud title bar)
	screen = Ui.Frame(root, "Podium", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.windowBg, 0.55)
	screen.ZIndex = 20
	screen.Visible = false
	local body
	win, body, title = Ui.Window(screen, "Win", UDim2.fromOffset(WIN_W, WIN_H), UDim2.fromScale(0.5, 0.5), "MATCH RESULTS", BAR_H)
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	winScale = Instance.new("UIScale")
	winScale.Name = "Fit"
	local fitHolder = Ui.Frame(screen, "Fit", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), nil, 1)
	fitHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Parent = fitHolder
	winScale.Parent = fitHolder
	stage = Ui.Frame(body, "Stage", UDim2.fromOffset(WIN_W - 40, WIN_H - BAR_H - 70), UDim2.new(0.5, 0, 1, -62), nil, 1)
	stage.AnchorPoint = Vector2.new(0.5, 1)
	stage.ClipsDescendants = true
	mine = Ui.Chip(body, "Mine", UDim2.fromOffset(0, 40), UDim2.new(0.5, 0, 1, -12), AT.Colors.bgChip, 0)
	mine.AnchorPoint = Vector2.new(0.5, 1)
	mine.AutomaticSize = Enum.AutomaticSize.X
	local mp = Instance.new("UIPadding")
	mp.PaddingLeft, mp.PaddingRight = UDim.new(0, 18), UDim.new(0, 18)
	mp.Parent = mine
	local mt = Ui.Label(mine, "T", "", UDim2.fromOffset(0, 40), UDim2.new(), AT.Hud.titleWhite, AT.Text.Small)
	mt.AutomaticSize = Enum.AutomaticSize.X
	for _, d in fitHolder:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 21
		end
	end
	title.ZIndex = 22
end

local function setZ(o: Instance, z: number)
	if o:IsA("GuiObject") then
		o.ZIndex = z
	end
	for _, d in o:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = z
		end
	end
end

local function pedestal(place: number, e)
	local col = PLACE[place]
	local p = Ui.Frame(stage, "P" .. place, UDim2.fromOffset(W, stage.Size.Y.Offset), UDim2.new(0.5, X[place], 1, 0), nil, 1)
	p.AnchorPoint = Vector2.new(0.5, 1)
	p.ClipsDescendants = true
	-- stud block in the place colour
	local block = Ui.Stud(p, "Block", UDim2.fromOffset(W, HEIGHT[place]), UDim2.new(0, 0, 1, HEIGHT[place]), col, 8, 22)
	Ui.Label(block, "N", tostring(place), UDim2.new(1, 0, 0, math.min(60, HEIGHT[place] - 40)), UDim2.fromOffset(0, 3), AT.Hud.titleWhite, AT.Text.Huge, true)
	local stats = Ui.Chip(block, "Stats", UDim2.new(1, -14, 0, 30), UDim2.new(0, 7, 1, -36), AT.Colors.bgChip, 0.1, 8)
	local sl = Instance.new("UIListLayout")
	sl.FillDirection = Enum.FillDirection.Horizontal
	sl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	sl.VerticalAlignment = Enum.VerticalAlignment.Center
	sl.Padding = UDim.new(0, 4)
	sl.SortOrder = Enum.SortOrder.LayoutOrder
	sl.Parent = stats
	local kt = Ui.Label(stats, "K", tostring(e.Kills or 0) .. " KO", UDim2.fromOffset(0, 30), UDim2.new(), AT.Hud.titleWhite, AT.Text.Tiny)
	kt.AutomaticSize = Enum.AutomaticSize.X
	kt.LayoutOrder = 1
	Ui.Image(stats, "Cash", AT.Assets.moneyIcon, UDim2.fromOffset(24, 24), UDim2.new()).LayoutOrder = 2
	local ct = Ui.Money(Ui.Label(stats, "C", tostring(e.Coins or 0), UDim2.fromOffset(0, 30), UDim2.new(), nil, AT.Text.Tiny, false, AT.Hud.moneyStroke))
	ct.AutomaticSize = Enum.AutomaticSize.X
	ct.LayoutOrder = 3

	local head = Ui.Frame(p, "Head", UDim2.fromOffset(W, 120), UDim2.new(0, 0, 1, -HEIGHT[place] - 120), nil, 1)
	local ring = Ui.Stud(head, "Ring", UDim2.fromOffset(84, 84), UDim2.new(0.5, 0, 0, 2), col, 12, 16)
	ring.AnchorPoint = Vector2.new(0.5, 0)
	ring.Outline.Thickness = 3
	local av = Icons.Avatar(ring, "Av", 72, UDim2.fromScale(0.5, 0.5))
	av.AnchorPoint = Vector2.new(0.5, 0.5)
	if e.Kart then
		Icons.SetAvatar(av, e.Kart)
	else
		av.Letter.Visible = true
		av.Letter.Text = utf8.char(utf8.codepoint(tostring(e.Name or "?"), 1, 1))
	end
	if place == 1 then
		local crown = Ui.Image(head, "Crown", AT.Assets.crown, UDim2.fromOffset(40, 40), UDim2.new(0.5, 30, 0, -14))
		crown.AnchorPoint = Vector2.new(0.5, 0)
		crown.Rotation = 16
	end
	Ui.Label(head, "Name", tostring(e.Name or "?"), UDim2.new(1, 20, 0, 28), UDim2.new(0, -10, 0, 90), AT.Hud.titleWhite, AT.Text.Small, true)
	setZ(p, 22)
	-- above the stud texture of their tiles
	for _, d in p:GetDescendants() do
		if d:IsA("GuiObject") and d.Name ~= "Studs" and d ~= block and d ~= ring and d ~= head then
			d.ZIndex = 23
		end
	end
	setZ(av, 24)
	head.Visible = false
	return p, block, head
end

local function confetti()
	for i = 1, 40 do
		local c = Ui.Frame(screen, "Conf", UDim2.fromOffset(math.random(10, 16), math.random(16, 24)), UDim2.new(math.random(), 0, 0, -30), CONFETTI[i % #CONFETTI + 1], 0)
		c.ZIndex = 23
		c.Rotation = math.random(0, 360)
		local t = 2.2 + math.random() * 1.6
		task.delay(math.random() * 0.8, function()
			Ui.Tween(c, t, { Position = c.Position + UDim2.new(math.random(-10, 10) / 100, 0, 1.1, 0), Rotation = c.Rotation + math.random(-540, 540) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
			task.delay(t, function()
				c:Destroy()
			end)
		end)
	end
end

-- entries: best first, { Kart = Model?, Name, Kills, Coins }; myKart/myPlace for the own line
function Podium.Show(entries, myKart: Instance?, myPlace: number?)
	if shown then
		return
	end
	shown = true
	for _, c in stage:GetChildren() do
		if not c:IsA("UIScale") then
			c:Destroy()
		end
	end
	screen.Visible = true
	screen.BackgroundTransparency = 1
	Ui.Tween(screen, AT.Motion.FADE.Time, { BackgroundTransparency = 0.55 })
	Ui.Appear(win)
	-- rise 3rd → 2nd → 1st
	for _, place in { 3, 2, 1 } do
		local e = entries[place]
		if e then
			local _, block, head = pedestal(place, e)
			local delay = (3 - place) * 0.35 + 0.2
			task.delay(delay, function()
				Ui.Tween(block, 0.45, { Position = UDim2.new(0, 0, 1, -HEIGHT[place]) }, Enum.EasingStyle.Back)
				task.delay(0.3, function()
					head.Visible = true
					Ui.Pop(head, 1.7, 0.35)
					if place == 1 then
						confetti()
					end
				end)
			end)
		end
	end
	local mt = mine.T
	if myKart and myPlace then
		local coins = myKart:GetAttribute("MatchCoins") or 0
		for _, e in entries do
			if e.Kart == myKart and e.Coins then
				coins = e.Coins
			end
		end
		mt.Text = ("YOU #%d   ·   %d KO   ·   +%d coins banked"):format(myPlace, myKart:GetAttribute("Kills") or 0, coins)
		mt.TextColor3 = myPlace <= 3 and PLACE[myPlace] or AT.Hud.titleWhite
		mine.Visible = true
		Ui.Pop(mine, AT.Motion.POP_PEAK + 0.16, AT.Motion.POP.Time)
	else
		mine.Visible = false
	end
end

-- modalFitScale (AnimeTycoon ViewportLayout): the whole window scales to fit the tier's share of the screen
function Podium.Layout(designW: number, designH: number, tier: string?)
	local f = MODAL_FRAC[tier or "desktop"] or MODAL_FRAC.desktop
	winScale.Scale = math.min(designW * f[1] / WIN_W, designH * f[2] / WIN_H, 1)
end

function Podium.Hide()
	if not shown then
		return
	end
	shown = false
	screen.Visible = false
end

function Podium.IsShown(): boolean
	return shown
end

return Podium
