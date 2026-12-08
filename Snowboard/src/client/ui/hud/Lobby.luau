--!nonstrict
-- Lobby (Snowboard ui 09.11): lobby HUD laid out like Kart's (ui/hud/Lobby — the approved Kart Arena layout, 1920×1010
-- reference «tall» canvas):
--   left          — 2×2 tiles BOARDS / SHOP / DAILY / ZONES (Kart tile look: gradient + dots + icon + label, red badge)
--   bottom-left   — Cash plate (opens SHOP on the Cash section) + small SETTINGS gear tile next to it
--   bottom-centre — PLAY! (hud/PlayButton). play_unlocks (Daniil 18:19): the first-runs «walk to the edge» hint and the
--                   world «DROP IN» marker are removed completely (hud/DropInHint moved out to docs/snapshots/play_unlocks/removed).
-- Icons: Daniil's AnimeTycoon set already used in Kart (Theme.Img); v8: REWARDS (gift) replaced ZONES → window Playtime.
-- v4 (10.11): tile LOCKER (customization window, backpack icon) replaces BOARDS (the board shop opens from LOCKER → BOARD);
-- level bar above Cash (= Kart lobby Level: star with the level + xp / xpNext bar, Store.Data level / xp / xpNext).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local WindowStore = require(ui.WindowStore)
local FxClock = require(ui.util.FxClock)
local useAppear = require(ui.hooks.useAppear)
local useTween = require(ui.hooks.useTween)
local useStore = require(ui.hooks.useStore)
local useClock = require(ui.hooks.useClock)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local OfferPill = require(script.Parent.OfferPill) -- offers_onboarding: Limited Offer timer plate (left, under the tiles)
local PlayButton = require(script.Parent.PlayButton)
local Players = game:GetService("Players")
local DebugConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DebugConfig")) -- onboarding v3 -- play-menu: PLAY! (bottom-centre; QUICK PLAY убрана — bugfix-autorun)

-- v8: REWARDS badge = number of playtime rewards ready (Client.Progression; absent in stories → no badge)
local PlaytimeConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlaytimeConfig"))
local Progression = nil
do
	local client = script:FindFirstAncestor("Client")
	local m = client and client:FindFirstChild("Progression")
	local ok, res = pcall(function()
		return m and require(m) or nil
	end)
	Progression = ok and res or nil
end
local function playtimeReady(): number
	if not (Progression and Progression.Playtime) then
		return 0
	end
	local ok, n = pcall(function()
		local pt = Progression.Playtime()
		if not pt then
			return 0
		end
		local played = PlaytimeConfig.Played(pt.seconds, pt.at, workspace:GetServerTimeNow())
		return PlaytimeConfig.ReadyCount(played, PlaytimeConfig.ClaimedSet(pt.claimed))
	end)
	return if ok and type(n) == "number" then n else 0
end

local e = React.createElement
local H = Theme.Hud
local rgb = Color3.fromRGB

local TILE = Vector2.new(121, 120)
local COL_GAP = 36
local TILES = {
	-- v4: LOCKER (customization; its BOARD tab opens the board shop) takes the BOARDS place — the backpack is Kart's inventory icon
	{ id = "Locker", label = "Inventory", pos = Vector2.new(0, 16), icon = Theme.Img.Boards },
	{ id = "Shop", label = "Shop", pos = Vector2.new(TILE.X + COL_GAP, 16), icon = Theme.Img.Shop },
	{ id = "Daily", label = "Daily", pos = Vector2.new(0, 151), icon = Theme.Img.Daily },
	-- v8 (Daniil 13:56): REWARDS (free playtime rewards, window "Playtime") in place of ZONES (zones: PLAY menu / ZoneLocked)
	{ id = "Rewards", label = "Rewards", pos = Vector2.new(TILE.X + COL_GAP, 151), icon = Theme.Img.Gift, opens = "Playtime" },
}

local function usePop(index: number)
	local a = useAppear(index, { stagger = 0.05, base = 0.05 })
	return a:map(function(v)
		return math.max(0.01, v)
	end)
end

local function Badge(props)
	return e(Plate, {
		size = UDim2.fromOffset(40, 39),
		position = props.position,
		fill = H.Badge.fill,
		edge = H.Badge.edge,
		thickness = 3,
		corner = 20,
		dots = false,
		zIndex = 8,
	}, {
		T = e(StrokeText, { text = props.text, textSize = 24, thickness = 2, stroke = H.Badge.edge, zIndex = 3 }),
	})
end

