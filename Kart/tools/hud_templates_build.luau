--!nonstrict
-- hud_templates_build (ui, 05.11): ONE-TIME builder of the HUD templates in the place — run in Studio Edit
-- (command bar / MCP execute_luau). Creates StarterGui.KartHUD, StarterGui.KartDeath, StarterGui.KartPodium and
-- ReplicatedStorage.UI.TargetLock_Template exactly like the code-built HUD of 05.11 (AnimeTycoon style).
-- After that Daniil edits them by hand in Studio; the runtime code (src/client/Hud) only finds them by name.
-- SAFE: an existing template is NOT replaced unless FORCE[name] = true (that would erase Daniil's edits).
local FORCE = { KartHUD = false, KartDeath = false, KartPodium = false, TargetLock_Template = false }

local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HudFolder = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Hud
local Theme = require(HudFolder.Theme)
local Ui = require(HudFolder.Ui)
local Icons = require(HudFolder.Icons)
local AT = Theme.AT
local log = {}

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

local function screen(name: string, order: number): (ScreenGui?, Frame?)
	local old = StarterGui:FindFirstChild(name)
	if old then
		if not FORCE[name] then
			table.insert(log, name .. ": exists, kept (FORCE to rebuild)")
			return nil, nil
		end
		old:Destroy()
	end
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = order
	-- design space: 1280×720 px under a UIScale; the code sets Root.Size / RootScale.Scale for the screen
	local root = Ui.Frame(g, "Root", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), nil, 1)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	local sc = Instance.new("UIScale")
	sc.Name = "RootScale"
	sc.Parent = root
	table.insert(log, name .. ": built")
	return g, root
end

local function word(root, name: string, text: string, y: number, color: Color3, size: number, w: number?)
	local t = Ui.Label(root, name, text, UDim2.fromOffset(w or 700, size + 16), UDim2.new(0.5, 0, y, 0), color, size, true)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Visible = false
	t.ZIndex = 8
	return t
end

