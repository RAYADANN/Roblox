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
-- missing textures = "NEED_TEXTURE_<what>" (dots = Daniil's rbxassetid://82527333109471, see polish pass). Nothing is uploaded to Roblox.
-- SAFE: an existing KartShop is NOT replaced unless FORCE = true (that would erase Daniil's edits).
local FORCE = false -- (ui 05.11: true was used once to replace the first Cases/Coins/VIP draft)

local SG = game:GetService("StarterGui")
-- palette from the shared theme (ui 05.11): src/shared/UiTheme.luau — the values there = what this builder had
local UI = require(game:GetService("ReplicatedStorage").Shared.UiTheme)
local UC, UB = UI.Color, UI.Button
local W, H = 1295, 826
local rgb = Color3.fromRGB
local WHITE = UC.White
local FONT = Font.fromEnum(Enum.Font.FredokaOne) -- the reference font is a rounded heavy (Fredoka One look)

local ICON = { -- AnimeTycoon assets (src/client/ui/hud|shop/assets.luau)
	shop = "rbxassetid://119325325993830", -- hud.shop
	robux = "rbxassetid://88261939855261", -- shop.robux
}

-- sections in scroll order (Daniil 05.11): Bundles (Limited), Cases, Coins, VIP. ui-fix 06.11: the fix pass at the end
-- moves VIP («Game Passes») first and restyles Bundle / Case / VIP cards bright, with dots. Window/tabs/Coins = the pet-shop video;
-- Bundle / Case / VIP cards = docs/references/shop/card_bundle.png / card_case.png / card_vip.png (Kart Arena look).
local SECTIONS = {
	{ id = "Bundles", title = "Bundles", pill = rgb(129, 194, 250) }, -- its header is «~ Limited ~» (card_bundle.png)
	{ id = "Cases", title = "Cases", header = rgb(255, 92, 80), pill = rgb(235, 70, 60) },
	{
		id = "Coins", title = "Coins", header = UI.Section.Green.Header, pill = rgb(150, 232, 80),
		card = UI.Section.Green.Card, outline = UI.Section.Green.Outline,
		cards = {
			{ name = "??? Coins", desc = "[stub] +??? coins", icon = "Coins1" },
			{ name = "??? Coins", desc = "[stub] +??? coins", icon = "Coins2", badge = "POPULAR" },
			{ name = "??? Coins", desc = "[stub] +??? coins", icon = "Coins3", badge = "BEST VALUE" },
		},
	},
	{ id = "VIP", title = "VIP", header = rgb(255, 205, 70), pill = rgb(240, 214, 105) },
}
local GOTHAM = Font.fromEnum(Enum.Font.GothamBlack) -- Kart Arena cards (same font as KartLobby)
local GOTHAM_I = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
local BLACK = Color3.new(0, 0, 0)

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
local function text(parent: Instance, name: string, str: string, size: number, col: Color3, st: number, scol: Color3, xa, font)
	local t = new("TextLabel", parent, name, {
		FontFace = font or FONT, Text = str, TextSize = size, TextColor3 = col,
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
	vgrad(b, UB.Buy.Fill[1], UB.Buy.Fill[2], UB.Buy.Fill[3])
	stroke(b, 2, UB.Buy.Edge)
	local g = new("Frame", b, "Group", { Size = UDim2.fromScale(1, 1) })
	new("UIListLayout", g, "UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder,
	})
	new("ImageLabel", g, "Robux", { Image = ICON.robux, Size = UDim2.fromOffset(25, 25), LayoutOrder = 1, ScaleType = Enum.ScaleType.Fit })
	local p = text(g, "Price", "0", 26, WHITE, 2, UB.Buy.TextStroke)
	p.LayoutOrder = 2
	p.AutomaticSize = Enum.AutomaticSize.X
	p.Size = UDim2.fromOffset(0, 30)
	return b
end

-- card shell: CanvasGroup (fade/scale/tilt as one piece) with a 10 px margin so badges, glows and the hover edge fit
local M = 10
local function shell(parent: Instance, name: string, x: number, y: number, w: number, h: number)
	local g = new("CanvasGroup", parent, name)
	at(g, x - M, y - M, w + 2 * M, h + 2 * M)
	new("UIScale", g, "UIScale")
	local b = new("Frame", g, "Body", { BackgroundTransparency = 0, BackgroundColor3 = WHITE })
	at(b, M, M, w, h)
	return g, b
end
local function texture(parent: Instance, what: string, note: string, r: number?)
	local d = new("ImageLabel", parent, "NEED_TEXTURE_" .. what, { Size = UDim2.fromScale(1, 1), Image = "", ScaleType = Enum.ScaleType.Crop })
	d:SetAttribute("NeedTexture", note)
	if r then
		corner(d, r)
	end
	return d
end

-- ===== Coins card = "Cash" of the video (269×317, r 18, green gradient, dots, red ribbon badge) =====
local function coinCard(parent: Instance, S, C, idx: number, x: number, y: number)
	local cw, ch = 269, 317
	local g, b = shell(parent, "Card_" .. idx, x, y, cw, ch)
	corner(b, 18)
	vgrad(b, S.card[1], S.card[2], S.card[3])
	stroke(b, 2.5, S.outline, 0, "Outline")
	dots(b, 18, 0.88)
	need(b, C.icon, 60, 22, 150, 140)
	at(text(b, "Title", C.name, 31, WHITE, 2.5, S.outline), 5, 178, cw - 10, 34)
	at(text(b, "Desc", C.desc, 13, WHITE, 1.5, S.outline), 5, 220, cw - 10, 16)
	buyButton(b, 25, 252, 219, 50):SetAttribute("Product", "Coins." .. idx)
	if C.badge then -- red ribbon on the top-right corner (ref 148×28, flush with the card top, 5 px past the edge)
		local bd = new("Frame", g, "Badge", { BackgroundTransparency = 0, BackgroundColor3 = UC.RibbonRed, ZIndex = 3 })
		at(bd, M + cw - 143, M - 1, 148, 28)
		corner(bd, 5)
		stroke(bd, 2, UC.RibbonEdge)
		local t = text(bd, "Text", C.badge, 17, UC.RibbonText, 1.5, rgb(110, 15, 25))
		t.Size, t.ZIndex = UDim2.fromScale(1, 1), 4
	end
	return g
end

-- ===== Kart Arena parts (card_*.png): every number = px of that png × K (card 858 px → our 835 px row) =====
local K = 835 / 858
local function atK(o: GuiObject, x, y, w, h)
	return at(o, x * K, y * K, w * K, h * K)
end
local function tK(parent, name, str, size, col, st, xa, font)
	return text(parent, name, str, size * K, col, st, BLACK, xa, font or GOTHAM)
end
-- big green (or rainbow) Robux button with a soft glow; white Robux icon + price, black outlines
local function priceK(parent: Instance, name: string, x, y, w, h, tsize: number, rainbow: boolean?)
	if not rainbow then
		local glow = new("Frame", parent, name .. "Glow", { BackgroundTransparency = 0.72, BackgroundColor3 = rgb(70, 255, 60) })
		atK(glow, x - 5, y - 5, w + 10, h + 10)
		corner(glow, 10)
	end
	local b = new("TextButton", parent, name, { Text = "", AutoButtonColor = false, BackgroundTransparency = 0, BackgroundColor3 = WHITE })
	atK(b, x, y, w, h)
	corner(b, 6)
	if rainbow then
		new("UIGradient", b, "UIGradient", {
			Rotation = 0,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, rgb(255, 80, 60)), ColorSequenceKeypoint.new(0.25, rgb(255, 200, 60)),
				ColorSequenceKeypoint.new(0.5, rgb(130, 226, 86)), ColorSequenceKeypoint.new(0.75, rgb(90, 160, 255)),
				ColorSequenceKeypoint.new(1, rgb(205, 90, 255)),
			}),
		})
	else
		vgrad(b, rgb(80, 252, 75), rgb(23, 172, 0))
	end
	if rainbow then
		stroke(b, 3, rgb(128, 40, 30))
	else
		stroke(b, 3, rgb(12, 86, 0))
	end
	local grp = new("Frame", b, "Group", { Size = UDim2.fromScale(1, 1) })
	new("UIListLayout", grp, "UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local ic = h * 0.78 * K -- our Robux png has a transparent margin
	new("ImageLabel", grp, "Robux", { Image = ICON.robux, Size = UDim2.fromOffset(ic, ic), LayoutOrder = 1, ScaleType = Enum.ScaleType.Fit })
	local p = tK(grp, "Price", "0", tsize, WHITE, 3)
	p.LayoutOrder, p.AutomaticSize, p.Size = 2, Enum.AutomaticSize.X, UDim2.fromOffset(0, h * K)
	return b
end
-- blue square gift button (white gift glyph: NEED_ICON_GiftWhite)
local function giftK(parent: Instance, name: string, x, y, w, h)
	local b = new("TextButton", parent, name, { Text = "", AutoButtonColor = false, BackgroundTransparency = 0, BackgroundColor3 = WHITE })
	atK(b, x, y, w, h)
	corner(b, 5)
	vgrad(b, UB.Gift.Fill[1], UB.Gift.Fill[2])
	stroke(b, 3, UB.Gift.Edge)
	local i = need(b, "GiftWhite", 0, 0, 1, 1)
	i.Image = "rbxassetid://75637736664555"
	i.BackgroundTransparency = 1
	i.Position, i.Size, i.AnchorPoint = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.6, 0.6), Vector2.new(0.5, 0.5)
	return b
