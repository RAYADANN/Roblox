--!strict
-- Loading.Screen (loading-screen v2, 11.11): light 2D loading screen, no 3D, no ViewportFrame.
-- Layers (back → front): sky gradient (night → sunset) · stars · moon · aurora (3 bands, UIGradient drift) · 3 parallax
-- mountain layers (rotated-square "peaks" + snow caps) · snow ground with bumps · rider on a board hopping the bumps
-- (flip every 2nd jump) · falling snow · title GAME_TITLE (outline, gentle pulse) · status / % / bar with a board
-- slider · one tip at a time. Motion: one Heartbeat loop (positions only) + a few TweenService tweens.
-- Close: Complete() → 100 %, FadeOut(t) → whole screen fades (CanvasGroup made only for the fade) and is destroyed.
-- Everything is time-based: the flow never waits for Tween.Completed (tweens stop when Studio's window does not draw).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local INK = rgb(20, 20, 45)
local NAVY_DEEP = rgb(10, 14, 40)
local ICE = { rgb(200, 244, 255), rgb(100, 196, 252), rgb(36, 126, 214) }
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)
local SKY = {
	{ 0, rgb(10, 14, 44) },
	{ 0.24, rgb(34, 30, 92) },
	{ 0.4, rgb(104, 54, 130) },
	{ 0.52, rgb(226, 104, 118) },
	{ 0.66, rgb(255, 170, 112) },
	{ 1, rgb(255, 200, 140) },
}
local LAYER_COLORS = { rgb(122, 78, 138), rgb(62, 46, 106), rgb(28, 26, 66) }
local CAP_COLORS = { rgb(214, 170, 200), rgb(206, 206, 242) }

local RIDER_SCALE = 1.35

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

local function corner(r: number?): UICorner
	return new("UICorner", { CornerRadius = if r then UDim.new(0, r) else UDim.new(1, 0) })
end

local function label(text: string, size: number, props: { [string]: any }?): TextLabel
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = FONT,
		Text = text,
		TextSize = size,
		TextColor3 = WHITE,
		Size = UDim2.fromOffset(0, size + 6),
		AutomaticSize = Enum.AutomaticSize.X,
	}, { new("UIStroke", { Color = INK, Thickness = math.max(2, size / 12), LineJoinMode = Enum.LineJoinMode.Round }) })
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end

local function colorSeq(points: { { any } }): ColorSequence
	local kp = {}
	for _, p in points do
		table.insert(kp, ColorSequenceKeypoint.new(p[1], p[2]))
	end
	return ColorSequence.new(kp)
end

