--!nonstrict
-- KartInput (client): one input state for PC keyboard, gamepad and touch (GDD v2 §1: only movement + one shot).
-- Read with KartInput.Get() → throttle [-1..1], steer [-1..1] (+1 right), false (3rd value kept for old callers).
-- KartInput.Fire (BindableEvent, no args): the single shot button — LMB / Space, gamepad A / RT, touch button.
-- KartInput.ItemPressed: legacy alias, fires "Forward" together with Fire (ItemClient v1). No drift/back/look-back.
-- Touch: dynamic stick on the left half (auto-gas, pull down = brake/reverse), one FIRE button on the right.
-- Gamepad: left stick steers; stick pushed = gas, pulled down or LT = brake/reverse.

local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")

local KartInput = {}
KartInput.Fire = Instance.new("BindableEvent")
KartInput.ItemPressed = Instance.new("BindableEvent") -- legacy: arg "Forward"
KartInput.FireCooldown = 0.12 -- s; swallows double clicks / Space+LMB in the same moment

local keys = { W = false, S = false, A = false, D = false, Up = false, Down = false, Left = false, Right = false }
local pad = { X = 0, Y = 0, Brake = 0, RT = false }
local touch = { Active = false, Steer = 0, Brake = false }
local lastSource = "Keyboard"
local lastFire = 0
local walking = false -- flow 07.11: no own kart (lobby island) = the avatar walks with the default controls
local controls = nil -- PlayerModule controls (nil until loaded / no PlayerModule)

local KEYMAP = {
	[Enum.KeyCode.W] = "W", [Enum.KeyCode.S] = "S", [Enum.KeyCode.A] = "A", [Enum.KeyCode.D] = "D",
	[Enum.KeyCode.Up] = "Up", [Enum.KeyCode.Down] = "Down", [Enum.KeyCode.Left] = "Left", [Enum.KeyCode.Right] = "Right",
}

local function fire()
	local t = os.clock()
	if t - lastFire < KartInput.FireCooldown then
		return
	end
	lastFire = t
	KartInput.Fire:Fire()
	KartInput.ItemPressed:Fire("Forward")
end
KartInput.FirePressed = fire -- for other UI (e.g. HUD) that wants to trigger the same shot

local function sinkAction(_, state, obj)
	local kc = obj.KeyCode
	local down = state == Enum.UserInputState.Begin
	local up = state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel
	if KEYMAP[kc] then
		keys[KEYMAP[kc]] = down or (not up and keys[KEYMAP[kc]])
		lastSource = "Keyboard"
	elseif down and kc == Enum.KeyCode.Space then
		lastSource = "Keyboard"
		fire()
	elseif down and kc == Enum.KeyCode.ButtonA then
		lastSource = "Gamepad"
		fire()
	end
	return Enum.ContextActionResult.Sink
end

local function padChanged(obj: InputObject)
	local kc = obj.KeyCode
	if kc == Enum.KeyCode.ButtonR2 then
		local pressed = obj.Position.Z > 0.5
		if pressed and not pad.RT then
			fire()
		end
		pad.RT = pressed
	elseif kc == Enum.KeyCode.ButtonL2 then
		pad.Brake = obj.Position.Z
	elseif kc == Enum.KeyCode.Thumbstick1 then
		pad.X, pad.Y = obj.Position.X, obj.Position.Y
	else
		return
	end
	lastSource = "Gamepad"
end

local function padDrive(): (number, number)
	local x, y = pad.X, pad.Y
	local mag = math.sqrt(x * x + y * y)
	local steer = math.abs(x) < 0.15 and 0 or (x - math.sign(x) * 0.15) / 0.85
	local throttle = 0
	if pad.Brake > 0.3 or (y < -0.6 and math.abs(x) < 0.6) then
		throttle = -1
	elseif mag > 0.3 then
		throttle = 1 -- stick pushed anywhere = gas: full lock never cuts the engine
	end
	return throttle, steer
end

local function rawGet(): (number, number, boolean)
	if touch.Active then
		local throttle = touch.Brake and -1 or 1 -- auto-gas
		return throttle, touch.Steer, false
	end
	if lastSource == "Gamepad" then
		local throttle, steer = padDrive()
		return throttle, steer, false
	end
	local throttle = (((keys.W or keys.Up) and 1 or 0) - ((keys.S or keys.Down) and 1 or 0))
	local steer = (((keys.D or keys.Right) and 1 or 0) - ((keys.A or keys.Left) and 1 or 0))
	return throttle, steer, false
end

-- Touch UI ------------------------------------------------------------------

