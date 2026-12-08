--!strict
-- Loading.Screen (loading-screen, 11.11): the overlay over the flyover. Plain Instances + TweenService (React lives in
-- ReplicatedStorage and is not here yet). Look = the game's UI (ui/Theme): Fredoka One, white text with a dark ink
-- outline, navy plates, green PLAY plate with the bottom "thickness", shine sweep, ice gradient.
-- Parts: navy backdrop (until the map is in) · letterbox bars · snowflakes · title GAME_TITLE (pop + shine + float) ·
-- status + bar + % · tip ticker · PLAY / TAP TO RIDE (after loading, idle pulse + shine) · SKIP · white flash / dip.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)

local rgb = Color3.fromRGB
local INK = rgb(20, 20, 35)
local NAVY = rgb(22, 34, 78)
local NAVY_DEEP = rgb(8, 18, 45)
local ICE = { rgb(190, 240, 255), rgb(90, 190, 250), rgb(30, 120, 210) }
local GREEN = { rgb(170, 255, 150), rgb(105, 240, 100), rgb(36, 180, 40) }
local GREEN_EDGE, GREEN_TEXT = rgb(0, 45, 0), rgb(6, 58, 0)
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)

local Screen = {}
Screen.__index = Screen

local function tween(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function new(class: string, props: { [string]: any }, children: { Instance }?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	for _, c in children or {} do
		c.Parent = o
	end
	return o
end

local function grad(colors: { Color3 }, rot: number): UIGradient
	local kp = {}
	for i, c in colors do
		table.insert(kp, ColorSequenceKeypoint.new((i - 1) / math.max(1, #colors - 1), c))
	end
	return new("UIGradient", { Color = ColorSequence.new(kp), Rotation = rot })
end

local function label(text: string, size: number, props: { [string]: any }?): TextLabel
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = FONT,
		Text = text,
		TextSize = size,
		TextColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromOffset(0, size + 6),
		AutomaticSize = Enum.AutomaticSize.X,
	}, { new("UIStroke", { Color = INK, Thickness = math.max(2, size / 14), LineJoinMode = Enum.LineJoinMode.Round }) })
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end

-- shine sweep: a bright band crossing a UIGradient's transparency
local function shine(parent: GuiObject, period: number)
	local g = new("UIGradient", {
		Rotation = 20,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(0.58, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Offset = Vector2.new(-1, 0),
	})
	local band = new("Frame", { Name = "Shine", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), ZIndex = parent.ZIndex + 2 }, { g })
	local c = parent:FindFirstChildOfClass("UICorner")
	if c then
		c:Clone().Parent = band
	end
	band.Parent = parent
	task.spawn(function()
		while band.Parent do
			g.Offset = Vector2.new(-1, 0)
			tween(g, 0.75, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			task.wait(period)
		end
	end)
end

-- the game's plate: gradient fill, rim, darker "thickness" under it (pressed = sinks)
local function plate(fill: { Color3 }, edge: Color3, size: Vector2): (Frame, Frame)
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(size.X, size.Y + 8) })
	new("Frame", {
		Name = "Thick", BackgroundColor3 = edge, Size = UDim2.fromOffset(size.X, size.Y), Position = UDim2.fromOffset(0, 8), Parent = holder,
	}, { new("UICorner", { CornerRadius = UDim.new(0, 18) }) })
	local face = new("Frame", {
		Name = "Face", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(size.X, size.Y), ZIndex = 2, Parent = holder,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, 18) }),
		new("UIStroke", { Color = edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		grad(fill, 90),
	})
	return holder, face
end

function Screen.new()
	local self = setmetatable({}, Screen)
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = new("ScreenGui", {
		Name = "SnowLoading", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None,
	})
	self.gui = gui
	self.backdrop = new("Frame", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = gui }, {
		grad({ NAVY, NAVY_DEEP }, 90),
	})
	local bars = {}
	for i, y in { 0, 1 } do
		bars[i] = new("Frame", {
			Name = "Letterbox", AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0.085),
			BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 3, Parent = gui,
		})
	end
	self.bars = bars
	-- bottom shade so the bar and tips read over bright snow
	new("Frame", { Size = UDim2.fromScale(1, 0.45), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = NAVY_DEEP, ZIndex = 2, Parent = gui }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.35) }) }),
	})
	self.snow = new("Frame", { Name = "Snow", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = gui })
	self.flakes = {}
	for i = 1, Config.Snowflakes do
		local s = math.random(3, 9)
		local f = new("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = math.random(15, 55) / 100, Size = UDim2.fromOffset(s, s),
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4, Parent = self.snow,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		self.flakes[i] = { f = f, x = math.random(), y = math.random(), v = 0.05 + s * 0.012, ph = math.random() * 6 }
	end
	-- content scaled to the screen height (844×390 phone … 1440p PC)
	local content = new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = gui })
	local scale = new("UIScale", { Parent = content })
	self.content, self.scale = content, scale
	-- title
	local title = label(Config.GAME_TITLE, 120, {
		Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), ZIndex = 6, Rotation = -4, Parent = content,
	})
	grad({ Color3.new(1, 1, 1), rgb(205, 240, 255), rgb(120, 200, 255) }, 90).Parent = title
	local stroke = title:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Thickness = 9
	local titleScale = new("UIScale", { Scale = 1.6, Parent = title })
	self.title, self.titleScale = title, titleScale
	title.TextTransparency = 1
	stroke.Transparency = 1
	tween(title, 0.35, { TextTransparency = 0 })
	tween(stroke, 0.35, { Transparency = 0 })
	tween(titleScale, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
	-- bottom block: status · bar · %
	local bottom = new("Frame", { Name = "Bottom", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -64), Size = UDim2.fromOffset(620, 150), ZIndex = 5, Parent = content })
	self.bottom = bottom
	self.status = label("WARMING UP", 26, { Name = "Status", Position = UDim2.fromOffset(4, 0), ZIndex = 6, Parent = bottom })
	self.percent = label("0%", 30, { Name = "Percent", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, -2), ZIndex = 6, TextColor3 = ICE[1], Parent = bottom })
	local track = new("Frame", {
		Name = "Bar", Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = NAVY_DEEP, BackgroundTransparency = 0.15, ZIndex = 6, Parent = bottom,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.45, Thickness = 3 }) })
	local fill = new("Frame", { Name = "Fill", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(0, 0, 1, -8), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 7, Parent = track }, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }), grad(ICE, 90),
	})
	shine(fill, 1.4)
	self.fill = fill
	-- tip ticker
	local tip = new("Frame", { Name = "Tip", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 40), ClipsDescendants = true, ZIndex = 6, Parent = bottom })
	local pill = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(66, 30), Position = UDim2.fromOffset(0, 5), ZIndex = 7, Parent = tip }, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }), grad({ rgb(255, 242, 150), rgb(255, 205, 60), rgb(238, 140, 28) }, 90),
	})
	label("TIP", 22, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 8, Parent = pill })
	self.tipText = label("", 22, {
		Name = "TipText", Position = UDim2.fromOffset(78, 6), Size = UDim2.new(1, -78, 0, 28), AutomaticSize = Enum.AutomaticSize.None,
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, ZIndex = 7, Parent = tip,
	})
	new("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 14, Parent = self.tipText })
	self.tipIndex = math.random(1, #Config.Tips)
	self.tipText.Text = Config.Tips[self.tipIndex]
	self.tipAt = os.clock()
	self.shown = 0
	-- white flash / dip
	self.flash = new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = gui })
	gui.Parent = pg
	self.conn = RunService.Heartbeat:Connect(function(dt)
		self:_step(dt)
	end)
	return self