local function Tile(props)
	local t = props.tile
	local look = H.Tile[t.id]
	local pop = usePop(props.index)
	return e(Plate, {
		scale = pop,
		name = t.id,
		size = UDim2.fromOffset(props.w or TILE.X, props.h or TILE.Y),
		position = props.position or UDim2.fromOffset(t.pos.X + TILE.X / 2, t.pos.Y + TILE.Y / 2),
		anchor = Vector2.new(0.5, 0.5),
		fill = look.fill,
		edge = look.edge,
		thickness = 4,
		corner = 16,
		dots = 120,
		onActivated = props.onActivated,
	}, {
		Icon = e("ImageLabel", {
			Image = t.icon,
			BackgroundTransparency = 1,
			Size = props.small and UDim2.fromOffset(props.iconD or 60, props.iconD or 60) or UDim2.fromOffset(96, 96),
			Position = props.small and UDim2.fromScale(0.5, 0.5) or UDim2.new(0.5, 0, 0, -6),
			AnchorPoint = props.small and Vector2.new(0.5, 0.5) or Vector2.new(0.5, 0),
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 4,
		}),
		Label = not props.small and e(StrokeText, {
			text = t.label,
			textSize = 28,
			scaled = true,
			thickness = 3,
			stroke = look.edge:Lerp(Color3.new(), 0.4),
			size = UDim2.fromOffset(117, 31),
			position = UDim2.fromOffset(2, 83),
			zIndex = 5,
		}) or nil,
		Badge = props.badge and e(Badge, { text = props.badge, position = UDim2.fromOffset((props.w or TILE.X) - 24, -16) }) or nil,
	})
end

-- Cash: counts toward the new value, pulses when it grows (money flies in)
local function CashPlate(props)
	local shown, setShown = React.useBinding(props.cash)
	local pulse, animPulse = useTween(1)
	local target = React.useRef(props.cash)
	target.current = props.cash
	React.useEffect(function()
		local cur = props.cash
		return FxClock.add(function(_, dt)
			local t = target.current
			if math.abs(t - cur) < 0.5 then
				if cur ~= t then
					cur = t
					setShown(cur)
				end
				return
			end
			cur = cur + (t - cur) * math.min(1, dt * 6)
			setShown(cur)
		end)
	end, {})
	local prev = React.useRef(props.cash)
	React.useEffect(function()
		if props.cash > prev.current then
			animPulse(1, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.15)
		end
		prev.current = props.cash
	end, { props.cash })
	local pop = usePop(5)
	return e(Plate, {
		name = "Cash",
		size = UDim2.fromOffset(270, 56),
		position = props.position,
		fill = H.Dark.fill,
		bgT = 0.1,
		edge = Theme.Color.Ink,
		thickness = 3,
		corner = 14,
		dots = 90,
		hover = 1.03,
		scale = React.joinBindings({ a = pop, b = pulse }):map(function(v)
			return v.a * v.b
		end),
		onActivated = props.onActivated,
	}, {
		Icon = e("ImageLabel", {
			Image = Theme.Img.Cash,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(76, 78),
			Position = UDim2.fromOffset(-14, -14),
			ZIndex = 4,
		}),
		Amount = e(StrokeText, {
			text = shown:map(function(n)
				return Style.Commas(n)
			end),
			textSize = 42,
			scaled = true,
			thickness = 3,
			gradient = Theme.Seq(H.Money.grad),
			stroke = H.Money.stroke,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(186, 48),
			position = UDim2.fromOffset(72, 4),
			zIndex = 4,
		}),
	})
end