local function buildTouchUi()
	local gui = Instance.new("ScreenGui")
	gui.Name = "KartTouch"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- dynamic stick: appears where the left thumb lands
	local zone = Instance.new("Frame")
	zone.Name = "StickZone"
	zone.BackgroundTransparency = 1
	zone.Size = UDim2.fromScale(0.5, 0.75)
	zone.Position = UDim2.fromScale(0, 0.25)
	zone.Parent = gui
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Size = UDim2.fromOffset(150, 150)
	ring.BackgroundColor3 = Color3.new(0, 0, 0)
	ring.BackgroundTransparency = 0.6
	ring.Visible = false
	ring.Parent = gui
	Instance.new("UICorner", ring).CornerRadius = UDim.new(0.5, 0)
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.fromOffset(64, 64)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BackgroundTransparency = 0.15
	knob.Parent = ring
	Instance.new("UICorner", knob).CornerRadius = UDim.new(0.5, 0)

	local stickInput: InputObject? = nil
	local origin = Vector2.zero
	local RADIUS = 60
	zone.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch and not stickInput then
			stickInput = i
			origin = Vector2.new(i.Position.X, i.Position.Y)
			ring.Position = UDim2.fromOffset(origin.X, origin.Y)
			ring.Visible = true
		end
	end)
	UserInputService.TouchMoved:Connect(function(i)
		if i == stickInput then
			local d = Vector2.new(i.Position.X, i.Position.Y) - origin
			if d.Magnitude > RADIUS then
				d = d.Unit * RADIUS
			end
			knob.Position = UDim2.new(0.5, d.X, 0.5, d.Y)
			local x = d.X / RADIUS
			touch.Steer = math.abs(x) < 0.12 and 0 or math.clamp((x - math.sign(x) * 0.12) / 0.75, -1, 1)
			touch.Brake = d.Y / RADIUS > 0.65 and math.abs(x) < 0.6 -- pull the stick down = brake / reverse
		end
	end)
	UserInputService.TouchEnded:Connect(function(i)
		if i == stickInput then
			stickInput = nil
			ring.Visible = false
			knob.Position = UDim2.fromScale(0.5, 0.5)
			touch.Steer, touch.Brake = 0, false
		end
	end)

	-- the one action button: big, thumb-reachable, squash on press
	local b = Instance.new("TextButton")
	b.Name = "Fire"
	b.Text = "FIRE"
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = Color3.fromRGB(255, 90, 60)
	b.BackgroundTransparency = 0.1
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(128, 128)
	b.Position = UDim2.new(1, -105, 1, -120)
	Instance.new("UICorner", b).CornerRadius = UDim.new(0.5, 0)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Transparency = 0.3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = b
	local padding = Instance.new("UIPadding")
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0.3, 0), UDim.new(0.3, 0)
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0.14, 0), UDim.new(0.14, 0)
	padding.Parent = b
	b.Parent = gui
	local base = b.Size
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			b.Size = UDim2.fromOffset(base.X.Offset * 0.9, base.Y.Offset * 0.9)
			fire()
		end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			b.Size = base
		end
	end)
	KartInput.TouchGui = gui
end

local function setTouch(on: boolean)
	touch.Active = on
	if on and not KartInput.TouchGui then
		buildTouchUi()
		KartInput.TouchGui.Enabled = not walking
	elseif KartInput.TouchGui then
		KartInput.TouchGui.Enabled = on and not walking
	end
end

local function bindSink()
	-- Space and gamepad A are sunk: the avatar never jumps out of the kart
	ContextActionService:BindActionAtPriority("KartControls", sinkAction, false, 3000,
		Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
		Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right,
		Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
end

-- flow 07.11: true = lobby (no own kart): default walking/jumping controls on, kart keys + touch kart UI off.
-- false = driving: the old behaviour (default controls off, WASD/Space sunk into the kart input).
function KartInput.SetWalking(on: boolean)
	if on == walking then
		return
	end
	walking = on
	if on then
		ContextActionService:UnbindAction("KartControls")
		for k in keys do
			keys[k] = false
		end
	else
		bindSink()
	end
	if controls then
		if on then
			controls:Enable()
		else
			controls:Disable()
		end
	end
	if KartInput.TouchGui then
		KartInput.TouchGui.Enabled = touch.Active and not on
	end
end

function KartInput.IsWalking(): boolean
	return walking
end

function KartInput.Start()
	bindSink()
	UserInputService.InputBegan:Connect(function(i, processed)
		if not processed and i.UserInputType == Enum.UserInputType.MouseButton1 and not touch.Active and not walking then
			lastSource = "Keyboard"
			fire()
		end
	end)
	-- the avatar never walks: kill default movement + the default touch thumbstick/jump button
	task.spawn(function()
		local ps = Players.LocalPlayer:WaitForChild("PlayerScripts", 5)
		local module = ps and ps:WaitForChild("PlayerModule", 5)
		if not module then
			return -- no default PlayerModule in this place: nothing moves the avatar anyway
		end
		local ok, err = pcall(function()
			controls = require(module):GetControls()
			if walking then
				controls:Enable()
			else
				controls:Disable()
			end
		end)
		if not ok then
			warn("[KartInput] could not disable default controls:", err)
		end
	end)
	UserInputService.InputChanged:Connect(padChanged)
	UserInputService.InputEnded:Connect(padChanged)
	if UserInputService.TouchEnabled then
		setTouch(true)
	end
	UserInputService.LastInputTypeChanged:Connect(function(t)
		if t == Enum.UserInputType.Touch and not touch.Active then
			setTouch(true)
		elseif (t == Enum.UserInputType.Keyboard or t.Name:find("Gamepad")) and touch.Active then
			setTouch(false)
		end
	end)
end

-- Dev/test hook: forces an input (autopilot). nil = release.
function KartInput.SetOverride(fn: (() -> (number, number, boolean?))?)
	KartInput._override = fn
end

function KartInput.Get(): (number, number, boolean)
	if KartInput._override then
		local t, s = KartInput._override()
		return t, s, false
	end
	return rawGet()
end

return KartInput