end

function Screen._step(self: any, dt: number)
	local cam = workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	self.scale.Scale = math.clamp(vp.Y / Config.DesignHeight, Config.ScaleMin, Config.ScaleMax)
	local t = os.clock()
	for _, s in self.flakes do
		s.y += s.v * dt
		if s.y > 1.05 then
			s.y, s.x = -0.05, math.random()
		end
		s.f.Position = UDim2.fromScale(s.x + math.sin(t * 1.3 + s.ph) * 0.012, s.y)
	end
	self.title.Position = UDim2.new(0.5, 0, 0.3, math.sin(t * 1.6) * 5)
	if t - self.tipAt > Config.TipTime then
		self.tipAt = t
		self.tipIndex = self.tipIndex % #Config.Tips + 1
		local l = self.tipText :: TextLabel
		l.Position = UDim2.fromOffset(78, 40)
		l.Text = Config.Tips[self.tipIndex]
		tween(l, 0.3, { Position = UDim2.fromOffset(78, 6) }, Enum.EasingStyle.Back)
	end
end

function Screen.SetProgress(self: any, p: number, status: string, elapsed: number)
	-- big models finish in bursts: a soft time floor keeps the bar moving (never above SoftCap until really loaded);
	-- displayed value chases the target smoothly and never goes back
	local target = math.max(p, Config.SoftCap * (1 - math.exp(-elapsed / Config.SoftTime)))
	self.shown = math.max(self.shown, self.shown + (target - self.shown) * 0.12)
	local v = math.clamp(self.shown, 0, 1)
	self.fill.Size = UDim2.new(v, -8 * v, 1, -8)
	self.percent.Text = string.format("%d%%", math.floor(v * 100 + 0.5))
	self.status.Text = status
