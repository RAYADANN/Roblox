--!nonstrict
-- lobby_hud_build (ui, 05.11): ONE-TIME builder of StarterGui.KartLobby — the lobby HUD 1:1 with Kart Arena
-- (docs/references/lobby/ka_lobby_hud.png; the game viewport there is 1920×1010 px, title bar/taskbar cut off).
-- Run in Studio Edit (command bar / MCP execute_luau). Every number below is measured on the reference in px and
-- converted to Scale; each top-level block keeps its shape with UIAspectRatioConstraint (DominantAxis = Height,
-- so the HUD grows with the screen height like the reference). Text outlines: UIStroke ScaledSize.
-- After that Daniil edits KartLobby by hand (Ctrl+S); src/client/KartLobby.client.luau changes only data
-- (Text, Visible, Fill size, badges, slot clones) — never Position/Size/colours of the template.
-- Icons: only Daniil's own (AnimeTycoon). Missing ones = ImageLabel "NEED_ICON_<what>" with an empty Image.
-- SAFE: an existing KartLobby is NOT replaced unless FORCE = true (that would erase Daniil's edits).
local FORCE = false

local SG = game:GetService("StarterGui")
local W, H = 1920, 1010
local rgb = Color3.fromRGB
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local FONT = Font.fromEnum(Enum.Font.GothamBlack)

local ICON = { -- AnimeTycoon assets (src/client/ui/hud|shop/assets.luau)
	shop = "rbxassetid://119325325993830", -- hud.shop (basket)
	gift = "rbxassetid://75637736664555", -- hud.gift
	money = "rbxassetid://139435282900609", -- moneyIcon
	moneyX2 = "rbxassetid://138510376717252", -- shop.moneyX2Icon (pile of money = currency pack)
	robux = "rbxassetid://88261939855261", -- shop.robux
}

local function new(class: string, parent: Instance?, name: string, props: { [string]: any }?): any
	local o = Instance.new(class)
	o.Name = name
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
		o.BackgroundTransparency = 1
	end
	for k, v in props or {} do
		o[k] = v
	end
	o.Parent = parent
	return o
end

-- rect in the parent's px (pw × ph): top-left x, y and size w, h
local function at(o: GuiObject, x: number, y: number, w: number, h: number, pw: number, ph: number)
	o.Position = UDim2.fromScale(x / pw, y / ph)
	o.Size = UDim2.fromScale(w / pw, h / ph)
	return o
end

local function corner(o: Instance, r: number)
	new("UICorner", o, "UICorner", { CornerRadius = UDim.new(r, 0) })
end

local function grad(o: Instance, c0: Color3, c1: Color3, mid: number?, cm: Color3?)
	local seq = mid and ColorSequence.new({
		ColorSequenceKeypoint.new(0, c0),
		ColorSequenceKeypoint.new(mid, cm),
		ColorSequenceKeypoint.new(1, c1),
	}) or ColorSequence.new(c0, c1)
	return new("UIGradient", o, "UIGradient", { Rotation = 90, Color = seq })
end

local function stroke(o: Instance, t: number, col: Color3?)
	return new("UIStroke", o, "UIStroke", {
		Color = col or BLACK,
		Thickness = t,
		StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
		LineJoinMode = Enum.LineJoinMode.Round,
	})
end

local function text(parent: Instance, name: string, str: string, col: Color3?, sw: number?, scol: Color3?, xa: Enum.TextXAlignment?)
	local t = new("TextLabel", parent, name, {
		FontFace = FONT,
		Text = str,
		TextColor3 = col or WHITE,
		TextScaled = true,
		TextXAlignment = xa or Enum.TextXAlignment.Center,
	})
	stroke(t, sw or 0.1, scol)
	return t
end

-- nested border frames inside o (w × h px): layers = { {thickness px, colour, name, cornerScale?}, … } → innermost
local function framed(o: GuiObject, w: number, h: number, layers)
	local cur, cw, ch = o, w, h
	for _, L in layers do
		local t = L[1]
		local f = new("Frame", cur, L[3], { BackgroundTransparency = 0, BackgroundColor3 = L[2] })
		at(f, t, t, cw - 2 * t, ch - 2 * t, cw, ch)
		if L[4] then
			corner(f, L[4])
		end
		cur, cw, ch = f, cw - 2 * t, ch - 2 * t
	end
	return cur
end

-- top-level block on Root (reference px); ax = 0 keeps the left edge, 0.5 the centre, 1 the right edge
local function block(root: Instance, class: string, name: string, x: number, y: number, w: number, h: number, ax: number)
	local o = new(class, root, name)
	o.AnchorPoint = Vector2.new(ax, 0)
	o.Position = UDim2.fromScale((x + w * ax) / W, y / H)
	o.Size = UDim2.fromScale(w / W, h / H)
	new("UIAspectRatioConstraint", o, "UIAspectRatioConstraint", {
		AspectRatio = w / h,
		AspectType = Enum.AspectType.ScaleWithParentSize,
		DominantAxis = Enum.DominantAxis.Height,
	})
	return o
end

local function image(parent: Instance, name: string, img: string, x, y, w, h, pw, ph)
	local i = new("ImageLabel", parent, name, { Image = img, ScaleType = Enum.ScaleType.Fit })
	return at(i, x, y, w, h, pw, ph)
end

-- placeholder for an icon we do not have yet (Daniil: only our icons, never theirs). Faint box so the slot is seen.
local function need(parent: Instance, what: string, x, y, w, h, pw, ph)
	local i = new("ImageLabel", parent, "NEED_ICON_" .. what, {
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		BackgroundTransparency = 0.75,
		BackgroundColor3 = BLACK,
	})
	i:SetAttribute("NeedIcon", what)
	corner(i, 0.15)
	return at(i, x, y, w, h, pw, ph)
end

-- red square badge 40×39 (3 px black border, red gradient, white «!»/number)
local function badge(parent: Instance, x: number, y: number, pw: number, ph: number, str: string, visible: boolean)
	local b = new("Frame", parent, "Badge", { BackgroundTransparency = 0, BackgroundColor3 = BLACK, Visible = visible, ZIndex = 3 })
	at(b, x, y, 40, 39, pw, ph)
	corner(b, 0.08)
	local f = framed(b, 40, 39, { { 3, WHITE, "Fill", 0.04 } })
	f.ZIndex = 3
	grad(f, rgb(254, 109, 111), rgb(199, 10, 10))
	local t = text(b, "Text", str, WHITE, 0.1)
	t.ZIndex = 4
	at(t, 0, 5.5, 40, 28, 40, 39)
	return b
end

-- Build -------------------------------------------------------------------------------------------------------
local old = SG:FindFirstChild("KartLobby")
if old and not FORCE then
	return "KartLobby exists, kept (set FORCE = true to rebuild — erases hand edits)"
end

local g = new("ScreenGui", nil, "KartLobby", {
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 5,
	Enabled = false, -- KartLobby.client.luau turns it on in the lobby; tick Enabled to see it in Edit
})
local root = new("Frame", g, "Root", { Size = UDim2.fromScale(1, 1) })

-- Timer: 188×69 at (866, 17); 3 px black, 2 px light grey, grey fill; «01:29» white
do
	local t = block(root, "Frame", "Timer", 866, 17, 188, 69, 0.5)
	t.BackgroundTransparency, t.BackgroundColor3 = 0, BLACK
	corner(t, 0.06)
	local fill = framed(t, 188, 69, { { 3, rgb(135, 142, 147), "Inner", 0.04 }, { 2, WHITE, "Fill", 0.02 } })
	grad(fill, rgb(97, 105, 111), rgb(90, 102, 112))
	at(text(t, "Label", "01:29", WHITE, 0.09), 0, 6.5, 188, 56, 188, 69)
end

-- Players: 8 circles Ø94, step 104.6, centres y 150; row centred on the screen
do
	local row = block(root, "Frame", "Players", 546.5, 97, 826, 100, 0.5)
	new("UIListLayout", row, "UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(10.6 / 826, 0),
	})
	-- place colours (ring + «#N»), the rest = template colours (ring 50,50,50, white text)
	row:SetAttribute("Place1Color", rgb(255, 225, 80))
	row:SetAttribute("Place2Color", rgb(120, 190, 255))
	row:SetAttribute("Place3Color", rgb(255, 140, 40))
	row:SetAttribute("MeStrokeColor", rgb(120, 190, 255))
	local s = new("Frame", row, "Slot_Template", { Size = UDim2.fromScale(94 / 826, 1), Visible = false })
	local ring = new("Frame", s, "Ring", { BackgroundTransparency = 0, BackgroundColor3 = rgb(50, 50, 50) })
	at(ring, 0, 6, 94, 94, 94, 100)
	corner(ring, 0.5)
	local av = new("Frame", ring, "Avatar", { BackgroundTransparency = 0, BackgroundColor3 = rgb(45, 80, 97), ClipsDescendants = true })
	at(av, 4, 4, 86, 86, 94, 94)
	corner(av, 0.5)
	local img = new("ImageLabel", av, "Img", { Size = UDim2.fromScale(1, 1), Image = "" })
	corner(img, 0.5)
	at(text(av, "Letter", "?", WHITE, 0.1), 0, 18, 86, 50, 86, 86).Visible = false
	at(text(s, "Place", "#1", WHITE, 0.12), 0, -7, 94, 40, 94, 100).ZIndex = 2
	at(text(s, "Kills", "0", WHITE, 0.12, nil, Enum.TextXAlignment.Right), 14, 68, 81, 41, 94, 100).ZIndex = 2
end

-- Feed: rows 440×56 at x 1468..1908, first row y 66; «killer  [card]  victim»
do
	local box = block(root, "Frame", "Feed", 1468, 66, 440, 304, 1)
	box:SetAttribute("MaxRows", 5)
	box:SetAttribute("Life", 6)
	new("UIListLayout", box, "UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(6 / 304, 0),
	})
	local r = new("Frame", box, "Row_Template", {
		Size = UDim2.fromScale(1, 56 / 304),
		BackgroundTransparency = 0.83,
		BackgroundColor3 = BLACK,
		Visible = false,
	})
	corner(r, 0.5)
	new("UIGradient", r, "UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.05, 0),
			NumberSequenceKeypoint.new(0.95, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	at(text(r, "Killer", "emma_74567", WHITE, 0.11, nil, Enum.TextXAlignment.Right), 0, 14.5, 186, 27, 440, 56)
	at(new("ViewportFrame", r, "Icon", { BackgroundTransparency = 1 }), 204.5, 11, 30, 30, 440, 56)
	at(text(r, "Victim", "sisyaArtura", WHITE, 0.11, nil, Enum.TextXAlignment.Left), 261, 14.5, 179, 27, 440, 56)
end

-- Menu 2×2: tiles 121×120 (4 px black border, vertical gradient), gaps 8 / 15; block x 15..281, y 361..631
do
	local m = block(root, "Frame", "Menu", 15, 361, 266, 270, 0)
	local MW, MH = 266, 270
	local tiles = {
		{ "Inventory", 0, 16, rgb(252, 184, 90), rgb(251, 135, 22), rgb(237, 112, 16), nil, "Inventory", false, "!" },
		{ "Shop", 129, 16, rgb(252, 124, 183), rgb(250, 54, 137), rgb(229, 36, 117), ICON.shop, nil, true, "!" },
		{ "Settings", 0, 151, rgb(116, 188, 252), rgb(44, 137, 251), rgb(28, 112, 233), nil, "Settings", false, "!" },
		{ "Rewards", 129, 151, rgb(193, 138, 252), rgb(154, 71, 250), rgb(131, 53, 224), ICON.gift, nil, true, "4" },
	}
	for i, d in tiles do
		local name, x, y = d[1], d[2], d[3]
		local it = new("Frame", m, name, { LayoutOrder = i })
		at(it, x, y, 121, 120, MW, MH)
		local tile = new("TextButton", it, "Tile", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 0,
			BackgroundColor3 = BLACK,
			Size = UDim2.fromScale(1, 1),
		})
		corner(tile, 0.03)
		local fill = framed(tile, 121, 120, { { 4, WHITE, "Fill", 0.01 } })
		grad(fill, d[4], d[6], 0.55, d[5])
		if d[7] then
			image(it, "Icon", d[7], 8, -12, 105, 98, 121, 120).ZIndex = 2
		else
			need(it, d[8], 8, -12, 105, 98, 121, 120).ZIndex = 2
		end
		at(text(it, "Label", name, WHITE, 0.13), 2, 83.5, 117, 31, 121, 120).ZIndex = 2
		badge(it, 97, -16, 121, 120, d[10], d[9])
	end
end

-- Offers: right column, 3 offers step 198 (block x 1752..1920, y 200..750); each = Icon, OldPrice, Price, Timer, Badge
do
	local o = block(root, "Frame", "Offers", 1752, 200, 168, 550, 1)
	local OW, OH = 168, 190
	local function offer(i: number, oy: number)
		local f = new("Frame", o, "Offer" .. i, { LayoutOrder = i })
		at(f, 0, oy, OW, OH, 168, 550)
		return f
	end
	local function oldPrice(f, x, y, w, h, rx, ry, rs, tx, ty, ts, str, sx, sy, len, ang)
		local p = new("Frame", f, "OldPrice", {})
		at(p, x, y, w, h, OW, OH)
		image(p, "Robux", ICON.robux, rx, ry, rs, rs, w, h)
		at(text(p, "Text", str, WHITE, 0.09, nil, Enum.TextXAlignment.Left), tx, ty, 120, ts, w, h)
		local line = new("Frame", p, "Strike", { BackgroundTransparency = 0, BackgroundColor3 = rgb(252, 16, 20), Rotation = ang, ZIndex = 2 })
		at(line, sx - len / 2, sy - 2.5, len, 5, w, h)
		return p
	end
	-- rb = robux icon {x, y, size}, tb = text box {x, y, height} in the Price frame's px (the icon image has padding)
	local function price(f, x, y, w, h, rb, tb, str)
		local p = new("Frame", f, "Price", { ZIndex = 2 })
		at(p, x, y, w, h, OW, OH)
		local r = image(p, "Robux", ICON.robux, rb[1], rb[2], rb[3], rb[3], w, h)
		r.ImageColor3 = rgb(92, 240, 96) -- our white robux icon tinted to the reference's green price colour
		r.ZIndex = 2
		local t = text(p, "Text", str, WHITE, 0.09, nil, Enum.TextXAlignment.Left)
		at(t, tb[1], tb[2], 120, tb[3], w, h).ZIndex = 2
		grad(t, rgb(96, 242, 100), rgb(66, 214, 66))
		return p
	end
	local function timer(f, visible)
		local t = text(f, "Timer", "1d 21h", WHITE, 0.09)
		at(t, 5.5, 113.5, 140, 49, OW, OH)
		grad(t, rgb(232, 84, 84), rgb(204, 44, 48))
		t.Visible = visible
		t.ZIndex = 2
		return t
	end

	-- 1: currency pack, old 49 → 9 (origin y 200)
	local f1 = offer(1, 0)
	image(f1, "Icon", ICON.moneyX2, 16, 28, 132, 107, OW, OH)
	oldPrice(f1, 48, 7, 120, 49, 1, -4.5, 52, 47, -0.5, 58, "49", 59.5, 26.5, 117, 11.3)
	price(f1, 43, 122, 110, 42, { -5.5, -6, 54 }, { 44, -4.5, 51 }, "9")
	timer(f1, false)
	badge(f1, 3, 17, OW, OH, "!", true)

	-- 2: car, old 899 → 399 (origin y 398)
	local f2 = offer(2, 198)
	need(f2, "OfferCar", 10, 52, 136, 95, OW, OH)
	oldPrice(f2, 40, 4, 128, 47, -2, -5.5, 54, 46, 7.5, 48, "899", 60.5, 23, 121, 11.4)
	price(f2, 26, 129, 130, 40, { -5.5, -9, 54 }, { 38, -2.5, 45 }, "399")
	timer(f2, false)
	badge(f2, 3, 17, OW, OH, "!", true)

	-- 3: chest with a timer (origin y 596)
	local f3 = offer(3, 396)
	need(f3, "OfferChest", 11, 44, 130, 78, OW, OH)
	local op = oldPrice(f3, 48, 7, 120, 49, 1, -4.5, 52, 47, -0.5, 58, "", 59.5, 26.5, 117, 11.3)
	op.Visible = false
	price(f3, 43, 122, 110, 42, { -5.5, -6, 54 }, { 44, -4.5, 51 }, "").Visible = false
	timer(f3, true)
	badge(f3, 3, 17, OW, OH, "!", true)
end

-- Coins: icon 42×42 at (16, 897), yellow «1,142» (cap 34)
do
	local c = block(root, "Frame", "Coins", 16, 895, 220, 48, 0)
	image(c, "Icon", ICON.money, -8, -6, 58, 58, 220, 48)
	local a = text(c, "Amount", "1,142", WHITE, 0.07, nil, Enum.TextXAlignment.Left)
	at(a, 53, -0.5, 167, 50, 220, 48)
	grad(a, rgb(255, 246, 80), rgb(252, 234, 50))
end

-- Level: star (NEED) + «15», bar 372×30 (2 px black, 2 px light, grey back, blue fill), «120 / 420»
do
	local l = block(root, "Frame", "Level", 14, 958, 398, 48, 0)
	local LW, LH = 398, 48
	local bar = new("Frame", l, "Bar", { BackgroundTransparency = 0, BackgroundColor3 = BLACK })
	at(bar, 26, 4, 372, 30, LW, LH)
	corner(bar, 0.08)
	local back = framed(bar, 372, 30, { { 2, rgb(163, 163, 167), "Inner", 0.05 }, { 2, WHITE, "Back" } })
	grad(back, rgb(91, 91, 98), rgb(100, 100, 107))
	local fill = new("Frame", back, "Fill", { BackgroundTransparency = 0, BackgroundColor3 = WHITE, Size = UDim2.fromScale(120 / 420, 1) })
	grad(fill, rgb(110, 209, 253), rgb(12, 137, 199))
	at(text(l, "Text", "120 / 420", WHITE, 0.12), 26, 7.75, 372, 25.5, LW, LH).ZIndex = 2
	need(l, "LevelStar", 0, 0, 56, 48, LW, LH).ZIndex = 3
	at(text(l, "Number", "15", WHITE, 0.12), -4.5, 4.5, 54, 30, LW, LH).ZIndex = 4
end

-- Play: arrow (NEED, bobs) over a green 252×97 button (4 px dark green, 4 px light green, gradient), «PLAY!»
do
	local p = block(root, "Frame", "Play", 834, 818, 252, 164, 0.5)
	local PW, PH = 252, 164
	need(p, "PlayArrow", 102, 0, 46, 54, PW, PH)
	local b = new("TextButton", p, "Button", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		BackgroundColor3 = rgb(0, 40, 0),
	})
	at(b, 0, 67, 252, 97, PW, PH)
	corner(b, 0.06)
	local fill = framed(b, 252, 97, { { 4, rgb(112, 255, 122), "Inner", 0.04 }, { 4, WHITE, "Fill", 0.02 } })
	grad(fill, rgb(127, 227, 120), rgb(61, 188, 31))
	at(text(p, "Label", "PLAY!", WHITE, 0.08, rgb(6, 58, 0)), 0, 80.5, 252, 73, PW, PH).ZIndex = 2