end
local function endsK(b: Frame, y: number, ySub: number, size: number, subSize: number)
	atK(tK(b, "EndsIn", "Ends in: 1d 21h", size, rgb(255, 58, 58), 3, Enum.TextXAlignment.Right), 440, y, 402, size + 4)
	atK(tK(b, "LimitedTime", "Limited Time", subSize, WHITE, 2.5, Enum.TextXAlignment.Right, GOTHAM_I), 520, ySub, 322, subSize + 4)
end

-- Bundle (card_bundle.png: card 858×278 @ 8,48; «~ Limited ~» above it)
local function bundleCard(sec: Frame, y: number)
	local w, h = 858, 278
	local g, b = shell(sec, "Card_1", 13, y, w * K, h * K)
	corner(b, 10)
	vgrad(b, rgb(235, 235, 235), rgb(150, 150, 150), rgb(60, 60, 60))
	stroke(b, 4, BLACK, 0, "Outline")
	local vig = new("Frame", b, "Vignette", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = rgb(40, 40, 40) })
	corner(vig, 10)
	new("UIGradient", vig, "UIGradient", { Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 0.1),
	}) })
	texture(b, "Smoke", "grey smoke wisps over the card (card_bundle.png)", 10)
	atK(tK(b, "Title", "[stub] Bundle Name", 36, WHITE, 3, Enum.TextXAlignment.Left), 19, 22, 420, 40)
	endsK(b, 24, 68, 34, 24)
	need(b, "BundleKart", 62 * K, 64 * K, 180 * K, 165 * K)
	atK(tK(b, "KartName", "[stub] Kart name", 19, WHITE, 2.5, nil, GOTHAM_I), 30, 226, 250, 24)
	atK(tK(b, "Plus", "+", 58, WHITE, 3.5), 266, 116, 60, 64)
	need(b, "BundleKillFx", 337 * K, 67 * K, 190 * K, 160 * K)
	atK(tK(b, "FxName", "[stub] Kill effect name", 19, WHITE, 2.5, nil, GOTHAM_I), 307, 226, 250, 24)
	giftK(b, "Gift", 595, 202, 66, 65):SetAttribute("Product", "Bundle.1")
	priceK(b, "Buy", 669, 202, 174, 65, 44):SetAttribute("Product", "Bundle.1")
	return g
