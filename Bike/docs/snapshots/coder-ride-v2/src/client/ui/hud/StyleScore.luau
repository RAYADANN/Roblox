--!nonstrict
-- StyleScore (Snowboard ui v5, 10.11 — Daniil: «я не вижу очки крутости, пока еду»; GDD «Правки Daniil 10.11 16:35» п. 7):
-- the STYLE score of the run, big, top centre: «STYLE 12,450». The number is useRide().style = Σ banked combos
-- (points × multiplier, like the server); a bank counts it up (≈0.5 s), pulses 1.12 → 1, flashes the accent colour and
-- shows a small «+1,250» that fades. The final value is taken from RunResult.styleScore (crash style is added there).
-- Props: ride (useRide result), k (size factor: 1 PC, 0.8 phone), width, position (UDim2), anchor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local FxClock = require(ui.util.FxClock)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)

local e = React.createElement
local P = Theme.Ride

local function StyleScore(props)
	local r = props.ride
	local k = props.k or 1
	local W = props.width or 360
	local H = math.floor(52 * k + 0.5)
	local shown, setShown = React.useBinding(0)
	local pulse, animPulse = useTween(1)
	local flash, animFlash = useTween(0) -- 1 = accent, 0 = white
	local gain, animGain = useTween(1) -- 0 = visible «+N», 1 = hidden
	local gainText, setGainText = React.useBinding("")
	React.useEffect(function()
		local cur, last, seen = 0, 0, 0
		return FxClock.add(function(_, dt)
			local target = r.style:getValue()
			if target < cur then
				cur, last = target, target -- new run
				seen = target
				setShown(target)
				return
			end
			if target > seen then
				setGainText("+" .. Style.Commas(target - seen))
				seen = target
				animPulse(1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.12)
				animFlash(0, 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 1)
				animGain(1, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, 0.9)
			end
			cur = cur + (target - cur) * math.min(1, (dt or 1 / 60) * 7)
			if target - cur < 0.5 then
				cur = target
			end
			local n = math.floor(cur + 0.5)
			if n ~= last then
				last = n
				setShown(n)
			end
		end)
	end, {})
	-- ui-touch v2 (12.11, Daniil «STYLE не посередине, чуть левее»): the label was a fixed 30 % box (right-aligned) and the
	-- number a 70 % box (left-aligned), so «STYLE 0» sat left of centre → now one auto-width row [STYLE][number] centred
	-- by a UIListLayout; the «+N» hangs off the number and does not move the row.
	return e("Frame", {
		Size = UDim2.fromOffset(W, H),
		Position = props.position,
		AnchorPoint = props.anchor or Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
	}, {
		Row = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
		}, {
			Scale = e("UIScale", { Scale = pulse }),
			List = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, math.floor(10 * k + 0.5)),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Label = e(StrokeText, {
				text = "STYLE",
				textSize = math.floor(22 * k + 0.5),
				color = P.Accent,
				stroke = P.Ink,
				thickness = 2,
				autoX = true,
				size = UDim2.fromOffset(0, H),
				layoutOrder = 1,
			}),
			Num = e("Frame", {
				Size = UDim2.fromOffset(0, H),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				LayoutOrder = 2,
			}, {
				Value = e(StrokeText, {
					text = shown:map(function(n)
						return Style.Commas(n)
					end),
					textSize = math.floor(46 * k + 0.5),
					color = flash:map(function(f)
						return P.Text:Lerp(P.Accent, f)
					end),
					stroke = P.Ink,
					thickness = 3,
					autoX = true,
					size = UDim2.fromOffset(0, H),
				}),
				Gain = e("Frame", {
					Size = UDim2.fromOffset(120, math.floor(20 * k + 0.5)),
					Position = UDim2.new(1, 6, 0.5, 0),
					AnchorPoint = Vector2.new(0, 0.5),
					BackgroundTransparency = 1,
					Visible = gain:map(function(g)
						return g < 0.99
					end),
				}, {
					T = e(StrokeText, {
						text = gainText,
						textSize = math.floor(20 * k + 0.5),
						color = P.Accent,
						stroke = P.Ink,
						thickness = 2,
						xAlign = Enum.TextXAlignment.Left,
						transparency = gain,
						size = UDim2.fromScale(1, 1),
					}),
				}),
			}),
		}),
	})
end

return StyleScore