end

-- the map is in: the navy backdrop dissolves into the flyover
function Screen.Reveal(self: any)
	tween(self.backdrop, 0.9, { BackgroundTransparency = 1 })
end

function Screen.Dip(self: any)
	self.flash.BackgroundTransparency = 1
	tween(self.flash, 0.3, { BackgroundTransparency = 0.25 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.3, function()
		if self.flash.Parent then
			tween(self.flash, 0.45, { BackgroundTransparency = 1 })
		end
	end)
end

-- loading finished: bar → PLAY (TAP TO RIDE on touch) + SKIP. Callbacks fire once.
function Screen.Ready(self: any, onPlay: () -> (), onSkip: () -> ())
	self.fill.Size = UDim2.new(1, -8, 1, -8)
	self.percent.Text = "100%"
	self.status.Visible = false
	self.percent.Visible = false
	local fired = false
	local function fire(f: () -> ())
		if not fired then
			fired = true
			f()
		end
	end
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local holder, face = plate(GREEN, GREEN_EDGE, Vector2.new(330, 96))
	holder.Name = "Play"
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.new(0.5, 0, 1, -196)
	holder.ZIndex = 8
	holder.Parent = self.content
	local text = label(if touch then "TAP TO RIDE" else "PLAY", if touch then 46 else 58, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4, TextColor3 = Color3.new(1, 1, 1), Parent = face,
	});
	(text:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = GREEN_TEXT
	shine(face, 2.6)
	local pop = new("UIScale", { Scale = 0.2, Parent = holder })
	tween(pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	local btn = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = holder })
	btn.MouseButton1Down:Connect(function()
		tween(face, 0.08, { Position = UDim2.fromOffset(0, 6) })
	end)
	btn.Activated:Connect(function()
		fire(onPlay)
	end)
	if not touch then
		label("click or press SPACE", 22, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), ZIndex = 4, TextColor3 = rgb(205, 205, 222), Parent = holder })
	end
	-- idle pulse: only this element breathes on the screen
	task.spawn(function()
		task.wait(0.5)
		while holder.Parent do
			tween(pop, 0.6, { Scale = 1.05 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			task.wait(0.6)
			tween(pop, 0.6, { Scale = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			task.wait(0.6)
		end
	end)
	-- SKIP: small dark pill, top-right inside the letterbox
	local skip = new("TextButton", {
		Name = "Skip", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 14),
		Size = UDim2.fromOffset(130, 46), BackgroundColor3 = NAVY, BackgroundTransparency = 0.1, ZIndex = 9, Parent = self.content,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.45, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	label("SKIP  >>", 24, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 10, Parent = skip })
	skip.Activated:Connect(function()
		fire(onSkip)
	end)
	self.keyConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local k = input.KeyCode
		if k == Enum.KeyCode.Space or k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA then
			fire(onPlay)
		end
	end)
	tween(self.bottom, 0.3, { Position = UDim2.new(0.5, 0, 1, -24) })
end

-- PLAY: white flash; atPeak runs under the full white (camera / lobby switch), then everything fades away
function Screen.Flash(self: any, fast: boolean, atPeak: () -> ())
	local tIn = if fast then 0.12 else 0.18
	tween(self.titleScale, 0.35, { Scale = 1.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(self.flash, tIn, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(tIn) -- time-based: the switch never waits for a tween (tweens pause when the window does not render)
	self.flash.BackgroundTransparency = 0
	pcall(atPeak)
	for _, d in self.gui:GetChildren() do
		if d ~= self.flash and d:IsA("GuiObject") then
			d.Visible = false
		end
	end
	local tOut = if fast then 0.35 else 0.7
	tween(self.flash, tOut, { BackgroundTransparency = 1 })
	task.wait(tOut)
	self:Destroy()
end

function Screen.Destroy(self: any)
	if self.conn then
		self.conn:Disconnect()
	end
	if self.keyConn then
		self.keyConn:Disconnect()
	end
	self.gui:Destroy()
end

return Screen