local function numSeq(points: { { number } }): NumberSequence
	local kp = {}
	for _, p in points do
		table.insert(kp, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(kp)
end

-- a board: rounded deck with a gradient + ink rim (rider and bar slider)
local function board(w: number, h: number, colors: { Color3 }): Frame
	local kp = {}
	for i, c in colors do
		table.insert(kp, { (i - 1) / math.max(1, #colors - 1), c })
	end
	return new("Frame", { BackgroundColor3 = WHITE, Size = UDim2.fromOffset(w, h) }, {
		corner(),
		new("UIStroke", { Color = INK, Thickness = 2.5 }),
		new("UIGradient", { Color = colorSeq(kp) }),
	})
end

-- one parallax layer: a 2-screens-wide strip of rotated squares (peaks) whose lower halves hide under the base band
local function mountainLayer(parent: Instance, i: number, z: number): Frame
	local L = Config.Layers[i]
	local strip = new("Frame", { Name = "Mountains" .. i, BackgroundTransparency = 1, Size = UDim2.fromScale(2, 1), ZIndex = z, Parent = parent })
	local rng = Random.new(1000 + i)
	local col = LAYER_COLORS[i]
	local peaks = {}
	for k = 1, L.count do
		peaks[k] = { x = (k - 0.5) / L.count + rng:NextNumber(-0.3, 0.3) / L.count, s = rng:NextNumber(L.size[1], L.size[2]) }
	end
	for copy = 0, 1 do -- the pattern repeats once → seamless wrap
		for _, p in peaks do
			local x = (p.x + copy) / 2
			new("Frame", {
				BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45,
				SizeConstraint = Enum.SizeConstraint.RelativeYY, Size = UDim2.fromScale(p.s, p.s),
				Position = UDim2.fromScale(x, L.base), ZIndex = z, Parent = strip,
			})
			if L.cap then
				local c = p.s * 0.2
				local apex = L.base - p.s * 0.7071
				new("Frame", {
					BackgroundColor3 = CAP_COLORS[i], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45,
					SizeConstraint = Enum.SizeConstraint.RelativeYY, Size = UDim2.fromScale(c, c),
					Position = UDim2.fromScale(x, apex + c * 0.7071), ZIndex = z, Parent = strip,
				})
			end
		end
	end
	new("Frame", {
		Name = "Base", BackgroundColor3 = col, BorderSizePixel = 0, Position = UDim2.fromScale(0, L.base), Size = UDim2.fromScale(1, 1 - L.base),
		ZIndex = z, Parent = strip,
	})
	return strip
end

-- rider silhouette on a board, built around a 100×100 box whose bottom-center is the board contact point
local function rider(parent: Instance, z: number): (Frame, Frame)
	local SIL = rgb(26, 24, 60)
	local RIM = rgb(255, 196, 170)
	local box = new("Frame", {
		Name = "Rider", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(100, 100), ZIndex = z, Parent = parent,
	})
	local function part(size: Vector2, pos: Vector2, rot: number, r: number?): Frame
		return new("Frame", {
			BackgroundColor3 = SIL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size.X, size.Y),
			Position = UDim2.fromOffset(pos.X, pos.Y), Rotation = rot, ZIndex = z + 1, Parent = box,
		}, { corner(r), new("UIStroke", { Color = RIM, Thickness = 1.5, Transparency = 0.25 }) }) -- sunset rim: reads over dark peaks
	end
	-- stance sideways, knees bent, arms out (reads as "snowboarder" at a glance)
	part(Vector2.new(10, 30), Vector2.new(36, 78), 24) -- back leg
	part(Vector2.new(10, 30), Vector2.new(62, 78), -24) -- front leg
	part(Vector2.new(20, 34), Vector2.new(49, 50), -12, 8) -- torso (jacket)
	part(Vector2.new(58, 8), Vector2.new(50, 42), -14) -- arms
	part(Vector2.new(19, 19), Vector2.new(53, 24), 0) -- head
	local scarf = new("Frame", {
		BackgroundColor3 = rgb(255, 84, 92), BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(20, 6),
		Position = UDim2.fromOffset(46, 36), Rotation = 10, ZIndex = z + 2, Parent = box,
	}, { corner() })
	local deck = board(92, 12, { rgb(255, 214, 90), rgb(255, 120, 70), rgb(236, 64, 120) })
	deck.AnchorPoint = Vector2.new(0.5, 1)
	deck.Position = UDim2.fromOffset(50, 100)
	deck.ZIndex = z + 2
	deck.Parent = box
	return box, scarf
end

function Screen.new()
	local self = setmetatable({}, Screen)
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = new("ScreenGui", {
		Name = "SnowLoading", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None,
	})
	self.gui = gui
	local root = new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	self.root = root

	-- sky: slow hue breathing via the gradient offset
	local sky = new("Frame", { Name = "Sky", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = root })
	self.skyGrad = new("UIGradient", { Rotation = 90, Color = colorSeq(SKY), Parent = sky })

	-- stars (upper sky), twinkle in _step
	self.stars = {}
	local rng = Random.new()
	for i = 1, Config.Stars do
		local s = rng:NextInteger(2, 4)
		local f = new("Frame", {
			BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s, s),
			Position = UDim2.fromScale(rng:NextNumber(0.02, 0.98), rng:NextNumber(0.02, 0.42)), ZIndex = 2, Parent = root,
		}, { corner() })
		self.stars[i] = { f = f, ph = rng:NextNumber(0, 6.28), sp = rng:NextNumber(1, 2.6) }
	end
	-- moon (crescent = pale disc + sky-coloured disc over it)
	local moon = new("Frame", {
		BackgroundColor3 = rgb(255, 246, 220), AnchorPoint = Vector2.new(0.5, 0.5), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Size = UDim2.fromScale(0.085, 0.085), Position = UDim2.fromScale(0.84, 0.15), ZIndex = 2, Parent = root,
	}, { corner() })
	new("Frame", {
		BackgroundColor3 = rgb(14, 17, 50), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86),
		Position = UDim2.fromScale(0.68, 0.38), ZIndex = 2, Parent = moon,
	}, { corner() })

	-- aurora: wide bands, soft top/bottom from a near-vertical transparency gradient; colour + offset drift in _step
	self.aurora = {}
	local bands = {
		{ y = 0.16, h = 0.2, rot = -7, c = { rgb(90, 255, 170), rgb(70, 230, 230), rgb(140, 120, 255) } },
		{ y = 0.25, h = 0.16, rot = 5, c = { rgb(120, 110, 255), rgb(80, 255, 190), rgb(60, 220, 255) } },
		{ y = 0.1, h = 0.12, rot = -2, c = { rgb(60, 240, 200), rgb(170, 110, 255), rgb(90, 255, 160) } },
	}
	for i, b in bands do
		local f = new("Frame", {
			Name = "Aurora", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = b.rot,
			Size = UDim2.fromScale(1.5, b.h), Position = UDim2.fromScale(0.5, b.y), ZIndex = 3, Parent = root,
		})
		local colorG = new("UIGradient", {
			Rotation = 88,
			Color = colorSeq({ { 0, b.c[1] }, { 0.5, b.c[2] }, { 1, b.c[3] } }),
			Transparency = numSeq({ { 0, 1 }, { 0.3, 0.72 }, { 0.5, 0.5 }, { 0.62, 0.66 }, { 0.8, 0.9 }, { 1, 1 } }),
			Parent = f,
		})
		self.aurora[i] = { f = f, g = colorG, ph = i * 1.9, rot = b.rot }
	end

	-- parallax mountains
	self.layers = {}
	for i = 1, #Config.Layers do
		self.layers[i] = { strip = mountainLayer(root, i, 4 + i), x = 0, speed = Config.Layers[i].speed }
	end

	-- snow ground + bumps (same fill → they merge into the ground)
	local H = Config.Horizon
	local groundCol = { rgb(250, 252, 255), rgb(196, 222, 248) }
	local ground = new("Frame", {
		Name = "Ground", BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.fromScale(0, H), Size = UDim2.fromScale(1, 1 - H),
		ZIndex = 10, Parent = root,
	}, { new("UIGradient", { Rotation = 90, Color = colorSeq({ { 0, groundCol[1] }, { 1, groundCol[2] } }) }) })
	self.ground = ground
	self.bumps = {}
	local bx = 0.7
	for i = 1, 3 do
		local f = new("Frame", {
			Name = "Bump", BackgroundColor3 = groundCol[1], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, Size = UDim2.fromScale(0.09, 0.09), Position = UDim2.fromScale(bx, H + 0.012),
			ZIndex = 9, Parent = root, -- behind the ground: only the top shows
		}, { corner() })
		self.bumps[i] = { f = f, x = bx, used = false }
		bx += rng:NextNumber(0.42, 0.7)
	end

	-- content scaled to the screen height (844×390 phone … 1440p PC)
	-- size 1/k of the screen, centred, scaled by k → exactly the screen: scale positions = screen fractions
	local content = new("Frame", {
		Name = "Content", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = root,
	})
	self.k = 1
	self.scale = new("UIScale", { Parent = content })
	self.content = content

	-- rider (inside the scaled content, standing on the horizon line)
	local rb, scarf = rider(content, 12)
	self.rider, self.scarf = rb, scarf
	self.riderScale = new("UIScale", { Scale = RIDER_SCALE, Parent = rb })
	self.jump = nil :: { t: number, flip: boolean }?
	self.jumps = 0
	-- snow spray behind the board
	self.spray = {}
	for i = 1, 8 do
		local f = new("Frame", {
			BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6),
			BackgroundTransparency = 1, ZIndex = 11, Parent = content,
		}, { corner() })
		self.spray[i] = { f = f, age = (i - 1) / 8 * 0.5 }
	end

	-- title
	local title = label(Config.GAME_TITLE, 112, {
		Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), ZIndex = 30, Rotation = -3, Parent = content,
	})
	new("UIGradient", { Rotation = 90, Color = colorSeq({ { 0, WHITE }, { 0.55, rgb(214, 242, 255) }, { 1, rgb(126, 204, 255) } }), Parent = title })
	local stroke = title:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Thickness = 9
	self.titleScale = new("UIScale", { Scale = 0.6, Parent = title })
	self.title = title
	title.TextTransparency = 1
	stroke.Transparency = 1
	tween(title, 0.3, { TextTransparency = 0 })
	tween(stroke, 0.3, { Transparency = 0 })
	tween(self.titleScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	self.born = os.clock()

	-- bottom block: status · % · bar · tip
	local block = new("Frame", {
		Name = "Progress", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6),
		Size = UDim2.fromOffset(560, 120), ZIndex = 30, Parent = content,
	})
	self.status = label("WARMING UP", 22, { Name = "Status", Position = UDim2.fromOffset(2, 0), ZIndex = 31, TextColor3 = rgb(230, 230, 250), Parent = block })
	self.percent = label("0%", 30, { Name = "Percent", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, -6), ZIndex = 31, TextColor3 = ICE[1], Parent = block })
	local track = new("Frame", {
		Name = "Bar", Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = NAVY_DEEP, BackgroundTransparency = 0.2,
		ZIndex = 31, Parent = block,
	}, { corner(), new("UIStroke", { Color = WHITE, Transparency = 0.35, Thickness = 3 }) })
	self.fill = new("Frame", { Name = "Fill", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(0, 0, 1, -8), BackgroundColor3 = WHITE, ZIndex = 32, Parent = track }, {
		corner(), new("UIGradient", { Rotation = 90, Color = colorSeq({ { 0, ICE[1] }, { 0.5, ICE[2] }, { 1, ICE[3] } }) }),
	})
	local slider = board(58, 15, { rgb(255, 214, 90), rgb(255, 120, 70), rgb(236, 64, 120) })
	slider.Name = "Slider"
	slider.AnchorPoint = Vector2.new(0.5, 1)
	slider.ZIndex = 34
	slider.Parent = track
	self.slider = slider
	self.track = track
	-- one tip, crossfades
	self.tipText = label("", 21, {
		Name = "Tip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 78), Size = UDim2.fromOffset(640, 28),
		AutomaticSize = Enum.AutomaticSize.None, TextWrapped = true, ZIndex = 31, TextColor3 = rgb(255, 236, 170), Parent = block,
	})
	self.tipIndex = math.random(1, #Config.Tips)
	self.tipText.Text = Config.Tips[self.tipIndex]
	self.tipAt = os.clock()
	self.shown = 0

	-- falling snow (front layer, very cheap: a position per flake per frame)
	self.flakes = {}
	for i = 1, Config.Snowflakes do
		local s = rng:NextInteger(3, 8)
		local f = new("Frame", {
			BackgroundColor3 = WHITE, BorderSizePixel = 0, BackgroundTransparency = rng:NextNumber(0.1, 0.5), Size = UDim2.fromOffset(s, s),
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 40, Parent = root,
		}, { corner() })
		self.flakes[i] = { f = f, x = rng:NextNumber(), y = rng:NextNumber(), v = 0.04 + s * 0.01, ph = rng:NextNumber(0, 6.28) }
	end

	gui.Parent = pg
	self.conn = RunService.Heartbeat:Connect(function(dt)
		self:_step(math.min(dt, 0.1))
	end)
	return self
end

function Screen._step(self: any, dt: number)
	local vp = self.gui.AbsoluteSize
	if vp.Y < 1 then
		local cam = workspace.CurrentCamera
		vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	end
	local k = math.clamp(vp.Y / Config.DesignHeight, Config.ScaleMin, Config.ScaleMax)
	if k ~= self.k then
		self.k = k
		self.scale.Scale = k
		self.content.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	local t = os.clock()

	-- sky + aurora drift
	self.skyGrad.Offset = Vector2.new(0, math.sin(t * 0.25) * 0.04)
	for _, a in self.aurora do
		a.g.Offset = Vector2.new(math.sin(t * 0.21 + a.ph) * 0.3, math.sin(t * 0.37 + a.ph) * 0.12)
		a.g.Rotation = 88 + math.sin(t * 0.3 + a.ph) * 6
		a.f.Rotation = a.rot + math.sin(t * 0.15 + a.ph) * 2
	end
	for _, s in self.stars do
		s.f.BackgroundTransparency = 0.25 + 0.55 * (0.5 + 0.5 * math.sin(t * s.sp + s.ph))
	end
	-- parallax
	for _, l in self.layers do
		l.x = (l.x + l.speed * dt) % 1
		l.strip.Position = UDim2.fromScale(-l.x, 0)
	end
	-- bumps + rider jumps (the rider stays, the world scrolls)
	local rx = Config.RiderX
	local lead = Config.GroundSpeed * Config.JumpTime * 0.5
	for _, b in self.bumps do
		b.x -= Config.GroundSpeed * dt
		if b.x < -0.1 then
			local far = 0
			for _, o in self.bumps do
				far = math.max(far, o.x)
			end
			b.x = math.max(far, 1) + math.random(42, 70) / 100
			b.used = false
		end
		if not b.used and not self.jump and b.x - rx < lead and b.x > rx - 0.02 then
			b.used = true
			self.jumps += 1
			self.jump = { t = 0, flip = self.jumps % 2 == 0 }
		end
		b.f.Position = UDim2.fromScale(b.x, Config.Horizon + 0.012)
	end
	local y, rot, sq = 0, 0, 1
	local j = self.jump
	if j then
		j.t += dt
		local u = math.min(j.t / Config.JumpTime, 1)
		y = -4 * Config.JumpHeight * u * (1 - u)
		rot = if j.flip then -360 * (u * u * (3 - 2 * u)) else -10 * math.sin(u * math.pi)
		if u >= 1 then
			self.jump = nil
			self.landAt = t
		end
	end
	if self.landAt and t - self.landAt < 0.18 then -- landing squash
		sq = 1 - 0.08 * math.sin((t - self.landAt) / 0.18 * math.pi)
	end
	local ride = if j then 0 else math.sin(t * 9) * 1.5 -- tiny chatter on the snow
	-- content space = screen px / k
	local hy = Config.Horizon * vp.Y / k
	local hx = rx * vp.X / k
	self.rider.Position = UDim2.fromOffset(hx, hy + 3 + y + ride)
	self.rider.Rotation = rot
	self.riderScale.Scale = RIDER_SCALE * sq
	self.scarf.Rotation = 10 + math.sin(t * 14) * 12
	-- spray from the tail while on the snow
	for _, p in self.spray do
		p.age += dt
		if p.age > 0.5 then
			p.age -= 0.5
			p.ox, p.oy = math.random(-6, 4), math.random(-4, 2)
		end
		local a = p.age / 0.5
		p.f.Position = UDim2.fromOffset(hx - 44 * RIDER_SCALE - a * 70 + (p.ox or 0), hy - 4 - a * 26 * (1 - a) * 2 + (p.oy or 0))
		p.f.BackgroundTransparency = if j then 1 else 0.2 + 0.8 * a
	end
	-- falling snow
	for _, s in self.flakes do
		s.y += s.v * dt
		if s.y > 1.05 then
			s.y, s.x = -0.05, math.random()
		end
		s.f.Position = UDim2.fromScale(s.x + math.sin(t * 1.2 + s.ph) * 0.012, s.y)
	end
	-- title pulse (only element that "breathes")
	if t - self.born > 0.5 then
		self.titleScale.Scale = 1 + math.sin(t * 2.2) * 0.025
	end
	self.title.Position = UDim2.new(0.5, 0, 0.27, math.sin(t * 1.3) * 4)
	-- bar slider bobs at the fill end
	local v = math.clamp(self.shown, 0, 1)
	self.slider.Position = UDim2.new(v, 4 - 8 * v, 0, 4 + math.sin(t * 6) * 1.5)
	self.slider.Rotation = -8 + math.sin(t * 3) * 4
	-- tip crossfade
	if t - self.tipAt > Config.TipTime then
		self.tipAt = t
		self.tipIndex = self.tipIndex % #Config.Tips + 1
		local l = self.tipText :: TextLabel
		l.Text = Config.Tips[self.tipIndex]
		l.TextTransparency = 1
		tween(l, 0.3, { TextTransparency = 0 })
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

function Screen.Complete(self: any)
	self.shown = 1
	self.fill.Size = UDim2.new(1, -8, 1, -8)
	self.percent.Text = "100%"
	self.status.Text = "READY!"
end

-- fades the whole screen out over t seconds, then destroys it (time-based, never waits on a tween)
function Screen.FadeOut(self: any, t: number)
	local group = new("CanvasGroup", { Name = "Fade", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = self.gui })
	self.root.Parent = group
	tween(group, t, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(t + 0.05, function()
		self:Destroy()
	end)
end

function Screen.Destroy(self: any)
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
	self.gui:Destroy()
end

return Screen