end

-- Case (card_case.png: card 858×322 @ 6,6)
local SLOTS = { -- x, y, size, border, fill top, fill bottom, percent colour
	{ 244, 106, 110, rgb(126, 183, 255), rgb(30, 50, 90), rgb(60, 110, 200), WHITE },
	{ 362, 106, 110, rgb(211, 143, 255), rgb(55, 35, 95), rgb(130, 80, 200), WHITE },
	{ 481, 106, 110, rgb(255, 214, 115), rgb(75, 60, 35), rgb(160, 120, 45), WHITE },
	{ 599, 106, 110, rgb(242, 98, 98), rgb(70, 25, 25), rgb(150, 45, 45), WHITE },
	{ 718, 94, 124, nil, nil, nil, rgb(255, 220, 40) }, -- rainbow
}
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 80, 60)), ColorSequenceKeypoint.new(0.25, rgb(255, 200, 60)),
	ColorSequenceKeypoint.new(0.5, rgb(130, 226, 86)), ColorSequenceKeypoint.new(0.75, rgb(70, 150, 255)),
	ColorSequenceKeypoint.new(1, rgb(205, 90, 255)),
})
local function caseCard(sec: Frame, y: number)
	local w, h = 858, 322
	local g, b = shell(sec, "Card_1", 13, y, w * K, h * K)
	corner(b, 8)
	vgrad(b, rgb(18, 2, 2), rgb(95, 8, 5), rgb(220, 60, 5))
	stroke(b, 4, BLACK, 0, "Outline")
	texture(b, "Fire", "dark-red fire / flames rising from the bottom (card_case.png)", 8)
	atK(tK(b, "Title", "[stub] Case Name", 38, WHITE, 3, Enum.TextXAlignment.Left), 29, 18, 420, 44)
	endsK(b, 28, 62, 32, 22)
	need(b, "Case", 24 * K, 59 * K, 212 * K, 186 * K)
	local rw = new("Frame", b, "Rewards")
	rw.Size = UDim2.fromScale(1, 1)
	for i, S in SLOTS do
		local x, yy, s = S[1], S[2], S[3]
		local f = new("Frame", rw, "Slot" .. i, { BackgroundTransparency = 0, BackgroundColor3 = WHITE })
		atK(f, x, yy, s, s)
		corner(f, 4)
		if S[4] then
			vgrad(f, S[5], S[6])
			stroke(f, 3.5, S[4], 0, "Rarity")
		else
			new("UIGradient", f, "UIGradient", { Rotation = 45, Color = RAINBOW, Transparency = NumberSequence.new(0.25) })
			local st = stroke(f, 4, WHITE, 0, "Rarity")
			new("UIGradient", st, "UIGradient", { Rotation = 45, Color = RAINBOW })
		end
		local ic = need(f, "CaseKart" .. i, 0, 0, 1, 1)
		ic.Position, ic.Size, ic.AnchorPoint = UDim2.fromScale(0.5, 0.45), UDim2.fromScale(0.82, 0.82), Vector2.new(0.5, 0.5)
		local p = tK(f, "Chance", "??%", 24, S[7], 2.5, Enum.TextXAlignment.Right)
		p.AnchorPoint, p.Position, p.Size = Vector2.new(1, 1), UDim2.new(1, -4, 1, -2), UDim2.fromScale(0.9, 0.3)
	end
	-- three [gift][price] pairs: x10 (rainbow), x3, x1  → ProductConfig.ShopCases[1..3]
	local PAIRS = { { 122, 188, 163, "x10", true }, { 366, 433, 161, "x3" }, { 612, 679, 161, "x1" } }
	for i, P in PAIRS do
		local key = "Cases." .. i
		giftK(b, "Gift_" .. P[4], P[1], 245, 60, 60):SetAttribute("Product", key)
		priceK(b, "Buy_" .. P[4], P[2], 245, P[3], 60, 40, P[5]):SetAttribute("Product", key)
		local l = atK(tK(b, "Count_" .. P[4], P[4], 20, WHITE, 2.5, Enum.TextXAlignment.Right, GOTHAM_I), P[2] + P[3] - 64, 232, 62, 24)
		l.ZIndex = 3
	end
	return g
