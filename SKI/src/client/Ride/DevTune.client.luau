--!strict
-- DevTune (coder-ride v2, knobs v3): live tuning of the ride feel. STUDIO ONLY (RunService:IsStudio()) — never in a live game.
-- F8 (or ]) opens/closes a small window with sliders for the main numbers. Values go straight into the shared RideConfig
-- table (the ride reads it every frame, so changes apply at once, even mid-run). Every change prints one line to
-- the Output, ready to paste into src/shared/RideConfig.luau. "Reset" = the file's values; "Print" = all of them.
-- Values live only in this Play session (stop Play → back to the file). v8: + zoom (Setting_CamZoom) and bump/slope filters.
-- v6: + walls = ramps (порог стена/склон, прилипание, сила вылета…), ride camera «кино», crash camera «сбоку»
--   (CrashConfig.Cam); the window scrolls. v5: + off-axis, tweak, Uber window, Hype rate. v4: trick knobs (TrickConfig / air in RideConfig) below the ride knobs; the printed line names its file.

local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local TrickConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))
local CrashConfig = require(script.Parent.Parent:WaitForChild("Crash"):WaitForChild("CrashConfig"))

type Knob = {
	label: string,
	path: { string }, -- keys into Config
	lo: number,
	hi: number,
	step: number,
	hint: string,
	trick: boolean?, -- v4: lives in TrickConfig (else RideConfig)
	crash: boolean?, -- v6: lives in CrashConfig.Cam
	attr: string?, -- coder-crashcam: value lives in a workspace attribute (fallback = the table)
	pattr: string?, -- v8: value lives in a LocalPlayer attribute (fallback = the table), e.g. Setting_CamZoom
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
	{ label = "Uber chain bonus", path = { "UberChainBonus" }, lo = 0, hi = 2, step = 0.05, hint = "v8: 2-й Uber в прыжке ×(1+x)", trick = true },
	{ label = "Hype per point", path = { "HypePerPoint" }, lo = 0.005, hi = 0.1, step = 0.005, hint = "скорость шкалы Hype", trick = true },
	{ label = "Hype CLEAN", path = { "HypeClean" }, lo = 0, hi = 40, step = 1, hint = "v7: за чистую посадку", trick = true },
	{ label = "Uber gravity ×", path = { "UberGravityMul" }, lo = 0.2, hi = 1, step = 0.05, hint = "v7: парение в Uber", trick = true },
	{ label = "Uber hype keep", path = { "UberHypeKeep" }, lo = 0, hi = 0.9, step = 0.05, hint = "v7: остаток шкалы после Uber", trick = true },
	{ label = "Uber min air left s", path = { "UberMinLandIn" }, lo = 0.3, hi = 1.5, step = 0.05, hint = "v7: до земли, чтобы начать", trick = true },
	{ label = "CLEAN yaw °", path = { "CleanYawDeg" }, lo = 5, hi = 50, step = 1, hint = "допуск CLEAN по ходу", trick = true },
	{ label = "CLEAN tilt °", path = { "CleanTiltDeg" }, lo = 5, hi = 60, step = 1, hint = "допуск CLEAN по наклону", trick = true },
	{ label = "Combo window s", path = { "ComboWindow" }, lo = 1, hi = 5, step = 0.1, hint = "окно комбо", trick = true },
	{ label = "Air gravity", path = { "AirGravity" }, lo = 40, hi = 160, step = 2, hint = "гравитация в воздухе" },
	{ label = "Hang ×", path = { "HangMul" }, lo = 0.2, hi = 1, step = 0.05, hint = "зависание у вершины" },
	-- v6 walls = ramps (Ride/Wall)
	{ label = "Wall: steep from (normal Y)", path = { "WallRideMaxUp" }, lo = 0.35, hi = 0.95, step = 0.01, hint = "порог стена/склон: ниже = стена" },
	{ label = "Wall: min speed", path = { "WallRideMinSpeed" }, lo = 0, hi = 140, step = 2, hint = "медленнее — скольжение вдоль" },
	{ label = "Wall: stick (normal follow)", path = { "WallNormalFollow" }, lo = 4, hi = 60, step = 1, hint = "прилипание к стене" },
	{ label = "Wall: up share of hit", path = { "WallUpBias" }, lo = 0, hi = 1.5, step = 0.05, hint = "удар в стену → вверх" },
	{ label = "Wall: keep head-on", path = { "WallKeepHeadOn" }, lo = 0.4, hi = 1, step = 0.02, hint = "скорость при лобовом" },
	{ label = "Wall: launch kick up", path = { "WallKickUp" }, lo = 0, hi = 60, step = 1, hint = "сила вылета вверх" },
	{ label = "Wall: push off", path = { "WallPushOff" }, lo = 0, hi = 40, step = 1, hint = "отталкивание от стены" },
	{ label = "Wall: gravity ×", path = { "WallGravityMul" }, lo = 0.3, hi = 2, step = 0.05, hint = "дуга wall-ride" },
	{ label = "Crash: landing impact", path = { "ImpactCrash" }, lo = 100, hi = 400, step = 5, hint = "порог краха посадки", trick = true },
	-- v6 ride camera «кино»
	{ label = "Cam: ZOOM (player)", path = { "CamDistance" }, lo = 6, hi = 24, step = 0.5, hint = "v8: Setting_CamZoom (колесо/щипок/D-pad)", pattr = "Setting_CamZoom" },
	{ label = "Cam: zoom default", path = { "CamDistance" }, lo = 6, hi = 24, step = 0.5, hint = "v8: по умолчанию, studs" },
	{ label = "Cam: zoom height/stud", path = { "CamZoomHeightPerStud" }, lo = 0, hi = 0.8, step = 0.02, hint = "v8: дальше = выше" },
	{ label = "Cam: zoom ease", path = { "CamZoomRate" }, lo = 2, hi = 30, step = 1, hint = "v8: плавность зума" },
	{ label = "Cam: bump vel filter", path = { "CamVelYFollow" }, lo = 0.5, hi = 20, step = 0.5, hint = "v8: меньше = спокойнее на буграх" },
	{ label = "Cam: slope filter", path = { "CamSlopeFollow" }, lo = 0.5, hi = 8, step = 0.1, hint = "v8: меньше = наклон склона плавнее" },
	{ label = "Cam: micro-hop jolt ×", path = { "CamMicroAirMul" }, lo = 0, hi = 1, step = 0.05, hint = "v8: тряска от мини-подскоков" },
	{ label = "Micro-air: max time s", path = { "MicroAirMaxTime" }, lo = 0, hi = 1.2, step = 0.05, hint = "v10: короче = кочка, без трюков (0 = выкл)" },
	{ label = "Micro-air: max height studs", path = { "MicroAirMaxHeight" }, lo = 0, hi = 6, step = 0.25, hint = "v10: ниже = кочка, без трюков" },
	{ label = "Micro-air: steer ×", path = { "MicroAirSteerMul" }, lo = 0, hi = 1.5, step = 0.05, hint = "v10: руление в микро-подлёте" },
	{ label = "Cam: height", path = { "CamHeight" }, lo = 1, hi = 12, step = 0.2, hint = "над телом" },
	{ label = "Cam: focus height", path = { "CamFocusHeight" }, lo = 1, hi = 5, step = 0.1, hint = "v7: точка взгляда над доской" },
	{ label = "Cam: pull back at speed", path = { "CamSpeedPullback" }, lo = 0, hi = 12, step = 0.5, hint = "v7: отъезд на скорости" },
	{ label = "Cam: FOV at speed", path = { "CamFovFast" }, lo = 70, hi = 110, step = 1, hint = "v7: шире = тело мельче" },
	{ label = "Cam: bump smoothing", path = { "CamFocusYFollow" }, lo = 2, hi = 40, step = 1, hint = "v7: меньше = камера не прыгает" },
	{ label = "Cam: lower at speed", path = { "CamSpeedLower" }, lo = 0, hi = 5, step = 0.1, hint = "низкий ракурс" },
	{ label = "Cam: turn softness", path = { "CamYawStiffness" }, lo = 3, hi = 60, step = 1, hint = "меньше = мягче повороты" },
	{ label = "Cam: follow spring", path = { "CamStiffness" }, lo = 10, hi = 200, step = 5, hint = "меньше = больше отставание" },
	{ label = "Cam: roll ×", path = { "CamRollMul" }, lo = 0, hi = 0.5, step = 0.01, hint = "крен в виражах" },
	{ label = "Cam: air pull back", path = { "CamAirPullback" }, lo = 0, hi = 30, step = 1, hint = "отъезд в прыжке" },
	{ label = "Cam: air rise", path = { "CamAirRise" }, lo = 0, hi = 25, step = 1, hint = "подъём в прыжке" },
	{ label = "Cam: speed shake", path = { "CamSpeedTrauma" }, lo = 0, hi = 0.6, step = 0.02, hint = "тряска на макс. скорости" },
	-- v9 (Daniil 20:16 «вылетать с бугров»): отрыв на перегибах
	{ label = "Crest: lift-off margin ×", path = { "CrestMargin" }, lo = 0.6, hi = 3, step = 0.05, hint = "v9: порог отрыва (выше = липнет дольше)" },
	{ label = "Crest: min gap studs", path = { "CrestMinGap" }, lo = 0, hi = 3, step = 0.05, hint = "v9: ниже = вылет с мелких бугров" },
	{ label = "Snap gap studs", path = { "SnapDist" }, lo = 0.3, hi = 3, step = 0.1, hint = "v9: сила snap к снегу (зазор)" },
	-- coder-crashcam: 3 стиля камеры падения (CrashConfig.Cam). Style пишет workspace-атрибут CrashCamStyle.
	{ label = "Crash cam: style 1/2/3", path = { "Style" }, lo = 1, hi = 3, step = 1, hint = "1 Chase · 2 Impact · 3 Drone", crash = true, attr = "CrashCamStyle" },
	{ label = "Crash 1: distance", path = { "ChaseDistance" }, lo = 5, hi = 25, step = 0.5, hint = "Chase: сзади", crash = true },
	{ label = "Crash 1: height", path = { "ChaseHeight" }, lo = 1, hi = 15, step = 0.5, hint = "Chase: вверх", crash = true },
	{ label = "Crash 1: punch FOV", path = { "ChasePunchFov" }, lo = 0, hi = 30, step = 1, hint = "Chase: удар на зацепе", crash = true },
	{ label = "Crash 2: hold s", path = { "ImpactHold" }, lo = 0.1, hi = 1.2, step = 0.05, hint = "Impact: «замирание»", crash = true },
	{ label = "Crash 2: close dist", path = { "ImpactCloseDist" }, lo = 3, hi = 15, step = 0.5, hint = "Impact: наезд", crash = true },
	{ label = "Crash 2: far dist", path = { "ImpactFarDistance" }, lo = 6, hi = 30, step = 1, hint = "Impact: сопровождение", crash = true },
	{ label = "Crash 3: distance", path = { "DroneDistance" }, lo = 12, hi = 60, step = 1, hint = "Drone: от тела", crash = true },
	{ label = "Crash 3: pitch °", path = { "DronePitch" }, lo = 35, hi = 85, step = 1, hint = "Drone: угол вниз", crash = true },
	{ label = "Crash cam: zoom/hit", path = { "ZoomPerSpeed" }, lo = 0, hi = 0.3, step = 0.01, hint = "наезд на ударе", crash = true },
}

