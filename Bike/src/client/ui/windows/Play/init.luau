--!nonstrict
-- Play v2 (ui play-race 14.11, Daniil: «окно PLAY под велосипеды, не под сноуборды — другая раскладка, стиль тот же»;
-- GDD «Режимы игры v1: FREERIDE + RACE» → «Окно PLAY — новая раскладка»). Green accent (the PLAY colour), the same
-- kit as every window (Window / Plate / Tabs / ActionButton / FadeIn).
--   top    — mode tabs FREERIDE / RACE
--   FREERIDE — the bike map V2 «Веер-коса» (Play/V2 + Play/Scheme, UI primitives only) with numbered start pins on
--              the DropIn arc + the line card (name, character, difficulty colour, your best, DROP IN). 3 layouts for
--              Daniil to pick from (studio rule: visual = 2–3 variants):
--                A «MAP + CARD»     — scheme top-down on the left, line card on the right        (Play/VariantA)
--                B «BIG MAP + CAROUSEL» — scheme on its side across the window, carousel below   (Play/VariantB)
--                C «TRAIL LIST»     — list of lines with scheme thumbnails, picked row opens     (Play/VariantC)
--   RACE   — course + gates, the two pads, rewards by place, your races, FIND RACE (Play/RaceTab)
-- Active layout: UI_VARIANT below («A»), overridden by PlayConfig.UiVariant if coder-systems adds it, and by
-- args.variant (stories). play_unlocks kept: locked starts show price / level, DROP IN becomes UNLOCK → confirm.
-- Props (App): args = { zone?, line?, tab? ("freeride" | "race"), variant?, confirm?, raceStats? }, visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local Window = require(ui.components.Window)
local Tabs = require(ui.components.Tabs)
local useWindows = require(ui.hooks.useWindows)
local useStore = require(ui.hooks.useStore)
local useSignal = require(ui.hooks.useSignal)
local Toast = require(ui.components.Toast)
local Unlock = require(script.Unlock)
local V2 = require(script.V2)
local RaceTab = require(script.RaceTab)
local R = require(ui.hud.Race.RaceStyle)

local e = React.createElement
local Cfg = Bridge.Cfg.Play

local UI_VARIANT = "A" -- ← the PLAY layout Daniil picks: "A" | "B" | "C"
local VARIANTS = {
	A = require(script.VariantA),
	B = require(script.VariantB),
	C = require(script.VariantC),
}

-- FREERIDE map = the first playable map of PlayConfig (Bike v1 has one map — V2)
local function freerideMap()
	for _, m in Cfg.Maps or {} do
		if not m.Soon then
			return m
		end
	end
	return nil
end

local function Body(props)
	local data = useStore()
	local _ = data -- re-render on profile changes (records / Cash / opened starts)
	local map = freerideMap()
	local zone = map and map.Zone or 1
	local lines = React.useMemo(function()
		return V2.Resolve(map)
	end, { map })
	local first = props.line
	if not first then
		local z, l = Bridge.Run.LastStart()
		if z == zone then
			first = l
		end
	end
	local sel, setSel = React.useState(function()
		for _, l in lines do
			if l.id == first then
				return l.id
			end
		end
		for _, l in lines do
			if l.recommended then
				return l.id
			end
		end
		return lines[1] and lines[1].id
	end)
	local confirm, setConfirm = React.useState(function()
		return if props.confirm then (props.line or sel) else nil
	end)
	local burst, setBurst = React.useState(nil :: { line: string, key: number }?)

	useSignal(Bridge.Store.ShopReply, function(r)
		if r.action ~= "UnlockStart" then
			return
		end
		setConfirm(nil)
		local z, l = tostring(r.id or ""):match("^(%d+):(%w+)$")
		if r.ok and z and tonumber(z) == zone then
			setBurst({ line = l, key = os.clock() })
		end
	end)
	React.useEffect(function()
		if not burst then
			return nil
		end
		local alive = true
		task.delay(1.1, function()
			if alive then
				setBurst(nil)
			end
		end)
		return function()
			alive = false
		end
	end, { burst })

	if props.tab == "race" then
		return e(RaceTab, { onFind = props.onFind, stats = props.raceStats })
	end

	local states, locked = {}, {}
	for _, l in lines do
		states[l.id] = Unlock.State(zone, l.id)
		locked[l.id] = not states[l.id].open
	end
	local Variant = VARIANTS[props.variant] or VARIANTS.A
	local kids = {
		V = e(Variant, {
			lines = lines,
			selected = sel,
			onSelect = setSel,
			states = states,
			locked = locked,
			zone = zone,
			burst = burst and burst.line,
			onGo = function(id)
				props.onGo(zone, id)
			end,
			onAsk = function(id)
				setConfirm(id)
			end,
		}),
	}
	if confirm then
		local cs = Unlock.State(zone, confirm)
		local cl
		for _, l in lines do
			if l.id == confirm then
				cl = l
			end
		end
		kids.Confirm = e(Unlock.Confirm, {
			title = if cs.index == 1 then "UNLOCK MAP?" else "UNLOCK START?",
			name = if cs.index == 1 then (map and map.Name or "") else (cl and cl.name or confirm),
			sub = if cs.index == 1 then ("with " .. (cl and cl.name or "") .. " start") else (map and map.Name or nil),
			price = cs.price,
			onNo = function()
				setConfirm(nil)
			end,
			onYes = function()
				Bridge.Run.UnlockStart(zone, confirm)
			end,
		})
	end
	return e(React.Fragment, nil, kids)
end

local function Play(props)
	local windows = useWindows()
	local args = props.args or {}
	local tab, setTab = React.useState(args.tab or "freeride")
	local variant = args.variant or Cfg.UiVariant or UI_VARIANT
	return e(Window, {
		id = "Play",
		title = "PLAY",
		icon = Theme.Img.Star,
		visible = props.visible,
		onClosed = props.onClosed,
		phoneFit = Theme.Windows.Play.Size,
		onClose = function()
			windows.close("Play")
		end,
	}, {
		Tabs = e(Tabs, {
			tabs = { { id = "freeride", label = "FREERIDE" }, { id = "race", label = "RACE" } },
			active = tab,
			onSelect = setTab,
			tabSize = Vector2.new(230, 60),
			gap = 14,
			position = UDim2.fromOffset(450, 30),
			zIndex = 5,
		}),
		[tab] = e(Body, {
			tab = tab,
			variant = variant,
			line = args.line,
			confirm = args.confirm,
			raceStats = args.raceStats,
			onGo = function(zone, line)
				windows.close("Play")
				Bridge.Run.PlayStart(zone, line)
			end,
			onFind = function(padId)
				if R.FindRace(padId) then
					windows.close("Play")
				else
					Toast.show("Races are coming soon", "bad")
				end
			end,
		}),
	})
end

return Play