end

-- VIP (card_vip.png: card 860×340 @ 6,5)
local function vipCard(sec: Frame, y: number)
	local w, h = 860, 340
	local g, b = shell(sec, "Card_1", 13, y, w * K, h * K)
	corner(b, 8)
	b.BackgroundColor3 = rgb(30, 24, 20)
	b.ClipsDescendants = true -- the light behind the kart stays inside the card
	stroke(b, 3.5, rgb(255, 215, 100), 0, "Outline")
	local rays = texture(b, "Rays", "soft golden light rays behind the kart (card_vip.png)")
	rays.AnchorPoint, rays.Position, rays.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(224 * K, 185 * K), UDim2.fromOffset(440 * K, 440 * K)
	local glow = new("Frame", b, "RaysGlow", { BackgroundTransparency = 0, BackgroundColor3 = rgb(120, 95, 45), AnchorPoint = Vector2.new(0.5, 0.5) })
	glow.Position, glow.Size = UDim2.fromOffset(224 * K, 185 * K), UDim2.fromOffset(440 * K, 440 * K)
	corner(glow, 220 * K)
	new("UIGradient", glow, "UIGradient", { Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1),
	}) })
	need(b, "VIPKart", 79 * K, 70 * K, 295 * K, 255 * K)
	local t = atK(tK(b, "Title", "VIP Pass", 78, WHITE, 4.5, Enum.TextXAlignment.Left), 384, 24, 440, 78)
	t.UIStroke.Color = rgb(45, 28, 5)
	new("UIGradient", t, "UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 228, 80), rgb(255, 150, 20)) })
	local LINES = { { "+VIP Kart", rgb(255, 200, 60) }, { "+50% Coins", WHITE }, { "+VIP Chat Tag", WHITE }, { "+VIP Name Tag", WHITE } }
	for i, L in LINES do
		atK(tK(b, "Perk" .. i, L[1], 28, L[2], 2.5, Enum.TextXAlignment.Left), 404, 98 + (i - 1) * 36, 420, 32)
	end
	giftK(b, "Gift", 494, 253, 70, 67):SetAttribute("Product", "VIP.1")
	priceK(b, "Buy", 572, 253, 257, 67, 46):SetAttribute("Product", "VIP.1")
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
local dim = new("Frame", gui, "Dim", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = UI.Alpha.Dim, BackgroundColor3 = UC.InkDeep })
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
at(text(left, "Title", "SHOP", 60, WHITE, 2.5, UC.Ink, Enum.TextXAlignment.Left), 127, 76, 170, 62)

local tabs = new("Frame", left, "Tabs")
at(tabs, 28, 182, 252, 76.3 * #SECTIONS)
tabs:SetAttribute("ActiveTextSize", 30)
tabs:SetAttribute("ActiveTextX", 38)
local pill = new("Frame", tabs, "Pill", { BackgroundTransparency = 0, BackgroundColor3 = SECTIONS[1].pill, ZIndex = 1 })
at(pill, 0, 0, 252, 69)
corner(pill, 18)
new("UIGradient", pill, "UIGradient", {
	Color = ColorSequence.new(WHITE, rgb(150, 150, 150)),
	Transparency = NumberSequence.new(0, 0.35),
})
stroke(pill, 2.5, UC.Edge, UI.Alpha.Edge)
dots(pill, 18, 0.85).ZIndex = 1
for i, S in SECTIONS do
	local t = new("TextButton", tabs, "Tab_" .. S.id, { Text = "", AutoButtonColor = false, ZIndex = 2 })
	at(t, 0, (i - 1) * 76.3, 252, 69)
	t:SetAttribute("Section", "Section_" .. S.id)
	t:SetAttribute("PillColor", S.pill)
	local hv = new("Frame", t, "Hover", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 2 })
	corner(hv, 18)
	local active = i == 1
	local l = text(t, "Label", S.title, active and 30 or 26, active and WHITE or UC.TextMuted, 2, rgb(25, 25, 42), Enum.TextXAlignment.Left)
	l.ZIndex = 3
	at(l, active and 38 or 26, 0, 210, 69)
