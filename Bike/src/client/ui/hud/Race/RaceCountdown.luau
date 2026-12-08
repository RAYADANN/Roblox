--!nonstrict
-- RaceCountdown (ui play-race 14.11): race start 3 · 2 · 1 · GO! — big, in the upper centre. Three start lights over
-- the number (one more turns red each second, all green on GO), the number punches in (2.2 → 1, Back) with a tilt,
-- a ring bursts out behind it; GO! is green, bigger, and fades out. «GET READY» + riders under the lights.
-- Pure display. Props: value (3 | 2 | 1 | 0 = GO | nil = hidden), riders (number?, «6 RIDERS»), position (UDim2).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local useTween = require(ui.hooks.useTween)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)

local e = React.createElement
local H = Theme.Hud
local rgb = Color3.fromRGB

local LIGHT_OFF = { rgb(70, 76, 100), rgb(36, 40, 60) }
local LIGHT_RED = { rgb(255, 150, 140), rgb(236, 50, 50), rgb(160, 10, 20) }
local LIGHT_GREEN = H.Green.fill

local function Light(props)
	local fill = if props.state == "green" then LIGHT_GREEN elseif props.state == "red" then LIGHT_RED else LIGHT_OFF
	local on = props.state ~= "off"
	return e("Frame", {
		Size = UDim2.fromOffset(52, 52),
		BackgroundColor3 = Color3.new(1, 1, 1),
		LayoutOrder = props.order,
		ZIndex = 3,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		G = e("UIGradient", { Color = Theme.Seq(fill), Rotation = 90 }),
		S = e("UIStroke", { Color = Theme.Color.Ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Glow = on and e("Frame", {
			Size = UDim2.fromScale(1.7, 1.7),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = if props.state == "green" then LIGHT_GREEN[2] else LIGHT_RED[2],
			BackgroundTransparency = 0.72,
			ZIndex = 2,
		}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }) or nil,
		Hi = e("Frame", {
			Size = UDim2.fromScale(0.42, 0.22),
			Position = UDim2.fromScale(0.5, 0.2),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = if on then 0.45 else 0.8,
			ZIndex = 4,
		}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
	})
end

local function RaceCountdown(props)
	local v = props.value
	local scale, animScale = useTween(1)
	local rot, animRot = useTween(0)
	local alpha, animAlpha = useTween(0)
	local ring, animRing = useTween(1)
	React.useEffect(function()
		if v == nil then
			return
		end
		local go = v == 0
		animScale(1, 0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out, if go then 2.6 else 2.2)
		animRot(0, 0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out, if go then -10 else 8)
		animRing(1, 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0)
		if go then
			animAlpha(1, 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, 0.7) -- GO! stays a moment, then fades
		else
			animAlpha(0, 0.05, nil, nil, 0)
		end
	end, { v })
	if v == nil then
		return nil
	end
	local go = v == 0
	local lit = if go then 3 else math.clamp(4 - v, 0, 3)
	local lights = {
		List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i = 1, 3 do
		lights["L" .. i] = e(Light, { order = i, state = if go then "green" elseif i <= lit then "red" else "off" })
	end
	local numColor = if go then Theme.Seq({ H.Green.fill[1], H.Green.fill[3] }) else Theme.Seq({ Color3.new(1, 1, 1), H.Gold.fill[1], H.Gold.fill[3] })
	local stroke = if go then H.Green.edge else H.Gold.edge
	return e("Frame", {
		Size = UDim2.fromOffset(560, 420),
		Position = props.position or UDim2.fromScale(0.5, 0.38),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
	}, {
		Box = e(Plate, {
			size = UDim2.fromOffset(250, 82),
			position = UDim2.fromOffset(280, 52),
			anchor = Vector2.new(0.5, 0.5),
			fill = Theme.Hud.Dark.fill,
			edge = Color3.new(1, 1, 1),
			edgeT = 0.55,
			thickness = 2.5,
			corner = 41,
			dots = false,
			zIndex = 2,
		}, {
			Lights = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, lights),
		}),
		Ready = e(StrokeText, {
			text = if go then "" else (if props.riders then ("GET READY  ·  %d RIDERS"):format(props.riders) else "GET READY"),
			textSize = 26,
			thickness = 2.5,
			size = UDim2.fromOffset(560, 32),
			position = UDim2.fromOffset(0, 104),
			zIndex = 3,
		}),
		Ring = e("Frame", {
			Size = UDim2.fromOffset(220, 220),
			Position = UDim2.fromOffset(280, 268),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 1,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			S = e("UIStroke", {
				Color = if go then H.Green.fill[2] else H.Gold.fill[2],
				Thickness = 10,
				Transparency = ring:map(function(k)
					return 0.2 + 0.8 * k
				end),
			}),
			Scale = e("UIScale", {
				Scale = ring:map(function(k)
					return 0.6 + 1.3 * k
				end),
			}),
		}),
		Num = e("Frame", {
			Size = UDim2.fromOffset(460, 260),
			Position = UDim2.fromOffset(280, 268),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Rotation = rot,
			ZIndex = 4,
		}, {
			Scale = e("UIScale", { Scale = scale }),
			T = e(StrokeText, {
				text = if go then "GO!" else tostring(v),
				textSize = if go then 190 else 210,
				thickness = 8,
				transparency = alpha,
				gradient = numColor,
				stroke = stroke,
				zIndex = 4,
			}),
		}),
	})
end

return RaceCountdown
