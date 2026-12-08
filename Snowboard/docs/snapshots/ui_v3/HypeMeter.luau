--!nonstrict
-- HypeMeter (Snowboard ui, trick-presentation 10.11 — SSX «очки крутости»): vertical Hype gauge on the left screen edge.
--   fill  — character attribute Hype (0..TrickLook.HypeMax, coder-ride, 10 Hz), violet → gold gradient, 4 segment ticks;
--           eased toward the value, a white «gain» flash on every rise.
--   full  — Ride.HypeChanged({uberReady}) or Hype ≥ max: rim turns gold and pulses, «UBER READY» plate punches in next to
--           the top + key hint (E / tap UBER).
--   boost — attribute Boosting: label BOOST (orange) and the fill flickers while it drains.
-- Props: position (UDim2, top-left anchor), height (design px), touch (bool: hint text «TAP UBER» instead of «E»).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local useSignal = require(ui.hooks.useSignal)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local L = require(script.Parent.TrickLook)

local e = React.createElement
local H = Theme.Hud
local rgb = Color3.fromRGB

local W = 30

local function UberReady(props)
	local s, animS = useTween(0)
	React.useEffect(function()
		animS(1, 0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
	end, {})
	return e(Plate, {
		size = UDim2.fromOffset(164, 58),
		position = props.position,
		anchor = Vector2.new(0, 0.5),
		fill = L.Uber.fill,
		edge = H.Gold.fill[2],
		thickness = 3,
		corner = 16,
		dots = 90,
		rotationDeg = -4,
		scale = React.joinBindings({ s = s, p = props.pulse }):map(function(v)
			return math.max(0.01, v.s * (1 + 0.06 * v.p))
		end),
	}, {
		T = e(StrokeText, { text = "UBER READY", textSize = 26, thickness = 3, stroke = L.Uber.edge, size = UDim2.new(1, -8, 0, 30), position = UDim2.fromOffset(4, 3), zIndex = 3 }),
		K = e(StrokeText, {
			text = if props.touch then "TAP UBER IN AIR" else "E IN THE AIR",
			textSize = 16,
			thickness = 2,
			color = H.Gold.fill[1],
			stroke = L.Uber.edge,
			size = UDim2.new(1, -8, 0, 20),
			position = UDim2.fromOffset(4, 33),
			zIndex = 3,
		}),
	})
end

local function HypeMeter(props)
	local h = props.height or 260
	local fill, setFill = React.useBinding(0)
	local flash, setFlash = React.useBinding(1)
	local pulse, setPulse = React.useBinding(0)
	local full, setFull = React.useState(false)
	local boosting, setBoosting = React.useState(false)
	local st = React.useRef({ shown = 0, last = 0, flashAt = -10, ready = false }).current

	useSignal(Bridge.Ride and Bridge.Ride.HypeChanged, function(info)
		if type(info) == "table" then
			st.ready = info.uberReady == true
		end
	end)

	React.useEffect(function()
		return FxClock.add(function(now, dt)
			local ch = Bridge.Player and Bridge.Player.Character
			local v = ch and ch:GetAttribute("Hype")
			local target = math.clamp((if type(v) == "number" then v else 0) / L.HypeMax, 0, 1)
			if target > st.last + 0.005 then
				st.flashAt = now
			end
			st.last = target
			dt = dt or 1 / 60
			st.shown += (target - st.shown) * math.min(1, dt * 9)
			local b = ch ~= nil and ch:GetAttribute("Boosting") == true
			setFill(st.shown * (if b then 0.97 + 0.03 * math.sin(now * 40) else 1))
			setFlash(math.clamp((now - st.flashAt) / 0.35, 0, 1))
			setPulse(0.5 + 0.5 * math.sin(now * 7))
			local f = st.ready or target >= 0.999
			setFull(function(old)
				return if old == f then old else f
			end)
			setBoosting(function(old)
				return if old == b then old else b
			end)
		end)
	end, {})

	local ticks = {}
	for i = 1, 3 do
		ticks["T" .. i] = e("Frame", {
			Size = UDim2.new(1, 0, 0, 2),
			Position = UDim2.new(0, 0, 1 - i / 4, -1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			ZIndex = 4,
		})
	end
	return e("Frame", {
		Size = UDim2.fromOffset(W + 16, h + 40),
		Position = props.position,
		BackgroundTransparency = 1,
	}, {
		Bar = e("Frame", {
			Size = UDim2.fromOffset(W, h),
			Position = UDim2.fromOffset(8, 0),
			BackgroundColor3 = H.Dark.fill[2],
			BackgroundTransparency = 0.12,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, W // 2) }),
			Edge = e("UIStroke", {
				Color = if full then H.Gold.fill[2] else Color3.new(1, 1, 1),
				Thickness = if full then pulse:map(function(p)
					return 3 + 2.5 * p
				end) else 2.5,
				Transparency = if full then 0 else 0.4,
			}),
			Clip = e("Frame", {
				Size = UDim2.new(1, -6, 1, -6),
				Position = UDim2.fromOffset(3, 3),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, W // 2 - 3) }),
				Fill = e("Frame", {
					Size = fill:map(function(v)
						return UDim2.fromScale(1, v)
					end),
					Position = UDim2.fromScale(0, 1),
					AnchorPoint = Vector2.new(0, 1),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
					ZIndex = 2,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(0, W // 2 - 3) }),
					Grad = e("UIGradient", {
						Color = Theme.Seq(if boosting then L.Fire.fill else { H.Gold.fill[1], H.Gold.fill[2], L.Uber.fill[2], L.Uber.fill[3] }),
						Rotation = 90,
					}),
					Gain = e("Frame", { -- white flash on every rise
						Size = UDim2.fromScale(1, 1),
						BackgroundColor3 = Color3.new(1, 1, 1),
						BackgroundTransparency = flash:map(function(f)
							return 0.25 + 0.75 * f
						end),
						BorderSizePixel = 0,
						ZIndex = 3,
					}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, W // 2 - 3) }) }),
				}),
				Ticks = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, ticks),
			}),
		}),
		Label = e(StrokeText, {
			text = if boosting then "BOOST" elseif full then "UBER" else "HYPE",
			textSize = 18,
			thickness = 2.5,
			color = if boosting then L.Fire.fill[1] elseif full then H.Gold.fill[1] else Color3.new(1, 1, 1),
			stroke = if boosting then L.Fire.edge elseif full then L.Uber.edge else Theme.Color.Ink,
			size = UDim2.fromOffset(80, 24),
			position = UDim2.new(0, 8 + W / 2, 0, h + 6),
			anchor = Vector2.new(0.5, 0),
		}),
		Ready = full and not boosting and e(UberReady, { position = UDim2.fromOffset(8 + W + 12, 30), pulse = pulse, touch = props.touch }) or nil,
	})
end

return HypeMeter
