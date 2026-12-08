--!nonstrict
-- HypeMeter (Snowboard ui v3, 10.11): thin vertical Hype gauge on the left screen edge, next to the trick column.
-- v3 (Daniil 14:45 «слишком много цветов»): one palette (Theme.Ride) — accent fill, white rim; 14 px wide instead of 30.
--   fill  — character attribute Hype (0..TrickLook.HypeMax), eased; a soft white «gain» glow on every rise.
--   full  — Ride.HypeChanged({uberReady}) or Hype ≥ max: rim turns accent and breathes at ~1 Hz, label «UBER»;
--           PC: a small 2-line hint under the label «UBER READY / E IN THE AIR» (no plate). Phone: the hint lives on the
--           BOOST → UBER button (TouchControls), the label only.
--   boost — attribute Boosting: label BOOST, fill white (drains).
-- Props: position (UDim2, top-left anchor), height (design px), touch (bool).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local FxClock = require(ui.util.FxClock)
local useSignal = require(ui.hooks.useSignal)
local StrokeText = require(ui.components.StrokeText)
local L = require(script.Parent.TrickLook)

local e = React.createElement
local P = Theme.Ride

local W = 14

local function HypeMeter(props)
	local h = props.height or 200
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
			setFill(st.shown)
			setFlash(math.clamp((now - st.flashAt) / 0.4, 0, 1))
			setPulse(0.5 + 0.5 * math.sin(now * 2 * math.pi)) -- 1 Hz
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
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.new(0, 0, 1 - i / 4, 0),
			BackgroundColor3 = P.Text,
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			ZIndex = 4,
		})
	end
	local showHint = full and not boosting and not props.touch
	return e("Frame", {
		Size = UDim2.fromOffset(W + 16, h + 24),
		Position = props.position,
		BackgroundTransparency = 1,
	}, {
		Bar = e("Frame", {
			Size = UDim2.fromOffset(W, h),
			Position = UDim2.fromOffset(8, 0),
			BackgroundColor3 = P.Panel,
			BackgroundTransparency = P.PanelT,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, W // 2) }),
			Edge = e("UIStroke", {
				Color = if full then P.Accent else P.Text,
				Thickness = if full then pulse:map(function(p)
					return 1.5 + 1.5 * p
				end) else 1.5,
				Transparency = if full then 0 else 0.55,
			}),
			Clip = e("Frame", {
				Size = UDim2.new(1, -4, 1, -4),
				Position = UDim2.fromOffset(2, 2),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, W // 2 - 2) }),
				Fill = e("Frame", {
					Size = fill:map(function(v)
						return UDim2.fromScale(1, v)
					end),
					Position = UDim2.fromScale(0, 1),
					AnchorPoint = Vector2.new(0, 1),
					BackgroundColor3 = if boosting then P.Text else P.Accent,
					BorderSizePixel = 0,
					ZIndex = 2,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(0, W // 2 - 2) }),
					Gain = e("Frame", { -- soft white glow on every rise
						Size = UDim2.fromScale(1, 1),
						BackgroundColor3 = P.Text,
						BackgroundTransparency = flash:map(function(f)
							return 0.5 + 0.5 * f
						end),
						BorderSizePixel = 0,
						ZIndex = 3,
					}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, W // 2 - 2) }) }),
				}),
				Ticks = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, ticks),
			}),
		}),
		Label = e(StrokeText, {
			text = if boosting then "BOOST" elseif full then "UBER" else "HYPE",
			textSize = 13,
			thickness = 1.5,
			color = if full or boosting then P.Accent else P.Muted,
			stroke = P.Ink,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(120, 16),
			position = UDim2.fromOffset(4, h + 4),
		}),
		Hint = showHint and e(StrokeText, {
			text = "UBER READY · E IN THE AIR",
			textSize = 13,
			thickness = 1.5,
			color = P.Text,
			stroke = P.Ink,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(220, 16),
			position = UDim2.fromOffset(4, h + 20),
		}) or nil,
	})
end

return HypeMeter
