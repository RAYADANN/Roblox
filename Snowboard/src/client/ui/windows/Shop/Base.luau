--!nonstrict
-- Shop/Base (Snowboard ui v8, 11.11): ONE shop window built for either currency (Daniil 13:56 «разделить на два магазина»):
--   Base("Robux") → window "Shop"     ROBUX SHOP: green accent, Robux icon; HUD shop tile, Cash plate, lobby Robux showcase
--                                      zones (Opens = "Shop" + Section / Product attributes).
--   Base("Cash")  → window "CashShop" CASH SHOP: gold accent, bills icon, the player's Cash in the header; the lobby SHOP hut
--                                      (LobbyInteract zone Opens = "CashShop").
-- Same building as v7 (KartShop 1:1: vertical tab pills on the left, ONE scroll of sections on the right, tab click scrolls
-- to its section, the section in view lights its tab). Sections / order per currency: Shop/Sections (S.SHOPS), parts:
-- Parts.luau, case contents: Contents.luau. A section with nothing to sell (e.g. no Cash weekly item) has no tab.
-- Phone (short side < 420, e.g. 844 × 390): canvas 1180 × 560 so the window scales ×0.7 — buttons 64–76 design px.
-- Props (from App): args = { section, contents = caseId?, product = ProductConfig key? (that card glows and is scrolled
-- into view) }, visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Window = require(ui.components.Window)
local Tabs = require(ui.components.Tabs)
local StrokeText = require(ui.components.StrokeText)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useTween = require(ui.hooks.useTween)
local FxClock = require(ui.util.FxClock)
local Sections = require(script.Parent.Sections)
local Contents = require(script.Parent.Contents)
local Parts = require(script.Parent.Parts)
-- analytics 14.11: ленивый мост к Client.Analytics (вкладки, содержимое кейса); в сторис / без Play — ничего
local function track(fn: string, a: any, b: any?)
	if not game:GetService("RunService"):IsRunning() then
		return
	end
	pcall(function()
		local m = ui.Parent:FindFirstChild("Analytics")
		if m and a ~= nil then
			(require(m) :: any)[fn](a, b)
		end
	end)
end
local Analytics = {
	Tab = function(kind: any, tab: any)
		track("Tab", kind, tab)
	end,
	CaseContents = function(caseId: any)
		track("CaseContents", caseId)
	end,
}

local e = React.createElement

local HEAD = 58 -- section title row
local SECTION_GAP = 34
-- fix2 (11.11): PC scroll starts BELOW the window header (440 × 112: icon + title, X at y 60) and clips at its own top
-- edge — at y 30 the cards scrolled up next to «CASH SHOP» and the «Cases» title ran into «SHOP» (phone: y 96 already)
local PC = { canvas = nil, tabs = UDim2.fromOffset(28, 150), tab = Vector2.new(252, 62), gap = 6, scrollPos = UDim2.fromOffset(298, 112), scrollSize = UDim2.fromOffset(890, 690) }
local PHONE = { canvas = Vector2.new(1180, 560), tabs = UDim2.fromOffset(14, 104), tab = Vector2.new(196, 54), gap = 5, scrollPos = UDim2.fromOffset(206, 96), scrollSize = UDim2.fromOffset(892, 458) }

-- CanvasPosition is in screen px (the window UIScale scales the canvas): design px → screen px factor
local function canvasK(sc: ScrollingFrame): number
	local off = sc.CanvasSize.Y.Offset
	local k = if off > 0 then sc.AbsoluteCanvasSize.Y / off else 1
	return if k > 0.01 then k else 1
end

local function SectionFrame(props)
	local t = Sections.TITLES[props.id]
	return e("Frame", {
		Size = UDim2.fromOffset(870, HEAD + props.h),
		Position = UDim2.fromOffset(0, props.y),
		BackgroundTransparency = 1,
	}, {
		Title = e(StrokeText, {
			text = t[1],
			textSize = 40,
			color = t[2],
			thickness = 2,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(320, 50),
			position = UDim2.fromOffset(14, 0),
		}),
		Line = e("Frame", {
			Size = UDim2.fromOffset(500, 3),
			Position = UDim2.fromOffset(347, 23),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
		}),
		Content = e("Frame", { Size = UDim2.fromOffset(870, props.h), Position = UDim2.fromOffset(0, HEAD), BackgroundTransparency = 1 }, props.kids),
	})
