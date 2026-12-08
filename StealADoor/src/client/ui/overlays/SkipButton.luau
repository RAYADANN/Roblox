--!nonstrict
-- SkipButton (ui v1): «Skip >>» during the first-visit cutscene (GDD §4.2), bottom-right, appears after
-- WorldConfig.Cutscene.SkipAfter → Run.SkipCutscene(). Replaces the core built-in one (Run.BuiltinSkip = false).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Button = require(ui.components.Button)
local useSignal = require(ui.hooks.useSignal)
local useLayout = require(ui.hooks.useLayout)

local e = React.createElement

local function SkipButton(props)
	local layout = useLayout()
	local on, setOn = React.useState(props.initial == true)
	local stamp = React.useRef(0)
	useSignal(Bridge.Run.CutsceneStarted, function()
		stamp.current += 1
		local my = stamp.current
		task.delay(Bridge.Cfg.World.Cutscene.SkipAfter, function()
			if stamp.current == my then
				setOn(true)
			end
		end)
	end)
	useSignal(Bridge.Run.CutsceneEnded, function()
		stamp.current += 1
		setOn(false)
	end)
	if not on then
		return nil
	end
	local m = 24 * layout.scale
	return e("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -m, 1, -m),
		Size = UDim2.fromOffset(220, 80),
	}, {
		Scale = e("UIScale", { Scale = layout.scale }),
		Btn = e(Button, {
			text = "Skip >>",
			style = "Gray",
			size = UDim2.fromScale(1, 1),
			onClick = function()
				Bridge.Run.SkipCutscene()
				setOn(false)
			end,
		}),
	})
end

return SkipButton