-- KartHUD -----------------------------------------------------------------------------------------------------
local function buildTop(root: Frame)
	local SLOT_W, GAP, TILE, AV = 64, 8, 60, 52
	local ROW_W = SLOT_W * 8 + GAP * 7
	local ROW_Y, ROW_H = 60, 90
	local PLATE_Y, PLATE_H = 156, 34
	local top = Ui.Frame(root, "Top", UDim2.fromOffset(ROW_W, PLATE_Y + PLATE_H + 8), UDim2.new(0.5, 0, 0, 8), nil, 1)
	top.AnchorPoint = Vector2.new(0.5, 0)

	local timer = Ui.Chip(top, "Timer", UDim2.fromOffset(150, 50), UDim2.new(0.5, 0, 0, 0), AT.Colors.bgChip, 0.08)
	timer.AnchorPoint = Vector2.new(0.5, 0)
	Ui.AccentBar(timer, AT.Colors.gold)
	Ui.Label(timer, "Label", "05:00", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(12, 0), AT.Hud.titleWhite, AT.Text.Big)
	timer:SetAttribute("HotColor", AT.Hud.saleRed)
	timer:SetAttribute("HotSeconds", 30)

	local players = Ui.Frame(top, "Players", UDim2.fromOffset(ROW_W, ROW_H), UDim2.fromOffset(0, ROW_Y), nil, 1)
	local ll = Instance.new("UIListLayout")
	ll.FillDirection = Enum.FillDirection.Horizontal
	ll.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, GAP)
	ll.Parent = players
	players:SetAttribute("Place1Color", AT.Colors.gold)
	players:SetAttribute("Place2Color", AT.Colors.silver)
	players:SetAttribute("Place3Color", AT.Colors.bronze)
	players:SetAttribute("MeStrokeColor", AT.Colors.primary)
	players:SetAttribute("MeStrokeThickness", 4)

	local s = Ui.Frame(players, "Slot_Template", UDim2.fromOffset(SLOT_W, ROW_H), UDim2.new(), nil, 1)
	local ring = Ui.Stud(s, "Ring", UDim2.fromOffset(TILE, TILE), UDim2.new(0.5, 0, 0, 14), AT.Colors.bg4, 10, 14)
	ring.AnchorPoint = Vector2.new(0.5, 0)
	local av = Icons.Avatar(ring, "Avatar", AV, UDim2.fromScale(0.5, 0.5))
	av.AnchorPoint = Vector2.new(0.5, 0.5)
	setZ(av, 2)
	local place = Ui.Label(s, "Place", "#1", UDim2.fromOffset(40, 22), UDim2.fromOffset(-4, 2), AT.Hud.titleWhite, AT.Text.Small)
	place.TextXAlignment = Enum.TextXAlignment.Left
	place.ZIndex = 4
	local kills = Ui.Label(s, "Kills", "0", UDim2.fromOffset(40, 26), UDim2.new(1, 2, 0, 60), AT.Hud.titleWhite, AT.Text.Mid)
	kills.AnchorPoint = Vector2.new(1, 0)
	kills.TextXAlignment = Enum.TextXAlignment.Right
	kills.ZIndex = 4
	local crown = Ui.Image(s, "Crown", AT.Assets.crown, UDim2.fromOffset(34, 34), UDim2.new(0.5, 14, 0, -14))
	crown.ImageColor3 = AT.Colors.gold
	crown.AnchorPoint = Vector2.new(0.5, 0)
	crown.Rotation = 14
	crown.ZIndex = 5
	crown.Visible = false
	s.Visible = false

	local king = Ui.Image(top, "King", AT.Assets.buyYellow, UDim2.fromOffset(0, PLATE_H), UDim2.new(0.5, 0, 0, PLATE_Y), Enum.ScaleType.Stretch)
	king.AnchorPoint = Vector2.new(0.5, 0)
	king.AutomaticSize = Enum.AutomaticSize.X
	local ps = Instance.new("UIStroke")
	ps.Color = AT.Hud.titleShadow
	ps.Thickness = AT.Stroke.tile
	ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ps.Parent = king
	local gl = Instance.new("UIListLayout")
	gl.FillDirection = Enum.FillDirection.Horizontal
	gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gl.VerticalAlignment = Enum.VerticalAlignment.Center
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Padding = UDim.new(0, 6)
	gl.Parent = king
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 14)
	pad.Parent = king
	Ui.Image(king, "Crown", AT.Assets.crown, UDim2.fromOffset(26, 26), UDim2.new()).LayoutOrder = 0
	local kl = Ui.Label(king, "Label", "KING: Player", UDim2.fromOffset(0, PLATE_H), UDim2.new(), AT.Hud.titleWhite, AT.Text.Small)
	kl.AutomaticSize = Enum.AutomaticSize.X
	kl.LayoutOrder = 1
	king.Visible = false
end

