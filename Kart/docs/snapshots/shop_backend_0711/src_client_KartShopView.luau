--!nonstrict
-- KartShopView (client, ui, 05.11; split out of KartShop.client for Hoarcekat stories 05.11): shop window 1:1 with Daniil's video reference (docs/references/shop/,
-- docs/reports/ui_shop.md). The look lives in the PLACE: StarterGui.KartShop {Open, Close, Dim, Window{UIScale,
-- Left{Logo, Title, Tabs{Pill, Tab_<Id>{Hover, Label}}}, Close{Button}, Scroll{Content{Section_<Id>{Header, Card_N}}}}}
-- — Daniil edits it by hand (Ctrl+S); rebuild: tools/shop_build.luau. This code only: opens/closes, scales the
-- window (UIScale), switches tabs (pill + smooth scroll), lights the tab of the section in view, animates cards in,
-- writes prices from ProductConfig and prompts the purchase when the id there is > 0; gift buttons only print.
-- Ambient FX (ui 05.11, 2nd task) — one Heartbeat, connected only while the window is open: Daniil's dot texture
-- crawls diagonally (Dim + every card + pill), "Shine" bands sweep cards / price buttons / the pill / «VIP Pass»,
-- the rainbow x10 button and 1% slot rotate their gradients, the VIP glow + gold frame pulse.
-- Every knob is an attribute on the ScreenGui KartShop (read live): see docs/reports/ui_shop.md.
-- Open from any client script: PlayerGui.KartShop.Open:Fire()  or  :Fire("Coins")  (section id: VIP/Bundles/Cases/Coins;
-- VIP = the «Game Passes» section, first since ui-fix 06.11).
-- Studio preview without the lobby: workspace attribute ShopPreview = true opens it.
-- View.Mount(gui, opts) wires one shop window: `gui` = the PlayerGui copy of StarterGui.KartShop (game) or a Frame
-- holding the template's children + its attributes (story, ReplicatedStorage.UI.stories). opts: player, playerGui
-- (game only: purchases, HUD hiding), viewport() → Vector2 + viewportChanged signal (story: the Hoarcekat frame).
-- Returns { open(sectionId?), close(), destroy() }. KartShop.client.luau = Mount + the Open/Close/ShopPreview wiring.
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tpl = require(script.Parent:WaitForChild("Hud"):WaitForChild("Tpl"))
local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig"))
local UiTheme = require(ReplicatedStorage.Shared:WaitForChild("UiTheme")) -- palette + motion (ui 05.11, one source)
local M, SH, DT = UiTheme.Motion, UiTheme.ShineCfg, UiTheme.DotsCfg

local View = {}

