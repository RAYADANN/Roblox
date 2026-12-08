--!nonstrict
-- KartInventoryView (client, ui-inv 06.11): the inventory window. Look lives in the PLACE: StarterGui.KartInventory
-- {Open, Close, Equip, Dim{Dots}, Window{UIScale, Head{Title}, Tabs{Pill, Tab_<Id>{Hover, Label}}, Close{Button},
-- Preview{Body{Stage{View, Glyph, Lock}, Rarity, Equipped, Name, Sub, Desc, Equip, Flash}},
-- Scroll{Content{Section_<Id>{Header{Title, Line, Count}}}}, Templates{Card_Template}}} — built by
-- tools/inventory_build.luau, Daniil edits by hand (Ctrl+S). Same feel as KartShopView (open pop, dots crawl,
-- shines, cards fade in one by one, hover / press) — differences: tabs on top, big preview with a turning model.
-- This code: makes one card per item (Card_Template clone), colours it by rarity, lays out the grid, switches tabs,
-- shows the selected item in the preview and handles EQUIP (local state + gui.Equip:Fire(kind, id) + print —
-- the server event is coder's task, see docs/reports/ui_inventory.md).
-- View.Mount(gui, opts): gui = PlayerGui.KartInventory (game) or a Frame with the template's children (story).
-- opts: getState() → state (see View.MockState), stateChanged (signal, optional), playerGui (game: hides HUDs, opens
-- the shop), viewport() + viewportChanged (story). Returns { open(sectionId?), close(), destroy(), refresh() }.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tpl = require(script.Parent:WaitForChild("Hud"):WaitForChild("Tpl"))
local HudTheme = require(script.Parent.Hud:WaitForChild("Theme"))
local Icons = require(script.Parent.Hud:WaitForChild("Icons"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local KartConfig = require(Shared:WaitForChild("KartConfig"))
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local M, SH, DT = UiTheme.Motion, UiTheme.ShineCfg, UiTheme.DotsCfg
local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local View = {}

-- MOCK data the sync does not carry yet (ui-inv decision, coder replaces with configs / PlayerDataSync fields) ---------
-- kart rarity: KartConfig has none yet
View.KartRarity = {
	GoKart = "Common", PizzaScooter = "Common", OldTaxi = "Rare", PoliceCruiser = "Rare",
	GarbageTruck = "Epic", MiniTank = "Epic", UFOHover = "Legendary", OfficeChairRacer = "Mythic",
}
-- kill effects: no config yet (PlayerData.OwnedKillFx keys will be these ids)
View.KillFx = {
	{ id = "ClassicBoom", name = "Classic Boom", rarity = "Common", desc = "A big cartoon explosion with smoke rings" },
	{ id = "ConfettiPop", name = "Confetti Pop", rarity = "Common", desc = "The wreck bursts into party confetti" },
	{ id = "CoinBurst", name = "Coin Burst", rarity = "Rare", desc = "A fountain of gold coins flies out of the wreck" },
	{ id = "IceShatter", name = "Ice Shatter", rarity = "Rare", desc = "The car freezes and shatters into ice shards" },
	{ id = "ThunderStrike", name = "Thunder Strike", rarity = "Epic", desc = "A lightning bolt hits the wreck from the sky" },
	{ id = "GhostRise", name = "Ghost Rise", rarity = "Epic", desc = "A ghost of the car floats up and fades away" },
	{ id = "DragonFlame", name = "Dragon Flame", rarity = "Legendary", desc = "A dragon of fire swallows the wreck" },
	{ id = "GalaxyRift", name = "Galaxy Rift", rarity = "Mythic", desc = "Space tears open and pulls the wreck into the stars" },
}
-- state the window reads. Real: coins / equippedKart / ownedKarts / ownedKillFx (PlayerDataSync); the rest = mock
function View.MockState()
	return {
		equippedKart = "OldTaxi",
		ownedKarts = { "PizzaScooter", "OldTaxi", "MiniTank" },
		ownedSkills = { "MachineGun", "FrostCannon", "TrampolineMine", "Shotgun", "Rocket", "BowlingBall", "LaserRifle",
			"SkyHammer", "HomingRockets", "ChainLightning", "BlackHole", "SpiritWave" }, -- 12 of 24
		deck = table.clone(CardConfig.DefaultDeck),
		ownedKillFx = { "ClassicBoom", "CoinBurst", "ThunderStrike" },
		equippedKillFx = "CoinBurst",
	}
end

local function spaced(id: string): string
	return (id:gsub("(%u)(%u%l)", "%1 %2"):gsub("(%l)(%u)", "%1 %2"))
end
local RANK = {}
for i, r in HudTheme.RarityOrder do
	RANK[r] = i
end
local function rarityColor(r: string): Color3
	local t = HudTheme.Rarity[r]
	return t and t.Color or HudTheme.Rarity.Common.Color
end
local function has(list, id)
	return list ~= nil and table.find(list, id) ~= nil
end

-- every item of a section, owned first, then rarity (high → low), then config order
local function itemsOf(section: string, s)
	local out = {}
	if section == "Karts" then
		local eq = (s.equippedKart and s.equippedKart ~= "") and s.equippedKart or KartConfig.DefaultCar
		for i, id in KartConfig.CarOrder do
			local car = KartConfig.Cars[id]
			local perk = KartConfig.PerksEnabled and HudTheme.PerkText[car.Perk or ""] or nil
			table.insert(out, {
				kind = "Kart", id = id, i = i, name = spaced(id), rarity = View.KartRarity[id] or "Common",
				sub = (HudTheme.ClassName[car.Class] or car.Class or "") .. " kart",
				desc = perk or "Every kart drives the same - pick the one you like the most",
				owned = id == KartConfig.DefaultCar or has(s.ownedKarts, id), equipped = id == eq,
			})
		end
	elseif section == "Skills" then
		for i, id in CardConfig.Order do
			local info = HudTheme.Card(id)
			table.insert(out, {
				kind = "Skill", id = id, i = i, name = info.Name, rarity = info.Rarity, sub = "Skill card",
				desc = info.Description, owned = has(s.ownedSkills, id), equipped = has(s.deck, id),
			})
		end
	else
		for i, fx in View.KillFx do
			table.insert(out, {
				kind = "KillFx", id = fx.id, i = i, name = fx.name, rarity = fx.rarity, sub = "Kill effect", desc = fx.desc,
				owned = has(s.ownedKillFx, fx.id), equipped = s.equippedKillFx == fx.id,
			})
		end
	end
	table.sort(out, function(a, b)
		if a.owned ~= b.owned then
			return a.owned
		end
		local ra, rb = RANK[a.rarity] or 0, RANK[b.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		return a.i < b.i
	end)
	return out
end

-- 3D content of a viewport --------------------------------------------------------------------------------------
local function roster(): Instance?
	return ReplicatedStorage:FindFirstChild("KartRoster") or workspace:FindFirstChild("_VehicleRoster")
end
local function kartModel(id: string): Instance?
	local car = KartConfig.Cars[id]
	local node = roster()
	for part in string.gmatch(car and car.Path or "", "[^/]+") do
		node = node and node:FindFirstChild(part)
	end
	if not node then
		return nil
	end
	local m = node:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam")
			or d:IsA("BillboardGui") or d:IsA("SurfaceGui") or d:IsA("Constraint") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	return m
end
local function clearVp(vf: ViewportFrame)
	for _, c in vf:GetChildren() do
		if c:IsA("Model") or c:IsA("BasePart") or c:IsA("WorldModel") then
			c:Destroy()
		end
	end
	vf:SetAttribute("CardId", nil)
end
-- camera on the model: 3/4 front view (karts face -Z), Center attribute = orbit pivot
local function frameVp(vf: ViewportFrame, model: Instance, fill: number)
	local cf, size = model:GetBoundingBox()
	local cam = vf.CurrentCamera or Instance.new("Camera")
	cam.FieldOfView = 30
	local r = size.Magnitude * 0.5
	local dist = r / math.tan(math.rad(cam.FieldOfView * 0.5)) * fill
	local c = cf.Position
	cam.CFrame = CFrame.lookAt(c + Vector3.new(0.75, 0.42, -0.78).Unit * dist, c)
	cam.Parent = vf
	vf.CurrentCamera = cam
	vf:SetAttribute("Center", c)
end
local function fillVp(vf: ViewportFrame, item, fill: number)
	clearVp(vf)
	if item.kind == "Kart" then
		local m = kartModel(item.id)
		if m then
			m.Name = "Icon"
			m.Parent = vf
			frameVp(vf, m, fill)
		end
	elseif item.kind == "Skill" then
		Icons.SetCard(vf, item.id)
	end
end
local function orbit(vf: ViewportFrame, deg: number)
	local cam, c = vf.CurrentCamera, vf:GetAttribute("Center")
	if cam and c then
		cam.CFrame = CFrame.lookAt(c + CFrame.Angles(0, math.rad(deg), 0) * (cam.CFrame.Position - c), c)
	end
end
local function initials(name: string): string
	local s = ""
	for w in name:gmatch("%a+") do
		s ..= w:sub(1, 1):upper()
	end
	return s:sub(1, 2)
end

-- button looks -----------------------------------------------------------------------------------------------------
local BTN = {
	equip = { fill = UiTheme.Button.Buy.Fill, edge = UiTheme.Button.Buy.Edge, ts = UiTheme.Button.Buy.TextStroke, text = "EQUIP" },
	equipped = { fill = { rgb(150, 165, 215), rgb(95, 108, 170) }, edge = rgb(35, 40, 85), ts = rgb(35, 40, 85), text = "EQUIPPED" },
	locked = { fill = { rgb(120, 122, 140), rgb(75, 77, 95) }, edge = rgb(30, 30, 45), ts = rgb(30, 30, 45), text = "LOCKED" },
	shop = { fill = UiTheme.Section.Orange.Card, edge = rgb(110, 45, 15), ts = rgb(110, 45, 15), text = "GET IN SHOP" },
}
local function styleButton(b: GuiButton, look)
	UiTheme.ApplyGradient(b, look.fill, 90)
	local e = b:FindFirstChild("Edge")
	if e then
		e.Color = look.edge
	end
	local l = b:FindFirstChild("Label")
	if l then
		l.Text = look.text
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = look.ts
		end
	end
end
local function rarityLook(body: Frame, r: string)
	local c = rarityColor(r)
	UiTheme.ApplyGradient(body, { c:Lerp(WHITE, 0.5), c, c:Lerp(BLACK, 0.32) }, 90)
	local o = body:FindFirstChild("Outline")
	if o then
		o.Color = c:Lerp(BLACK, 0.55)
	end
	return c
end
local RAINBOW = UiTheme.Seq({ rgb(255, 80, 60), rgb(255, 200, 60), rgb(130, 226, 86), rgb(90, 160, 255), rgb(205, 90, 255), rgb(255, 80, 60) })

function View.Mount(gui: Instance, opts)
	opts = opts or {}
	local pg = opts.playerGui
	local alive = true
	local conns = {}
	local function keep(c)
		table.insert(conns, c)
		return c
	end
	local isScreen = gui:IsA("LayerCollector")
	local function isOn(): boolean
		return if isScreen then (gui :: any).Enabled else (gui :: any).Visible
	end
	local function setOn(v: boolean)
		if isScreen then
			(gui :: any).Enabled = v
		else
			(gui :: any).Visible = v
		end
	end
	local function A(name: string, default: number): number
		local v = gui:GetAttribute(name)
		return typeof(v) == "number" and v or default
	end
	local function tw(o: Instance, t: number, props, style, dir)
		local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
		x:Play()
		return x
	end

	local dim = Tpl.Find(gui, "Dim")
	local dimDots = dim:FindFirstChild("Dots")
	local win = Tpl.Find(gui, "Window")
	local uiScale = Tpl.Find(win, "UIScale")
	local head = Tpl.Find(win, "Head")
	local tabsF = Tpl.Find(win, "Tabs")
	local pill = Tpl.Find(tabsF, "Pill")
	local closeG = Tpl.Find(win, "Close")
	local closeBtn = Tpl.Find(closeG, "Button")
	local prev = Tpl.Find(win, "Preview")
	local pPop = Tpl.Find(prev, "Appear") -- one UIScale: open (UiTheme.Appear) + selection pop
	local pb = Tpl.Find(prev, "Body")
	local stage = Tpl.Find(pb, "Stage")
	local pView = Tpl.Find(stage, "View")
	local pGlyph = Tpl.Find(stage, "Glyph")
	local pNeed = stage:FindFirstChild("NEED_ICON_KillFxPreview")
	local pLock = Tpl.Find(stage, "Lock")
	local pRarity = Tpl.Find(pb, "Rarity")
	local pEquipped = Tpl.Find(pb, "Equipped")
	local pName, pSub, pDesc = Tpl.Find(pb, "Name"), Tpl.Find(pb, "Sub"), Tpl.Find(pb, "Desc")
	local pBtn = Tpl.Find(pb, "Equip")
	local pFlash = Tpl.Find(pb, "Flash")
	local sc = Tpl.Find(win, "Scroll")
	local content = Tpl.Find(sc, "Content")
	local cardTpl = Tpl.Find(win, "Templates.Card_Template")
	pDesc.TextScaled = true
	if not pDesc:FindFirstChildOfClass("UITextSizeConstraint") then
		local k = Instance.new("UITextSizeConstraint")
		k.MaxTextSize, k.MinTextSize = pDesc.TextSize, 14
		k.Parent = pDesc
	end

	local REF_W, REF_H = win.Size.X.Offset, win.Size.Y.Offset
	local DIM_T = Tpl.Base(dim, "BackgroundTransparency")
	local DOTS_T = dimDots and Tpl.Base(dimDots, "ImageTransparency")
	local DIM_TILE = dimDots and dimDots.TileSize.X.Offset or 140
	local ACTIVE_SIZE = Tpl.Attr(tabsF, "ActiveTextSize", 28)

	local openKV = Instance.new("NumberValue")
	openKV.Value = 1
	local openK = 1
	local function rescale()
		local cam = workspace.CurrentCamera
		if cam or opts.viewport then
			local vp = opts.viewport and opts.viewport() or cam.ViewportSize
			local fit = math.min(vp.X / REF_W, vp.Y / REF_H)
			uiScale.Scale = fit * openK
			if dimDots then
				local t = math.max(6, DIM_TILE * fit)
				dimDots.TileSize = UDim2.fromOffset(t, t)
				dimDots.Size = UDim2.new(1, t, 1, t)
			end
		end
	end
	openKV.Changed:Connect(function(v)
		openK = v
		rescale()
	end)
	rescale()
	if opts.viewportChanged then
		keep(opts.viewportChanged:Connect(rescale))
	else
		keep(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(rescale))
		if workspace.CurrentCamera then
			keep(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale))
		end
	end

	local state = (opts.getState and opts.getState()) or View.MockState()

	-- tabs ------------------------------------------------------------------------------------------------------------
	local tabs = {}
	for _, t in tabsF:GetChildren() do
		if t:IsA("GuiButton") then
			local sec = content:FindFirstChild(Tpl.Attr(t, "Section", ""))
			if sec then
				table.insert(tabs, {
					btn = t, label = Tpl.Find(t, "Label"), hover = t:FindFirstChild("Hover"), section = sec,
					id = sec.Name:gsub("^Section_", ""), color = Tpl.Attr(t, "PillColor", pill.BackgroundColor3),
				})
			end
		end
	end
	table.sort(tabs, function(a, b)
		return a.btn.Position.X.Offset < b.btn.Position.X.Offset
	end)
	local ref = tabs[2] or tabs[1]
	local INACTIVE_SIZE, INACTIVE_COL = ref.label.TextSize, ref.label.TextColor3
	local PILL_W = pill.Size.X.Offset

	local active = nil
	local pillTween
	local function setActive(T, instant: boolean?)
		if active == T then
			return
		end
		local prevT = active
		active = T
		for _, o in tabs do
			local on = o == T
			local props = { TextSize = on and ACTIVE_SIZE or INACTIVE_SIZE, TextColor3 = on and WHITE or INACTIVE_COL }
			if instant then
				for k, v in props do
					o.label[k] = v
				end
			else
				tw(o.label, M.TabTime, props)
			end
		end
		local x1 = T.btn.Position.X.Offset
		local y = pill.Position.Y.Offset
		if pillTween then
			pillTween:Cancel()
		end
		if instant or not prevT then
			pill.Position = UDim2.fromOffset(x1, y)
			pill.Size = UDim2.fromOffset(PILL_W, pill.Size.Y.Offset)
			pill.BackgroundColor3 = T.color
			return
		end
		-- the pill stretches over to the new tab, then snaps onto it (shop pill, horizontal)
		local x0 = pill.Position.X.Offset
		tw(pill, 0.3, { BackgroundColor3 = T.color })
		pillTween = tw(pill, 0.12, {
			Position = UDim2.fromOffset(math.min(x0, x1), y),
			Size = UDim2.fromOffset(math.abs(x1 - x0) + PILL_W, pill.Size.Y.Offset),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local my = pillTween
		my.Completed:Connect(function(st)
			if st == Enum.PlaybackState.Completed and pillTween == my then
				pillTween = tw(pill, 0.18, { Position = UDim2.fromOffset(x1, y), Size = UDim2.fromOffset(PILL_W, pill.Size.Y.Offset) })
			end
		end)
	end

	-- cards -------------------------------------------------------------------------------------------------------------
	local CW, CH = cardTpl.Size.X.Offset, cardTpl.Size.Y.Offset -- shell incl. margin (206×266)
	local PADX, HEAD_H, GAP_SEC, TOP = 3, 58, 22, 6
	local COLS = math.max(1, math.floor((sc.Size.X.Offset - 2 * PADX) / CW))
	local cards = {} -- { g, s, body, item, section, pos, shown, hover, btn, badge, lock, sel, edge, rainbow }
	local selected = nil
	local mythic = {} -- rotating rainbow edges
	local shines = {}
	local dotsFx = {}
	local setPreview -- fwd

	local function hideCard(c)
		c.shown = false
		c.g.GroupTransparency = 1
		c.s.Scale = 0.88
		-- no tilt (the shop tilts): a rotated GuiObject is NOT clipped by the ScrollingFrame → cards drew over the tabs
		c.g.Rotation = 0
		c.g.Position = c.pos + UDim2.fromOffset(0, 24)
	end
	local function showCard(c, delay: number)
		c.shown = true
		task.delay(delay, function()
			if not c.shown or not alive or not c.g.Parent then
				return
			end
			local t = A("CardInTime", M.CardInTime)
			tw(c.g, t * 0.75, { GroupTransparency = 0 }, Enum.EasingStyle.Sine)
			tw(c.g, t, { Position = c.pos }, Enum.EasingStyle.Quint)
			tw(c.s, t, { Scale = c.hover and A("CardHoverScale", 1.03) or 1 }, Enum.EasingStyle.Back)
		end)
	end
	local function inView(g: GuiObject): boolean
		local top, h = sc.AbsolutePosition.Y, sc.AbsoluteSize.Y
		local y0 = g.AbsolutePosition.Y
		return y0 + g.AbsoluteSize.Y > top + 4 and y0 < top + h - 4
	end
	local function revealVisible()
		local n = 0
		for _, c in cards do
			local v = inView(c.g)
			if v and not c.shown then
				showCard(c, n * A("CardStagger", 0.035))
				n += 1
			elseif not v and c.shown then
				hideCard(c)
			end
		end
	end

	-- card look from its item (owned / equipped / selected)
	local function applyCard(c)
		local it = c.item
		local col = rarityLook(c.body, it.rarity)
		c.edgeCol = c.edge and c.edge.Color
		c.name.Text = it.name
		c.rar.Text = HudTheme.Rarity[it.rarity] and HudTheme.Rarity[it.rarity].Name or it.rarity
		c.rar.TextColor3 = col:Lerp(WHITE, 0.55)
		c.lock.Visible = not it.owned
		c.badge.Visible = it.equipped
		styleButton(c.btn, it.equipped and BTN.equipped or it.owned and BTN.equip or BTN.locked)
		c.sel.Visible = selected ~= nil and selected.kind == it.kind and selected.id == it.id
		local g = c.edge and c.edge:FindFirstChild("Rainbow")
		if it.rarity == "Mythic" and c.edge then
			if not g then
				g = Instance.new("UIGradient")
				g.Name = "Rainbow"
				g.Color = RAINBOW
				g.Parent = c.edge
			end
			c.edge.Color = WHITE
			c.edgeCol = WHITE
			mythic[c] = g
		elseif g then
			g:Destroy()
			mythic[c] = nil
		end
	end

	local function clearCards()
		for _, c in cards do
			c.g:Destroy()
		end
		table.clear(cards)
		table.clear(mythic)
	end

	local equip -- fwd
	local function pick(item, animate: boolean?)
		selected = item
		for _, c in cards do
			local on = c.item.kind == item.kind and c.item.id == item.id
			if on and not c.sel.Visible then
				c.sel.Visible = true
				local st = c.sel:FindFirstChildOfClass("UIStroke")
				if st then
					st.Transparency = 1
					tw(st, 0.15, { Transparency = 0 })
				end
			elseif not on then
				c.sel.Visible = false
			end
		end
		setPreview(item, animate)
	end

	local function makeCard(item, section)
		local g = cardTpl:Clone()
		g.Name = "Card_" .. item.id
		g.Visible = true
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		local body = Tpl.Find(g, "Body")
		local inner = Tpl.Find(body, "Inner")
		local c = {
			g = g, s = g:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", g), body = body, item = item, section = section,
			shown = false, hover = false, btn = Tpl.Find(body, "Equip"), badge = Tpl.Find(body, "Equipped"), lock = Tpl.Find(body, "Locked"),
			sel = Tpl.Find(g, "Selected"), edge = body:FindFirstChild("Outline"), name = Tpl.Find(body, "Name"), rar = Tpl.Find(body, "RarityText"),
		}
		-- picture
		local vf = Tpl.Find(inner, "View")
		local glyph = inner:FindFirstChild("Glyph")
		local needIc = inner:FindFirstChild("NEED_ICON_KillFx")
		if item.kind == "KillFx" then
			vf.Visible = false
			if glyph then
				glyph.Visible, glyph.Text = true, initials(item.name)
			end
			if needIc then
				needIc.Visible = true
				needIc:SetAttribute("NeedIcon", "KillFx_" .. item.id)
			end
		else
			fillVp(vf, item, 0.95)
		end
		-- card button shines stay off: only the preview EQUIP idles (one idle element per screen)
		local bs = c.btn:FindFirstChild("Shine")
		if bs then
			bs.Visible = false
		end
		local sh = body:FindFirstChild("Shine")
		local gr = sh and sh:FindFirstChildOfClass("UIGradient")
		if gr then
			table.insert(shines, { grad = gr, card = c, t0 = 0 })
		end
		local d = body:FindFirstChild("DotsMask") and body.DotsMask:FindFirstChild("Dots")
		if d then
			table.insert(dotsFx, { img = d, tile = d.TileSize.X.Offset, card = c })
		end
		applyCard(c)
		-- hover: grows a little (fits the grid margin), edge goes white
		g.MouseEnter:Connect(function()
			c.hover = true
			if c.shown then
				tw(c.s, 0.12, { Scale = A("CardHoverScale", 1.03) })
			end
			if c.edge and not mythic[c] then
				tw(c.edge, 0.12, { Color = WHITE })
			end
		end)
		g.MouseLeave:Connect(function()
			c.hover = false
			if c.shown then
				tw(c.s, 0.15, { Scale = 1 })
			end
			if c.edge and c.edgeCol then
				tw(c.edge, 0.15, { Color = c.edgeCol })
			end
		end)
		-- tap (not a scroll drag) → preview
		local downAt = nil
		g.InputBegan:Connect(function(i)
			local t = i.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				downAt = Vector2.new(i.Position.X, i.Position.Y)
			end
		end)
		g.InputEnded:Connect(function(i)
			local t = i.UserInputType
			if downAt and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) then
				local moved = (Vector2.new(i.Position.X, i.Position.Y) - downAt).Magnitude
				downAt = nil
				if moved < 12 and not (selected and selected.kind == c.item.kind and selected.id == c.item.id) then
					pick(c.item, true)
				end
			end
		end)
		UiTheme.HoverPress(c.btn, c.btn, c.btn:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", c.btn), A)
		c.btn.Activated:Connect(function()
			if c.item.owned and not c.item.equipped then
				equip(c.item)
			end
		end)
		g.Parent = section
		return c
	end

	local function layout()
		clearCards()
		table.clear(shines)
		table.clear(dotsFx)
		local y = TOP
		for _, T in tabs do
			local list = itemsOf(T.id, state)
			local owned = 0
			for k, it in list do
				if it.owned then
					owned += 1
				end
				local c = makeCard(it, T.section)
				local col, row = (k - 1) % COLS, (k - 1) // COLS
				c.pos = UDim2.fromOffset(PADX + col * CW + CW / 2, HEAD_H + row * CH + CH / 2)
				c.g.Position = c.pos
				table.insert(cards, c)
			end
			local rows = math.max(1, math.ceil(#list / COLS))
			local h = HEAD_H + rows * CH
			T.section.Position = UDim2.fromOffset(0, y)
			T.section.Size = UDim2.fromOffset(sc.Size.X.Offset, h)
			local cnt = T.section:FindFirstChild("Header") and T.section.Header:FindFirstChild("Count")
			if cnt and cnt:FindFirstChild("Label") then
				cnt.Label.Text = ("%d/%d"):format(owned, #list)
			end
			T.list = list
			y += h + GAP_SEC
		end
		local total = y - GAP_SEC + 40
		content.Size = UDim2.fromOffset(sc.Size.X.Offset, total)
		sc.CanvasSize = UDim2.fromOffset(0, total)
	end

	-- preview ------------------------------------------------------------------------------------------------------------
	local previewAngle = 0
	local function previewButton(item)
		styleButton(pBtn, item.equipped and BTN.equipped or item.owned and BTN.equip or (pg and BTN.shop or BTN.locked))
	end
	setPreview = function(item, animate: boolean?)
		local col = rarityLook(pb, item.rarity)
		pName.Text = item.name
		pSub.Text = item.sub
		pDesc.Text = item.desc or ""
		pRarity.BackgroundColor3 = col:Lerp(BLACK, 0.45)
		local rl = pRarity:FindFirstChild("Label")
		if rl then
			rl.Text = string.upper(HudTheme.Rarity[item.rarity] and HudTheme.Rarity[item.rarity].Name or item.rarity)
			rl.TextColor3 = col:Lerp(WHITE, 0.6)
		end
		pEquipped.Visible = item.equipped
		pLock.Visible = not item.owned
		previewButton(item)
		local isFx = item.kind == "KillFx"
		pView.Visible = not isFx
		pGlyph.Visible = isFx
		pGlyph.Text = isFx and initials(item.name) or ""
		if pNeed then
			pNeed.Visible = isFx
			pNeed:SetAttribute("NeedIcon", isFx and ("KillFxPreview_" .. item.id) or "KillFxPreview")
		end
		if not isFx then
			fillVp(pView, item, 1.0)
			previewAngle = 0
		end
		if animate then
			pPop.Scale = 0.96
			tw(pPop, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
			pFlash.BackgroundTransparency = 0.6
			tw(pFlash, 0.3, { BackgroundTransparency = 1 })
			pView.ImageTransparency = 1
			tw(pView, 0.25, { ImageTransparency = 0 })
			local y0 = pName.Position
			pName.Position = y0 + UDim2.fromOffset(0, 10)
			tw(pName, 0.25, { Position = y0 }, Enum.EasingStyle.Back)
		end
	end

	local function defaultItem(T)
		for _, it in T.list or {} do
			if it.equipped then
				return it
			end
		end
		return T.list and T.list[1]
	end

	-- equip (local only until the server event exists) -----------------------------------------------------------------
	local function recompute()
		for _, T in tabs do
			local fresh = itemsOf(T.id, state)
			local by = {}
			for _, it in fresh do
				by[it.id] = it
			end
			for _, it in T.list or {} do
				local f = by[it.id]
				if f then
					it.owned, it.equipped = f.owned, f.equipped
				end
			end
		end
		for _, c in cards do
			local was = c.badge.Visible
			applyCard(c)
			if c.item.equipped and not was then
				local pop = c.badge:FindFirstChild("Pop")
				if pop then
					pop.Scale = 0.3
					tw(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
				end
			end
		end
		if selected then
			pEquipped.Visible = selected.equipped
			pLock.Visible = not selected.owned
			previewButton(selected)
		end
	end
	equip = function(item)
		if item.kind == "Kart" then
			state.equippedKart = item.id
		elseif item.kind == "Skill" then
			state.deck = state.deck or {}
			if not table.find(state.deck, item.id) then
				if #state.deck >= (CardConfig.DeckSize or 4) then
					table.remove(state.deck, 1) -- full deck: the oldest slot makes room (ui-inv decision)
				end
				table.insert(state.deck, item.id)
			end
		else
			state.equippedKillFx = item.id
		end
		print(("[Inventory] Equip %s %s — server event Equip not made yet (coder), local only"):format(item.kind, item.id))
		local ev = gui:FindFirstChild("Equip")
		if ev and ev:IsA("BindableEvent") then
			ev:Fire(item.kind, item.id)
		end
		if opts.onEquip then
			opts.onEquip(item.kind, item.id)
		end
		recompute()
		if selected ~= item then
			pick(item, false)
		end
		pFlash.BackgroundTransparency = 0.5
		tw(pFlash, 0.35, { BackgroundTransparency = 1 })
		local pop = pEquipped:FindFirstChild("Pop")
		if pop then
			pop.Scale = 0.3
			tw(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end

	UiTheme.HoverPress(pBtn, pBtn, pBtn:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", pBtn), A)
	local close -- fwd
	pBtn.Activated:Connect(function()
		local it = selected
		if not it then
			return
		end
		if it.owned and not it.equipped then
			equip(it)
		elseif not it.owned then
			local shop = pg and pg:FindFirstChild("KartShop")
			if shop and shop:FindFirstChild("Open") then
				close()
				task.delay(A("CloseTime", M.CloseTime) + 0.05, function()
					shop.Open:Fire()
				end)
			else
				print(("[Inventory] %s %s is locked — get it in the shop"):format(it.kind, it.id))
			end
		end
	end)

	-- scroll + tabs -------------------------------------------------------------------------------------------------------
	local autoScrolling = false
	local function sectionTarget(sec: Frame): number
		local y = sc.CanvasPosition.Y + (sec.AbsolutePosition.Y - sc.AbsolutePosition.Y) - 4 * uiScale.Scale
		local max = math.max(0, sc.AbsoluteCanvasSize.Y - sc.AbsoluteWindowSize.Y)
		return math.clamp(y, 0, max)
	end
	local function sectionInView()
		local max = math.max(0, sc.AbsoluteCanvasSize.Y - sc.AbsoluteWindowSize.Y)
		if sc.CanvasPosition.Y >= max - 2 then
			return tabs[#tabs]
		end
		local line = sc.AbsolutePosition.Y + sc.AbsoluteSize.Y * 0.35
		local best = tabs[1]
		for _, T in tabs do
			if T.section.AbsolutePosition.Y <= line then
				best = T
			end
		end
		return best
	end
	keep(sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if not isOn() then
			return
		end
		if not autoScrolling then
			local T = sectionInView()
			if T then
				setActive(T)
			end
		end
		revealVisible()
	end))
	local scrollTween
	local function goTo(T, instant: boolean?)
		setActive(T, instant)
		local it = defaultItem(T)
		if it and (not selected or selected.kind ~= it.kind) then
			pick(it, not instant)
		end
		local y = sectionTarget(T.section)
		if scrollTween then
			scrollTween:Cancel()
		end
		for _, c in cards do
			if c.section == T.section then
				hideCard(c)
			end
		end
		if instant then
			sc.CanvasPosition = Vector2.new(0, y)
			revealVisible()
			return
		end
		autoScrolling = true
		scrollTween = tw(sc, 0.3, { CanvasPosition = Vector2.new(0, y) })
		local my = scrollTween
		my.Completed:Connect(function()
			if scrollTween == my then
				autoScrolling = false
				revealVisible()
			end
		end)
	end
	for _, T in tabs do
		T.btn.Activated:Connect(function()
			goTo(T)
		end)
		if T.hover then
			local base = Tpl.Base(T.hover, "BackgroundTransparency")
			T.btn.MouseEnter:Connect(function()
				if active ~= T then
					tw(T.hover, 0.12, { BackgroundTransparency = 0.88 })
				end
			end)
			T.btn.MouseLeave:Connect(function()
				tw(T.hover, 0.15, { BackgroundTransparency = base })
			end)
			T.btn.Activated:Connect(function()
				tw(T.hover, 0.15, { BackgroundTransparency = base })
			end)
		end
	end

	-- ambient FX: one Heartbeat while open ------------------------------------------------------------------------------
	local winShines = {} -- pill + preview body + preview EQUIP
	for _, o in { pill, pb, pBtn } do
		local s = o:FindFirstChild("Shine")
		local gr = s and s:FindFirstChildOfClass("UIGradient")
		if gr then
			table.insert(winShines, { grad = gr, t0 = 0 })
		end
	end
	local winDots = {}
	for _, o in { pill, pb } do
		local d = o:FindFirstChild("DotsMask") and o.DotsMask:FindFirstChild("Dots")
		if d then
			table.insert(winDots, { img = d, tile = d.TileSize.X.Offset })
		end
	end
	local function easeInOut(x)
		return x < 0.5 and 2 * x * x or 1 - (-2 * x + 2) ^ 2 / 2
	end
	local function schedule(list, now, base)
		for i, s in list do
			s.grad.Offset = Vector2.new(-1, 0)
			s.t0 = now + base + (i - 1) * A("ShineStagger", SH.Stagger) * 0.5 + math.random() * 1.5
		end
	end
	local function runShine(s, now, dur)
		if now < s.t0 then
			return
		end
		local x = (now - s.t0) / dur
		if x >= 1 then
			s.grad.Offset = Vector2.new(-1, 0)
			local lo = A("ShinePauseMin", SH.PauseMin)
			s.t0 = now + lo + math.random() * math.max(0, A("ShinePauseMax", SH.PauseMax) - lo) + (s.card and 2 or 0)
		else
			s.grad.Offset = Vector2.new(-1 + 2 * easeInOut(x), 0)
		end
	end
	local t0 = os.clock()
	local function step(dt)
		local now = os.clock()
		local t = now - t0
		local ang = math.rad(A("DotsAngle", DT.Angle))
		local cx, cy = math.cos(ang), math.sin(ang)
		if dimDots then
			local tile = dimDots.TileSize.X.Offset
			local d = t * A("DotsSpeed", DT.Speed) * uiScale.Scale
			dimDots.Position = UDim2.fromOffset(-tile + (d * cx) % tile, -tile + (d * cy) % tile)
		end
		local d = t * A("DotsCardSpeed", DT.CardSpeed)
		for _, D in winDots do
			D.img.Position = UDim2.fromOffset(-D.tile + (d * cx) % D.tile, -D.tile + (d * cy) % D.tile)
		end
		for _, D in dotsFx do
			if D.card.shown then
				D.img.Position = UDim2.fromOffset(-D.tile + (d * cx) % D.tile, -D.tile + (d * cy) % D.tile)
			end
		end
		local dur = A("ShineTime", SH.Time)
		for _, s in winShines do
			runShine(s, now, dur)
		end
		for _, s in shines do
			if s.card.shown then
				runShine(s, now, dur)
			elseif s.grad.Offset.X ~= -1 then
				s.grad.Offset = Vector2.new(-1, 0)
			end
		end
		local rot = (t * A("MythicSpeed", 60)) % 360
		for c, g in mythic do
			if c.shown then
				g.Rotation = rot
			end
		end
		if pView.Visible then
			orbit(pView, A("PreviewSpin", 22) * dt)
		end
	end
	local fxConn = nil
	local function fxStart()
		if fxConn then
			return
		end
		t0 = os.clock()
		schedule(winShines, t0, 0.8)
		schedule(shines, t0, 1.2)
		fxConn = RunService.Heartbeat:Connect(step)
	end
	local function fxStop()
		if fxConn then
			fxConn:Disconnect()
			fxConn = nil
		end
	end

	-- open / close --------------------------------------------------------------------------------------------------------
	local hidden = {}
	local closing = false
	local function open(sectionId: string?)
		if isOn() and not closing then
			for _, T in tabs do
				if sectionId and T.id == sectionId then
					goTo(T)
				end
			end
			return
		end
		closing = false
		state = (opts.getState and opts.getState()) or state
		rescale()
		table.clear(hidden)
		for _, name in { "KartLobby", "KartHUD", "CombatHud" } do
			local g = pg and pg:FindFirstChild(name)
			if g and g:IsA("ScreenGui") and g.Enabled then
				g.Enabled = false
				table.insert(hidden, g)
			end
		end
		setOn(true)
		layout()
		for _, c in cards do
			hideCard(c)
		end
		fxStart()
		openKV.Value = A("OpenScaleFrom", M.OpenScaleFrom)
		tw(openKV, A("OpenTime", M.OpenTime), { Value = 1 }, Enum.EasingStyle.Back)
		dim.BackgroundTransparency = 1
		tw(dim, M.FadeTime, { BackgroundTransparency = DIM_T })
		if dimDots then
			dimDots.ImageTransparency = 1
			tw(dimDots, 0.3, { ImageTransparency = DOTS_T })
		end
		head.GroupTransparency, closeG.GroupTransparency = 1, 1
		tw(head, 0.25, { GroupTransparency = 0 })
		tw(closeG, 0.25, { GroupTransparency = 0 })
		-- preview slides in from the left (shop has no such panel)
		local pPos = Tpl.Base(prev, "Position")
		prev.Position = pPos - UDim2.fromOffset(40, 0)
		tw(prev, 0.4, { Position = pPos }, Enum.EasingStyle.Quint)
		UiTheme.Appear(prev, { from = 0.94, time = 0.38 })
		local target = tabs[1]
		for _, T in tabs do
			if sectionId and T.id == sectionId then
				target = T
			end
		end
		active, selected = nil, nil
		task.defer(function()
			if alive then
				goTo(target, true)
			end
		end)
	end
	close = function()
		if not isOn() or closing then
			return
		end
		closing = true
		local ct = A("CloseTime", M.CloseTime)
		local IN = Enum.EasingDirection.In
		tw(openKV, ct, { Value = M.CloseScaleTo }, Enum.EasingStyle.Quad, IN)
		tw(dim, ct, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, IN)
		if dimDots then
			tw(dimDots, ct, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, IN)
		end
		tw(head, ct, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, IN)
		tw(closeG, ct, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, IN)
		UiTheme.Disappear(prev)
		for _, c in cards do
			tw(c.g, ct, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, IN)
		end
		task.delay(ct + 0.02, function()
			if closing and alive then
				closing = false
				fxStop()
				setOn(false)
				for _, g in hidden do
					if g.Parent then
						g.Enabled = true
					end
				end
				table.clear(hidden)
			end
		end)
	end
	UiTheme.HoverPress(closeBtn, closeBtn, closeBtn:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", closeBtn), A)
	closeBtn.Activated:Connect(close)

	-- server data changed (coins / owned / equipped): restyle in place while open, full re-layout on next open
	local function refresh()
		state = (opts.getState and opts.getState()) or state
		if isOn() and not closing then
			recompute()
		end
	end
	if opts.stateChanged then
		keep(opts.stateChanged:Connect(refresh))
	end

	local function destroy()
		alive = false
		fxStop()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		clearCards()
		openKV:Destroy()
	end
	return { open = open, close = close, destroy = destroy, refresh = refresh }
end

return View
