--!strict
-- Input (GDD §3-bis «Управление v4», §0-bis v5): one state for PC, gamepad and touch. Input.Get() → edge (−1..1,
-- + = right of travel; in the air = spin), weight (−1..1 × tilt sensitivity, + = toward the leading end; in the
-- air = flip), tuck/grab (one button: tuck on the snow, grab in the air), brake (held), switch (pressed since the
-- last Get), digital (edge from keys: ramped), jump (held; a tap between two frames still reads as one frame held),
-- boost (held). Active only while a ride is on (Input.SetActive): default controls off, ride keys sunk.
--  PC: A/D (←/→) edge/spin, W/S (↑/↓) weight/flip (A/D + W/S together in the air = off-axis), LMB = grab (v5), Space jump (hold = charge, release = ollie; in the air with full
--      Hype = Uber), Shift grab/tuck, C / Ctrl brake (hockey stop), F switch 180, E boost, R restart.
--  Gamepad: left stick X/Y (right stick Y = weight too), A jump, RT grab/tuck, LT brake, Y switch, B boost,
--      Back/View restart.
--  Touch: built-in temporary controls (InputTouch) until the ui HUD feeds Input.SetTouchInput(edge, weight, tuck,
--      brake?, switchPressed?, jump?, grab?, boost?) and hides ours with Input.SetBuiltinTouchUi(false).
-- Setting_TiltSensitivity (0.5..1.5) scales keyboard/gamepad weight AND how fast/strong the edge answers.

local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local InputTouch = require(script.Parent.InputTouch)

local Input = {}
Input.RestartPressed = Signal.new() -- R / gamepad Y (the run orchestrator decides what a restart is)

local ACTION = "SnowboardRide"
local keys: { [Enum.KeyCode]: boolean } = {}
local pad = { SteerX = 0, LeanY = 0, LeanY2 = 0, Tuck = false, Brake = false }
local touch: InputTouch.TouchState = { Steer = 0, Lean = 0, Tuck = false, Brake = false, Jump = false, Boost = false }
local external = { Steer = 0, Lean = 0, Tuck = false, Brake = false, Jump = false, Grab = false, Boost = false }
local switchQueued = false
local mouseGrab = false -- v5: left mouse button = GRAB (GDD §3-ter), not over UI
local jumpTap = false -- a jump press since the last Get (a tap shorter than a frame still pops)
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
	Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl, Enum.KeyCode.E,
	Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonSelect,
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
	if kc == Enum.KeyCode.ButtonA or kc == Enum.KeyCode.ButtonB or kc == Enum.KeyCode.ButtonY or kc == Enum.KeyCode.ButtonSelect then
		lastSource = "Gamepad"
	else
		lastSource = "Keyboard"
	end
	if isDown and (kc == Enum.KeyCode.R or kc == Enum.KeyCode.ButtonSelect) then
		Input.RestartPressed:Fire()
	elseif isDown and (kc == Enum.KeyCode.F or kc == Enum.KeyCode.ButtonY) then
		switchQueued = true
	elseif isDown and (kc == Enum.KeyCode.Space or kc == Enum.KeyCode.ButtonA) then
		jumpTap = true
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
	InputTouch.Build(gui, touch, function()
		switchQueued = true
	end, function()
		jumpTap = true
	end)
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
	UserInputService.InputBegan:Connect(function(i: InputObject, processed: boolean)
		if i.UserInputType == Enum.UserInputType.MouseButton1 and not processed then
			mouseGrab = true
			lastSource = "Keyboard"
		end
	end)
	UserInputService.InputEnded:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			mouseGrab = false
		end
	end)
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
	touch.Steer, touch.Lean, touch.Tuck, touch.Brake, touch.Jump, touch.Boost = 0, 0, false, false, false, false
	switchQueued, jumpTap, mouseGrab = false, false, false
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
-- v4: jump held (true on press, false on release), grab held; v5: boost held. All after `tuck` are optional.
function Input.SetTouchInput(edge: number, weight: number, tuck: boolean, brake: boolean?, switchPressed: boolean?,
	jump: boolean?, grab: boolean?, boost: boolean?)
	external.Steer = math.clamp(edge, -1, 1)
	external.Lean = math.clamp(weight, -1, 1)
	external.Tuck = tuck
	if brake ~= nil then
		external.Brake = brake
	end
	if switchPressed then
		switchQueued = true
	end
	if jump ~= nil then
		if jump and not external.Jump then
			jumpTap = true
		end
		external.Jump = jump
	end
	if grab ~= nil then
		external.Grab = grab
	end
	if boost ~= nil then
		external.Boost = boost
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
	jump: boolean,
	grab: boolean,
	boost: boolean,
}

-- One read per frame (the switch tap is consumed here).
function Input.Get(): State
	if not active then
		switchQueued, jumpTap = false, false
		return {
			edge = 0, weight = 0, tuck = false, brake = false, switch = false, digital = false, sens = 1,
			jump = false, grab = false, boost = false,
		}
	end
	local kSteer = (down(Enum.KeyCode.D, Enum.KeyCode.Right) and 1 or 0) - (down(Enum.KeyCode.A, Enum.KeyCode.Left) and 1 or 0)
	local kLean = (down(Enum.KeyCode.W, Enum.KeyCode.Up) and 1 or 0) - (down(Enum.KeyCode.S, Enum.KeyCode.Down) and 1 or 0)
	local kTuck = down(Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift)
	local kBrake = down(Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl)
	local kJump = down(Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	local kBoost = down(Enum.KeyCode.E, Enum.KeyCode.ButtonB)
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
	local jump = kJump or touch.Jump or external.Jump or jumpTap
	switchQueued, jumpTap = false, false
	return {
		edge = edge, weight = weight, tuck = tuck, brake = brake, switch = sw, digital = digital, sens = tilt,
		jump = jump, grab = tuck or external.Grab or mouseGrab, boost = kBoost or touch.Boost or external.Boost,
	}
end

return Input