-- v4: account level (= Kart lobby Level bar): star with the number + bar xp / xpNext; MAX at the cap (xpNext = 0)
local function LevelBar(props)
	local lv, xp, need = props.level or 1, props.xp or 0, props.need or 0
	local frac = need > 0 and math.clamp(xp / need, 0, 1) or 1
	local fill, animFill = useTween(frac)
	React.useEffect(function()
		animFill(frac, 0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	end, { frac })
	local pop = usePop(7)
	return e("Frame", {
		Name = "Level",
		Size = UDim2.fromOffset(346, 48),
		Position = props.position,
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", { Scale = pop }),
		Bar = e(Plate, {
			size = UDim2.fromOffset(318, 42),
			position = UDim2.fromOffset(28, 3),
			fill = H.Dark.fill,
			edge = Theme.Color.Ink,
			thickness = 3,
			corner = 14,
			dots = false,
			clip = false,
		}, {
			Fill = e("Frame", {
				Size = fill:map(function(f)
					return UDim2.new(f, -6, 1, -6)
				end),
				Position = UDim2.fromOffset(3, 3),
				BackgroundColor3 = Color3.new(1, 1, 1),
				Visible = frac > 0,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Grad = e("UIGradient", { Rotation = 90, Color = Theme.Seq(Theme.LevelBar.fill) }),
			}),
			Text = e(StrokeText, {
				text = if need > 0 then ("%s / %s XP"):format(Style.Commas(xp), Style.Commas(need)) else "MAX LEVEL",
				textSize = if props.phone then 26 else 20, -- ui-phone-audit: 20 → 7 pt on a phone
				thickness = 2,
				size = UDim2.new(1, -24, 1, 0),
				position = UDim2.fromOffset(24, 0),
				zIndex = 4,
			}),
		}),
		Star = e("Frame", { Name = "LevelStar", Size = UDim2.fromOffset(56, 48), BackgroundTransparency = 1, ZIndex = 3 }, {
			Icon = e("ImageLabel", {
				Image = Theme.Img.Star,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(70, 72),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 3,
			}),
			N = e(StrokeText, { text = tostring(lv), textSize = if lv >= 100 then 28 else 36, thickness = 2.5, stroke = Theme.LevelBar.edge, zIndex = 4 }),
		}),
	})
end

-- onboarding v3 (17.11, Daniil): debug «RESTART TUTORIAL» — Studio or DebugConfig.DebugUsers, switch
-- DebugConfig.DEBUG_TUTORIAL_BUTTON. Press → TutorialDone = false (saved; ride tutorial v2 on the next run) + the UI
-- onboarding from step PLAY right now.
local function restartTutorial()
	if Bridge.Tutorial and Bridge.Tutorial.Reset then
		Bridge.Tutorial.Reset()
	end
	local ok, err = pcall(function()
		require(ui.onboarding.Onboarding).Restart(nil)
	end)
	if not ok then
		warn("[UI] restart tutorial:", err)
	end
end

local function DebugTutorial(props)
	return e(Plate, {
		name = "DebugTutorial",
		size = UDim2.fromOffset(if props.phone then 250 else 220, if props.phone then 54 else 44),
		position = props.position,
		fill = H.Dark.fill,
		bgT = 0.2,
		edge = Theme.Color.Ink,
		thickness = 3,
		corner = 12,
		dots = false,
		hover = 1.04,
		press = 0.94,
		onActivated = restartTutorial,
	}, {
		T = e(StrokeText, { text = "RESTART TUTORIAL", textSize = if props.phone then 24 else 20, scaled = true, thickness = 2, size = UDim2.new(1, -16, 1, -8), position = UDim2.fromOffset(8, 4), zIndex = 4 }),
	})
end

local function Lobby(props)
	local data = useStore()
	local now = useClock.use()
	local daily = Bridge.Daily(now)
	local badges = { Daily = daily.ready and data and "!" or nil }
	local ready = playtimeReady()
	if ready > 0 then
		badges.Rewards = tostring(ready)
	end
	local tiles = {}
	for i, t in TILES do
		tiles[t.id] = e(Tile, {
			tile = t,
			index = i,
			badge = badges[t.id],
			onActivated = function()
				WindowStore.open(t.opens or t.id)
			end,
		})
	end
	-- ui-phone-audit (12.11): phone = one left column from the top (below the Roblox topbar, 130 design px ≈ 58 pt at
	-- ×0.445) down to Cash: nothing under the Roblox thumbstick (its ring starts ≈ 288 pt) and a 44 pt SETTINGS tile
	local phone = props.phone == true
	local MENU_Y = if phone then 136 else 361
	local menuPos = UDim2.new(0, 16, 0, MENU_Y)
	local offerPos = UDim2.new(0, 22, 0, MENU_Y + (if phone then 278 else 296))
	-- ui-phone v2 (Daniil 12.11): Level / Cash back in the bottom-left corner on a phone too (as before the audit);
	-- SETTINGS smaller (100×96 → 72×68 on a phone, 64×60 PC)
	local levelPos = UDim2.new(0, 18, 1, -144)
	local cashPos = UDim2.new(0, 22, 1, -84)
	local setW, setH = if phone then 72 else 64, if phone then 68 else 60
	local setPos = UDim2.new(0, 22 + 270 + 14 + setW / 2, 1, -84 + 28)
	return e("Frame", { Name = "Lobby", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Menu = e("Frame", {
			Size = UDim2.fromOffset(TILE.X * 2 + COL_GAP + 20, 290),
			Position = menuPos,
			BackgroundTransparency = 1,
		}, tiles),
		Offer = e(OfferPill, { position = offerPos, index = 8 }),
		Cash = e(CashPlate, {
			cash = data and data.cash or 0,
			position = cashPos,
			onActivated = function()
				WindowStore.open("Shop", { section = "Cash" })
			end,
		}),
		Level = data and data.level and e(LevelBar, {
			level = data and data.level or 1,
			xp = data and data.xp or 0,
			need = data and data.xpNext or 0,
			position = levelPos,
			phone = phone,
		}) or nil,
		Settings = e(Tile, {
			tile = { id = "Settings", label = "", icon = Theme.Img.Settings },
			index = 6,
			small = true,
			w = setW,
			h = setH,
			iconD = if phone then 58 else nil,
			position = setPos,
			onActivated = function()
				WindowStore.open("Settings")
			end,
		}),
		Play = e(PlayButton, { phase = props.phase }),
		DebugTutorial = DebugConfig.TutorialButton(Players.LocalPlayer) and e(DebugTutorial, {
			phone = phone,
			position = UDim2.new(0, 22, 1, if phone then -212 else -198),
		}) or nil,
	})
end

return Lobby
