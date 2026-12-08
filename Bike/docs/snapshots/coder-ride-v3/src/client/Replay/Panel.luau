--!strict
-- Replay.Panel: the minimal control bar (ui v4 may replace it — it only calls the callbacks below).
-- Look = the game's HUD: dark navy plates (Theme.Hud.Dark), white light rim, FredokaOne, ice-blue accent for the
-- active choice. One bar at the bottom: ▶/❚❚ · time · timeline / cameras · speed · FOV · HIDE UI · EXIT.
-- Scales down to phone width (UIScale), touch targets ≥ 40 px.
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ReplayConfig"))

local Panel = {}

local rgb = Color3.fromRGB
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)
local NAVY, NAVY_HI, INK = rgb(22, 34, 78), rgb(44, 58, 118), rgb(20, 20, 35)
local ACCENT, ACCENT_DEEP = rgb(110, 205, 255), rgb(40, 135, 220)
local RED = rgb(232, 46, 52)
local W = 980

export type Callbacks = {
	Play: () -> (),
	Seek: (frac: number, final: boolean) -> (),
	Speed: (s: number) -> (),
	Camera: (mode: string) -> (),
	Fov: (fov: number) -> (),
	Hide: () -> (),
	Exit: () -> (),
}
export type Panel = {
	Gui: ScreenGui,
	Bar: Frame,
	SetTime: (self: Panel, t: number, duration: number) -> (),
	SetPlaying: (self: Panel, playing: boolean) -> (),
	SetSpeed: (self: Panel, s: number) -> (),
	SetCamera: (self: Panel, mode: string) -> (),
	SetFov: (self: Panel, fov: number) -> (),
	SetShown: (self: Panel, on: boolean) -> (),
	Destroy: (self: Panel) -> (),
}

local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function rim(p: Instance, t: number?)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = Color3.new(1, 1, 1)
	s.Transparency = t or 0.55
	s.Thickness = 2
	s.Parent = p
end

