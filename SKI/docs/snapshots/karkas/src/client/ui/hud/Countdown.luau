--!nonstrict
-- Countdown (Snowboard ui 09.11): 3 · 2 · 1 · GO! in the centre, each number punches in (scale 1.8 → 1, Back) and fades
-- out; GO! is green and bigger. Driven by RunClient.Countdown(n) (n = 0 → GO). Props: none.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local useTween = require(ui.hooks.useTween)
local useSignal = require(ui.hooks.useSignal)
local StrokeText = require(ui.components.StrokeText)

local e = React.createElement
local H = Theme.Hud

local function Countdown()
	local n, setN = React.useState(nil :: number?)
	local scale, animScale = useTween(1)
	local alpha, animAlpha = useTween(1)
	local rot, animRot = useTween(0)
	useSignal(Bridge.Run.Countdown, function(v)
		setN(v)
		animScale(1, 0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out, v == 0 and 2.2 or 1.8)
		animRot(0, 0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out, v == 0 and -8 or 6)
		animAlpha(0, 0.12, nil, nil, 1)
		animAlpha(1, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, v == 0 and 0.55 or 0.6)
	end)
	useSignal(Bridge.Run.PhaseChanged, function(p)
		if p ~= "Countdown" and p ~= "Riding" then
			setN(nil)
		end
	end)
	if n == nil then
		return nil
	end
	local go = n == 0
	return e("Frame", {
		Size = UDim2.fromOffset(420, 220),
		Position = UDim2.fromScale(0.5, 0.36),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Rotation = rot,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		Text = e(StrokeText, {
			text = go and "GO!" or tostring(n),
			textSize = go and 150 or 170,
			thickness = 7,
			transparency = alpha,
			gradient = go and Theme.Seq({ H.Green.fill[1], H.Green.fill[3] }) or Theme.Seq({ Color3.new(1, 1, 1), H.Ice.fill[1], H.Ice.fill[2] }),
			stroke = go and H.Green.edge or H.Ice.edge,
		}),
	})
end

return Countdown
