--!nonstrict
-- inventory_build (ui-inv, 06.11): ONE-TIME builder of StarterGui.KartInventory — the inventory window in the shop's
-- style (tools/shop_build.luau, docs/reports/ui_shop.md) with its own twist (docs/reports/ui_inventory.md):
--   * tabs are horizontal pills on TOP of the grid (shop: vertical column on the left);
--   * the left column is a big PREVIEW of the selected item (ViewportFrame with a slowly turning kart / skill model,
--     kill effects = NEED_ICON) with name, rarity, text and the big EQUIP button;
--   * cards are rarity-coloured (gradient + edge by rarity), the dot pattern is BIGGER than in the shop (Daniil).
-- Every number is in px of the shop reference viewport 1295×826; Window.UIScale = min(screenW/1295, screenH/826).
-- Cards are NOT baked: Window.Templates.Card_Template is cloned per item by src/client/KartInventoryView.luau.
-- Run in Studio Edit (command bar / MCP execute_luau). Then Daniil edits KartInventory by hand (Ctrl+S).
-- Icons: NEED_ICON_<what> = empty ImageLabel. Lock = Daniil's AnimeTycoon lock (index/assets.luau). Nothing uploaded.
-- SAFE: an existing KartInventory is NOT replaced unless FORCE = true (that would erase Daniil's edits).
local FORCE = false

local SG = game:GetService("StarterGui")
local UI = require(game:GetService("ReplicatedStorage").Shared.UiTheme)
local UC, UB = UI.Color, UI.Button
local W, H = 1295, 826
local rgb = Color3.fromRGB
local WHITE = UC.White
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local TEX = UI.Assets.Dots
local LOCK = "rbxassetid://91544679228500" -- AnimeTycoon index lock (Daniil's asset)

-- dot tiles (px of the reference). Shop: 80 on the dim / 72 on cards → Daniil «too small»: here ~1.75×
local DOTS_DIM, DOTS_CARD, DOTS_PANEL = 140, 120, 140

local SECTIONS = {
	{ id = "Karts", title = "Karts", sec = UI.Section.Blue },
	{ id = "Skills", title = "Skills", sec = UI.Section.Orange },
	{ id = "KillFx", title = "Kill Effects", sec = UI.Section.Pink },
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
local function centre(o: GuiObject) -- AnchorPoint 0.5 → UIScale grows from the middle (same visual position)
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.Position = o.Position + UDim2.fromOffset(o.Size.X.Offset / 2, o.Size.Y.Offset / 2)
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
local function vgrad(o: Instance, cols: { Color3 })
	return new("UIGradient", o, "UIGradient", { Rotation = 90, Color = UI.Seq(cols) })
end
local function text(parent: Instance, name: string, str: string, size: number, col: Color3, st: number, scol: Color3, xa)
	local t = new("TextLabel", parent, name, {
		FontFace = FONT, Text = str, TextSize = size, TextColor3 = col,
		TextXAlignment = xa or Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
	})
	if st > 0 then
		stroke(t, st, scol)
	end
	return t
end
-- dot pattern inside a rounded shape: CanvasGroup mask with the same corner; Dots one tile bigger (client slides it)
local function dots(parent: GuiObject, tile: number, tr: number, r: number)
	local mask = new("CanvasGroup", parent, "DotsMask", { Size = UDim2.fromScale(1, 1), ZIndex = 0, Interactable = false })
	corner(mask, r)
	new("ImageLabel", mask, "Dots", {
		Image = TEX, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(tile, tile), ImageTransparency = tr,
		Size = UDim2.new(1, tile, 1, tile), Position = UDim2.fromOffset(-tile, -tile), ZIndex = 1,
	})
	return mask
end
local function band(half, peak)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5 - half, 1), NumberSequenceKeypoint.new(0.5, peak),
		NumberSequenceKeypoint.new(0.5 + half, 1), NumberSequenceKeypoint.new(1, 1),
	})
end
local function shine(parent: GuiObject, z: number, half: number, r: number)
	local s = new("Frame", parent, "Shine", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = WHITE, ZIndex = z, Interactable = false })
	corner(s, r)
	new("UIGradient", s, "UIGradient", { Rotation = 20, Transparency = band(half, 0.55), Offset = Vector2.new(-1, 0) })
	return s
