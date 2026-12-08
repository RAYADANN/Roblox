--!nonstrict
-- Controls (ui-react 07.11, Settings): the three row controls of the settings panel, in the window accent.
--   Controls.Slider { value 0..1, onChange(v) }   track + accent fill + white knob, drag / tap; the % to its right
--   Controls.Toggle { value bool, onChange(b) }    pill switch: ON green (BUY look) / OFF grey, knob slides (Back)
--   Controls.Segment { options {string}, value, onChange(opt) }  2+ options, accent pill slides to the chosen one
-- All are laid out right-aligned: props.position = right-middle point (AnchorPoint 1, 0.5).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local ui = script.Parent.Parent.Parent
local Style = require(ui.util.Style)
local useTheme = require(ui.hooks.useTheme)
local useTween = require(ui.hooks.useTween)
local useHoverPress = require(ui.hooks.useHoverPress)
local StrokeText = require(ui.components.StrokeText)
local Dots = require(ui.components.Dots)
local Shine = require(ui.components.Shine)

local e = React.createElement
local Controls = {}

local function isPress(i: InputObject)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

-- slider -----------------------------------------------------------------------------------------------------------
local TRACK_W, TRACK_H = 300, 18

function Controls.Slider(props)
	local accent = useTheme().accent
	local trackRef = React.useRef(nil)
	local dragging, setDragging = React.useState(false)
	local knob, animKnob = useTween(1)
	local value = math.clamp(props.value or 0, 0, 1)

	local function fromX(x: number)
		local tr = trackRef.current
		if not tr then
			return
		end
		local v = math.clamp((x - tr.AbsolutePosition.X) / math.max(tr.AbsoluteSize.X, 1), 0, 1)
		v = math.floor(v * 20 + 0.5) / 20 -- steps of 5 %
		if props.onChange then
			props.onChange(v)
		end
	end

	React.useEffect(function()
		if not dragging then
			return nil
		end
		animKnob(1.2, 0.12, Enum.EasingStyle.Back)
		local moved = UserInputService.InputChanged:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
				fromX(i.Position.X)
			end
		end)
		local ended = UserInputService.InputEnded:Connect(function(i)
			if isPress(i) then
				setDragging(false)
			end
		end)
		return function()
			moved:Disconnect()
			ended:Disconnect()
			animKnob(1, 0.2, Enum.EasingStyle.Back)
		end
	end, { dragging })

	return e("Frame", {
		Size = UDim2.fromOffset(TRACK_W + 96, 50),
		Position = props.position,
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
	}, {
		Track = e("Frame", {
			ref = trackRef,
			Size = UDim2.fromOffset(TRACK_W, TRACK_H),
			Position = UDim2.new(0, 12, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = UiTheme.Color.InkDeep,
			BackgroundTransparency = 0.2,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = accent.Edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Fill = e("Frame", {
				Size = UDim2.fromScale(math.max(value, 0.001), 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = value <= 0 and 1 or 0,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Grad = e("UIGradient", { Color = UiTheme.Seq(accent.Pill) }),
			}),
			Knob = e("Frame", {
				Size = UDim2.fromOffset(36, 36),
				Position = UDim2.fromScale(value, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 3,
			}, {
				Scale = e("UIScale", { Scale = knob }),
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Grad = e("UIGradient", { Color = UiTheme.Seq(UiTheme.Overlay), Rotation = 90 }),
				Edge = e("UIStroke", { Color = accent.Edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			}),
			Hit = e("TextButton", { -- taller than the track: easy to grab on mobile
				Text = "",
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 40, 0, 56),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = 4,
				[React.Event.InputBegan] = function(_, i)
					if isPress(i) then
						fromX(i.Position.X)
						setDragging(true)
					end
				end,
			}),
		}),
		Value = e(StrokeText, {
			text = math.floor(value * 100 + 0.5) .. "%",
			textSize = 26,
			thickness = 2,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(72, 40),
			position = UDim2.new(1, 0, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
		}),
	})
end

-- toggle -----------------------------------------------------------------------------------------------------------
function Controls.Toggle(props)
	local on = props.value == true
	local x, animX = useTween(on and 1 or 0)
	local scale, events = useHoverPress()
	React.useEffect(function()
		animX(on and 1 or 0, 0.22, Enum.EasingStyle.Back)
	end, { on })
	local look = on and Style.Button.buy or Style.Button.locked
	local p = {
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromOffset(132, 52),
		Position = props.position,
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		[React.Event.Activated] = function()
			if props.onChange then
				props.onChange(not on)
			end
		end,
	}
	for k, v in events do
		p[k] = v
	end
	return e("TextButton", p, {
		Scale = e("UIScale", { Scale = scale }),
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Fill = e("UIGradient", { Color = UiTheme.Seq(look.fill), Rotation = 90 }),
		Edge = e("UIStroke", { Color = look.edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Label = e(StrokeText, {
			text = on and "ON" or "OFF",
			textSize = 26,
			stroke = look.ts,
			thickness = 2,
			size = UDim2.fromOffset(80, 52),
			position = on and UDim2.fromOffset(10, 0) or UDim2.fromOffset(46, 0),
		}),
		Knob = e("Frame", {
			Size = UDim2.fromOffset(42, 42),
			Position = x:map(function(v)
				return UDim2.new(0, 5 + v * (132 - 52), 0.5, 0)
			end),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 2,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Grad = e("UIGradient", { Color = UiTheme.Seq(UiTheme.Overlay), Rotation = 90 }),
			Edge = e("UIStroke", { Color = look.edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		}),
	})
end

-- segment ----------------------------------------------------------------------------------------------------------
local SEG_W, SEG_H = 112, 52

function Controls.Segment(props)
	local accent = useTheme().accent
	local opts = props.options
	local idx = table.find(opts, props.value) or 1
	local x, animX = useTween((idx - 1) * SEG_W)
	React.useEffect(function()
		animX((idx - 1) * SEG_W, 0.24, Enum.EasingStyle.Back)
	end, { idx })
	local children = {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
		Edge = e("UIStroke", { Color = accent.Edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Pill = e("Frame", {
			Size = UDim2.fromOffset(SEG_W, SEG_H),
			Position = x:map(function(v)
				return UDim2.fromOffset(v, 0)
			end),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 1,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
			Grad = e("UIGradient", { Color = UiTheme.Seq(accent.Pill) }),
			Edge = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = UiTheme.Alpha.Edge, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Dots = e(Dots, { tile = 100, corner = 16, zIndex = 1 }),
			Shine = e(Shine, { corner = 16, half = UiTheme.ShineCfg.HalfButton, index = props.shineIndex, zIndex = 2 }),
		}),
	}
	for i, o in opts do
		local active = i == idx
		children["Opt_" .. o] = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(SEG_W, SEG_H),
			Position = UDim2.fromOffset((i - 1) * SEG_W, 0),
			ZIndex = 3,
			[React.Event.Activated] = function()
				if props.onChange and not active then
					props.onChange(o)
				end
			end,
		}, {
			Label = e(StrokeText, {
				text = o,
				textSize = active and 26 or 22,
				color = active and Color3.new(1, 1, 1) or UiTheme.Text.Muted,
				thickness = 2,
			}),
		})
	end
	return e("Frame", {
		Size = UDim2.fromOffset(#opts * SEG_W, SEG_H),
		Position = props.position,
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = UiTheme.Color.InkDeep,
		BackgroundTransparency = 0.25,
	}, children)
end

return Controls
