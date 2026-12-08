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

	-- Item cards stay put. Section changes do not slide, fade, or scale them (that read as the cards moving).
	-- `shown` only gates shine / rainbow / VIP pulse for cards outside the scroll view.
	local function restCard(c)
		c.g.Position = c.pos
		c.g.Rotation = 0
		c.g.GroupTransparency = 0
		if not c.hover then
			c.s.Scale = 1
		end
	end
	local function inView(g: GuiObject): boolean
		local top, h = sc.AbsolutePosition.Y, sc.AbsoluteSize.Y
		local y0 = g.AbsolutePosition.Y
		return y0 + g.AbsoluteSize.Y > top + 4 and y0 < top + h - 4
	end
	local function revealVisible()
		for _, c in cards do
			c.shown = inView(c.g)
		end
	end
	-- Price / gift buttons of the section you jump to pop in place (scale only, no position change).
	local buttonScales: { [Instance]: { UIScale } } = {}
	local function popButtons(section: Instance)
		local list = buttonScales[section]
		if not list then
			return
		end
		for i, s in list do
			s.Scale = 0.86
			local delay = (i - 1) * A("CardStagger", M.CardStagger)
			task.delay(delay, function()
				if alive and s.Parent then
					tw(s, A("CardInTime", M.CardInTime) * 0.7, { Scale = 1 }, Enum.EasingStyle.Back)
				end
			end)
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
		popButtons(T.section)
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

	-- darkened edge of a button's own fill (same idea as the Bucks price buttons: dark green on green)
	local function edgeOf(btn: GuiButton): Color3
		local g = btn:FindFirstChildOfClass("UIGradient")
		local src = btn.BackgroundColor3
		if g then
			local lum = math.huge
			for _, k in g.Color.Keypoints do
				local v = k.Value
				local l = v.R * 0.3 + v.G * 0.59 + v.B * 0.11
				if l < lum then
					lum = l
					src = v
				end
			end
		end
		return src:Lerp(Color3.new(), 0.5)
	end
	local function sectionOf(inst: Instance): string?
		local x: Instance? = inst
		while x and not string.find(x.Name, "Section_", 1, true) do
			x = x.Parent
		end
		return x and x.Name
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
			return ProductConfig.ShopBucks and ProductConfig.ShopBucks[n], "product" -- place key stays "Coins.N"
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
			local scale = b:FindFirstChildOfClass("UIScale")
			local sec = b.Parent
			while sec and sec.Parent ~= content do
				sec = sec.Parent
			end
			if scale and sec then
				local list = buttonScales[sec]
				if not list then
					list = {}
					buttonScales[sec] = list
				end
				table.insert(list, scale)
			end
			local p, kind = product(key)
			if b.Name:match("^Gift") then
				local icon = b:FindFirstChild("NEED_ICON_GiftWhite")
				if icon and icon:IsA("ImageLabel") then
					icon.Image = UiTheme.Assets.Gift
					icon.BackgroundTransparency = 1
					icon.Size = UDim2.fromScale(0.9, 0.9) -- was 0.6; 1.5×, still inside the button
				end
				-- gift box is hot pink (sampled ~218, 69, 129); same vertical gradient + dark edge as the old blue
				local grad = b:FindFirstChildOfClass("UIGradient")
				if grad then
					grad.Color = ColorSequence.new(Color3.fromRGB(255, 110, 175), Color3.fromRGB(180, 36, 105))
				end
				local rim = b:FindFirstChildOfClass("UIStroke")
				if rim then
					rim.Color = edgeOf(b) -- darkest pink stop, 50% toward black: 90, 18, 53
				end
				b.Activated:Connect(function()
					print(("[Shop] Gift %s pressed — gifting not made yet"):format(key))
				end)
			else
				local sec = sectionOf(b)
				if sec == "Section_Bundles" or sec == "Section_Cases" or sec == "Section_VIP" then
					local rim = b:FindFirstChildOfClass("UIStroke")
					if rim then
						rim.Color = edgeOf(b)
					end
				end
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
						-- coder-shop 07.11: Studio + id 0 → free test grant through Zap ShopTest (server Monetization)
						local client = script:FindFirstAncestor("Client")
						local sc = client and client:FindFirstChild("ShopClient")
						if not (sc and require(sc).devPurchase(key)) then
							print(("[Shop] %s: id = 0 in ProductConfig — not created yet, no purchase"):format(key))
						end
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
	-- Dim dots stay at their authored size (rescaled with the screen in rescale) and are the only ones that crawl.
	-- Item-card dots sit inside the window UIScale, so the same tile number looks the same size as the dim.
	-- Shop items should read larger, and their dots stay put.
	local ITEM_DOTS = 1.65
	for _, m in win:GetDescendants() do
		if m.Name == "Dots" and m:IsA("ImageLabel") then
			local tile = m.TileSize.X.Offset
			local card = ownerCard(m)
			if card and tile > 0 and tile <= DIM_TILE * 1.05 then
				tile = math.floor(tile * ITEM_DOTS + 0.5)
				m.TileSize = UDim2.fromOffset(tile, tile)
				m.Size = UDim2.new(1, tile, 1, tile)
			end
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
	-- Demonic case reward slots: item name + rarity plate on every slot, chance small (Daniil 07.11, style-guide)
	do
		local Shared = ReplicatedStorage.Shared
		local okB, Bsc = pcall(require, Shared:WaitForChild("BucksShopConfig"))
		local KC = require(Shared:WaitForChild("KartConfig"))
		local Style = require(script.Parent:WaitForChild("ui"):WaitForChild("util"):WaitForChild("Style"))
		local ItemModels = require(script.Parent:WaitForChild("ui"):WaitForChild("util"):WaitForChild("ItemModels"))
		local rc = okB and Bsc.RobuxCase
		local sec = content:FindFirstChild("Section_Cases")
		local rw = sec and sec:FindFirstChild("Rewards", true)
		local function text(parent, name, str, size, pos, stroke)
			local l = Instance.new("TextLabel")
			l.Name = name
			l.BackgroundTransparency = 1
			l.AnchorPoint = Vector2.new(0.5, 0.5)
			l.Size, l.Position = size, pos
			l.Text = str
			l.TextScaled = true
			l.FontFace = Style.Font
			l.TextColor3 = Color3.new(1, 1, 1)
			l.ZIndex = 3
			local st = Instance.new("UIStroke")
			st.Color = stroke
			st.Thickness = 2
			st.LineJoinMode = Enum.LineJoinMode.Round
			st.Parent = l
			l.Parent = parent
			return l
		end
		for i, r in (rc and rw) and rc.rewards or {} do
			local slot = rw:FindFirstChild("Slot" .. i)
			if slot and not slot:FindFirstChild("ItemName") then
				local car = KC.Cars[r.id]
				local rar = car and car.Rarity or "Common"
				local edge = Style.RarityEdge(rar)
				local grad = slot:FindFirstChildOfClass("UIGradient")
				if grad and rar ~= "Mythic" then -- slot colour = the item's rarity, matches its plate
					grad.Color = UiTheme.Seq(Style.RarityFill(rar))
				end
				local icon = slot:FindFirstChildWhichIsA("ImageLabel")
				if icon then
					icon.Visible = false -- empty NEED_ICON; the roster model shows in KartView
				end
				local vf = Instance.new("ViewportFrame")
				vf.Name = "KartView"
				vf.BackgroundTransparency = 1
				vf.AnchorPoint = Vector2.new(0, 0)
				vf.Position = UDim2.fromScale(0, 0)
				vf.Size = UDim2.fromScale(1, 1)
				vf.ZIndex = 1
				vf.Ambient = Color3.fromRGB(170, 170, 185)
				vf.LightColor = Color3.fromRGB(255, 250, 240)
				vf.LightDirection = Vector3.new(-1, -1.4, -0.6)
				vf.Parent = slot
				ItemModels.fill(vf, "Kart", r.id, 0.85) -- was 0.85/1.5; camera back out so the kart reads 1.5× smaller
				local shown = vf:FindFirstChild("Icon")
				if shown and shown:IsA("Model") then
					local _, box = shown:GetBoundingBox()
					-- ~20% of the framed height, camera and fill stay put
					local lift = box.Magnitude * 0.5 * 0.85 * 0.4
					if r.id == "OfficeChairRacer" then
						lift -= box.Magnitude * 0.5 * 0.85 * 0.2 -- ~10% of the frame, down; scale unchanged
					end
					shown:PivotTo(shown:GetPivot() + Vector3.new(0, lift, 0))
				end
				local chance = slot:FindFirstChild("Chance")
				if chance and chance:IsA("TextLabel") then
					chance.Text = r.chance >= 10 and ("%d%%"):format(r.chance) or ("%.1f%%"):format(r.chance)
					chance.AnchorPoint = Vector2.new(1, 0)
					chance.Position = UDim2.new(1, -4, 0, 3)
					chance.Size = UDim2.fromScale(0.45, 0.16)
					chance.TextScaled = true
					chance.ZIndex = 4
				end
				local name = text(slot, "ItemName", Style.Spaced(r.id), UDim2.fromScale(0.94, 0.17), UDim2.new(0.5, 0, 0.81, -12), edge)
				name.AnchorPoint = Vector2.new(0.5, 1) -- bottom sits 8px above the rarity plate
				name.ZIndex = 4
				local plate = Instance.new("Frame")
				plate.Name = "RarityPlate"
				plate.AnchorPoint = Vector2.new(0.5, 1)
				plate.Position = UDim2.new(0.5, 0, 1, -4)
				plate.Size = UDim2.new(1, -10, 0.19, 0)
				plate.BackgroundColor3 = Color3.new(1, 1, 1)
				plate.ZIndex = 4
				local pc = Instance.new("UICorner")
				pc.CornerRadius = UDim.new(0, 6)
				pc.Parent = plate
				local pg = Instance.new("UIGradient")
				local c = Style.RarityColor(rar)
				pg.Color = rar == "Mythic" and Style.Rainbow or UiTheme.Seq({ c:Lerp(Color3.new(1, 1, 1), 0.1), c:Lerp(Color3.new(0, 0, 0), 0.25) })
				pg.Rotation = rar == "Mythic" and 0 or 90
				pg.Parent = plate
				local ps = Instance.new("UIStroke")
				ps.Color = edge
				ps.Thickness = 2
				ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				ps.Parent = plate
				plate.Parent = slot
				local rarity = text(plate, "Label", string.upper(Style.RarityName(rar)), UDim2.fromScale(0.94, 0.86), UDim2.fromScale(0.5, 0.5), edge)
				rarity.ZIndex = 5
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
	local dotPhase = 0 -- 0..1 along one tile; a resize does not jump the pattern
	local function step(dt: number)
		local now = os.clock()
		local t = now - t0
		-- dots: slide by Position modulo TileSize (seamless — the pattern repeats every tile)
		local ang = math.rad(A("DotsAngle", DT.Angle))
		local cx, cy = math.cos(ang), math.sin(ang)
		-- only the window backdrop crawls; cards, the tab pill, and every other dot layer stay where they are
		if dimDots then
			local tile = math.max(1, dimDots.TileSize.X.Offset)
			local speed = A("DotsSpeed", DT.Speed) * uiScale.Scale
			dotPhase = (dotPhase + dt * speed / tile) % 1
			dimDots.Position = UDim2.fromOffset(-tile + dotPhase * tile * cx, -tile + dotPhase * tile * cy)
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
		-- window eases in: scale OpenScaleFrom → 1 (Sine, a little longer than the old Back pop)
		openKV.Value = A("OpenScaleFrom", M.OpenScaleFrom)
		tw(openKV, A("OpenTime", M.OpenTime) + 0.16, { Value = 1 }, Enum.EasingStyle.Sine)
		-- video 5.3–5.7 s: the screen darkens, the left column and X fade in, then the cards come in one by one
		dim.BackgroundTransparency = 1
		tw(dim, M.FadeTime + 0.12, { BackgroundTransparency = DIM_T }, Enum.EasingStyle.Sine)
		if dimDots then
			dimDots.ImageTransparency = 1
			tw(dimDots, M.FadeTime + 0.12, { ImageTransparency = DOTS_T }, Enum.EasingStyle.Sine)
		end
		left.GroupTransparency, closeG.GroupTransparency = 1, 1
		tw(left, 0.25, { GroupTransparency = 0 })
		tw(closeG, 0.25, { GroupTransparency = 0 })
		for _, c in cards do
			restCard(c)
			c.shown = false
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