end
local function need(parent: Instance, what: string, props)
	local i = new("ImageLabel", parent, "NEED_ICON_" .. what, { Image = "", ScaleType = Enum.ScaleType.Fit })
	i:SetAttribute("NeedIcon", what)
	corner(i, 14)
	for k, v in props or {} do
		i[k] = v
	end
	return i
end
-- green button (shop Buy look) with a centred label; client swaps colours for EQUIPPED / LOCKED
local function equipButton(parent: Instance, x, y, w, h, size: number, r: number)
	local b = new("TextButton", parent, "Equip", { Text = "", AutoButtonColor = false, BackgroundTransparency = 0, BackgroundColor3 = WHITE, ZIndex = 5 })
	at(b, x, y, w, h)
	corner(b, r)
	vgrad(b, UB.Buy.Fill)
	stroke(b, 2.5, UB.Buy.Edge, 0, "Edge")
	local l = text(b, "Label", "EQUIP", size, WHITE, 2, UB.Buy.TextStroke)
	l.Size, l.ZIndex = UDim2.fromScale(1, 1), 6
	shine(b, 7, 0.12, r)
	centre(b)
	return b
end
local function viewport(parent: Instance, name: string)
	return new("ViewportFrame", parent, name, {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = rgb(170, 170, 190),
		LightColor = WHITE, LightDirection = Vector3.new(-1, -1.4, -0.6), ZIndex = 3,
	})
end
-- rarity pill (client recolours it): «LEGENDARY»
local function rarityTag(parent: Instance, x, y, w, h, size)
	local f = new("Frame", parent, "Rarity", { BackgroundTransparency = 0, BackgroundColor3 = UC.Ink, ZIndex = 5 })
	at(f, x, y, w, h)
	corner(f, h / 2)
	stroke(f, 2, UC.Ink, 0)
	local l = text(f, "Label", "COMMON", size, WHITE, 1.5, UC.Ink)
	l.Size, l.ZIndex = UDim2.fromScale(1, 1), 6
	return f
end
local function equippedBadge(parent: Instance, x, y, w, h, size)
	local f = new("Frame", parent, "Equipped", { BackgroundTransparency = 0, BackgroundColor3 = WHITE, ZIndex = 8, Visible = false })
	at(f, x, y, w, h)
	corner(f, 8)
	vgrad(f, { rgb(140, 240, 90), rgb(60, 180, 60) })
	stroke(f, 2, rgb(25, 70, 25))
	local l = text(f, "Label", "EQUIPPED", size, WHITE, 1.5, rgb(25, 70, 25))
	l.Size, l.ZIndex = UDim2.fromScale(1, 1), 9
	new("UIScale", f, "Pop")
	return centre(f)
end

------------------------------------------------------------------------------------------------------------------
local old = SG:FindFirstChild("KartInventory")
if old then
	if not FORCE then
		error("[inventory_build] StarterGui.KartInventory exists — set FORCE = true to rebuild (erases manual edits)")
	end
	old:Destroy()
end

