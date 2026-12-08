--!strict
-- DevTune (coder-ride v2, knobs v3): live tuning of the ride feel. STUDIO ONLY (RunService:IsStudio()) — never in a live game.
-- F8 (or ]) opens/closes a small window with sliders for the main numbers. Values go straight into the shared RideConfig
-- table (the ride reads it every frame, so changes apply at once, even mid-run). Every change prints one line to
-- the Output, ready to paste into src/shared/RideConfig.luau. "Reset" = the file's values; "Print" = all of them.
-- Values live only in this Play session (stop Play → back to the file).
-- v5: + off-axis, tweak, Uber window, Hype rate. v4: trick knobs (TrickConfig / air in RideConfig) below the ride knobs; the printed line names its file.

local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local TrickConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))

type Knob = {
	label: string,
	path: { string }, -- keys into Config
	lo: number,
	hi: number,
	step: number,
	hint: string,
	trick: boolean?, -- v4: lives in TrickConfig (else RideConfig)
}

-- v3 knobs (GDD §4-bis): the snowboard model. Order = most impactful first.
local KNOBS: { Knob } = {
	{ label = "Difficulty (one knob)", path = { "Difficulty", "Level" }, lo = 0.5, hi = 2, step = 0.05, hint = ">1 = harder everywhere" },
	{ label = "Sidecut radius", path = { "SidecutRadius" }, lo = 60, hi = 400, step = 5, hint = "carve R = this·cos θ" },
	{ label = "Edge grip ×", path = { "EdgeGripMul" }, lo = 0.3, hi = 2, step = 0.05, hint = "сцепление канта (skid limit)" },
	{ label = "Edge change °/s", path = { "EdgeRateDeg" }, lo = 60, hi = 600, step = 10, hint = "скорость перекантовки доски" },
	{ label = "Catch threshold °", path = { "CrossTolDeg" }, lo = 10, hi = 80, step = 1, hint = "порог зацепа (перекантовка)" },
	{ label = "Skid chatter °/10", path = { "ChatterDegPer10" }, lo = 0, hi = 8, step = 0.25, hint = "зацеп боком на скорости" },
	{ label = "Body stiffness", path = { "BodyStiffness" }, lo = 20, hi = 200, step = 5, hint = "инерция корпуса: lower = heavier" },
	{ label = "Washout tolerance °", path = { "TolInDeg" }, lo = 4, hi = 30, step = 1, hint = "завал внутрь / washout" },
	{ label = "Brake grip ×", path = { "BrakeGripMul" }, lo = 0.2, hi = 1.2, step = 0.05, hint = "торможение hockey stop" },
	{ label = "Base friction", path = { "SnowFriction" }, lo = 0, hi = 6, step = 0.1, hint = "трение базы, studs/s²" },
	{ label = "Switch stability ×", path = { "SwitchStabilityMul" }, lo = 0.4, hi = 1, step = 0.05, hint = "стабильность Switch" },
	{ label = "Max speed ×", path = { "MaxSpeedMul" }, lo = 0.6, hi = 2, step = 0.05, hint = "× every board's MaxSpeed" },
	-- v4 tricks / v5 SSX air
	{ label = "Ollie pop (full)", path = { "OlliePopMax" }, lo = 10, hi = 45, step = 1, hint = "сила ollie, studs/s", trick = true },
	{ label = "Spin °/s", path = { "SpinMaxDeg" }, lo = 200, hi = 1000, step = 10, hint = "скорость вращения", trick = true },
	{ label = "Flip °/s", path = { "FlipMaxDeg" }, lo = 200, hi = 900, step = 10, hint = "скорость сальто", trick = true },
	{ label = "Off-axis flip ×", path = { "OffAxisFlipRatio" }, lo = 0.3, hi = 1.2, step = 0.02, hint = "диагональ: сальто/спин", trick = true },
	{ label = "Tweak time s", path = { "TweakTime" }, lo = 0.15, hi = 1.5, step = 0.05, hint = "до полного твика", trick = true },
	{ label = "Uber time s", path = { "UberTime" }, lo = 0.8, hi = 2.6, step = 0.05, hint = "длина Uber", trick = true },
	{ label = "Uber safe at", path = { "UberSafeAt" }, lo = 0.5, hi = 1, step = 0.02, hint = "раньше = крах", trick = true },
	{ label = "Hype per point", path = { "HypePerPoint" }, lo = 0.005, hi = 0.1, step = 0.005, hint = "скорость шкалы Hype", trick = true },
	{ label = "CLEAN yaw °", path = { "CleanYawDeg" }, lo = 5, hi = 50, step = 1, hint = "допуск CLEAN по ходу", trick = true },
	{ label = "CLEAN tilt °", path = { "CleanTiltDeg" }, lo = 5, hi = 60, step = 1, hint = "допуск CLEAN по наклону", trick = true },
	{ label = "Combo window s", path = { "ComboWindow" }, lo = 1, hi = 5, step = 0.1, hint = "окно комбо", trick = true },
	{ label = "Air gravity", path = { "AirGravity" }, lo = 40, hi = 160, step = 2, hint = "гравитация в воздухе" },
	{ label = "Hang ×", path = { "HangMul" }, lo = 0.2, hi = 1, step = 0.05, hint = "зависание у вершины" },
}

local function root(k: Knob): any
	return if k.trick then TrickConfig else Config
end