local function buildFeed(play: Frame)
	local ROW_H, W = 30, 300
	local box = Ui.Frame(play, "Feed", UDim2.fromOffset(W, 5 * (ROW_H + 6)), UDim2.new(1, -16, 0, 12), nil, 1)
	box.AnchorPoint = Vector2.new(1, 0)
	box:SetAttribute("MaxRows", 5)
	box:SetAttribute("CompactRows", 3)
	box:SetAttribute("Life", 6)
	local l = Instance.new("UIListLayout")
	l.HorizontalAlignment = Enum.HorizontalAlignment.Right
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 6)
	l.Parent = box

	local function rowBase(name: string)
		local row = Ui.Chip(box, name, UDim2.fromOffset(0, ROW_H), UDim2.new(), AT.Colors.bg3, 0.25)
		row.AutomaticSize = Enum.AutomaticSize.X
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
		pad.Parent = row
		return row
	end
	local function nameLabel(parent, name, text, order)
		local t = Ui.Label(parent, name, text, UDim2.fromOffset(0, ROW_H), UDim2.new(), AT.Hud.titleWhite, AT.Text.Tiny)
		t.AutomaticSize = Enum.AutomaticSize.X
		t.LayoutOrder = order
		return t
	end

	local row = rowBase("Row_Template")
	row:SetAttribute("MineAlpha", 0.05)
	row:SetAttribute("MineBorderThickness", AT.Stroke.thick)
	row:SetAttribute("MeKillerColor", AT.Colors.gold)
	row:SetAttribute("MeVictimColor", AT.Hud.saleRed)
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Padding = UDim.new(0, 6)
	rl.Parent = row
	nameLabel(row, "Killer", "Killer", 1)
	local iconBg = Ui.Stud(row, "CardIcon", UDim2.fromOffset(26, 26), UDim2.new(), AT.Colors.bg4, 6, 9)
	iconBg.LayoutOrder = 2
	iconBg.Outline.Thickness = AT.Stroke.thick
	local vf = Icons.Card(iconBg, "Icon", UDim2.fromScale(1.25, 1.25), UDim2.fromScale(-0.125, -0.125), nil)
	vf.ZIndex = 2
	local x = Ui.Label(iconBg, "NoCard", "X", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.titleWhite, AT.Text.Tiny)
	x.ZIndex = 2
	x.Visible = false
	nameLabel(row, "Victim", "Victim", 3)
	row.Visible = false

	local trow = rowBase("TextRow_Template")
	local t = Ui.Label(trow, "Label", "Time is up!", UDim2.fromOffset(0, ROW_H), UDim2.new(), AT.Colors.textSub, AT.Text.Tiny)
	t.AutomaticSize = Enum.AutomaticSize.X
	trow.Visible = false
end

local function pill(gui: GuiObject)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = gui
end

local function buildVitals(play: Frame)
	local BAR_W, BAR_H = 340, 30
	local hp = Ui.Chip(play, "HP", UDim2.fromOffset(BAR_W, BAR_H), UDim2.new(0.5, 0, 1, -14), AT.Colors.bgChip, 0.05, BAR_H // 2)
	hp.AnchorPoint = Vector2.new(0.5, 1)
	hp:SetAttribute("ColorFull", AT.Colors.sell)
	hp:SetAttribute("ColorHalf", AT.Colors.gold)
	hp:SetAttribute("ColorEmpty", AT.Hud.saleRed)
	hp:SetAttribute("ShieldColor", AT.Colors.primaryHi)
	hp:SetAttribute("ShieldThickness", 3)
	local bar = Ui.Frame(hp, "Bar", UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), AT.Colors.bg3, 0)
	pill(bar)
	bar.ClipsDescendants = true
	local lag = Ui.Frame(bar, "Lag", UDim2.fromScale(1, 1), UDim2.new(), AT.Colors.white, 0)
	pill(lag)
	local fill = Ui.Frame(bar, "Fill", UDim2.fromScale(1, 1), UDim2.new(), AT.Colors.sell, 0)
	pill(fill)
	local fg = Instance.new("UIGradient")
	fg.Rotation = 90
	fg.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200))
	fg.Parent = fill
	local shine = Ui.Frame(fill, "Shine", UDim2.new(1, -12, 0.26, 0), UDim2.new(0, 6, 0.12, 0), AT.Colors.white, 0.65)
	pill(shine)
	local txt = Ui.Label(hp, "Amount", "100 / 100", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.titleWhite, AT.Text.Small)
	txt.ZIndex = 3
	local flash = Ui.Frame(hp, "Flash", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.saleRed, 1)
	pill(flash)
	flash.ZIndex = 4
	local level = Ui.Stud(hp, "Level", UDim2.fromOffset(64, 28), UDim2.new(0, -8, 0.5, 0), AT.Colors.gold, 8, 12)
	level.AnchorPoint = Vector2.new(1, 0.5)
	level:SetAttribute("KingColor", AT.Hud.badgeRed)
	local lt = Ui.Label(level, "Label", "LV.1", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.titleWhite, AT.Text.Tiny, true)
	lt.ZIndex = 2
	level.Visible = false

	local coins = Ui.Frame(play, "Coins", UDim2.fromOffset(250, 56), UDim2.new(0, 16, 1, -10), nil, 1)
	coins.AnchorPoint = Vector2.new(0, 1)
	local icon = Ui.Image(coins, "Icon", AT.Assets.moneyIcon, UDim2.fromOffset(78, 78), UDim2.new(0, 36, 0.5, 0))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.ZIndex = 2
	local amount = Ui.Money(Ui.Label(coins, "Amount", "0", UDim2.new(1, -80, 1, 0), UDim2.fromOffset(80, 0), nil, AT.Text.Huge, true, AT.Hud.moneyStroke))
	amount.TextXAlignment = Enum.TextXAlignment.Left
	amount.ZIndex = 3
	local fl = Ui.Money(Ui.Label(coins, "Float_Template", "+25", UDim2.fromOffset(160, 34), UDim2.fromOffset(80, -8), nil, AT.Text.Mid, false, AT.Hud.moneyStroke))
	fl.TextXAlignment = Enum.TextXAlignment.Left
	fl.ZIndex = 4
	fl.Visible = false
	fl:SetAttribute("LossColor", AT.Hud.saleRed)
	fl:SetAttribute("LossStrokeColor", AT.Hud.titleShadow)
	local sp = Ui.Image(coins, "Spill_Template", AT.Assets.moneyIcon, UDim2.fromOffset(22, 22), UDim2.fromOffset(25, 17))
	sp.ZIndex = 4
	sp.Visible = false
