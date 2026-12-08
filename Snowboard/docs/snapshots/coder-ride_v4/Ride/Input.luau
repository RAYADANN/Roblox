--!strict
-- Input (GDD §4-bis «Управление»): one state for PC, gamepad and touch. Input.Get() → edge (−1..1, + = edge toward
-- the right of travel), weight (−1..1 × tilt sensitivity, + = toward the leading end), tuck, brake (held), switch
-- (pressed since the last Get), digital (edge from keys: the controller ramps it up, not a snap).
-- Active only while a ride is on (Input.SetActive): default controls off, ride keys sunk; lobby untouched.
--  PC: A/D (←/→) edge, W/S (↑/↓) weight, Space brake (hockey stop), F switch 180, Shift tuck, R restart.
--  Gamepad: left stick X edge, left stick Y weight (right stick Y also works), LT brake, Y switch, RT tuck,
--  Back/View restart (Y now = switch per §4-bis).
--  Touch (temporary built-in UI until the ui role's HUD): dynamic stick on the left half (X edge, Y weight), BRAKE
--  (hold), SWITCH (tap), TUCK (hold). The ui role feeds its own controls through Input.SetTouchInput(edge, weight,
--  tuck, brake?, switchPressed?) and hides ours with Input.SetBuiltinTouchUi(false).
-- Setting_TiltSensitivity (0.5..1.5) scales keyboard/gamepad weight AND how fast/strong the edge answers.

local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))

local Input = {}
Input.RestartPressed = Signal.new() -- R / gamepad Y (the run orchestrator decides what a restart is)

local ACTION = "SnowboardRide"
local keys: { [Enum.KeyCode]: boolean } = {}
local pad = { SteerX = 0, LeanY = 0, LeanY2 = 0, Tuck = false, Brake = false }
local touch = { Steer = 0, Lean = 0, Tuck = false, Brake = false }
local external = { Steer = 0, Lean = 0, Tuck = false, Brake = false }
local switchQueued = false
local lastSource = "Keyboard"
local active = false
local started = false
local builtinTouch = true
local touchGui: ScreenGui? = nil
local controls: any = nil

local SINK_KEYS = {
	Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
	Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right,
	Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.Space, Enum.KeyCode.R, Enum.KeyCode.F,
	Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonSelect,
}

local function down(...: Enum.KeyCode): boolean
	for _, k in { ... } do
		if keys[k] then
			return true
		end
	end
	return false
end

local function deadzone(x: number, dz: number): number
	if math.abs(x) < dz then
		return 0
	end
	return math.clamp((x - math.sign(x) * dz) / (1 - dz), -1, 1)
end

local function sinkAction(_: string, state: Enum.UserInputState, obj: InputObject): Enum.ContextActionResult
	local isDown = state == Enum.UserInputState.Begin
	keys[obj.KeyCode] = isDown or (state == Enum.UserInputState.Change and keys[obj.KeyCode] == true)
	local kc = obj.KeyCode
	if kc == Enum.KeyCode.ButtonA or kc == Enum.KeyCode.ButtonY or kc == Enum.KeyCode.ButtonSelect then
		lastSource = "Gamepad"
	else
		lastSource = "Keyboard"
	end
	if isDown and (kc == Enum.KeyCode.R or kc == Enum.KeyCode.ButtonSelect) then
		Input.RestartPressed:Fire()
	elseif isDown and (kc == Enum.KeyCode.F or kc == Enum.KeyCode.ButtonY) then
		switchQueued = true
	end
	return Enum.ContextActionResult.Sink
end

local function padChanged(obj: InputObject)
	local kc = obj.KeyCode
	if kc == Enum.KeyCode.Thumbstick1 then
		pad.SteerX = obj.Position.X
		pad.LeanY = obj.Position.Y
	elseif kc == Enum.KeyCode.Thumbstick2 then
		pad.LeanY2 = obj.Position.Y
	elseif kc == Enum.KeyCode.ButtonR2 then
		pad.Tuck = obj.Position.Z > 0.4
	elseif kc == Enum.KeyCode.ButtonL2 then
		pad.Brake = obj.Position.Z > 0.4
	else
		return
	end
	lastSource = "Gamepad"
end

-- Touch UI (temporary, functional; the ui role restyles/replaces it) -------------------------------------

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

local function buildSteerStick(gui: ScreenGui)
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

-- Round button. hold = true: state while the finger is down (TUCK, BRAKE); false: one tap (SWITCH).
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
	local pad_ = Instance.new("UIPadding")
	pad_.PaddingTop, pad_.PaddingBottom = UDim.new(0.32, 0), UDim.new(0.32, 0)
	pad_.PaddingLeft, pad_.PaddingRight = UDim.new(0.12, 0), UDim.new(0.12, 0)
	pad_.Parent = b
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

local function buildButtons(gui: ScreenGui)
	buildButton(gui, "BRAKE", UDim2.new(1, -86, 1, -110), 112, Color3.fromRGB(220, 70, 60), function()
		touch.Brake = true
	end, function()
		touch.Brake = false
	end)
	buildButton(gui, "TUCK", UDim2.new(1, -206, 1, -80), 88, Color3.fromRGB(40, 132, 220), function()
		touch.Tuck = true
	end, function()
		touch.Tuck = false
	end)
	buildButton(gui, "SWITCH", UDim2.new(1, -96, 1, -236), 80, Color3.fromRGB(120, 90, 210), function()
		switchQueued = true
	end, nil)
