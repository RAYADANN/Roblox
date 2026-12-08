--!strict
-- InputTouch (moved out of Input in v4): the TEMPORARY built-in phone controls (the ui role's HUD replaces them and
-- feeds Ride.SetTouchInput; UiBoot turns these off). Dynamic stick on the left half (X edge/spin, Y weight/flip),
-- buttons: JUMP (big, hold = charge, release = ollie), GRAB/TUCK (hold), BRAKE (hold), SWITCH (tap), BOOST (hold).

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

export type TouchState = {
	Steer: number,
	Lean: number,
	Tuck: boolean,
	Brake: boolean,
	Jump: boolean,
	Boost: boolean,
}

local InputTouch = {}

local function deadzone(x: number, dz: number): number
	if math.abs(x) < dz then
		return 0
	end
	return math.clamp((x - math.sign(x) * dz) / (1 - dz), -1, 1)
end

local function round(f: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(r, 0)
	c.Parent = f
end

local function frame(name: string, parent: Instance, size: UDim2, color: Color3, transp: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transp
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function buildSteerStick(gui: ScreenGui, touch: TouchState)
	local zone = frame("SteerZone", gui, UDim2.fromScale(0.45, 0.7), Color3.new(), 1)
	zone.Position = UDim2.fromScale(0, 0.3)
	local ring = frame("Ring", gui, UDim2.fromOffset(Config.StickRadius * 2.4, Config.StickRadius * 2.4), Color3.new(), 0.65)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Visible = false
	round(ring, 0.5)
	local knob = frame("Knob", ring, UDim2.fromOffset(60, 60), Color3.new(1, 1, 1), 0.15)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	round(knob, 0.5)

	local held: InputObject? = nil
	local origin = Vector2.zero
	zone.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch and not held then
			held = i
			origin = Vector2.new(i.Position.X, i.Position.Y)
			ring.Position = UDim2.fromOffset(origin.X, origin.Y)
			ring.Visible = true
		end
	end)
	UserInputService.TouchMoved:Connect(function(i)
		if i ~= held then
			return
		end
		local d = Vector2.new(i.Position.X, i.Position.Y) - origin
		if d.Magnitude > Config.StickRadius then
			d = d.Unit * Config.StickRadius
		end
		knob.Position = UDim2.new(0.5, d.X, 0.5, d.Y) -- X = edge, Y = weight (up = toward the leading end)
		touch.Steer = deadzone(d.X / Config.StickRadius, Config.StickDeadzone)
		touch.Lean = deadzone(-d.Y / Config.StickRadius, Config.StickDeadzone)
	end)
	UserInputService.TouchEnded:Connect(function(i)
		if i == held then
			held = nil
			ring.Visible = false
			knob.Position = UDim2.fromScale(0.5, 0.5)
			touch.Steer, touch.Lean = 0, 0
		end
	end)
end

-- Round button: onDown on touch, onUp (optional) on release.
local function buildButton(gui: ScreenGui, name: string, pos: UDim2, size: number, color: Color3, onDown: () -> (), onUp: (() -> ())?)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = name
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.15
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(size, size)
	b.Position = pos
	round(b, 0.5)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.32, 0), UDim.new(0.32, 0)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0.12, 0), UDim.new(0.12, 0)
	pad.Parent = b
	b.Parent = gui
	local base = b.Size
	local held: InputObject? = nil
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch and not held then
			held = i
			onDown()
			b.Size = UDim2.fromOffset(base.X.Offset * 0.9, base.Y.Offset * 0.9)
		end
	end)
	UserInputService.TouchEnded:Connect(function(i)
		if i == held then
			held = nil
			if onUp then
				onUp()
			end
			b.Size = base
		end
	end)
end

function InputTouch.Build(gui: ScreenGui, touch: TouchState, onSwitch: () -> (), onJumpDown: () -> ())
	buildSteerStick(gui, touch)
	buildButton(gui, "JUMP", UDim2.new(1, -90, 1, -96), 128, Color3.fromRGB(60, 190, 110), function()
		touch.Jump = true
		onJumpDown()
	end, function()
		touch.Jump = false
	end)
	buildButton(gui, "GRAB", UDim2.new(1, -222, 1, -70), 88, Color3.fromRGB(40, 132, 220), function()
		touch.Tuck = true
	end, function()
		touch.Tuck = false
	end)
	buildButton(gui, "BRAKE", UDim2.new(1, -222, 1, -170), 76, Color3.fromRGB(220, 70, 60), function()
		touch.Brake = true
	end, function()
		touch.Brake = false
	end)
	buildButton(gui, "SWITCH", UDim2.new(1, -96, 1, -236), 72, Color3.fromRGB(120, 90, 210), onSwitch, nil)
	buildButton(gui, "BOOST", UDim2.new(1, -96, 1, -326), 80, Color3.fromRGB(245, 150, 40), function()
		touch.Boost = true
	end, function()
		touch.Boost = false
	end)
end

return InputTouch
