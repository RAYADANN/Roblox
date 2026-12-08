--!nonstrict
-- Shop v7 (Snowboard ui, 11.11 — GDD «Монетизация v5», API docs/reports/monetization_v5.md): the Robux shop, still 1:1
-- the KartShop way of building (vertical tab pills on the left, ONE scroll of sections on the right, tab click scrolls to
-- its section, the section in view lights its tab), with the v7 content:
--   FEATURED (Starter Pack big, weekly teaser with timer, best bundle) · PASSES (VIP, x2 Cash, x2 XP with their bonuses)
--   · BUNDLES (5: board + effects, struck value, −N %) · WEEKLY (3 exclusives, timer) · CASES (Secret Case first: rarest
--   items with chances, x1 / x3 / x10, CONTENTS window, pity «Mythic+ in N») · BOARDS (4 Robux boards, spinning, stats)
--   · CASH (4 packs with bonus).
-- Sections: windows/Shop/Sections.luau, parts: Parts.luau, case contents: Contents.luau. Purchases only through
-- RunClient (BuyProduct / BuyWeekly / OpenCase / BuyCaseRobux / EquipBoard / EquipItem). The case roulette plays from
-- UiRoot on CaseOpened (ui/CaseOpening).
-- Phone (short side < 420, e.g. 844 × 390): a wider, lower canvas 1180 × 560 so the whole window scales ×0.7 instead of
-- ×0.47 — buttons 64 design px ≈ 45 pt, text ≥ 16 design px.
-- Props (from App): args = { section = "Featured" | "Passes" | "Bundles" | "Weekly" | "Cases" | "Boards" | "Cash",
-- contents = caseId?, product = ProductConfig key? (v7 lobby showcase: that card glows and is scrolled into view) },
-- visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Window = require(ui.components.Window)
local Tabs = require(ui.components.Tabs)
local StrokeText = require(ui.components.StrokeText)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useTween = require(ui.hooks.useTween)
local FxClock = require(ui.util.FxClock)
local Sections = require(script.Sections)
local Contents = require(script.Contents)

local e = React.createElement

local HEAD = 58 -- section title row
local SECTION_GAP = 34
local PC = { canvas = nil, tabs = UDim2.fromOffset(28, 150), tab = Vector2.new(252, 62), gap = 6, scrollPos = UDim2.fromOffset(298, 30), scrollSize = UDim2.fromOffset(890, 768) }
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
	local first = props.section or "Featured"
	local active, setActive = React.useState(first)
	local contents, setContents = React.useState(props.contents)
	local scrollRef = React.useRef(nil)
	local scrollY, animScroll = useTween(0)
	local driving = React.useRef(false)
	local topsRef = React.useRef({})

	-- build every section (heights depend on data: Starter Pack hidden once bought)
	local ctx = {
		data = data,
		cash = data and data.cash or 0,
		phone = props.phone,
		go = nil,
		contents = setContents,
	}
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
	local built, tops, y = {}, {}, 16
	for i, id in Sections.ORDER do
		curId = id
		ctx.base = (i - 1) * 4
		local ok, res = pcall(Sections[id], ctx)
		if not ok then
			warn("[Shop] section " .. id .. ": " .. tostring(res))
			res = { h = 60, kids = {} }
		end
		built[id] = res
		tops[id] = y
		y += HEAD + res.h + SECTION_GAP
	end
	topsRef.current = tops
	local contentH = y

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
		local h = hlRef.current
		if h and h.id then -- scroll so the highlighted card sits near the top
			task.defer(goTo, h.id, math.max(0, h.y - 20))
		elseif first ~= "Featured" then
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
	for _, id in Sections.ORDER do
		local res = built[id] -- buttons call ctx.go at click time (set above)
		sections[id] = e(SectionFrame, { id = id, y = tops[id], h = res.h, kids = res.kids })
	end

	local tabs = {}
	for _, id in Sections.ORDER do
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
			onSelect = goTo,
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
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			CanvasSize = UDim2.fromOffset(0, contentH + 120),
			[React.Change.CanvasPosition] = function(rbx)
				if driving.current then
					return
				end
				local yy = rbx.CanvasPosition.Y / canvasK(rbx) + 160
				local cur = Sections.ORDER[1]
				for _, id in Sections.ORDER do
					if yy >= (topsRef.current[id] or 0) then
						cur = id
					end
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
			id = "Shop",
			title = "SHOP",
			headerSize = 60,
			size = L.canvas,
			fit = L.canvas,
			visible = props.visible,
			onClosed = props.onClosed,
			onClose = function()
				windows.close("Shop")
			end,
		}, {
			Body = phone ~= nil and e(Body, { key = (if phone then "phone" else "pc") .. tostring(args.product), section = args.section, product = args.product, contents = args.contents, phone = phone }) or nil,
		}),
	})
end

return Shop
