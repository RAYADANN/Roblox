--!nonstrict
-- Podium (client, ui): end-of-match screen (MatchPhase == "Podium", 6 s). Pedestals 2-1-3 rise in turn,
-- avatars pop on top, name + kills + coins; own line at the bottom; paper confetti. Display only.
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)

local Podium = {}
local screen, stage, title, mine
local shown = false
local HEIGHT = { 230, 170, 130 }
local X = { 0, -230, 230 } -- 1st centre, 2nd left, 3rd right
local W = 210
local CONFETTI = { Theme.Gold, Theme.Cyan, Theme.Red, Theme.Green, Color3.fromRGB(196, 110, 255), Theme.White }

function Podium.Build(root: Frame)
	screen = Ui.Frame(root, "Podium", UDim2.fromScale(1, 1), UDim2.new(), Theme.Ink, 0.35)
	screen.ZIndex = 20
	screen.Visible = false
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 0.1) })
	g.Parent = screen
	title = Ui.Text(screen, "Title", "MATCH RESULTS", UDim2.fromOffset(700, 80), UDim2.new(0.5, -350, 0.08, 0), Theme.Gold, Theme.Size.Huge)
	title.ZIndex = 21
	stage = Ui.Frame(screen, "Stage", UDim2.fromOffset(700, 470), UDim2.new(0.5, 0, 0.86, 0), nil, 1)
	stage.AnchorPoint = Vector2.new(0.5, 1)
	stage.ZIndex = 21
	mine = Ui.Panel(screen, "Mine", UDim2.fromOffset(0, 50), UDim2.new(0.5, 0, 0.955, 0), Theme.Panel, 16)
	mine.AnchorPoint = Vector2.new(0.5, 1)
	mine.AutomaticSize = Enum.AutomaticSize.X
	mine.ZIndex = 21
	local mp = Instance.new("UIPadding")
	mp.PaddingLeft, mp.PaddingRight = UDim.new(0, 20), UDim.new(0, 20)
	mp.Parent = mine
	local mt = Ui.Text(mine, "T", "", UDim2.fromOffset(0, 50), UDim2.new(), Theme.White, Theme.Size.Small)
	mt.AutomaticSize = Enum.AutomaticSize.X
	mt.ZIndex = 22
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
	local col = Theme.PlaceColor[place]
	local p = Ui.Frame(stage, "P" .. place, UDim2.fromOffset(W, 470), UDim2.new(0.5, X[place], 1, 0), nil, 1)
	p.AnchorPoint = Vector2.new(0.5, 1)
	p.ClipsDescendants = true
	local block = Ui.Panel(p, "Block", UDim2.fromOffset(W, HEIGHT[place]), UDim2.new(0, 0, 1, HEIGHT[place]), col, 16)
	Ui.Text(block, "N", tostring(place), UDim2.new(1, 0, 0, 90), UDim2.fromOffset(0, 10), Theme.White, Theme.Size.Huge)
	local stats = Ui.Frame(block, "Stats", UDim2.new(1, -20, 0, 40), UDim2.new(0, 10, 1, -50), Theme.Ink, 0.4)
	Ui.Round(stats, 10)
	local sl = Instance.new("UIListLayout")
	sl.FillDirection = Enum.FillDirection.Horizontal
	sl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	sl.VerticalAlignment = Enum.VerticalAlignment.Center
	sl.Padding = UDim.new(0, 6)
	sl.SortOrder = Enum.SortOrder.LayoutOrder
	sl.Parent = stats
	local kt = Ui.Text(stats, "K", tostring(e.Kills or 0) .. " KO", UDim2.fromOffset(0, 40), UDim2.new(), Theme.White, Theme.Size.Small)
	kt.AutomaticSize = Enum.AutomaticSize.X
	kt.LayoutOrder = 1
	Ui.Coin(stats, 26, UDim2.new()).LayoutOrder = 2
	local ct = Ui.Text(stats, "C", tostring(e.Coins or 0), UDim2.fromOffset(0, 40), UDim2.new(), Theme.Coin, Theme.Size.Small)
	ct.AutomaticSize = Enum.AutomaticSize.X
	ct.LayoutOrder = 3

	local head = Ui.Frame(p, "Head", UDim2.fromOffset(W, 170), UDim2.new(0, 0, 1, -HEIGHT[place] - 170), nil, 1)
	local ring = Ui.Circle(head, "Ring", 116, UDim2.new(0.5, 0, 0, 0), col, 4)
	ring.AnchorPoint = Vector2.new(0.5, 0)
	local av = Icons.Avatar(ring, "Av", 104, UDim2.fromScale(0.5, 0.5))
	av.AnchorPoint = Vector2.new(0.5, 0.5)
	if e.Kart then
		Icons.SetAvatar(av, e.Kart)
	else
		av.Letter.Visible = true
		av.Letter.Text = utf8.char(utf8.codepoint(tostring(e.Name or "?"), 1, 1))
	end
	Ui.Text(head, "Name", tostring(e.Name or "?"), UDim2.new(1, 20, 0, 40), UDim2.new(0, -10, 0, 122), Theme.White, Theme.Size.Mid, true)
	setZ(p, 22)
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
	Ui.Tween(screen, 0.35, { BackgroundTransparency = 0.35 })
	Ui.Pop(title, 1.8, 0.4)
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
		mt.TextColor3 = myPlace <= 3 and Theme.PlaceColor[myPlace] or Theme.White
		mine.Visible = true
		Ui.Pop(mine, 1.3, 0.3)
	else
		mine.Visible = false
	end
end

-- fit the stage between the title and the own line (phones are short)
function Podium.Layout(designH: number)
	local s = stage:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	s.Scale = math.clamp((designH - 220) / 420, 0.55, 1)
	s.Parent = stage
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
