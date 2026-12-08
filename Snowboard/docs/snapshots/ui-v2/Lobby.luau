--!nonstrict
-- Lobby (Snowboard ui 09.11): lobby HUD laid out like Kart's (ui/hud/Lobby — the approved Kart Arena layout, 1920×1010
-- reference «tall» canvas):
--   left          — 2×2 tiles BOARDS / SHOP / DAILY / ZONES (Kart tile look: gradient + dots + icon + label, red badge)
--   bottom-left   — Cash plate (opens SHOP on the Cash section) + small SETTINGS gear tile next to it
--   bottom-centre — PLAY! (the one shine of the screen) = ride the highest open zone; under it the zone name
-- Icons: Daniil's AnimeTycoon set already used in Kart (Theme.Img); ZONES uses the Kart level star.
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

local e = React.createElement
local H = Theme.Hud
local rgb = Color3.fromRGB

local TILE = Vector2.new(121, 120)
local COL_GAP = 36
local TILES = {
	{ id = "Boards", label = "Boards", pos = Vector2.new(0, 16), icon = Theme.Img.Boards },
	{ id = "Shop", label = "Shop", pos = Vector2.new(TILE.X + COL_GAP, 16), icon = Theme.Img.Shop },
	{ id = "Daily", label = "Daily", pos = Vector2.new(0, 151), icon = Theme.Img.Daily },
	{ id = "Zones", label = "Zones", pos = Vector2.new(TILE.X + COL_GAP, 151), icon = Theme.Img.Star },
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
			Size = props.small and UDim2.fromOffset(60, 60) or UDim2.fromOffset(96, 96),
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

local function Play(props)
	local pop = usePop(7)
	local busy = props.phase == "Starting"
	return e("Frame", {
		Name = "Play",
		Size = UDim2.fromOffset(300, 150),
		Position = UDim2.new(0.5, 0, 1, -32),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
	}, {
		Button = e(Plate, {
			size = UDim2.fromOffset(300, 104),
			position = UDim2.fromOffset(150, 52),
			anchor = Vector2.new(0.5, 0.5),
			fill = H.Green.fill,
			edge = H.Green.edge,
			thickness = 4,
			corner = 22,
			dots = 140,
			shine = true,
			scale = pop,
			onActivated = props.onActivated,
		}, {
			Label = e(StrokeText, { text = busy and "LOADING..." or "PLAY!", textSize = busy and 40 or 62, thickness = 4, stroke = H.Green.text, zIndex = 4 }),
		}),
		Zone = e(StrokeText, {
			text = props.zoneName,
			textSize = 26,
			thickness = 2.5,
			size = UDim2.fromOffset(300, 30),
			position = UDim2.fromOffset(0, 112),
		}),
	})
end

local function Lobby(props)
	local data = useStore()
	local now = useClock.use()
	local daily = Bridge.Daily(now)
	local zone = Bridge.BestZone()
	local zcfg = Bridge.Cfg.Economy.Zones[zone]
	local badges = { Daily = daily.ready and data and "!" or nil }
	-- a new zone can be bought → badge on ZONES
	local nextZone = Bridge.Cfg.Economy.Zones[(data and data.unlockedZones or 1) + 1]
	if data and nextZone and data.cash >= nextZone.Price then
		badges.Zones = "!"
	end
	local tiles = {}
	for i, t in TILES do
		tiles[t.id] = e(Tile, {
			tile = t,
			index = i,
			badge = badges[t.id],
			onActivated = function()
				WindowStore.open(t.id)
			end,
		})
	end
	return e("Frame", { Name = "Lobby", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Menu = e("Frame", {
			Size = UDim2.fromOffset(TILE.X * 2 + COL_GAP + 20, 290),
			Position = UDim2.new(0, 16, 0, 361),
			BackgroundTransparency = 1,
		}, tiles),
		Cash = e(CashPlate, {
			cash = data and data.cash or 0,
			position = UDim2.new(0, 22, 1, -84),
			onActivated = function()
				WindowStore.open("Shop", { section = "Cash" })
			end,
		}),
		Settings = e(Tile, {
			tile = { id = "Settings", label = "", icon = Theme.Img.Settings },
			index = 6,
			small = true,
			w = 64,
			h = 60,
			position = UDim2.new(0, 22 + 270 + 18 + 32, 1, -84 + 28),
			onActivated = function()
				WindowStore.open("Settings")
			end,
		}),
		Play = e(Play, {
			phase = props.phase,
			zoneName = zcfg and zcfg.Name or "",
			onActivated = function()
				if props.phase == "Lobby" then
					Bridge.Run.RequestRun(zone)
				end
			end,
		}),
	})
end

return Lobby