local function label(parent: Instance, text: string, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = FONT
	l.Text = text
	l.TextSize = size
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Size = UDim2.fromScale(1, 1)
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 1.5
	s.Parent = l
	l.Parent = parent
	return l
end

local function button(parent: Instance, text: string, x: number, y: number, w: number, h: number, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.Text = ""
	b.BackgroundColor3 = NAVY_HI
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, h)
	corner(b, 10)
	rim(b, 0.7)
	local l = label(b, text, if h > 40 then 18 else 16)
	l.Name = "Text"
	b.Parent = parent
	b.Activated:Connect(onClick)
	b.MouseButton1Down:Connect(function()
		b.Size = UDim2.fromOffset(w - 4, h - 4)
		b.Position = UDim2.fromOffset(x + 2, y + 2)
	end)
	local function up()
		b.Size = UDim2.fromOffset(w, h)
		b.Position = UDim2.fromOffset(x, y)
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	return b
end

local function setActive(b: TextButton, on: boolean)
	b.BackgroundColor3 = if on then ACCENT_DEEP else NAVY_HI
	local s = b:FindFirstChildOfClass("UIStroke")
	if s then
		s.Transparency = if on then 0.1 else 0.7
		s.Color = if on then ACCENT else Color3.new(1, 1, 1)
	end
end

-- horizontal slider: track frame, fill, knob; onChange(frac 0..1, final)
local function slider(parent: Instance, x: number, y: number, w: number, h: number, onChange: (number, boolean) -> ()):
	(Frame, (number) -> ())
	local track = Instance.new("Frame")
	track.BackgroundColor3 = NAVY_HI
	track.Position = UDim2.fromOffset(x, y)
	track.Size = UDim2.fromOffset(w, h)
	corner(track, h // 2)
	track.Parent = parent
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = ACCENT
	fill.Size = UDim2.fromScale(0, 1)
	corner(fill, h // 2)
	fill.Parent = track
	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.Size = UDim2.fromOffset(h + 10, h + 10)
	knob.Position = UDim2.fromScale(0, 0.5)
	corner(knob, (h + 10) // 2)
	local ks = Instance.new("UIStroke")
	ks.Color = ACCENT_DEEP
	ks.Thickness = 2
	ks.Parent = knob
	knob.Parent = track
	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.new(1, 16, 1, 24)
	hit.Position = UDim2.fromOffset(-8, -12)
	hit.Parent = track
	local function set(f: number)
		f = math.clamp(f, 0, 1)
		fill.Size = UDim2.fromScale(f, 1)
		knob.Position = UDim2.fromScale(f, 0.5)
	end
	local dragging: InputObject? = nil
	local function frac(px: number): number
		return math.clamp((px - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
	end
	hit.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = input
			local f = frac(input.Position.X)
			set(f)
			onChange(f, false)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		local t = input.UserInputType
		if (t == Enum.UserInputType.MouseMovement and dragging.UserInputType == Enum.UserInputType.MouseButton1)
			or input == dragging
		then
			local f = frac(input.Position.X)
			set(f)
			onChange(f, false)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local mouse = Enum.UserInputType.MouseButton1
		if dragging and (input == dragging or (dragging.UserInputType == mouse and input.UserInputType == mouse)) then
			dragging = nil
			onChange(frac(input.Position.X), true)
		end
	end)
	return track, set
end

local function clock(t: number): string
	t = math.max(t, 0)
	return string.format("%d:%04.1f", t // 60, t % 60)
end

function Panel.new(parent: Instance, cb: Callbacks): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "ReplayGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = Config.DisplayOrder
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -10)
	bar.Size = UDim2.fromOffset(W, 116)
	bar.BackgroundColor3 = NAVY
	bar.BackgroundTransparency = 0.12
	corner(bar, 18)
	rim(bar)
	local scale = Instance.new("UIScale")
	scale.Parent = bar
	bar.Parent = gui

	local tag = Instance.new("Frame")
	tag.BackgroundColor3 = RED
	tag.Position = UDim2.fromOffset(16, -30)
	tag.Size = UDim2.fromOffset(104, 26)
	corner(tag, 13)
	label(tag, "● REPLAY", 16)
	tag.Parent = bar

	local self: any = { Gui = gui, Bar = bar }
	local play = button(bar, "❚❚", 14, 12, 56, 40, cb.Play)
	local timeL = Instance.new("Frame")
	timeL.BackgroundTransparency = 1
	timeL.Position = UDim2.fromOffset(78, 12)
	timeL.Size = UDim2.fromOffset(150, 40)
	timeL.Parent = bar
	local tl = label(timeL, "0:00.0 / 0:00.0", 17)
	tl.TextXAlignment = Enum.TextXAlignment.Left
	local _, setTimeline = slider(bar, 236, 26, W - 236 - 26, 12, cb.Seek)

	local camB: { [string]: TextButton } = {}
	local x = 14
	for _, mode in Config.Cameras do
		camB[mode] = button(bar, Config.CameraNames[mode] or mode, x, 62, 74, 44, function()
			cb.Camera(mode)
		end)
		x += 78
	end
	x += 10
	local spB: { [number]: TextButton } = {}
	for _, s in Config.Speeds do
		local txt = (if s < 1 then string.format("%g", s):gsub("^0", "") else tostring(s)) .. "×"
		spB[s] = button(bar, txt, x, 62, 50, 44, function()
			cb.Speed(s)
		end)
		x += 54
	end
	x += 10
	local fovBox = Instance.new("Frame")
	fovBox.BackgroundTransparency = 1
	fovBox.Position = UDim2.fromOffset(x, 62)
	fovBox.Size = UDim2.fromOffset(40, 44)
	fovBox.Parent = bar
	label(fovBox, "FOV", 15)
	local fovSpan = Config.FovMax - Config.FovMin
	local _, setFov = slider(bar, x + 44, 79, 100, 10, function(f)
		cb.Fov(Config.FovMin + f * fovSpan)
	end)
	x += 152
	button(bar, "HIDE UI", x, 62, 84, 44, cb.Hide)
	local exit = button(bar, "EXIT", W - 14 - 76, 62, 76, 44, cb.Exit)
	exit.BackgroundColor3 = rgb(210, 56, 64)

	local function fit()
		local cam = workspace.CurrentCamera
		local vw = if cam then cam.ViewportSize.X else W
		scale.Scale = math.clamp((vw - 16) / W, 0.5, 1)
	end
	fit()
	local vpConn = workspace.CurrentCamera and workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	function self.SetTime(_, t: number, duration: number)
		tl.Text = clock(t) .. " / " .. clock(duration)
		setTimeline(if duration > 0 then t / duration else 0)
	end
	function self.SetPlaying(_, playing: boolean)
		(play:FindFirstChild("Text") :: TextLabel).Text = if playing then "❚❚" else "▶"
	end
	function self.SetSpeed(_, s: number)
		for v, b in spB do
			setActive(b, v == s)
		end
	end
	function self.SetCamera(_, mode: string)
		for m, b in camB do
			setActive(b, m == mode)
		end
	end
	function self.SetFov(_, fov: number)
		setFov((fov - Config.FovMin) / fovSpan)
	end
	function self.SetShown(_, on: boolean)
		bar.Visible = on
	end
	function self.Destroy(_)
		if vpConn then
			vpConn:Disconnect()
		end
		gui:Destroy()
	end
	gui.Parent = parent
	return self :: Panel
end

return Panel