end

local function buildCard(play: Frame)
	local D = 112
	local holder = Ui.Frame(play, "Card", UDim2.fromOffset(D, D), UDim2.new(1, -22, 1, -34), nil, 1)
	holder.AnchorPoint = Vector2.new(1, 1)
	holder:SetAttribute("TouchScale", 120 / 112)
	local bob = Ui.Frame(holder, "Bob", UDim2.fromScale(1, 1), UDim2.new(), nil, 1)
	local idle = Instance.new("UIScale")
	idle.Name = "Idle"
	idle.Parent = bob
	local glow = Ui.Frame(bob, "Glow", UDim2.new(1, 18, 1, 18), UDim2.fromScale(0.5, 0.5), AT.Colors.white, 1)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	Ui.Round(glow, AT.Radius.panel + 6)
	local ring = Ui.Stud(bob, "Frame", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), AT.Colors.bg4, AT.Radius.panel, 20)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Outline.Thickness = 3
	local face = Ui.Frame(ring, "Face", UDim2.new(1, -20, 1, -20), UDim2.fromScale(0.5, 0.5), AT.Colors.bg4, 0)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.ZIndex = 2
	Ui.Round(face, AT.Radius.chip)
	local fs = Instance.new("UIStroke")
	fs.Color = AT.Hud.titleShadow
	fs.Thickness = AT.Stroke.thick
	fs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	fs.Parent = face
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(AT.Colors.bg4:Lerp(AT.Colors.white, 0.25), AT.Colors.bg1)
	g.Rotation = 90
	g.Parent = face
	local icon = Icons.Card(face, "Icon", UDim2.fromScale(0.94, 0.94), UDim2.fromScale(0.03, 0.03), nil)
	icon.ZIndex = 3
	icon:SetAttribute("SpinSpeed", 40)
	local empty = Ui.Label(face, "Empty", "?", UDim2.fromScale(1, 1), UDim2.new(), AT.Colors.textSub, AT.Text.Huge)
	empty.ZIndex = 3

	local rarity = Ui.Label(holder, "Rarity", "EPIC", UDim2.new(1, 40, 0, 20), UDim2.new(0.5, 0, 0, -4), AT.Hud.titleWhite, AT.Text.Tiny, true)
	rarity.AnchorPoint = Vector2.new(0.5, 1)
	rarity.ZIndex = 6
	rarity.Visible = false
	local name = Ui.Label(holder, "CardName", "SKY HAMMER", UDim2.new(1, 60, 0, 26), UDim2.new(0.5, 0, 1, 4), AT.Hud.titleWhite, AT.Text.Small, true)
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.ZIndex = 6
	name.Visible = false

	local hint = Ui.Chip(holder, "Hint", UDim2.fromOffset(46, 22), UDim2.new(0, -10, 0, -6), AT.Colors.bgChip, 0)
	hint.ZIndex = 7
	local ht = Ui.Label(hint, "Label", "LMB", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.titleWhite, AT.Text.Tiny, true)
	ht.ZIndex = 8
	hint.Visible = false

	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.AutoButtonColor = false
	tap.Size = UDim2.new(1, 24, 1, 24)
	tap.Position = UDim2.fromOffset(-12, -12)
	tap.ZIndex = 10
	tap.Visible = false
	tap.Parent = holder
