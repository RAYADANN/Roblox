--!nonstrict
-- UberHint (Snowboard ui v6, 10.11): the big «UBER — press E» cue, shown exactly while the character attribute
-- `UberWindow` is true (coder-ride v7: the Hype gauge is full AND the Uber can start in the air right now).
-- PC only (on the phone the BOOST button turns into the pulsing UBER button instead — hud/TouchControls).
-- Look = HUD v3/v5 palette (Theme.Ride): dark glass pill, white text, ice-blue accent rim breathing at 1 Hz, key cap «E».
-- Place: right edge, upper third — not in the centre 50 % × 50 % (clear of the rider), below the Cash plate.
-- In: slide from the right + pop (Back 0.22 s); out: fade 0.12 s. Never blocks input (Interactable = false).
-- Props: dw, dh (design size of the HUD canvas), k (scale, default 1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)

local e = React.createElement
local P = Theme.Ride

local W, H = 276, 62

local function UberHint(props)
	local k = props.k or 1
	local a, animA = useTween(0)
	local on, setOn = React.useState(false)
	local pulse, setPulse = React.useBinding(0)

	React.useEffect(function()
		return FxClock.add(function(now)
			local ch = Bridge.Player and Bridge.Player.Character
			local w = ch ~= nil and ch:GetAttribute("UberWindow") == true
			setOn(function(old)
				return if old == w then old else w
			end)
			setPulse(0.5 + 0.5 * math.sin(now * 2 * math.pi)) -- 1 Hz, like the other HUD pulses
		end)
	end, {})

	React.useEffect(function()
		if on then
			animA(1, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		else
			animA(0, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end, { on })

	return e("CanvasGroup", {
		Size = UDim2.fromOffset(W, H),
		Position = a:map(function(v)
			return UDim2.new(1, -28 + (1 - v) * 60, 0, (props.dh or 720) * 0.33)
		end),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		GroupTransparency = a:map(function(v)
			return 1 - math.clamp(v, 0, 1)
		end),
		Visible = a:map(function(v)
			return v > 0.01
		end),
		Interactable = false,
		ZIndex = 20,
	}, {
		Scale = e("UIScale", {
			Scale = React.joinBindings({ a = a, p = pulse }):map(function(v)
				return k * (0.85 + 0.15 * math.clamp(v.a, 0, 1.2)) * (1 + 0.03 * v.p)
			end),
		}),
		Pill = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = P.Panel,
			BackgroundTransparency = 0.18,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 18) }),
			Rim = e("UIStroke", {
				Color = P.Accent,
				Thickness = pulse:map(function(p)
					return 3 + 2 * p
				end),
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Key = e("Frame", {
				Size = UDim2.fromOffset(44, 44),
				Position = UDim2.fromOffset(10, 9),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
				Fill = e("UIGradient", { Color = Theme.Seq({ Color3.fromRGB(235, 250, 255), P.Accent }), Rotation = 90 }),
				Edge = e("UIStroke", { Color = P.Ink, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
				T = e(StrokeText, { text = "E", textSize = 32, thickness = 2.5, stroke = P.Ink, zIndex = 3 }),
			}),
			Title = e(StrokeText, {
				text = "UBER",
				textSize = 34,
				thickness = 3,
				color = P.Accent,
				stroke = P.Ink,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(100, 36),
				position = UDim2.fromOffset(66, 4),
			}),
			Sub = e(StrokeText, {
				text = "press E",
				textSize = 20,
				thickness = 2,
				color = P.Text,
				stroke = P.Ink,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(190, 22),
				position = UDim2.fromOffset(66, 34),
			}),
		}),
	})
end

return UberHint