end

-- red X (ref 63×63 @ 1205,29)
local closeG = new("CanvasGroup", win, "Close")
at(closeG, 1200, 24, 73, 73)
local cb = new("TextButton", closeG, "Button", { Text = "", AutoButtonColor = false, BackgroundTransparency = 0, BackgroundColor3 = WHITE })
at(cb, 5, 5, 63, 63)
corner(cb, 14)
vgrad(cb, UB.Close.Fill[1], UB.Close.Fill[2])
stroke(cb, 2.5, UB.Close.Edge)
local x = text(cb, "X", "X", 48, WHITE, 3, UB.Close.TextStroke)
at(x, 0, 1, 63, 63)

-- ONE vertical scroll with all sections in a row (ref 308..1178 × 30..798)
local sc = new("ScrollingFrame", win, "Scroll", {
	ScrollBarThickness = 5, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.55,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	VerticalScrollBarInset = Enum.ScrollBarInset.None, ElasticBehavior = Enum.ElasticBehavior.Never, Selectable = false,
})
at(sc, 308, 30, 870, 768)
local content = new("Frame", sc, "Content")
at(content, 0, 0, 870, 1000)

local CARD_X = { 13, 295, 578 }
local y = 15
for _, S in SECTIONS do
	local sec = new("Frame", content, "Section_" .. S.id)
	sec:SetAttribute("Tab", "Tab_" .. S.id)
	local hd = new("Frame", sec, "Header")
	local cardY, cardH
	if S.id == "Bundles" then -- «~ Limited ~» centred above the card (card_bundle.png: 27 px text, card 43 px lower)
		at(hd, 13, 0, 835, 40)
		at(text(hd, "Title", "~ Limited ~", 30 * 835 / 858, WHITE, 3, BLACK, nil, GOTHAM), 0, 0, 835, 40)
		cardY = 44
		cardH = bundleCard(sec, cardY).Size.Y.Offset - 20
	else
		at(hd, 0, 0, 870, 50)
		at(text(hd, "Title", S.title, 40, S.header, 2, UC.Ink, Enum.TextXAlignment.Left), 14, 0, 320, 50)
		at(new("Frame", hd, "Line", { BackgroundTransparency = 0.7, BackgroundColor3 = WHITE }), 347, 23, 500, 3)
		cardY = 61
		if S.id == "Cases" then
			cardH = caseCard(sec, cardY).Size.Y.Offset - 20
		elseif S.id == "VIP" then
			cardH = vipCard(sec, cardY).Size.Y.Offset - 20
		else
			for j, C in S.cards do
				coinCard(sec, S, C, j, CARD_X[j], cardY)
			end
			cardH = 317
		end
	end
	at(sec, 0, y, 870, cardY + cardH)
	y += cardY + cardH + 29
end
local CONTENT_H = y - 29 + 70
sc.CanvasSize = UDim2.fromOffset(0, CONTENT_H)
content.Size = UDim2.fromOffset(870, CONTENT_H)