end

local function buildHud()
	local gui, root = screen("KartHUD", 5)
	if not gui then
		return
	end
	local preview = Ui.Frame(gui, "PreviewBox", UDim2.fromOffset(100, 100), UDim2.fromScale(0.5, 0.5), AT.Colors.black, 1)
	preview.AnchorPoint = Vector2.new(0.5, 0.5)
	Ui.Stroke(preview, 4, AT.Colors.primary)
	preview.Visible = false
	local hurt = Ui.Frame(root, "Hurt", UDim2.fromScale(1, 1), UDim2.new(), nil, 1)
	local edge = Ui.Stroke(hurt, 28, AT.Hud.saleRed, 1)
	edge.Name = "Edge"
	hurt:SetAttribute("ShieldColor", AT.Colors.primaryHi)
	buildTop(root)
	local play = Ui.Frame(root, "Play", UDim2.fromScale(1, 1), UDim2.new(), nil, 1)
	buildFeed(play)
	buildVitals(play)
	buildCard(play)
	word(root, "Center", "KART ARENA", 0.27, AT.Hud.valueYellow, AT.Text.Huge)
	local count = word(root, "Count", "3", 0.34, AT.Hud.titleWhite, 100, 300)
	count:SetAttribute("GoColor", AT.Colors.sell)
	local hit = word(root, "Hit", "HIT!", 0.42, AT.Hud.valueYellow, AT.Text.Mid, 300)
	hit:SetAttribute("ShieldColor", AT.Colors.primaryHi)
	local spec = Ui.Label(root, "Spectate", "Spectating: Player", UDim2.fromOffset(400, 28), UDim2.new(0.5, -200, 1, -84), AT.Colors.textSub, AT.Text.Small, true)
	spec.Visible = false
	gui.Parent = StarterGui
end

-- KartDeath ---------------------------------------------------------------------------------------------------
local function buildDeath()
	local gui, root = screen("KartDeath", 6)
	if not gui then
		return
	end
	local box, body = Ui.Window(root, "Death", UDim2.fromOffset(440, 150), UDim2.new(0.5, 0, 0.6, 0), "KNOCKED OUT", 50)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.ZIndex = 8
	local by = Ui.Label(body, "By", "BY PLAYER", UDim2.new(1, -24, 0, 34), UDim2.fromOffset(12, 10), AT.Hud.saleRed, AT.Text.Mid, true)
	by.ZIndex = 9
	local t = Ui.Label(body, "Timer", "RESPAWN IN 2.4", UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 50), AT.Hud.titleWhite, AT.Text.Small, true)
	t.ZIndex = 9
	box.Visible = false
	gui.Parent = StarterGui
end