local function get(k: Knob): number
	local path = k.path
	local t: any = root(k)
	for i = 1, #path - 1 do
		t = t[path[i]]
	end
	return t[path[#path]]
end

local function set(k: Knob, v: number)
	local path = k.path
	local t: any = root(k)
	for i = 1, #path - 1 do
		t = t[path[i]]
	end
	t[path[#path]] = v
end

local defaults: { number } = {}
for i, k in KNOBS do
	defaults[i] = get(k)
end

local function fmt(v: number): string
	return (string.format("%.3f", v):gsub("0+$", ""):gsub("%.$", ""))
end

local function line(k: Knob): string
	local v = fmt(get(k))
	if #k.path == 1 then
		return string.format("%s = %s, -- %s", k.path[1], v, if k.trick then "TrickConfig" else "RideConfig")
	end
	return string.format("%s = %s, -- (in %s)", k.path[#k.path], v, table.concat(k.path, ".", 1, #k.path - 1))
end

local function printAll()
	local out = { "[Ride.DevTune] paste into RideConfig.luau:" }
	for _, k in KNOBS do
		table.insert(out, "\t" .. line(k))
	end
	print(table.concat(out, "\n"))
end

-- ── UI ───────────────────────────────────────────────────────────────────────────────────────────────
local gui = Instance.new("ScreenGui")
gui.Name = "RideDevTune"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Enabled = false

local W, ROW = 340, 25
local win = Instance.new("Frame")
win.Size = UDim2.fromOffset(W, 44 + #KNOBS * ROW + 40)
win.Position = UDim2.new(1, -W - 16, 0, 70)
win.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
win.BackgroundTransparency = 0.1
win.BorderSizePixel = 0
win.Active = true
win.Parent = gui
Instance.new("UICorner", win).CornerRadius = UDim.new(0, 8)

local function text(parent: Instance, str: string, pos: UDim2, size: UDim2, sz: number, align: Enum.TextXAlignment?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = str
	l.Font = Enum.Font.GothamMedium
	l.TextSize = sz
	l.TextColor3 = Color3.fromRGB(235, 240, 248)
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.Position, l.Size = pos, size
	l.Parent = parent
	return l
end

text(win, "RIDE TUNING (F8) — Studio only", UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 20), 14)

local refreshers: { () -> () } = {}
win.Position = UDim2.new(1, -W - 16, 0, 40)

local function button(str: string, x: number, cb: () -> ())
	local b = Instance.new("TextButton")
	b.Text = str
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = Color3.fromRGB(46, 110, 200)
	b.BorderSizePixel = 0
	b.Size = UDim2.fromOffset(100, 26)
	b.Position = UDim2.new(0, x, 1, -34)
	b.Parent = win
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.Activated:Connect(cb)
end

local dragging: { knob: Knob, bar: Frame, apply: (number) -> () }? = nil

for i, k in KNOBS do
	local y = 36 + (i - 1) * ROW
	local name = text(win, k.label, UDim2.fromOffset(12, y), UDim2.fromOffset(150, 14), 11)
	name.TextColor3 = Color3.fromRGB(200, 210, 225)
	local val = text(win, "", UDim2.fromOffset(W - 72, y), UDim2.fromOffset(60, 16), 12, Enum.TextXAlignment.Right)
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromOffset(W - 24, 8)
	bar.Position = UDim2.fromOffset(12, y + 16)
	bar.BackgroundColor3 = Color3.fromRGB(60, 68, 82)
	bar.BorderSizePixel = 0
	bar.Active = true
	bar.Parent = win
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.fromRGB(90, 190, 120)
	fill.BorderSizePixel = 0
	fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local mark = Instance.new("Frame") -- file value
	mark.Size = UDim2.new(0, 2, 1, 6)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.BackgroundColor3 = Color3.fromRGB(255, 210, 90)
	mark.BorderSizePixel = 0
	mark.Position = UDim2.fromScale((defaults[i] - k.lo) / (k.hi - k.lo), 0.5)
	mark.Parent = bar

	local function refresh()
		local v = get(k)
		fill.Size = UDim2.fromScale(math.clamp((v - k.lo) / (k.hi - k.lo), 0, 1), 1)
		val.Text = fmt(v)
	end
	local function apply(x: number)
		local u = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local v = k.lo + (k.hi - k.lo) * u
		v = math.floor(v / k.step + 0.5) * k.step
		if math.abs(v - get(k)) > 1e-9 then
			set(k, v)
			refresh()
		end
	end
	bar.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = { knob = k, bar = bar, apply = apply }
			apply(input.Position.X)
		end
	end)
	table.insert(refreshers, refresh)
	refresh()
end

UserInputService.InputChanged:Connect(function(input: InputObject)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		dragging.apply(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		print("[Ride.DevTune] " .. line(dragging.knob)) -- one line per release, ready to paste
		dragging = nil
	end
end)

button("Print all", 12, printAll)
button("Reset", 120, function()
	for i, k in KNOBS do
		set(k, defaults[i])
	end
	for _, r in refreshers do
		r()
	end
	print("[Ride.DevTune] reset to RideConfig.luau values")
end)
text(win, "yellow tick = file value", UDim2.new(0, 228, 1, -30), UDim2.fromOffset(110, 18), 10)

-- F8 toggles (task v2). If Studio's own F8 shortcut swallows it on some setups, ']' does the same.
UserInputService.InputBegan:Connect(function(input: InputObject)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.F8 or input.KeyCode == Enum.KeyCode.RightBracket then
		gui.Enabled = not gui.Enabled
		UserInputService.MouseIconEnabled = true
	end
end)

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
print("[Ride.DevTune] ready — F8 (or ]) opens the ride tuning panel (Studio only)")