end

local function refreshTouchGui()
	if touchGui then
		touchGui.Enabled = active and builtinTouch and UserInputService.TouchEnabled
	end
end

local function ensureTouchGui()
	if touchGui or not UserInputService.TouchEnabled then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "RideTouch"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = 5
	buildSteerStick(gui)
	buildButtons(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	touchGui = gui
end

-- Public ---------------------------------------------------------------------------------------------------

function Input.Start()
	if started then
		return
	end
	started = true
	UserInputService.InputChanged:Connect(padChanged)
	UserInputService.InputEnded:Connect(padChanged)
	UserInputService.InputBegan:Connect(padChanged)
	UserInputService.LastInputTypeChanged:Connect(function(t)
		if t == Enum.UserInputType.Touch then
			lastSource = "Touch"
			ensureTouchGui()
			refreshTouchGui()
		end
	end)
	task.spawn(function()
		local ps = Players.LocalPlayer:WaitForChild("PlayerScripts", 5)
		local module = ps and ps:WaitForChild("PlayerModule", 5)
		if not module then
			return
		end
		local ok, err = pcall(function()
			controls = (require :: any)(module):GetControls()
			if active then
				controls:Disable()
			end
		end)
		if not ok then
			warn("[Ride.Input] default controls not found:", err)
		end
	end)
end

-- true while riding: default walking off, ride keys sunk, touch UI on.
function Input.SetActive(on: boolean)
	if on == active then
		return
	end
	active = on
	table.clear(keys)
	touch.Steer, touch.Lean, touch.Tuck, touch.Brake = 0, 0, false, false
	switchQueued = false
	if on then
		ContextActionService:BindActionAtPriority(ACTION, sinkAction, false, 3000, table.unpack(SINK_KEYS))
		ensureTouchGui()
	else
		ContextActionService:UnbindAction(ACTION)
	end
	if controls then
		if on then
			controls:Disable()
		else
			controls:Enable()
		end
	end
	refreshTouchGui()
end

-- For the ui role's HUD controls (values held until changed). edge/weight −1..1 (edge + = toward the right of
-- travel, weight + = toward the leading end), tuck/brake held booleans, switchPressed = true once per tap.
-- v3: brake and switchPressed are optional (old 3-argument calls still work).
function Input.SetTouchInput(edge: number, weight: number, tuck: boolean, brake: boolean?, switchPressed: boolean?)
	external.Steer = math.clamp(edge, -1, 1)
	external.Lean = math.clamp(weight, -1, 1)
	external.Tuck = tuck
	if brake ~= nil then
		external.Brake = brake
	end
	if switchPressed then
		switchQueued = true
	end
end

function Input.SetBuiltinTouchUi(on: boolean)
	builtinTouch = on
	refreshTouchGui()
end

local function pick(a: number, b: number): number
	return if math.abs(a) >= math.abs(b) then a else b
end

export type State = {
	edge: number,
	weight: number,
	tuck: boolean,
	brake: boolean,
	switch: boolean,
	digital: boolean,
	sens: number,
}

-- One read per frame (the switch tap is consumed here).
function Input.Get(): State
	if not active then
		switchQueued = false
		return { edge = 0, weight = 0, tuck = false, brake = false, switch = false, digital = false, sens = 1 }
	end
	local kSteer = (down(Enum.KeyCode.D, Enum.KeyCode.Right) and 1 or 0) - (down(Enum.KeyCode.A, Enum.KeyCode.Left) and 1 or 0)
	local kLean = (down(Enum.KeyCode.W, Enum.KeyCode.Up) and 1 or 0) - (down(Enum.KeyCode.S, Enum.KeyCode.Down) and 1 or 0)
	local kTuck = down(Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift)
	local kBrake = down(Enum.KeyCode.Space)
	local gamepad = lastSource == "Gamepad"
	local pSteer, pLean = 0, 0
	if gamepad then
		pSteer = deadzone(pad.SteerX, Config.PadDeadzone)
		pLean = pick(deadzone(pad.LeanY, Config.PadDeadzone), deadzone(pad.LeanY2, Config.PadDeadzone))
	end
	-- Setting_TiltSensitivity (ui, 0.5..1.5): keyboard/pad weight ×; edge: keys build up faster/slower, analog ×
	local tilt = math.clamp(tonumber(Players.LocalPlayer:GetAttribute("Setting_TiltSensitivity")) or 1, 0.5, 1.5)
	local analog = pick(pick(pSteer, touch.Steer), external.Steer)
	local digital = kSteer ~= 0 and math.abs(kSteer) >= math.abs(analog)
	local edge = if digital then kSteer else math.clamp(analog * tilt, -1, 1)
	local weight = pick(pick(kLean, pLean) * tilt, pick(touch.Lean, external.Lean))
	local tuck = kTuck or (gamepad and pad.Tuck) or touch.Tuck or external.Tuck
	local brake = kBrake or (gamepad and pad.Brake) or touch.Brake or external.Brake
	local sw = switchQueued
	switchQueued = false
	return { edge = edge, weight = weight, tuck = tuck, brake = brake, switch = sw, digital = digital, sens = tilt }
end

return Input