-- ===== polish pass (ui 05.11, 2nd task): Daniil's dot texture, shine overlays, centred anchors, animation attributes.
-- Same code was applied by hand (execute_luau) to the existing place copy. Animation runs in KartShop.client.luau.
do
	local TEX = UI.Assets.Dots -- Daniil's dot texture (4×4 studs per tile)
	local Wn, Cn = gui.Window, gui.Window.Scroll.Content
	local ATTR = { -- animation knobs, read live by the client (see docs/reports/ui_shop.md)
		DotsSpeed = UI.DotsCfg.Speed, DotsCardSpeed = UI.DotsCfg.CardSpeed, DotsAngle = UI.DotsCfg.Angle,
		ShineTime = UI.ShineCfg.Time, ShinePauseMin = UI.ShineCfg.PauseMin, ShinePauseMax = UI.ShineCfg.PauseMax,
		ShineStagger = UI.ShineCfg.Stagger, RainbowSpeed = 40, VipPulseTime = 2.4, VipPulseAmount = 0.3,
		OpenTime = UI.Motion.OpenTime, OpenScaleFrom = UI.Motion.OpenScaleFrom, CloseTime = UI.Motion.CloseTime,
		CardInTime = UI.Motion.CardInTime, CardStagger = UI.Motion.CardStagger, HoverScale = UI.Motion.HoverScale,
		PressScale = UI.Motion.PressScale,
	}
	for k, v in ATTR do
		gui:SetAttribute(k, v)
	end
	local function radius(o)
		local c = o:FindFirstChildOfClass("UICorner")
		return c and c.CornerRadius or UDim.new(0, 0)
	end
	local function setDots(d, tile, tr)
		d.Name = "Dots"
		d.Image = TEX
		d:SetAttribute("NeedTexture", nil)
		d.ScaleType = Enum.ScaleType.Tile
		d.TileSize = UDim2.fromOffset(tile, tile) -- Dim: reference px, the client multiplies it by the window scale
		d.ImageTransparency = tr
		d.BackgroundTransparency = 1
		d.Size = UDim2.new(1, tile, 1, tile) -- one tile bigger: the client slides it by Position mod TileSize
		d.Position = UDim2.fromOffset(-tile, -tile)
	end
	-- dots inside rounded shapes live in a CanvasGroup mask (it clips to its UICorner); ZIndex 0 = under everything
	local function masked(parent, tile, tr)
		local d = parent:FindFirstChild("NEED_TEXTURE_Dots")
		local mask = new("CanvasGroup", parent, "DotsMask", { Size = UDim2.fromScale(1, 1), ZIndex = 0, Interactable = false })
		new("UICorner", mask, "UICorner", { CornerRadius = radius(parent) })
		local dc = d:FindFirstChildOfClass("UICorner")
		if dc then
			dc:Destroy()
		end
		setDots(d, tile, tr)
		d.ZIndex = 1
		d.Parent = mask
	end
	setDots(gui.Dim.NEED_TEXTURE_Dots, 80, 0.86)
	gui.Dim.ClipsDescendants = true
	masked(Wn.Left.Tabs.Pill, 72, 0.82)
	for i = 1, 3 do
		masked(Cn.Section_Coins["Card_" .. i].Body, 72, 0.8)
	end
	-- "Shine": white frame, same corners, UIGradient with a narrow opaque band; the client runs Offset -1 → 1
	local function band(half, peak)
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5 - half, 1), NumberSequenceKeypoint.new(0.5, peak),
			NumberSequenceKeypoint.new(0.5 + half, 1), NumberSequenceKeypoint.new(1, 1),
		})
	end
	local function shine(parent, z, half)
		local s = new("Frame", parent, "Shine", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = WHITE, ZIndex = z, Interactable = false })
		new("UICorner", s, "UICorner", { CornerRadius = radius(parent) })
		new("UIGradient", s, "UIGradient", { Rotation = 20, Transparency = band(half, 0.55), Offset = Vector2.new(-1, 0) })
	end
	for _, sec in Cn:GetChildren() do
		for _, card in sec:GetChildren() do
			local b = card:IsA("CanvasGroup") and card:FindFirstChild("Body")
			if b then
				shine(b, 6, 0.06)
				for _, btn in b:GetChildren() do
					if btn:IsA("GuiButton") and btn.Name:match("^Buy") then
						shine(btn, 5, 0.12)
					end
				end
			end
		end
	end
	shine(Wn.Left.Tabs.Pill, 3, 0.1)
	local vb = Cn.Section_VIP.Card_1.Body -- «VIP Pass» shine = white copy of the title, only the band shows
	local ts = vb.Title:Clone()
	ts:ClearAllChildren()
	ts.Name, ts.TextColor3, ts.TextStrokeTransparency, ts.ZIndex = "TitleShine", WHITE, 1, vb.Title.ZIndex + 1
	new("UIGradient", ts, "UIGradient", { Rotation = 20, Transparency = band(0.1, 0.25), Offset = Vector2.new(-1, 0) })
	ts.Parent = vb
	-- UIScale scales around AnchorPoint → cards and buttons get AnchorPoint 0.5 (same visual position)
	local function centre(o)
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		o.Position = o.Position + UDim2.new(o.Size.X.Scale / 2, o.Size.X.Offset / 2, o.Size.Y.Scale / 2, o.Size.Y.Offset / 2)
	end
	for _, sec in Cn:GetChildren() do
		for _, card in sec:GetChildren() do
			if card:IsA("CanvasGroup") then
				centre(card)
			end
		end
	end
	for _, b in Cn:GetDescendants() do
		if b:IsA("GuiButton") then
			centre(b)
		end
	end
	centre(Wn.Close.Button)
end

