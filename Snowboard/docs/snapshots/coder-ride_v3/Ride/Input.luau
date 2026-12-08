--!strict
-- Input (GDD §4.3): one state for PC, gamepad and touch. Read with Input.Get() → steer (−1..1, + = right),
-- lean (−1..1 × tilt sensitivity, + = forward/nose), tuck (bool). Active only while a ride is on (Input.SetActive):
-- then the avatar's default controls are off and ride keys are sunk; in the lobby everything is untouched.
--  PC: A/D (←/→) steer, W/S (↑/↓) lean, Shift tuck, R restart.
--  Gamepad: left stick X steer, right stick Y lean, RT tuck, Y restart.
--  Touch (temporary built-in UI until the ui role's HUD): dynamic steer stick on the left half; a vertical
--  lean zone on the right (finger up from where it landed = forward); a Tuck button. The ui role feeds its own
--  controls through Input.SetTouchInput and hides ours with Input.SetBuiltinTouchUi(false).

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
local pad = { SteerX = 0, LeanY = 0, Tuck = false }
local touch = { Steer = 0, Lean = 0, Tuck = false }
local external = { Steer = 0, Lean = 0, Tuck = false }
local lastSource = "Keyboard"
local active = false
local started = false
local builtinTouch = true
local touchGui: ScreenGui? = nil
local controls: any = nil

local SINK_KEYS = {
	Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
	Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right,
	Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.Space, Enum.KeyCode.R,
	Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonY,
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
	if obj.KeyCode == Enum.KeyCode.ButtonA or obj.KeyCode == Enum.KeyCode.ButtonY then
		lastSource = "Gamepad"
	else
		lastSource = "Keyboard"
	end
	if isDown and (obj.KeyCode == Enum.KeyCode.R or obj.KeyCode == Enum.KeyCode.ButtonY) then
		Input.RestartPressed:Fire()
	end
	return Enum.ContextActionResult.Sink
end

local function padChanged(obj: InputObject)
	local kc = obj.KeyCode
	if kc == Enum.KeyCode.Thumbstick1 then
		pad.SteerX = obj.Position.X
	elseif kc == Enum.KeyCode.Thumbstick2 then
		pad.LeanY = obj.Position.Y
	elseif kc == Enum.KeyCode.ButtonR2 then
		pad.Tuck = obj.Position.Z > 0.4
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
		local x = math.clamp(d.X, -Config.StickRadius, Config.StickRadius)
		knob.Position = UDim2.new(0.5, x, 0.5, 0) -- steer is horizontal only
		touch.Steer = deadzone(x / Config.StickRadius, Config.StickDeadzone)
	end)
	UserInputService.TouchEnded:Connect(function(i)
		if i == held then
			held = nil
			ring.Visible = false
			knob.Position = UDim2.fromScale(0.5, 0.5)
			touch.Steer = 0
		end
	end)
end

local function buildLeanZone(gui: ScreenGui)
	-- right side, vertical strip left of the Tuck button: finger up = forward, down = back (relative)
	local zone = frame("LeanZone", gui, UDim2.new(0.22, 0, 0.62, 0), Color3.new(), 1)
	zone.AnchorPoint = Vector2.new(1, 1)
	zone.Position = UDim2.new(1, -150, 1, -20)
	local track = frame("Track", gui, UDim2.fromOffset(22, Config.LeanTouchRange * 2 + 30), Color3.new(), 0.65)
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.Visible = false
	round(track, 0.5)
	local dot = frame("Dot", track, UDim2.fromOffset(46, 46), Color3.new(1, 1, 1), 0.15)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	round(dot, 0.5)

	local held: InputObject? = nil
	local originY = 0
	zone.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch and not held then
			held = i
			originY = i.Position.Y
			track.Position = UDim2.fromOffset(i.Position.X, originY)
			track.Visible = true
		end
	end)
	UserInputService.TouchMoved:Connect(function(i)
		if i ~= held then
			return
		end
		local dy = math.clamp(i.Position.Y - originY, -Config.LeanTouchRange, Config.LeanTouchRange)
		dot.Position = UDim2.new(0.5, 0, 0.5, dy)
		touch.Lean = deadzone(-dy / Config.LeanTouchRange, 0.06)
	end)
	UserInputService.TouchEnded:Connect(function(i)
		if i == held then
			held = nil
			track.Visible = false
			dot.Position = UDim2.fromScale(0.5, 0.5)
			touch.Lean = 0
		end
	end)
