--!nonstrict
-- shop_build (ui, 05.11): ONE-TIME builder of StarterGui.KartShop — the shop window 1:1 with Daniil's video
-- reference (docs/references/shop/shop_01..08.png + shop_video.mkv; a pet game — layout/proportions/colours/badges/
-- animations taken from it, content is ours: Cases / Coins / VIP).
-- Every number is in px of the reference game viewport (1295×826 = screenshot minus its (10,14) window border).
-- The whole Window is built in Offset px at that reference size and scaled by Window.UIScale
-- (client: Scale = min(screenW/1295, screenH/826)), so strokes, text sizes and the scrollbar scale together.
-- Run in Studio Edit (command bar / MCP execute_luau). After that Daniil edits KartShop by hand (Ctrl+S);
-- src/client/KartShop.client.luau only opens/closes, scrolls, animates and writes prices from ProductConfig.
-- Icons: only Daniil's own (AnimeTycoon). Missing ones = ImageLabel "NEED_ICON_<what>" (empty Image, faint box);
-- missing textures = "NEED_TEXTURE_<what>". Nothing is uploaded to Roblox.
-- SAFE: an existing KartShop is NOT replaced unless FORCE = true (that would erase Daniil's edits).
local FORCE = false

local SG = game:GetService("StarterGui")
local W, H = 1295, 826
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local FONT = Font.fromEnum(Enum.Font.FredokaOne) -- the reference font is a rounded heavy (Fredoka One look)

local ICON = { -- AnimeTycoon assets (src/client/ui/hud|shop/assets.luau)
	shop = "rbxassetid://119325325993830", -- hud.shop
	robux = "rbxassetid://88261939855261", -- shop.robux
}

-- section look (sampled with a pipette on the reference): Cases = Rerolls, Coins = Cash, VIP = Gamepasses
local SECTIONS = {
	{
		id = "Cases", title = "Cases", header = rgb(119, 232, 230), pill = rgb(122, 232, 228),
		card = { rgb(108, 200, 205), rgb(72, 155, 185), rgb(44, 117, 180) }, outline = rgb(20, 45, 80),
		cards = {
			{ name = "Case 1", desc = "[stub] case description", icon = "Case1" },
			{ name = "Case 2", desc = "[stub] case description", icon = "Case2", badge = "POPULAR", badgeOn = false },
			{ name = "Case 3", desc = "[stub] case description", icon = "Case3", badge = "BEST VALUE", badgeOn = false },
		},
	},
	{
		id = "Coins", title = "Coins", header = rgb(165, 240, 75), pill = rgb(150, 232, 80),
		card = { rgb(166, 242, 77), rgb(123, 209, 66), rgb(59, 168, 44) }, outline = rgb(25, 60, 20),
		cards = {
			{ name = "??? Coins", desc = "[stub] +??? coins", icon = "Coins1" },
			{ name = "??? Coins", desc = "[stub] +??? coins", icon = "Coins2", badge = "POPULAR", badgeOn = true },
			{ name = "??? Coins", desc = "[stub] +??? coins", icon = "Coins3", badge = "BEST VALUE", badgeOn = true },
		},
	},
	{
		id = "VIP", title = "VIP", header = rgb(245, 205, 95), pill = rgb(240, 214, 105), tall = true,
		card = { rgb(240, 205, 100), rgb(228, 150, 75), rgb(224, 100, 60) }, outline = rgb(105, 48, 25),
		cards = { { name = "VIP", desc = "[stub] VIP perks", icon = "VIP" } },
	},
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
local function at(o: GuiObject, x: number, y: number, w: number, h: number)
	o.Position = UDim2.fromOffset(x, y)
	o.Size = UDim2.fromOffset(w, h)
	return o
end
local function corner(o: Instance, r: number)
	new("UICorner", o, "UICorner", { CornerRadius = UDim.new(0, r) })
end
local function stroke(o: Instance, t: number, col: Color3, tr: number?, name: string?)
	return new("UIStroke", o, name or "UIStroke", {
		Color = col, Thickness = t, Transparency = tr or 0, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = o:IsA("TextLabel") and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border,
	})
end
local function vgrad(o: Instance, c0: Color3, c1: Color3, c2: Color3?)
	local seq = c2 and ColorSequence.new({
		ColorSequenceKeypoint.new(0, c0), ColorSequenceKeypoint.new(0.5, c1), ColorSequenceKeypoint.new(1, c2),
	}) or ColorSequence.new(c0, c1)
	return new("UIGradient", o, "UIGradient", { Rotation = 90, Color = seq })
end
local function text(parent: Instance, name: string, str: string, size: number, col: Color3, st: number, scol: Color3, xa)
	local t = new("TextLabel", parent, name, {
		FontFace = FONT, Text = str, TextSize = size, TextColor3 = col,
		TextXAlignment = xa or Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
	})
	stroke(t, st, scol)
	return t
end
-- dot pattern of the reference (overlay, pill, cards): we have no such texture yet
local function dots(parent: Instance, r: number?, tr: number?)
	local d = new("ImageLabel", parent, "NEED_TEXTURE_Dots", {
		Size = UDim2.fromScale(1, 1), Image = "", ImageTransparency = tr or 0.85,
		ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(28, 28),
	})
	d:SetAttribute("NeedTexture", "white dot grid, ~6 px dots every 28 px, transparent bg")
	if r then
		corner(d, r)
	end
	return d
end
local function need(parent: Instance, what: string, x, y, w, h)
	local i = new("ImageLabel", parent, "NEED_ICON_" .. what, {
		Image = "", ScaleType = Enum.ScaleType.Fit, BackgroundTransparency = 0.8, BackgroundColor3 = WHITE,
	})
	i:SetAttribute("NeedIcon", what)
	corner(i, 14)
	return at(i, x, y, w, h)
end

-- green Robux price button (ref: 219×50, r 12, gradient (142,232,88)→(71,176,73), dark green edge)
local function buyButton(parent: Instance, x, y, w, h)
	local b = new("TextButton", parent, "Buy", {
		Text = "", AutoButtonColor = false, BackgroundTransparency = 0, BackgroundColor3 = WHITE,
	})
	at(b, x, y, w, h)
	corner(b, 12)
	vgrad(b, rgb(145, 232, 88), rgb(110, 204, 75), rgb(70, 176, 72))
	stroke(b, 2, rgb(35, 85, 35))
	local g = new("Frame", b, "Group", { Size = UDim2.fromScale(1, 1) })
	new("UIListLayout", g, "UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder,
	})
	new("ImageLabel", g, "Robux", { Image = ICON.robux, Size = UDim2.fromOffset(25, 25), LayoutOrder = 1, ScaleType = Enum.ScaleType.Fit })
	local p = text(g, "Price", "0", 26, WHITE, 2, rgb(30, 80, 30))
	p.LayoutOrder = 2
	p.AutomaticSize = Enum.AutomaticSize.X
	p.Size = UDim2.fromOffset(0, 30)
	return b
end

-- one card: CanvasGroup (fade/scale/tilt as one piece) with a 10 px margin so the badge and hover stroke fit
local M = 10
local function card(parent: Instance, S, C, idx: number, x: number, y: number)
	local cw, ch = 269, S.tall and 335 or 317
	local g = new("CanvasGroup", parent, "Card_" .. idx, { GroupTransparency = 0 })
	at(g, x - M, y - M, cw + 2 * M, ch + 2 * M)
	g:SetAttribute("Product", S.id .. "." .. idx) -- ProductConfig key (ShopCases[1], ShopCoins[2], VIP)
	new("UIScale", g, "UIScale")
	local b = new("Frame", g, "Body", { BackgroundTransparency = 0, BackgroundColor3 = WHITE })
	at(b, M, M, cw, ch)
	corner(b, 18)
	vgrad(b, S.card[1], S.card[2], S.card[3])
	stroke(b, 2.5, S.outline, 0, "Outline")
	dots(b, 18, 0.88)
	if S.tall then
		need(b, C.icon, 52, 22, 165, 150)
		text(b, "Title", C.name, 33, WHITE, 2.5, S.outline).Position = UDim2.fromOffset(5, 190)
		b.Title.Size = UDim2.fromOffset(cw - 10, 36)
		at(text(b, "Desc", C.desc, 14, WHITE, 1.5, S.outline), 5, 232, cw - 10, 16)
		buyButton(b, 25, 268, 219, 50)
	else
		need(b, C.icon, 60, 22, 150, 140)
		at(text(b, "Title", C.name, 31, WHITE, 2.5, S.outline), 5, 178, cw - 10, 34)
		at(text(b, "Desc", C.desc, 13, WHITE, 1.5, S.outline), 5, 220, cw - 10, 16)
		buyButton(b, 25, 252, 219, 50)
	end
	if C.badge then -- red ribbon on the top-right corner (ref 148×28, flush with the card top, 5 px past the edge)
		local bd = new("Frame", g, "Badge", { BackgroundTransparency = 0, BackgroundColor3 = rgb(204, 38, 53), Visible = C.badgeOn, ZIndex = 3 })
		at(bd, M + cw - 143, M - 1, 148, 28)
		corner(bd, 5)
		stroke(bd, 2, rgb(120, 20, 30))
		local t = text(bd, "Text", C.badge, 17, rgb(255, 232, 150), 1.5, rgb(110, 15, 25))
		t.Size, t.ZIndex = UDim2.fromScale(1, 1), 4
	end
	return g
end

------------------------------------------------------------------------------------------------------------------
local old = SG:FindFirstChild("KartShop")
if old then
	if not FORCE then
		error("[shop_build] StarterGui.KartShop exists — set FORCE = true to rebuild (erases manual edits)")
	end
	old:Destroy()
end

local gui = new("ScreenGui", nil, "KartShop", {
	Enabled = false, IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 20,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
new("BindableEvent", gui, "Open") -- Open:Fire("Coins") from any client script opens the shop (optional section)
new("BindableEvent", gui, "Close")

-- full-screen darkening + dot pattern, the scene shows through (ref overlay ≈ (18,40,65) over the sky)
local dim = new("Frame", gui, "Dim", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.3, BackgroundColor3 = rgb(8, 18, 45) })
dots(dim, nil, 0.9)

local win = new("Frame", gui, "Window", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
win.Size = UDim2.fromOffset(W, H)
local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(W, H)
new("UIScale", win, "UIScale", { Scale = math.min(vp.X / W, vp.Y / H) })

-- left column: logo + SHOP + tabs
local left = new("CanvasGroup", win, "Left")
at(left, 0, 0, 300, H)
new("ImageLabel", left, "Logo", { Image = ICON.shop, ScaleType = Enum.ScaleType.Fit, Position = UDim2.fromOffset(30, 69), Size = UDim2.fromOffset(87, 76) })
at(text(left, "Title", "SHOP", 60, WHITE, 2.5, rgb(20, 20, 35), Enum.TextXAlignment.Left), 127, 76, 170, 62)

local tabs = new("Frame", left, "Tabs")
at(tabs, 28, 182, 252, 76.3 * 3)
tabs:SetAttribute("ActiveTextSize", 30)
tabs:SetAttribute("ActiveTextX", 38)
local pill = new("Frame", tabs, "Pill", { BackgroundTransparency = 0, BackgroundColor3 = SECTIONS[1].pill, ZIndex = 1 })
at(pill, 0, 0, 252, 69)
corner(pill, 18)
new("UIGradient", pill, "UIGradient", {
	Color = ColorSequence.new(WHITE, rgb(150, 150, 150)),
	Transparency = NumberSequence.new(0, 0.35),
})
stroke(pill, 2.5, WHITE, 0.35)
dots(pill, 18, 0.85).ZIndex = 1
for i, S in SECTIONS do
	local t = new("TextButton", tabs, "Tab_" .. S.id, { Text = "", AutoButtonColor = false, ZIndex = 2 })
	at(t, 0, (i - 1) * 76.3, 252, 69)
	t:SetAttribute("Section", "Section_" .. S.id)
	t:SetAttribute("PillColor", S.pill)
	local hv = new("Frame", t, "Hover", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 2 })
	corner(hv, 18)
	local active = i == 1
	local l = text(t, "Label", S.title, active and 30 or 26, active and WHITE or rgb(205, 205, 222), 2, rgb(25, 25, 42), Enum.TextXAlignment.Left)
	l.ZIndex = 3
	at(l, active and 38 or 26, 0, 210, 69)
end

-- red X (ref 63×63 @ 1205,29)
local closeG = new("CanvasGroup", win, "Close")
at(closeG, 1200, 24, 73, 73)
local cb = new("TextButton", closeG, "Button", { Text = "", AutoButtonColor = false, BackgroundTransparency = 0, BackgroundColor3 = WHITE })
at(cb, 5, 5, 63, 63)
corner(cb, 14)
vgrad(cb, rgb(248, 108, 110), rgb(210, 56, 64))
stroke(cb, 2.5, rgb(90, 20, 30))
local x = text(cb, "X", "X", 48, WHITE, 3, rgb(90, 20, 30))
at(x, 0, 1, 63, 63)

-- ONE vertical scroll with all sections in a row (ref 308..1178 × 30..798)
local CONTENT_H = 1290
local sc = new("ScrollingFrame", win, "Scroll", {
	ScrollBarThickness = 5, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.55,
	CanvasSize = UDim2.fromOffset(0, CONTENT_H), ScrollingDirection = Enum.ScrollingDirection.Y,
	VerticalScrollBarInset = Enum.ScrollBarInset.None, ElasticBehavior = Enum.ElasticBehavior.Never, Selectable = false,
})
at(sc, 308, 30, 870, 768)
local content = new("Frame", sc, "Content")
at(content, 0, 0, 870, CONTENT_H)

local CARD_X = { 13, 295, 578 }
local y = 15
for i, S in SECTIONS do
	local cardH = S.tall and 335 or 317
	local sec = new("Frame", content, "Section_" .. S.id)
	at(sec, 0, y, 870, 61 + cardH)
	sec:SetAttribute("Tab", "Tab_" .. S.id)
	local hd = new("Frame", sec, "Header")
	at(hd, 0, 0, 870, 50)
	at(text(hd, "Title", S.title, 40, S.header, 2, rgb(20, 20, 35), Enum.TextXAlignment.Left), 14, 0, 320, 50)
	at(new("Frame", hd, "Line", { BackgroundTransparency = 0.7, BackgroundColor3 = WHITE }), 347, 23, 500, 3)
	for j, C in S.cards do
		card(sec, S, C, j, CARD_X[j], 61)
	end
	y += 61 + cardH + 29
end

gui.Parent = SG
return ("[shop_build] KartShop built, content %d px, last section ends at %d"):format(CONTENT_H, y - 29)