local gui = new("ScreenGui", nil, "KartInventory", {
	Enabled = false, IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 21, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
new("BindableEvent", gui, "Open") -- Open:Fire("Skills") from any client script (optional section)
new("BindableEvent", gui, "Close")
new("BindableEvent", gui, "Equip") -- the view fires (kind "Kart"|"Skill"|"KillFx", id) — coder hooks the server call here
local ATTR = { -- animation knobs, read live (see docs/reports/ui_inventory.md)
	DotsSpeed = UI.DotsCfg.Speed, DotsCardSpeed = UI.DotsCfg.CardSpeed, DotsAngle = UI.DotsCfg.Angle,
	ShineTime = UI.ShineCfg.Time, ShinePauseMin = UI.ShineCfg.PauseMin, ShinePauseMax = UI.ShineCfg.PauseMax,
	ShineStagger = UI.ShineCfg.Stagger, OpenTime = UI.Motion.OpenTime, OpenScaleFrom = UI.Motion.OpenScaleFrom,
	CloseTime = UI.Motion.CloseTime, CardInTime = UI.Motion.CardInTime, CardStagger = 0.035,
	HoverScale = UI.Motion.HoverScale, PressScale = UI.Motion.PressScale,
	CardHoverScale = 1.03, -- cards (shop 1.04 pokes out of the scroll; here the grid has room for 1.03)
	PreviewSpin = 22, -- deg/s turntable in the preview
	MythicSpeed = 60, -- deg/s rainbow edge of Mythic items
}
for k, v in ATTR do
	gui:SetAttribute(k, v)
end

-- dim + bigger dots
local dim = new("Frame", gui, "Dim", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = UI.Alpha.Dim, BackgroundColor3 = UC.InkDeep, ClipsDescendants = true })
new("ImageLabel", dim, "Dots", {
	Image = TEX, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(DOTS_DIM, DOTS_DIM), ImageTransparency = 0.88,
	Size = UDim2.new(1, DOTS_DIM, 1, DOTS_DIM), Position = UDim2.fromOffset(-DOTS_DIM, -DOTS_DIM),
})

local win = new("Frame", gui, "Window", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
win.Size = UDim2.fromOffset(W, H)
local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(W, H)
new("UIScale", win, "UIScale", { Scale = math.min(vp.X / W, vp.Y / H) })

-- head: logo + INVENTORY (same size/look as SHOP)
local head = new("CanvasGroup", win, "Head")
at(head, 0, 0, 440, 112)
need(head, "Inventory", { Position = UDim2.fromOffset(30, 26), Size = UDim2.fromOffset(72, 64), BackgroundTransparency = 0.8, BackgroundColor3 = WHITE }):SetAttribute("Candidate", "AnimeTycoon hud.index rbxassetid://122095334435743")
at(text(head, "Title", "INVENTORY", 54, WHITE, 2.5, UC.Ink, Enum.TextXAlignment.Left), 112, 28, 320, 60)

-- tabs: horizontal pills on top of the grid
local TAB_W, TAB_GAP, TAB_H = 196, 14, 58
local tabs = new("Frame", win, "Tabs")
at(tabs, 446, 32, #SECTIONS * (TAB_W + TAB_GAP) - TAB_GAP, TAB_H)
tabs:SetAttribute("ActiveTextSize", 28)
local pill = new("Frame", tabs, "Pill", { BackgroundTransparency = 0, BackgroundColor3 = SECTIONS[1].sec.Pill[1], ZIndex = 1 })
at(pill, 0, 0, TAB_W, TAB_H)
corner(pill, 18)
new("UIGradient", pill, "UIGradient", { Color = ColorSequence.new(WHITE, rgb(150, 150, 150)), Transparency = NumberSequence.new(0, 0.35) })
stroke(pill, 2.5, UC.Edge, UI.Alpha.Edge)
dots(pill, DOTS_CARD, 0.82, 18)
shine(pill, 3, 0.1, 18)
for i, S in SECTIONS do
	local t = new("TextButton", tabs, "Tab_" .. S.id, { Text = "", AutoButtonColor = false, ZIndex = 2 })
	at(t, (i - 1) * (TAB_W + TAB_GAP), 0, TAB_W, TAB_H)
	t:SetAttribute("Section", "Section_" .. S.id)
	t:SetAttribute("PillColor", S.sec.Pill[1])
	local hv = new("Frame", t, "Hover", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 2 })
	corner(hv, 18)
	stroke(hv, 2, WHITE, 0.8)
	local active = i == 1
	local l = text(t, "Label", S.title, active and 28 or 24, active and WHITE or UC.TextMuted, 2, rgb(25, 25, 42))
	l.Size, l.ZIndex = UDim2.fromScale(1, 1), 3
end

-- red X (shop: 63×63 @ 1205,29)
local closeG = new("CanvasGroup", win, "Close")
at(closeG, 1200, 24, 73, 73)
local cb = new("TextButton", closeG, "Button", { Text = "", AutoButtonColor = false, BackgroundTransparency = 0, BackgroundColor3 = WHITE })
at(cb, 5, 5, 63, 63)
corner(cb, 14)
vgrad(cb, UB.Close.Fill)
stroke(cb, 2.5, UB.Close.Edge)
at(text(cb, "X", "X", 48, WHITE, 3, UB.Close.TextStroke), 0, 1, 63, 63)
centre(cb)

-- PREVIEW panel (left): rarity gradient, big dots, turning model, name / rarity / text, big EQUIP
local PW, PH = 392, 682
local prev = new("Frame", win, "Preview")
at(prev, 30, 118, PW, PH)
new("UIScale", prev, "Appear") -- UiTheme.Appear/Disappear + the selection pop share it
local pb = new("Frame", prev, "Body", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = WHITE })
corner(pb, 24)
vgrad(pb, UI.Section.Blue.Card)
stroke(pb, 3, rgb(30, 40, 90), 0, "Outline")
dots(pb, DOTS_PANEL, 0.8, 24)
-- soft dark plate behind the model + light "spot" + floor shadow
local stage = new("Frame", pb, "Stage", { BackgroundTransparency = 0.72, BackgroundColor3 = UC.InkDeep, ZIndex = 1 })
at(stage, 18, 64, PW - 36, 392)
corner(stage, 20)
local spot = new("Frame", stage, "Spot", { BackgroundTransparency = 0.82, BackgroundColor3 = WHITE, ZIndex = 1, AnchorPoint = Vector2.new(0.5, 0.5) })
at(spot, (PW - 36) / 2, 180, 300, 300)
spot.Position = UDim2.fromOffset((PW - 36) / 2, 180)
corner(spot, 150)
local floor = new("Frame", stage, "Floor", { BackgroundTransparency = 0.55, BackgroundColor3 = rgb(0, 0, 0), ZIndex = 2, AnchorPoint = Vector2.new(0.5, 0.5) })
at(floor, 0, 0, 250, 40)
floor.Position = UDim2.fromOffset((PW - 36) / 2, 330)
corner(floor, 20)
new("UIGradient", floor, "UIGradient", { Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
}) })
viewport(stage, "View").ZIndex = 3
need(stage, "KillFxPreview", { Size = UDim2.fromOffset(220, 220), Position = UDim2.fromOffset((PW - 36) / 2, 180), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3, Visible = false })
local glyph = text(stage, "Glyph", "", 120, WHITE, 4, UC.Ink) -- kill effect placeholder letters until icons exist
glyph.Size, glyph.Position, glyph.AnchorPoint, glyph.ZIndex, glyph.Visible = UDim2.fromOffset(300, 200), UDim2.fromOffset((PW - 36) / 2, 180), Vector2.new(0.5, 0.5), 4, false
local lockP = new("ImageLabel", stage, "Lock", { Image = LOCK, ScaleType = Enum.ScaleType.Fit, ZIndex = 6, Visible = false, AnchorPoint = Vector2.new(1, 0) })
at(lockP, 0, 0, 64, 64)
lockP.Position = UDim2.fromOffset(PW - 36 - 12, 12)
rarityTag(pb, 18, 18, 150, 34, 20)
equippedBadge(pb, PW - 18 - 132, 18, 132, 34, 18)
at(text(pb, "Name", "Item", 40, WHITE, 3, UC.Ink), 18, 466, PW - 36, 48).ZIndex = 5
local sub = at(text(pb, "Sub", "", 22, rgb(255, 240, 200), 2, UC.Ink), 18, 512, PW - 36, 28)
sub.ZIndex = 5
local desc = at(text(pb, "Desc", "", 18, WHITE, 1.5, UC.Ink), 26, 542, PW - 52, 56)
desc.TextWrapped, desc.ZIndex, desc.TextYAlignment = true, 5, Enum.TextYAlignment.Top
equipButton(pb, 46, 604, PW - 92, 62, 32, 16)
shine(pb, 4, 0.06, 24)
local flash = new("Frame", pb, "Flash", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BackgroundColor3 = WHITE, ZIndex = 9, Interactable = false })
corner(flash, 24)