end

-- ===== shop-video palette pass (ui 05.11, Daniil: «цветовая гамма как в видео магазина»): colours, gradients,
-- outlines and shine from Shared.UiTheme; layout/sizes untouched. Same code was applied to the place copy by hand
-- (execute_luau). Daniil's own edits are kept: the stud ImageLabels in tiles / PLAY, the green Coins gradient.
do
	local UI = require(game:GetService("ReplicatedStorage").Shared.UiTheme)
	local C, S, B = UI.Color, UI.Section, UI.Button
	local R = g.Root
	local function centre(o) -- AnchorPoint 0.5 (same visual place) so hover / press / appear scale from the centre
		local d = Vector2.new(0.5, 0.5) - o.AnchorPoint
		if d.Magnitude > 0 then
			o.AnchorPoint = Vector2.new(0.5, 0.5)
			o.Position = o.Position + UDim2.new(o.Size.X.Scale * d.X, o.Size.X.Offset * d.X, o.Size.Y.Scale * d.Y, o.Size.Y.Offset * d.Y)
		end
	end
	local function ink(o) -- every text outline → theme ink
		for _, s in o:GetDescendants() do
			if s:IsA("UIStroke") and s.Parent:IsA("TextLabel") and s.Color == Color3.new(0, 0, 0) then
				s.Color = C.Ink
			end
		end
	end
	local function badge(b)
		if b then
			b.BackgroundColor3 = B.Close.Edge
			UI.ApplyGradient(b.Fill, B.Close.Fill)
		end
	end
	centre(R) -- Root (1,1): the whole lobby pops in like the shop window
	-- menu tiles: white rim (video cards), section card gradient, shine
	local TILE = { Inventory = S.Orange, Shop = S.Pink, Settings = S.Turquoise, Rewards = S.Blue }
	for name, sec in TILE do
		local it = R.Menu:FindFirstChild(name)
		if it then
			centre(it)
			it.Tile.BackgroundColor3 = C.Edge
			UI.ApplyGradient(it.Tile.Fill, sec.Card)
			UI.Shine(it.Tile.Fill, 2, UI.ShineCfg.HalfButton)
			badge(it:FindFirstChild("Badge"))
			ink(it)
		end
	end
	-- offers: green price = shop buy green, timer / strike / badge = shop red X
	for _, o in R.Offers:GetChildren() do
		if o:IsA("Frame") then
			centre(o)
			local pr = o:FindFirstChild("Price")
			if pr then
				UI.ApplyGradient(pr.Text, B.Buy.Fill)
				pr.Robux.ImageColor3 = B.Buy.Fill[1]
			end
			local tm = o:FindFirstChild("Timer")
			if tm then
				UI.ApplyGradient(tm, B.Close.Fill)
			end
			local op = o:FindFirstChild("OldPrice")
			if op and op:FindFirstChild("Strike") then
				op.Strike.BackgroundColor3 = B.Close.Fill[2]
			end
			badge(o:FindFirstChild("Badge"))
			ink(o)
		end
	end
	ink(R.Coins)
	-- level: ink frame, light rim, navy back, blue → purple fill (the active tab pill)
	local L = R.Level
	L.Bar.BackgroundColor3 = C.Ink
	L.Bar.Inner.BackgroundColor3 = C.TextMuted
	UI.ApplyGradient(L.Bar.Inner.Back, { C.Panel, C.InkDeep })
	UI.ApplyGradient(L.Bar.Inner.Back.Fill, S.Blue.Pill, 0)
	ink(L)
	-- PLAY = the shop's green buy button (dark green edge, light rim, gradient) + shine
	local P = R.Play
	centre(P)
	P.Button.BackgroundColor3 = B.Buy.Edge
	P.Button.Inner.BackgroundColor3 = B.Buy.Light
	UI.ApplyGradient(P.Button.Inner.Fill, B.Buy.Fill)
	UI.Shine(P.Button.Inner.Fill, 2, UI.ShineCfg.HalfButton)
	P.Label.UIStroke.Color = B.Buy.TextStroke
end

if old then
	old:Destroy()
end
g.Parent = SG
return "KartLobby built"