end

local function buildTuckButton(gui: ScreenGui)
	local b = Instance.new("TextButton")
	b.Name = "Tuck"
	b.Text = "TUCK"
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = Color3.fromRGB(40, 132, 220)
	b.BackgroundTransparency = 0.15
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(112, 112)
	b.Position = UDim2.new(1, -86, 1, -110)
	round(b, 0.5)
	local pad_ = Instance.new("UIPadding")
	pad_.PaddingTop, pad_.PaddingBottom = UDim.new(0.32, 0), UDim.new(0.32, 0)
	pad_.PaddingLeft, pad_.PaddingRight = UDim.new(0.16, 0), UDim.new(0.16, 0)
	pad_.Parent = b
	b.Parent = gui
	local base = b.Size
	local held: InputObject? = nil
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch and not held then
			held = i
			touch.Tuck = true
			b.Size = UDim2.fromOffset(base.X.Offset * 0.9, base.Y.Offset * 0.9)
		end
	end)
	UserInputService.TouchEnded:Connect(function(i)
		if i == held then
			held = nil
			touch.Tuck = false
			b.Size = base
		end
	end)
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
	buildLeanZone(gui)
	buildTuckButton(gui)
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
	touch.Steer, touch.Lean, touch.Tuck = 0, 0, false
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

-- For the ui role's HUD controls (values held until changed). steer/lean −1..1, tuck bool.
function Input.SetTouchInput(steer: number, lean: number, tuck: boolean)
	external.Steer = math.clamp(steer, -1, 1)
	external.Lean = math.clamp(lean, -1, 1)
	external.Tuck = tuck
end

function Input.SetBuiltinTouchUi(on: boolean)
	builtinTouch = on
	refreshTouchGui()
end

local function pick(a: number, b: number): number
	return if math.abs(a) >= math.abs(b) then a else b
end

function Input.Get(): (number, number, boolean)
	if not active then
		return 0, 0, false
	end
	local kSteer = (down(Enum.KeyCode.D, Enum.KeyCode.Right) and 1 or 0) - (down(Enum.KeyCode.A, Enum.KeyCode.Left) and 1 or 0)
	local kLean = (down(Enum.KeyCode.W, Enum.KeyCode.Up) and 1 or 0) - (down(Enum.KeyCode.S, Enum.KeyCode.Down) and 1 or 0)
	local kTuck = down(Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift)
	local pSteer, pLean = 0, 0
	if lastSource == "Gamepad" then
		pSteer = deadzone(pad.SteerX, Config.PadDeadzone)
		pLean = deadzone(pad.LeanY, Config.PadDeadzone)
	end
	-- Setting_TiltSensitivity (ui, 0.5..1.5) scales keyboard and gamepad lean; touch is scaled by the ui's own zone
	local tilt = math.clamp(tonumber(Players.LocalPlayer:GetAttribute("Setting_TiltSensitivity")) or 1, 0.5, 1.5)
	local steer = pick(pick(kSteer, pSteer), pick(touch.Steer, external.Steer))
	local lean = pick(pick(kLean, pLean) * tilt, pick(touch.Lean, external.Lean))
	local tuck = kTuck or (lastSource == "Gamepad" and pad.Tuck) or touch.Tuck or external.Tuck
	return steer, lean, tuck
end

return Input