local function root(k: Knob): any
	return if k.crash then CrashConfig.Cam elseif k.trick then TrickConfig else Config
end

local function get(k: Knob): number
	if k.pattr then
		local a = Players.LocalPlayer:GetAttribute(k.pattr)
		if type(a) == "number" then
			return a
		end
	end
	if k.attr then
		local a = workspace:GetAttribute(k.attr)
		if type(a) == "number" then
			return a
		end
	end
	local path = k.path
	local t: any = root(k)
	for i = 1, #path - 1 do
		t = t[path[i]]
	end
	return t[path[#path]]
end

local function set(k: Knob, v: number)
	if k.pattr then -- v8: only the attribute (the table value is the default)
		Players.LocalPlayer:SetAttribute(k.pattr, v)
		return
	end
	if k.attr then
		workspace:SetAttribute(k.attr, v)
	end
	local path = k.path
	local t: any = root(k)
	for i = 1, #path - 1 do
		t = t[path[i]]
	end
	t[path[#path]] = v
end

-- v10: a knob whose key is missing (config not synced yet / renamed) is dropped with a warning — never a nil error
for i = #KNOBS, 1, -1 do
	local ok, v = pcall(get, KNOBS[i])
	if not ok or type(v) ~= "number" then
		warn("[DevTune] no number at " .. table.concat(KNOBS[i].path, ".") .. " — knob skipped")
		table.remove(KNOBS, i)
	end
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
		return string.format("%s = %s, -- %s", k.path[1], v,
			if k.crash then "CrashConfig.Cam" elseif k.trick then "TrickConfig" else "RideConfig")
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
local LIST_H = math.min(#KNOBS * ROW + 8, 520) -- v6: the knobs scroll (45+ rows)
win.Size = UDim2.fromOffset(W, 36 + LIST_H + 44)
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
local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(0, 30)
list.Size = UDim2.new(1, 0, 0, LIST_H)
list.CanvasSize = UDim2.fromOffset(0, #KNOBS * ROW + 12)
list.ScrollBarThickness = 6
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.Parent = win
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
	local y = 6 + (i - 1) * ROW
	local name = text(list, k.label, UDim2.fromOffset(12, y), UDim2.fromOffset(200, 14), 11)
	name.TextColor3 = Color3.fromRGB(200, 210, 225)
	local val = text(list, "", UDim2.fromOffset(W - 80, y), UDim2.fromOffset(60, 16), 12, Enum.TextXAlignment.Right)
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromOffset(W - 32, 8)
	bar.Position = UDim2.fromOffset(12, y + 16)
	bar.BackgroundColor3 = Color3.fromRGB(60, 68, 82)
	bar.BorderSizePixel = 0
	bar.Active = true
	bar.Parent = list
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