end

local function Body(props)
	local data = useStore()
	local L = if props.phone then PHONE else PC
	local shop = Sections.SHOPS[props.kind] or Sections.SHOPS.Robux
	-- build every section first (heights depend on data; empty sections are skipped) → the first tab is known
	local ctx = {
		kind = props.kind,
		data = data,
		cash = data and data.cash or 0,
		level = data and data.level or 1,
		phone = props.phone,
		go = nil,
		contents = nil,
	}
	local contents, setContents = React.useState(props.contents)
	ctx.contents = function(caseId) -- analytics 14.11: открыто окно содержимого кейса
		if caseId then
			Analytics.CaseContents(caseId)
		end
		setContents(caseId)
	end
	local scrollRef = React.useRef(nil)
	local scrollY, animScroll = useTween(0)
	local driving = React.useRef(false)
	local topsRef = React.useRef({})

	-- v7: product to highlight (lobby showcase: args.product = ProductConfig key, "Case.Secret.10" matches "Case.Secret")
	local product = props.product
	local hlAt = nil -- { id, y } of the highlighted card
	local curId = nil
	if type(product) == "string" and product ~= "" then
		ctx.hl = function(key, cy)
			if product == key or product:sub(1, #key + 1) == key .. "." then
				if not hlAt then
					hlAt = { id = curId, y = cy }
				end
				return true
			end
			return false
		end
	end
	local built, tops, order, y = {}, {}, {}, 16
	for i, id in shop.order do
		curId = id
		ctx.base = (i - 1) * 4
		local ok, res = pcall(shop.fn[id], ctx)
		if not ok then
			warn("[Shop] section " .. id .. ": " .. tostring(res))
			res = { h = 60, kids = {} }
		end
		if res then
			table.insert(order, id)
			built[id] = res
			tops[id] = y
			y += HEAD + res.h + SECTION_GAP
		end
	end
	local orderRef = React.useRef(order)
	orderRef.current = order
	topsRef.current = tops
	local contentH = y
	local first = if props.section and tops[props.section] then props.section else order[1]
	local active, setActive = React.useState(first)

	local hlRef = React.useRef(nil)
	hlRef.current = hlAt
	local function goTo(id, extra)
		setActive(id)
		local sc = scrollRef.current
		local target = (topsRef.current[id] or 0) - 16 + (extra or 0)
		driving.current = true
		animScroll(target, 0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, sc and sc.CanvasPosition.Y / canvasK(sc) or 0, nil, function()
			driving.current = false
		end)
	end
	ctx.go = goTo

	React.useEffect(function()
		Analytics.Tab(props.kind, first) -- analytics 14.11: вкладка, с которой открылся магазин
		if props.contents then
			Analytics.CaseContents(props.contents)
		end
		local h = hlRef.current
		if h and h.id then -- scroll so the highlighted card sits near the top
			task.defer(goTo, h.id, math.max(0, h.y - 20))
		elseif first ~= order[1] then
			task.defer(goTo, first)
		end
		return FxClock.add(function()
			local sc = scrollRef.current
			if sc and driving.current then
				sc.CanvasPosition = Vector2.new(0, scrollY:getValue() * canvasK(sc))
			end
		end)
	end, {})

	local sections = {}
	for _, id in order do
		local res = built[id] -- buttons call ctx.go at click time (set above)
		sections[id] = e(SectionFrame, { id = id, y = tops[id], h = res.h, kids = res.kids })
	end

	local tabs = {}
	for _, id in order do
		table.insert(tabs, { id = id, label = Sections.TITLES[id][1] })
	end
	return e(React.Fragment, nil, {
		Tabs = e(Tabs, {
			tabs = tabs,
			active = active,
			vertical = true,
			tabSize = L.tab,
			gap = L.gap,
			position = L.tabs,
			onSelect = function(id) -- analytics 14.11: вкладка магазина
				Analytics.Tab(props.kind, id)
				goTo(id)
			end,
		}),
		Scroll = e("ScrollingFrame", {
			ref = scrollRef,
			Size = L.scrollSize,
			Position = L.scrollPos,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = if props.phone then 8 else 5,
			ScrollBarImageColor3 = Color3.new(1, 1, 1),
			ScrollBarImageTransparency = 0.55,
			-- vertical only. fix2: with canvas width 0 (= the frame width) the window still lost the vertical bar's width
			-- → a horizontal bar appeared; canvas width = the content (10 + 870 = 880) < window 890 − bar 8
			ScrollingDirection = Enum.ScrollingDirection.Y,
			VerticalScrollBarInset = Enum.ScrollBarInset.None,
			HorizontalScrollBarInset = Enum.ScrollBarInset.None,
			ClipsDescendants = true,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			CanvasSize = UDim2.fromOffset(880, contentH + 120),
			[React.Change.CanvasPosition] = function(rbx)
				if driving.current then
					return
				end
				-- fix2: the section whose title is in the top third of the visible area lights its tab
				local k = canvasK(rbx)
				local yy = (rbx.CanvasPosition.Y + rbx.AbsoluteWindowSize.Y / 3) / k
				local cur = orderRef.current[1]
				for _, id in orderRef.current do
					if yy >= (topsRef.current[id] or 0) then
						cur = id
					end
				end
				-- v8: scrolled to the very bottom → the last section (it can be too short to reach the top)
				if rbx.CanvasPosition.Y >= rbx.AbsoluteCanvasSize.Y - rbx.AbsoluteWindowSize.Y - 4 then
					cur = orderRef.current[#orderRef.current] or cur
				end
				setActive(function(old)
					return if old == cur then old else cur
				end)
			end,
		}, {
			Content = e("Frame", { Size = UDim2.fromOffset(870, contentH), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1 }, sections),
		}),
		Contents = contents and e(Contents, {
			caseId = contents,
			size = L.canvas or Theme.Windows.Shop.Size,
			onClose = function()
				setContents(nil)
			end,
		}) or nil,
	})
end

-- v8: per-currency window look
local KINDS = {
	Robux = { id = "Shop", title = "ROBUX SHOP", icon = Theme.Img.Robux },
	Cash = { id = "CashShop", title = "CASH SHOP", icon = Theme.Img.CashStack },
}

local function Balance(props)
	local data = useStore()
	return e(Parts.Balance, {
		cash = data and data.cash or 0,
		size = UDim2.fromOffset(250, 52),
		position = props.position,
		zIndex = 6,
	})
end

return function(kind: string)
	local K = KINDS[kind] or KINDS.Robux
	local function Shop(props)
		local windows = useWindows()
		local args = props.args or {}
		-- v7 fix: nil until the frame is measured — the body is not built in the PC layout first (on a phone that
		-- transient frame put the scroll at y 30, under the window header: the «Featured» title crossed «SHOP»)
		local phone, setPhone = React.useState(nil)
		local L = if phone then PHONE else PC
		return e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			[React.Change.AbsoluteSize] = function(rbx)
				setPhone(Theme.Tier(rbx.AbsoluteSize) == "phone")
			end,
			ref = function(rbx)
				if rbx and rbx.AbsoluteSize.X > 0 then
					task.defer(setPhone, Theme.Tier(rbx.AbsoluteSize) == "phone")
				end
			end,
		}, {
			Window = e(Window, {
				id = K.id,
				title = K.title,
				icon = K.icon,
				headerSize = 52,
				size = L.canvas,
				fit = L.canvas,
				visible = props.visible,
				onClosed = props.onClosed,
				onClose = function()
					windows.close(K.id)
				end,
			}, {
				-- Cash shop: the player's Cash — PC under the title (left column, above the tabs), phone top-right by the X
				Balance = kind == "Cash" and phone ~= nil and e(Balance, {
					position = if phone then UDim2.new(1, -120 - 250, 0, 34) else UDim2.fromOffset(28, 92),
				}) or nil,
				Body = phone ~= nil and e(Body, { key = (if phone then "phone" else "pc") .. tostring(args.product), kind = kind, section = args.section, product = args.product, contents = args.contents, phone = phone }) or nil,
			}),
		})
	end
	return Shop
end