function View.Mount(gui: Instance, opts)
	opts = opts or {}
	local player = opts.player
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

	local dim = Tpl.Find(gui, "Dim")
	local dimDots = dim:FindFirstChild("Dots") or dim:FindFirstChild("NEED_TEXTURE_Dots") or dim:FindFirstChildWhichIsA("ImageLabel")
	local win = Tpl.Find(gui, "Window")
	local uiScale = Tpl.Find(win, "UIScale")
	local left = Tpl.Find(win, "Left")
	local tabsF = Tpl.Find(left, "Tabs")
	local pill = Tpl.Find(tabsF, "Pill")
	local closeG = Tpl.Find(win, "Close")
	local closeBtn = Tpl.Find(closeG, "Button")
	local sc = Tpl.Find(win, "Scroll")
	local content = Tpl.Find(sc, "Content")

	local REF_W, REF_H = win.Size.X.Offset, win.Size.Y.Offset -- 1295×826 reference viewport
	local DIM_T = Tpl.Base(dim, "BackgroundTransparency")
	local DOTS_T = dimDots and Tpl.Base(dimDots, "ImageTransparency")
	local ACTIVE_SIZE = Tpl.Attr(tabsF, "ActiveTextSize", 30)
	local ACTIVE_X = Tpl.Attr(tabsF, "ActiveTextX", 38)
	local PILL_H = pill.Size.Y.Offset -- one tab high (the stretch tween changes it)
	local WHITE = UiTheme.Color.White
	local DIM_TILE = dimDots and dimDots.TileSize.X.Offset or 80 -- reference px; Dim is outside the window UIScale

	-- animation knob (attribute on the ScreenGui, Daniil tunes it live); defaults = UiTheme
	local function A(name: string, default: number): number
		local v = gui:GetAttribute(name)
		return typeof(v) == "number" and v or default
	end
	local openK = 1 -- extra window scale for the open/close animation (0.92 → 1)
	local openKV = Instance.new("NumberValue")
	openKV.Value = 1

	local function tw(o: Instance, t: number, props, style, dir)
		local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
		x:Play()
		return x
	end

	-- scale ---------------------------------------------------------------------------------------------------------
	local function rescale()
		local cam = workspace.CurrentCamera
		if cam or opts.viewport then
			local vp = opts.viewport and opts.viewport() or cam.ViewportSize
			local fit = math.min(vp.X / REF_W, vp.Y / REF_H)
			uiScale.Scale = fit * openK
			if dimDots then
				local t = math.max(4, DIM_TILE * fit)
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

	-- sections, tabs, cards -------------------------------------------------------------------------------------------
	type Tab = { btn: GuiButton, label: TextLabel, hover: Frame, section: Frame, color: Color3, inactiveSize: number, inactiveX: number, inactiveCol: Color3 }
	local tabs: { Tab } = {}
	local cards = {} -- { g = CanvasGroup, section = Frame, shown = bool, rest = {pos, rot} }
	for _, t in tabsF:GetChildren() do
		if t:IsA("GuiButton") then
			local sec = content:FindFirstChild(Tpl.Attr(t, "Section", ""))
			if sec then
				local label = Tpl.Find(t, "Label")
				table.insert(tabs, {
					btn = t, label = label, hover = t:FindFirstChild("Hover"), section = sec,
					color = Tpl.Attr(t, "PillColor", pill.BackgroundColor3),
					inactiveSize = 26, inactiveX = 26, inactiveCol = Color3.fromRGB(205, 205, 222),
				})
			end
		end
	end
	table.sort(tabs, function(a, b)
		return a.btn.Position.Y.Offset < b.btn.Position.Y.Offset
	end)
	-- the template's inactive look = any tab that is not the first one (the builder makes tab 1 active)
	local ref = tabs[2] or tabs[1]
	for _, T in tabs do
		T.inactiveSize, T.inactiveX, T.inactiveCol = ref.label.TextSize, ref.label.Position.X.Offset, ref.label.TextColor3
	end

	for _, T in tabs do
		for _, g in T.section:GetChildren() do
			if g:IsA("CanvasGroup") and g.Name:match("^Card_") then
				local s = g:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", g)
				table.insert(cards, { g = g, section = T.section, shown = true, s = s, pos = g.Position })
			end
		end
	end
	table.sort(cards, function(a, b)
		local ay = a.section.Position.Y.Offset + a.pos.Y.Offset
		local by = b.section.Position.Y.Offset + b.pos.Y.Offset
		return ay == by and a.pos.X.Offset < b.pos.X.Offset or ay < by
	end)

	-- cards appear like in the video: fade + slight scale + small tilt settling, one after another
	local function hideCard(c)
		c.shown = false
		c.g.GroupTransparency = 1
		c.s.Scale = 0.9
		c.g.Rotation = 0 -- 06.11: no tilt — a rotated card escapes ScrollingFrame clipping (drew over the tabs)
		c.g.Position = c.pos + UDim2.fromOffset(0, 22)
	end
	local function showCard(c, delay: number)
		c.shown = true
		task.delay(delay, function()
			if not c.shown or not alive then
				return
			end
			local t = A("CardInTime", M.CardInTime)
			tw(c.g, t * 0.75, { GroupTransparency = 0 }, Enum.EasingStyle.Sine)
			tw(c.g, t, { Rotation = 0, Position = c.pos }, Enum.EasingStyle.Quint)
			tw(c.s, t, { Scale = c.hover and A("CardHoverScale", M.CardHoverScale) or 1 }, Enum.EasingStyle.Back)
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
				showCard(c, n * A("CardStagger", M.CardStagger))
				n += 1
			elseif not v and c.shown then
				hideCard(c)
			end
		end
	end

	-- pill + labels ------------------------------------------------------------------------------------------------
	local active: Tab? = nil
	local pillTween
	local function setActive(T: Tab, instant: boolean?)
		if active == T then
			return
		end
		local prev = active
		active = T
		for _, o in tabs do
			local on = o == T
			local props = {
				TextSize = on and ACTIVE_SIZE or o.inactiveSize,
				TextColor3 = on and WHITE or o.inactiveCol,
				Position = UDim2.new(o.label.Position.X.Scale, on and ACTIVE_X or o.inactiveX, o.label.Position.Y.Scale, o.label.Position.Y.Offset),
			}
			if instant then
				for k, v in props do
					o.label[k] = v
				end
			else
				tw(o.label, M.TabTime, props)
			end
		end
		local y1, h = T.btn.Position.Y.Offset, PILL_H
		if instant or not prev then
			if pillTween then
				pillTween:Cancel()
			end
			pill.Position = UDim2.fromOffset(pill.Position.X.Offset, y1)
			pill.Size = UDim2.fromOffset(pill.Size.X.Offset, h)
			pill.BackgroundColor3 = T.color
			return
		end
		-- the pill stretches over the tabs in between, then snaps to the new one (video 12.5–12.8 s)
		local y0 = pill.Position.Y.Offset
		local x = pill.Position.X.Offset
		if pillTween then
			pillTween:Cancel()
		end
		tw(pill, 0.3, { BackgroundColor3 = T.color })
		pillTween = tw(pill, 0.12, {
			Position = UDim2.fromOffset(x, math.min(y0, y1)),
			Size = UDim2.fromOffset(pill.Size.X.Offset, math.abs(y1 - y0) + h),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local my = pillTween
		my.Completed:Connect(function(st)
			if st == Enum.PlaybackState.Completed and pillTween == my then
				pillTween = tw(pill, 0.18, { Position = UDim2.fromOffset(x, y1), Size = UDim2.fromOffset(pill.Size.X.Offset, h) })
			end
		end)
	end

	-- scroll ---------------------------------------------------------------------------------------------------------
	local TOP_PAD = 15 -- px (reference) above a section's header after a tab jump
	local autoScrolling = false
	local function sectionTarget(sec: Frame): number
		local y = sc.CanvasPosition.Y + (sec.AbsolutePosition.Y - sc.AbsolutePosition.Y) - TOP_PAD * uiScale.Scale
		local max = math.max(0, sc.AbsoluteCanvasSize.Y - sc.AbsoluteWindowSize.Y)
		return math.clamp(y, 0, max)
	end
	local function sectionInView(): Tab?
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
	sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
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
	end)

	local scrollTween
	local function goTo(T: Tab, instant: boolean?)
		setActive(T, instant)
		local y = sectionTarget(T.section)
		if scrollTween then
			scrollTween:Cancel()
		end
		-- the target section's cards replay their entrance (video: tab click → cards fade in one by one)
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

	-- hover (PC): tab gets a faint white plate, card grows a little (CardHoverScale 1.03) with a white edge (video / shop_02, shop_07)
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
	for _, c in cards do
		local body = c.g:FindFirstChild("Body")
		local edge = body and body:FindFirstChild("Outline")
		if edge then
			local col, th = Tpl.Base(edge, "Color"), Tpl.Base(edge, "Thickness")
			c.edge = edge
			c.g.MouseEnter:Connect(function()
				c.hover = true
				if c.shown then
					tw(c.s, 0.12, { Scale = A("CardHoverScale", M.CardHoverScale) }) -- 1.03 (ui-fix 06.11: 1.04 poked out of the scroll)
					tw(edge, 0.12, { Color = WHITE, Thickness = th + 1 })
				end
			end)
			c.g.MouseLeave:Connect(function()
				c.hover = false
				if c.shown then
					tw(c.s, 0.15, { Scale = 1 })
				end
				tw(edge, 0.15, { Color = col, Thickness = th })
			end)
		end
	end

	-- products: every price/gift button carries attribute Product = "Bundle.1" | "Cases.1..3" (x10/x3/x1) | "Coins.1..3" | "VIP.1"
	local function product(key: string)
		local id, n = key:match("^(%a+)%.(%d+)$")
		n = tonumber(n)
		if id == "Bundle" then
			return ProductConfig.ShopBundle, "product"
		elseif id == "Cases" then
			return ProductConfig.ShopCases and ProductConfig.ShopCases[n], "product"
		elseif id == "Coins" then
			return ProductConfig.ShopCoins and ProductConfig.ShopCoins[n], "product"
		elseif id == "VIP" then
			return ProductConfig.VIP, "pass"
		end
		return nil
	end
	-- button feel: hover grows (PC), press squeezes, release bounces back (buttons have AnchorPoint 0.5 → scale from centre)
	local function feel(b: GuiButton)
		UiTheme.HoverPress(b, b, b:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", b), A)
	end
	for _, b in content:GetDescendants() do
		local key = b:IsA("GuiButton") and b:GetAttribute("Product")
		if key then
			feel(b)
			local p, kind = product(key)
			if b.Name:match("^Gift") then
				b.Activated:Connect(function()
					print(("[Shop] Gift %s pressed — gifting not made yet"):format(key))
				end)
			else
				local price = b:FindFirstChild("Price", true)
				if p and price then
					price.Text = tostring(p.PriceRobux or 0)
				end
				b.Activated:Connect(function()
					if not p then
						warn(("[Shop] %s: no ProductConfig entry"):format(key))
					elseif not player then
					print(("[Shop] %s pressed (story: no purchase)"):format(key))
				elseif kind == "pass" and (p.GamePassId or 0) > 0 then
						MarketplaceService:PromptGamePassPurchase(player, p.GamePassId)
					elseif kind == "product" and (p.ProductId or 0) > 0 then
						MarketplaceService:PromptProductPurchase(player, p.ProductId)
					else
						print(("[Shop] %s: id = 0 in ProductConfig — not created yet, no purchase"):format(key))
					end
				end)
			end
		end
	end

	-- ambient FX (one Heartbeat while open) ---------------------------------------------------------------------------
	local cardOf = {} -- GuiObject (card CanvasGroup) → card record, for gating FX of cards out of view
	for _, c in cards do
		cardOf[c.g] = c
	end
	local function ownerCard(o: Instance)
		local x = o
		while x and x ~= content do
			if cardOf[x] then
				return cardOf[x]
			end
			x = x.Parent
		end
		return nil
	end
	local dotsFx = {} -- { img, tile (ref px), card }
	for _, m in win:GetDescendants() do
		if m.Name == "Dots" and m:IsA("ImageLabel") then
			table.insert(dotsFx, { img = m, tile = m.TileSize.X.Offset, card = ownerCard(m) })
		end
	end
	local shines = {} -- { grad, card, t0 (sweep start), moving }
	for _, o in win:GetDescendants() do
		if (o.Name == "Shine" or o.Name == "TitleShine") and o:IsA("GuiObject") then
			local gr = o:FindFirstChildOfClass("UIGradient")
			if gr then
				o.Visible = true
				table.insert(shines, { grad = gr, card = ownerCard(o), t0 = 0, moving = false })
			end
		end
	end
	local rainbow = {} -- { grad, base rotation }
	do
		local sec = content:FindFirstChild("Section_Cases")
		local caseBody = sec and sec:FindFirstChild("Card_1") and sec.Card_1:FindFirstChild("Body")
		if caseBody then
			for _, n in { "Buy_x10", "Slot5" } do
				local o = caseBody:FindFirstChild(n, true)
				if o then
					for _, gr in o:GetDescendants() do
						if gr:IsA("UIGradient") and gr.Parent.Name ~= "Shine" then
							table.insert(rainbow, { grad = gr, base = gr.Rotation, card = ownerCard(o) })
						end
					end
				end
			end
		end
	end
	local vip = nil -- VIP glow / rays / gold frame pulse
	do
		local sec = content:FindFirstChild("Section_VIP")
		local body = sec and sec:FindFirstChild("Card_1") and sec.Card_1:FindFirstChild("Body")
		if body then
			local glow = body:FindFirstChild("RaysGlow")
			local rays = body:FindFirstChild("Rays") or body:FindFirstChild("NEED_TEXTURE_Rays")
			local edge = body:FindFirstChild("Outline")
			vip = {
				card = ownerCard(body), glow = glow, rays = rays, edge = edge,
				glowT = glow and glow.BackgroundTransparency, glowS = glow and glow.Size,
				raysT = rays and rays.ImageTransparency, edgeC = edge and edge.Color,
			}
		end
	end
	local GOLD_HI = Color3.fromRGB(255, 244, 190)

	local function scheduleShines(now: number)
		for i, s in shines do
			s.moving = false
			s.grad.Offset = Vector2.new(-1, 0)
			s.t0 = now + 0.6 + (i - 1) * A("ShineStagger", SH.Stagger) + math.random() * 0.4
		end
	end
	local function easeInOut(x: number): number
		return x < 0.5 and 2 * x * x or 1 - (-2 * x + 2) ^ 2 / 2
	end
	local t0 = os.clock()
	local function step()
		local now = os.clock()
		local t = now - t0
		-- dots: slide by Position modulo TileSize (seamless — the pattern repeats every tile)
		local ang = math.rad(A("DotsAngle", DT.Angle))
		local cx, cy = math.cos(ang), math.sin(ang)
		if dimDots then
			local tile = dimDots.TileSize.X.Offset
			local d = t * A("DotsSpeed", DT.Speed) * uiScale.Scale
			dimDots.Position = UDim2.fromOffset(-tile + (d * cx) % tile, -tile + (d * cy) % tile)
		end
		local cs = A("DotsCardSpeed", DT.CardSpeed)
		for _, D in dotsFx do
			if not D.card or D.card.shown then
				local d = t * cs
				D.img.Position = UDim2.fromOffset(-D.tile + (d * cx) % D.tile, -D.tile + (d * cy) % D.tile)
			end
		end
		-- shine bands: Offset -1 → 1 over ShineTime, then a random pause ShinePauseMin..Max
		local dur = A("ShineTime", SH.Time)
		for _, s in shines do
			if s.card and not s.card.shown then
				if s.moving then
					s.moving = false
					s.grad.Offset = Vector2.new(-1, 0)
				end
			elseif now >= s.t0 then
				local x = (now - s.t0) / dur
				if x >= 1 then
					s.moving = false
					s.grad.Offset = Vector2.new(-1, 0)
					local lo = A("ShinePauseMin", SH.PauseMin)
					s.t0 = now + lo + math.random() * math.max(0, A("ShinePauseMax", SH.PauseMax) - lo)
				else
					s.moving = true
					s.grad.Offset = Vector2.new(-1 + 2 * easeInOut(x), 0)
				end
			end
		end
		-- rainbow x10 + 1% slot: gradient rotates round
		local rot = t * A("RainbowSpeed", 40)
		for _, R in rainbow do
			if not R.card or R.card.shown then
				R.grad.Rotation = (R.base + rot) % 360
			end
		end
		-- VIP: glow / rays / gold frame breathe
		if vip and (not vip.card or vip.card.shown) then
			local p = (math.sin(t * 2 * math.pi / math.max(0.2, A("VipPulseTime", 2.4))) + 1) / 2
			local amt = A("VipPulseAmount", 0.3)
			if vip.glow then
				vip.glow.BackgroundTransparency = math.clamp(vip.glowT + amt * (1 - p), 0, 1)
				local k = 1 + amt * 0.15 * p
				vip.glow.Size = UDim2.new(vip.glowS.X.Scale * k, vip.glowS.X.Offset * k, vip.glowS.Y.Scale * k, vip.glowS.Y.Offset * k)
			end
			if vip.rays then
				vip.rays.ImageTransparency = math.clamp(vip.raysT + amt * (1 - p), 0, 1)
			end
			if vip.edge and not (vip.card and vip.card.hover) then
				vip.edge.Color = vip.edgeC:Lerp(GOLD_HI, amt * 1.6 * p)
			end
		end
	end
	local fxConn: RBXScriptConnection? = nil
	local function fxStart()
		if fxConn then
			return
		end
		t0 = os.clock()
		scheduleShines(t0)
		fxConn = RunService.Heartbeat:Connect(step)
	end
	local function fxStop()
		if fxConn then
			fxConn:Disconnect()
			fxConn = nil
		end
		if vip and vip.edge and vip.edgeC then
			vip.edge.Color = vip.edgeC
		end
	end

	-- open / close ----------------------------------------------------------------------------------------------------
	local hidden = {} -- HUDs we switched off while the shop is open (reference: the game HUD disappears)
	local closing = false
	local function open(sectionId: string?)
		if sectionId == "Bucks" then -- ui-hud2 07.11: the currency is BUCKS; the place section is still Section_Coins
			sectionId = "Coins"
		end
		if isOn() and not closing then
			if sectionId then
				for _, T in tabs do
					if T.section.Name == "Section_" .. sectionId then
						goTo(T)
					end
				end
			end
			return
		end
		closing = false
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
		fxStart()
		-- window pops in: scale OpenScaleFrom → 1 with back-ease while the dim fades
		openKV.Value = A("OpenScaleFrom", M.OpenScaleFrom)
		tw(openKV, A("OpenTime", M.OpenTime), { Value = 1 }, Enum.EasingStyle.Back)
		-- video 5.3–5.7 s: the screen darkens, the left column and X fade in, then the cards come in one by one
		dim.BackgroundTransparency = 1
		tw(dim, M.FadeTime, { BackgroundTransparency = DIM_T })
		if dimDots then
			dimDots.ImageTransparency = 1
			tw(dimDots, 0.3, { ImageTransparency = DOTS_T })
		end
		left.GroupTransparency, closeG.GroupTransparency = 1, 1
		tw(left, 0.25, { GroupTransparency = 0 })
		tw(closeG, 0.25, { GroupTransparency = 0 })
		for _, c in cards do
			hideCard(c)
		end
		local target = tabs[1]
		for _, T in tabs do
			if sectionId and T.section.Name == "Section_" .. sectionId then
				target = T
			end
		end
		active = nil
		task.defer(function()
			if alive then
				goTo(target, true)
			end
		end)
	end
	local function close()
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
		tw(left, ct, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, IN)
		tw(closeG, ct, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, IN)
		for _, c in cards do
			tw(c.g, ct, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, IN)
		end
		task.delay(ct + 0.01, function()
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

	feel(closeBtn)
	closeBtn.Activated:Connect(close)

	local function destroy()
		alive = false
		fxStop()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		openKV:Destroy()
	end
	return { open = open, close = close, destroy = destroy }
end

return View