-- ===== fix pass (ui-fix 06.11, Daniil's 7 shop notes). Point edits on top of the build above; the same code was run
-- once by hand (execute_luau) on the place copy. Section/tab ids stay Bundles/Cases/Coins/VIP (code, stories,
-- ProductConfig use them) — only the VIP section's visible name is «Game Passes».
do
	local Wn, Cn, Sc = gui.Window, gui.Window.Scroll.Content, gui.Window.Scroll
	if not gui:GetAttribute("FixPass0611") then
		gui:SetAttribute("FixPass0611", true)
		local TEX = UI.Assets.Dots
		local CARD_TILE = 260 -- old 72 (cards/pill) and 200 (Dim) → 260: dot step ≈ 31 px like the video (Daniil: bigger)
		local function radius(o)
			local c = o:FindFirstChildOfClass("UICorner")
			return c and c.CornerRadius or UDim.new(0, 0)
		end
		local function grad(o, cols, rot)
			local g = o:FindFirstChildOfClass("UIGradient") or new("UIGradient", o, "UIGradient")
			g.Color = UI.Seq(cols)
			g.Rotation = rot or 90
			return g
		end
		-- dots in a rounded CanvasGroup mask under everything (as on the Coins cards), one tile bigger for the crawl
		local function dotsIn(body, tile, tr)
			local mask = body:FindFirstChild("DotsMask")
			if not mask then
				mask = new("CanvasGroup", body, "DotsMask", { Size = UDim2.fromScale(1, 1), ZIndex = 0, Interactable = false })
				new("UICorner", mask, "UICorner", { CornerRadius = radius(body) })
			end
			local d = mask:FindFirstChild("Dots") or new("ImageLabel", mask, "Dots", { ZIndex = 1 })
			d.Image, d.ScaleType, d.BackgroundTransparency = TEX, Enum.ScaleType.Tile, 1
			d.TileSize = UDim2.fromOffset(tile, tile)
			d.ImageTransparency = tr
			d.Size = UDim2.new(1, tile, 1, tile)
			d.Position = UDim2.fromOffset(-tile, -tile)
			return d
		end
		-- ribbon = the Coins POPULAR / BEST VALUE plate (RibbonRed, r 5, 2 px edge, 17 px pale-yellow text), top-right
		local function ribbon(card, body, str, w)
			local bd = card:FindFirstChild("Badge") or new("Frame", card, "Badge", { ZIndex = 3 })
			bd.BackgroundTransparency, bd.BackgroundColor3 = 0, UC.RibbonRed
			local bw = w or 148
			bd.AnchorPoint = Vector2.new(0, 0)
			bd.Position = UDim2.fromOffset(body.Position.X.Offset + body.Size.X.Offset - bw + 5, body.Position.Y.Offset - 1)
			bd.Size = UDim2.fromOffset(bw, 28)
			if not bd:FindFirstChildOfClass("UICorner") then
				corner(bd, 5)
				stroke(bd, 2, UC.RibbonEdge)
			end
			local t = bd:FindFirstChild("Text") or text(bd, "Text", str, 17, UC.RibbonText, 1.5, rgb(110, 15, 25))
			t.Text, t.Size, t.ZIndex = str, UDim2.fromScale(1, 1), 4
			return bd, t
		end

		-- 1. dots on every card + bigger (Coins 72 → 180), pill too
		for _, sec in Cn:GetChildren() do
			for _, card in sec:GetChildren() do
				local b = card:IsA("CanvasGroup") and card:FindFirstChild("Body")
				if b then
					dotsIn(b, CARD_TILE, 0.8)
				end
			end
		end
		local dd = gui.Dim:FindFirstChild("Dots")
		if dd then
			dd.TileSize, dd.Size, dd.Position = UDim2.fromOffset(CARD_TILE, CARD_TILE), UDim2.new(1, CARD_TILE, 1, CARD_TILE), UDim2.fromOffset(-CARD_TILE, -CARD_TILE)
		end
		local pd = Wn.Left.Tabs.Pill:FindFirstChild("DotsMask") and Wn.Left.Tabs.Pill.DotsMask:FindFirstChild("Dots")
		if pd then
			pd.TileSize, pd.Size, pd.Position = UDim2.fromOffset(CARD_TILE, CARD_TILE), UDim2.new(1, CARD_TILE, 1, CARD_TILE), UDim2.fromOffset(-CARD_TILE, -CARD_TILE)
		end

		-- 2. hover room: scroll 10 px wider on the left, content shifted back by 10 → same look, cards never clipped
		Sc.Position = UDim2.fromOffset(298, Sc.Position.Y.Offset)
		Sc.Size = UDim2.fromOffset(890, Sc.Size.Y.Offset)
		Cn.Size = UDim2.fromOffset(890, Cn.Size.Y.Offset)
		for _, sec in Cn:GetChildren() do
			if sec:IsA("Frame") then
				sec.Position = UDim2.fromOffset(10, sec.Position.Y.Offset)
			end
		end
		gui:SetAttribute("CardHoverScale", 1.03)

		-- 4. Bundles: normal header like Cases / Coins, bright blue → purple card with dots
		local sb = Cn.Section_Bundles
		local hd = sb.Header
		local copy = Cn.Section_Cases.Header
		hd:ClearAllChildren()
		hd.Position, hd.Size = copy.Position, copy.Size
		for _, ch in copy:GetChildren() do
			ch:Clone().Parent = hd
		end
		hd.Title.Text = "Bundles"
		hd.Title.TextColor3 = UI.Section.Blue.Header
		local bc = sb.Card_1
		bc.Position = bc.Position + UDim2.fromOffset(0, 61 - 44)
		local bb = bc.Body
		grad(bb, UI.Section.Blue.Card)
		bb.Outline.Color, bb.Outline.Thickness = rgb(45, 30, 105), 3
		if bb:FindFirstChild("Vignette") then
			bb.Vignette.Visible = false -- the grey-black shading of the old card (kept, hidden)
		end
		sb.Size = UDim2.fromOffset(870, 61 + bc.Size.Y.Offset - 20)

		-- 6. «Ends in» → the Coins ribbon (one plate, top-right); «Limited Time» kept hidden. Case card: bright red
		local function ends(card)
			local b = card.Body
			local _, t = ribbon(card, b, "ENDS IN 1D 21H", 170)
			t:SetAttribute("Timer", true) -- future countdown writes here (Badge.Text)
			for _, n in { "EndsIn", "LimitedTime" } do
				if b:FindFirstChild(n) then
					b[n].Visible = false
				end
			end
		end
		ends(bc)
		local cc = Cn.Section_Cases.Card_1
		grad(cc.Body, { rgb(255, 138, 112), rgb(250, 92, 80), rgb(222, 52, 62) })
		cc.Body.Outline.Color, cc.Body.Outline.Thickness = rgb(110, 20, 30), 3
		ends(cc)

		-- 5. Game Pass card: the video's «Gamepasses» yellow → orange, light glow, white title
		local vc = Cn.Section_VIP.Card_1
		local vb = vc.Body
		vb.BackgroundColor3 = WHITE
		grad(vb, UI.Section.Orange.Card)
		vb.Outline.Color, vb.Outline.Thickness = rgb(130, 55, 20), 3
		if vb:FindFirstChild("RaysGlow") then
			vb.RaysGlow.BackgroundColor3 = rgb(255, 246, 200)
		end
		local tg = vb.Title:FindFirstChildOfClass("UIGradient")
		if tg then
			tg.Color = ColorSequence.new(WHITE, rgb(255, 244, 190))
		end
		vb.Title.UIStroke.Color = rgb(110, 45, 10)
		if vb:FindFirstChild("Perk1") then
			vb.Perk1.TextColor3 = rgb(255, 250, 200)
		end

		-- 7. Coins price: Robux icon + price as big as the other price buttons (icon 0.78 h, text 0.66 h)
		for i = 1, 3 do
			local g = Cn.Section_Coins["Card_" .. i].Body.Buy.Group
			g.UIListLayout.Padding = UDim.new(0, 3)
			g.Robux.Size = UDim2.fromOffset(39, 39)
			g.Price.TextSize = 33
			g.Price.Size = UDim2.fromOffset(0, 50)
		end

		-- 3. Game Passes first: tab + header renamed, order Game Passes, Bundles, Cases, Coins
		local ORDER = { "VIP", "Bundles", "Cases", "Coins" }
		local tabsF = Wn.Left.Tabs
		tabsF.Tab_VIP.Label.Text = "Game Passes"
		Cn.Section_VIP.Header.Title.Text = "Game Passes"
		Cn.Section_VIP.Header.Title.TextColor3 = UI.Section.Orange.Header
		local first = tabsF:FindFirstChild("Tab_" .. ORDER[1])
		first:SetAttribute("PillColor", rgb(250, 170, 70)) -- brighter orange pill (the olive-yellow one looked dull)
		local activeLbl = tabsF.Tab_Bundles.Label -- the builder made tab 1 (Bundles) active-looking
		local inLbl = tabsF.Tab_Cases.Label
		local aS, aC, aX = activeLbl.TextSize, activeLbl.TextColor3, activeLbl.Position.X.Offset
		local iS, iC, iX = inLbl.TextSize, inLbl.TextColor3, inLbl.Position.X.Offset
		local yy = 15
		for i, id in ORDER do
			local t = tabsF["Tab_" .. id]
			t.Position = UDim2.fromOffset(0, (i - 1) * 76)
			local l = t.Label
			local on = i == 1
			l.TextSize = on and aS or iS
			l.TextColor3 = on and aC or iC
			l.Position = UDim2.fromOffset(on and aX or iX, l.Position.Y.Offset)
			local s = Cn["Section_" .. id]
			s.Position = UDim2.fromOffset(10, yy)
			yy += s.Size.Y.Offset + 29
		end
		tabsF.Pill.BackgroundColor3 = first:GetAttribute("PillColor")
		local h = yy - 29 + 70
		Sc.CanvasSize = UDim2.fromOffset(0, h)
		Cn.Size = UDim2.fromOffset(890, h)
	end
end

gui.Parent = SG
return ("[shop_build] KartShop built, content %d px"):format(CONTENT_H)