-- ONE vertical scroll with all sections (grid on the right)
local SX, SY, SW, SH = 440, 112, 830, 696
local sc = new("ScrollingFrame", win, "Scroll", {
	ScrollBarThickness = 5, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.55, ScrollingDirection = Enum.ScrollingDirection.Y,
	VerticalScrollBarInset = Enum.ScrollBarInset.None, ElasticBehavior = Enum.ElasticBehavior.Never, Selectable = false,
	CanvasSize = UDim2.fromOffset(0, 2000),
})
at(sc, SX, SY, SW, SH)
local content = new("Frame", sc, "Content")
at(content, 0, 0, SW, 2000)
for i, S in SECTIONS do
	local sec = new("Frame", content, "Section_" .. S.id)
	at(sec, 0, (i - 1) * 600, SW, 60) -- the client sets the real Y/height from the item count
	sec:SetAttribute("Tab", "Tab_" .. S.id)
	local hd = new("Frame", sec, "Header")
	at(hd, 0, 0, SW, 50)
	local tl = at(text(hd, "Title", S.title, 40, S.sec.Header, 2, UC.Ink, Enum.TextXAlignment.Left), 14, 0, 300, 50)
	local tw_ = game:GetService("TextService"):GetTextSize(S.title, 40, Enum.Font.FredokaOne, Vector2.new(1000, 100)).X
	local lx = 14 + tw_ + 20
	at(new("Frame", hd, "Line", { BackgroundTransparency = 0.7, BackgroundColor3 = WHITE }), lx, 23, SW - 14 - 104 - 20 - lx, 3)
	-- owned / total counter «12/24» (pill on the right)
	local cnt = new("Frame", hd, "Count", { BackgroundTransparency = 0.35, BackgroundColor3 = UC.InkDeep })
	at(cnt, SW - 14 - 104, 7, 104, 36)
	corner(cnt, 18)
	stroke(cnt, 2, S.sec.Header, 0.2)
	local cl = text(cnt, "Label", "0/0", 24, WHITE, 2, UC.Ink)
	cl.Size = UDim2.fromScale(1, 1)