-- KartPodium --------------------------------------------------------------------------------------------------
local function buildPodium()
	local gui, root = screen("KartPodium", 7)
	if not gui then
		return
	end
	local WIN_W, WIN_H, BAR_H = 660, 460, 56
	local HEIGHT = { 150, 112, 86 }
	local X = { 0, -175, 175 }
	local W = 150
	local PLACE = { AT.Colors.gold, AT.Colors.silver, AT.Colors.bronze }
	local scr = Ui.Frame(root, "Podium", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.windowBg, 0.55)
	scr.ZIndex = 20
	local fit = Ui.Frame(scr, "Fit", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), nil, 1)
	fit.AnchorPoint = Vector2.new(0.5, 0.5)
	local fs = Instance.new("UIScale")
	fs.Name = "FitScale"
	fs.Parent = fit
	fit:SetAttribute("PhoneFrac", Vector2.new(0.92, 0.88))
	fit:SetAttribute("TabletFrac", Vector2.new(0.76, 0.84))
	fit:SetAttribute("DesktopFrac", Vector2.new(0.6, 0.8))
	local win, body, title = Ui.Window(fit, "Win", UDim2.fromOffset(WIN_W, WIN_H), UDim2.fromScale(0.5, 0.5), "MATCH RESULTS", BAR_H)
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	local stage = Ui.Frame(body, "Stage", UDim2.fromOffset(WIN_W - 40, WIN_H - BAR_H - 70), UDim2.new(0.5, 0, 1, -62), nil, 1)
	stage.AnchorPoint = Vector2.new(0.5, 1)
	stage.ClipsDescendants = true
	local mine = Ui.Chip(body, "Mine", UDim2.fromOffset(0, 40), UDim2.new(0.5, 0, 1, -12), AT.Colors.bgChip, 0)
	mine.AnchorPoint = Vector2.new(0.5, 1)
	mine.AutomaticSize = Enum.AutomaticSize.X
	local mp = Instance.new("UIPadding")
	mp.PaddingLeft, mp.PaddingRight = UDim.new(0, 18), UDim.new(0, 18)
	mp.Parent = mine
	local mt = Ui.Label(mine, "Label", "YOU #1   ·   3 KO   ·   +120 coins banked", UDim2.fromOffset(0, 40), UDim2.new(), AT.Hud.titleWhite, AT.Text.Small)
	mt.AutomaticSize = Enum.AutomaticSize.X
	mine:SetAttribute("Place1Color", PLACE[1])
	mine:SetAttribute("Place2Color", PLACE[2])
	mine:SetAttribute("Place3Color", PLACE[3])
	setZ(fit, 21)
	title.ZIndex = 22

	for place = 1, 3 do
		local col = PLACE[place]
		local p = Ui.Frame(stage, "P" .. place, UDim2.fromOffset(W, stage.Size.Y.Offset), UDim2.new(0.5, X[place], 1, 0), nil, 1)
		p.AnchorPoint = Vector2.new(0.5, 1)
		p.ClipsDescendants = true
		local block = Ui.Stud(p, "Block", UDim2.fromOffset(W, HEIGHT[place]), UDim2.new(0, 0, 1, -HEIGHT[place]), col, 8, 22)
		Ui.Label(block, "Number", tostring(place), UDim2.new(1, 0, 0, math.min(60, HEIGHT[place] - 40)), UDim2.fromOffset(0, 3), AT.Hud.titleWhite, AT.Text.Huge, true)
		local stats = Ui.Chip(block, "Stats", UDim2.new(1, -14, 0, 30), UDim2.new(0, 7, 1, -36), AT.Colors.bgChip, 0.1, 8)
		local sl = Instance.new("UIListLayout")
		sl.FillDirection = Enum.FillDirection.Horizontal
		sl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		sl.VerticalAlignment = Enum.VerticalAlignment.Center
		sl.Padding = UDim.new(0, 4)
		sl.SortOrder = Enum.SortOrder.LayoutOrder
		sl.Parent = stats
		local kt = Ui.Label(stats, "Kills", "0 KO", UDim2.fromOffset(0, 30), UDim2.new(), AT.Hud.titleWhite, AT.Text.Tiny)
		kt.AutomaticSize = Enum.AutomaticSize.X
		kt.LayoutOrder = 1
		Ui.Image(stats, "Cash", AT.Assets.moneyIcon, UDim2.fromOffset(24, 24), UDim2.new()).LayoutOrder = 2
		local ct = Ui.Money(Ui.Label(stats, "Coins", "0", UDim2.fromOffset(0, 30), UDim2.new(), nil, AT.Text.Tiny, false, AT.Hud.moneyStroke))
		ct.AutomaticSize = Enum.AutomaticSize.X
		ct.LayoutOrder = 3
		local head = Ui.Frame(p, "Head", UDim2.fromOffset(W, 120), UDim2.new(0, 0, 1, -HEIGHT[place] - 120), nil, 1)
		local ring = Ui.Stud(head, "Ring", UDim2.fromOffset(84, 84), UDim2.new(0.5, 0, 0, 2), col, 12, 16)
		ring.AnchorPoint = Vector2.new(0.5, 0)
		ring.Outline.Thickness = 3
		local av = Icons.Avatar(ring, "Avatar", 72, UDim2.fromScale(0.5, 0.5))
		av.AnchorPoint = Vector2.new(0.5, 0.5)
		av.Letter.Visible = true
		av.Letter.Text = "P"
		if place == 1 then
			local crown = Ui.Image(head, "Crown", AT.Assets.crown, UDim2.fromOffset(40, 40), UDim2.new(0.5, 30, 0, -14))
			crown.AnchorPoint = Vector2.new(0.5, 0)
			crown.Rotation = 16
		end
		Ui.Label(head, "PlayerName", "Player " .. place, UDim2.new(1, 20, 0, 28), UDim2.new(0, -10, 0, 90), AT.Hud.titleWhite, AT.Text.Small, true)
		setZ(p, 22)
		for _, d in p:GetDescendants() do
			if d:IsA("GuiObject") and d.Name ~= "Studs" and d ~= block and d ~= ring and d ~= head then
				d.ZIndex = 23
			end
		end
		setZ(av, 24)
	end

	local conf = Ui.Frame(scr, "Confetti_Template", UDim2.fromOffset(12, 20), UDim2.new(0.5, 0, 0, -30), AT.Colors.gold, 0)
	conf.ZIndex = 23
	conf.Visible = false
	scr.Visible = false
	gui.Parent = StarterGui