end

-- card template (cloned per item). Shell = CanvasGroup with an 8 px margin for the edge + hover growth.
local tplF = new("Folder", win, "Templates")
local CW, CH, CM = 190, 250, 8
local g = new("CanvasGroup", tplF, "Card_Template", { Visible = false })
at(g, 0, 0, CW + 2 * CM, CH + 2 * CM)
new("UIScale", g, "UIScale")
local b = new("Frame", g, "Body", { BackgroundTransparency = 0, BackgroundColor3 = WHITE, ZIndex = 2 })
at(b, CM, CM, CW, CH)
corner(b, 16)
vgrad(b, UI.Section.Blue.Card)
stroke(b, 3, rgb(30, 40, 90), 0, "Outline")
dots(b, DOTS_CARD, 0.8, 16)
local inner = new("Frame", b, "Inner", { BackgroundTransparency = 0.72, BackgroundColor3 = UC.InkDeep, ZIndex = 1 })
at(inner, 10, 10, CW - 20, 140)
corner(inner, 12)
viewport(inner, "View")
need(inner, "KillFx", { Size = UDim2.fromOffset(110, 110), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3, Visible = false })
local cg = text(inner, "Glyph", "", 64, WHITE, 3, UC.Ink)
cg.Size, cg.ZIndex, cg.Visible = UDim2.fromScale(1, 1), 4, false
at(text(b, "Name", "Item", 22, WHITE, 2, UC.Ink), 6, 152, CW - 12, 26).ZIndex = 5
local rl = at(text(b, "RarityText", "Common", 16, WHITE, 1.5, UC.Ink), 6, 176, CW - 12, 20)
rl.ZIndex = 5
equipButton(b, 15, 200, CW - 30, 40, 22, 11)
equippedBadge(b, 6, 6, 104, 26, 16)
-- locked: darkening + Daniil's lock icon over the picture
local lk = new("Frame", b, "Locked", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.45, BackgroundColor3 = rgb(10, 12, 30), ZIndex = 7, Visible = false, Interactable = false })
corner(lk, 16)
local li = new("ImageLabel", lk, "Lock", { Image = LOCK, ScaleType = Enum.ScaleType.Fit, ZIndex = 8, AnchorPoint = Vector2.new(0.5, 0.5) })
at(li, 0, 0, 54, 54)
li.Position = UDim2.fromOffset(CW / 2, 82)
shine(b, 6, 0.06, 16)
-- selection ring (the item shown in the preview)
local sel = new("Frame", g, "Selected", { BackgroundTransparency = 1, ZIndex = 9, Visible = false, Interactable = false })
at(sel, CM - 3, CM - 3, CW + 6, CH + 6)
corner(sel, 19)
stroke(sel, 4, WHITE, 0)

gui.Parent = SG
return "[inventory_build] KartInventory built"