end

-- ReplicatedStorage.UI.TargetLock_Template --------------------------------------------------------------------
local function buildTargetLock()
	local folder = ReplicatedStorage:FindFirstChild("UI")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "UI"
		folder.Parent = ReplicatedStorage
	end
	local old = folder:FindFirstChild("TargetLock_Template")
	if old then
		if not FORCE.TargetLock_Template then
			table.insert(log, "TargetLock_Template: exists, kept")
			return
		end
		old:Destroy()
	end
	local ARM, THICK, ASPECT = 0.3, 5, 0.72
	local gui = Instance.new("BillboardGui")
	gui.Name = "TargetLock_Template"
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 400
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Size = UDim2.fromScale(8, 8 * ASPECT)
	gui:SetAttribute("Aspect", ASPECT)
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui
	local sc = Instance.new("UIScale")
	sc.Name = "Pulse"
	sc.Parent = root
	local names = { "TL", "TR", "BL", "BR" }
	for i, corner in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		for _, horizontal in { true, false } do
			local f = Instance.new("Frame")
			f.Name = "Arm_" .. names[i] .. (horizontal and "_H" or "_V")
			f.BorderSizePixel = 0
			f.BackgroundColor3 = Color3.new(1, 1, 1)
			f.AnchorPoint = Vector2.new(corner[1], corner[2])
			f.Position = UDim2.fromScale(corner[1], corner[2])
			f.Size = horizontal and UDim2.new(ARM, 0, 0, THICK) or UDim2.new(0, THICK, ARM / ASPECT, 0)
			local st = Instance.new("UIStroke")
			st.Color = Color3.fromRGB(0, 0, 0)
			st.Thickness = 2
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			st.Parent = f
			f.Parent = root
		end
	end
	gui.Parent = folder
	table.insert(log, "TargetLock_Template: built")
end

buildHud()
buildDeath()
buildPodium()
buildTargetLock()
return table.concat(log, "\n")
