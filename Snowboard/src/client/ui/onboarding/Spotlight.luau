--!strict
-- Spotlight (onboarding v3, 17.11, Daniil: «онбординг интерфейса для нового игрока»): the newcomer «spotlight» over
-- the REAL button — the whole screen dims except a rounded window around the button, a soft ice ring pulses on it, a
-- arrow (Daniil's PNG) bobs toward it, one short line names the action («TAP PLAY»). Clicks / taps outside the window are
-- swallowed (4 invisible blocker buttons around it); inside it they reach the real button underneath (all visuals are
-- Interactable = false). A small SKIP pill sits top-right under the Roblox top bar.
-- Pure view: no game logic. The window follows the target's AbsolutePosition / AbsoluteSize every frame (layout change,
-- window open motion, phone / PC, rotation) and eases between targets (step → step the light «travels»).
-- Look = HUD v3 / ride tutorial (Theme.Ride): ink dim, white FredokaOne words with ink outline, ice-blue accent.
-- API: local s = Spotlight.new(playerGui, { onSkip = fn, onMiss = fn? })
--      s:SetTarget(getter: () -> GuiObject?, text: string?)   -- getter is polled every frame; nil = nothing to show
--      s:Destroy()
-- The dim itself is ONE frame the size of the window with a huge UIStroke around it (rounded inner corners — Roblox has
-- no masks); its thickness follows the screen size.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local ui = script.Parent.Parent
local Theme = require(ui.Theme) :: any
local Style = require(ui.util.Style) :: any
local _ = ReplicatedStorage

local P = Theme.Ride
local rgb = Color3.fromRGB

local Spotlight = {}
Spotlight.__index = Spotlight

Spotlight.CONFIG = {
	DisplayOrder = 25, -- above windows (SnowUI 21) and results (22), under toasts (30)
	Dim = rgb(6, 12, 30),
	DimT = 0.25, -- dim transparency at full (0.25 = 75 % dark; 0.32 read too light on the snow in the 17.11 frame)
	FadeIn = 0.35, -- s
	Pad = 10, -- design px around the target (× k)
	Corner = 22, -- design px, max (× k); never more than half the window height
	Follow = 14, -- 1/s the window eases to the target
	RingT = 0.05, -- ring transparency (min) …
	RingPulse = 0.35, -- … + this × pulse (1 Hz)
	RingHz = 1.0,
	RippleEvery = 1.4, -- s: an expanding ring leaves the window
	RippleGrow = 30, -- design px
	ArrowBob = 9, -- design px
	ArrowHz = 1.4,
	ArrowImage = "rbxassetid://89551446442241", -- assets/icons/ui/icon_arrow_up_white.png (Daniil, group J-inx Games)
	ArrowSize = 72, -- design px (square; the PNG has transparent margins)
	TextSize = 40, -- design px at k = 1 (k = screen height / 900, clamped 0.6 .. 1.25)
	Gap = 14, -- design px between window, arrow and the words
	SkipText = "SKIP",
	Edge = 16, -- screen px kept from the screen edge
}
local C = Spotlight.CONFIG

type Self = {
	gui: ScreenGui,
	root: Frame,
	hole: Frame,
	dim: UIStroke,
	holeCorner: UICorner,
	ring: Frame,
	ringStroke: UIStroke,
	ringCorner: UICorner,
	ripple: Frame,
	rippleStroke: UIStroke,
	rippleCorner: UICorner,
	arrow: ImageLabel,
	label: TextLabel,
	labelScale: UIScale,
	blockers: { TextButton },
	skip: TextButton,
	skipText: TextLabel,
	getter: (() -> GuiObject?)?,
	text: string?,
	rect: { x: number, y: number, w: number, h: number }?,
	alpha: number,
	t: number,
	conns: { RBXScriptConnection },
	onMiss: (() -> ())?,
}

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function corner(parent: Instance): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, 12) }, parent)
end

function Spotlight.new(pg: Instance, opts: { onSkip: (() -> ())?, onMiss: (() -> ())? }?)
	local o = opts or {}
	local old = pg:FindFirstChild("SnowOnboarding")
	if old then
		old:Destroy()
	end
	local gui: ScreenGui = new("ScreenGui", {
		Name = "SnowOnboarding",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = C.DisplayOrder,
		Enabled = false,
	})
	local root: Frame = new("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)

	-- the dim: a window-sized frame with a screen-sized stroke around it (rounded inner corners)
	local hole: Frame = new("Frame", { Name = "Hole", BackgroundTransparency = 1, Interactable = false, ZIndex = 1 }, root)
	local holeCorner = corner(hole)
	local dim: UIStroke = new("UIStroke", {
		Name = "Dim",
		Color = C.Dim,
		Transparency = 1,
		Thickness = 2000,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, hole)

	-- soft glow + crisp pulsing ring on the window edge, an expanding ripple
	local ring: Frame = new("Frame", { Name = "Ring", BackgroundTransparency = 1, Interactable = false, ZIndex = 3 }, root)
	local ringCorner = corner(ring)
	local ringStroke: UIStroke = new("UIStroke", { Color = P.Accent, Thickness = 4, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	local glow: Frame = new("Frame", { Name = "Glow", BackgroundTransparency = 1, Size = UDim2.new(1, 12, 1, 12), Position = UDim2.fromOffset(-6, -6), Interactable = false, ZIndex = 2 }, ring)
	new("UICorner", { CornerRadius = UDim.new(0, 18) }, glow)
	new("UIStroke", { Name = "S", Color = P.Accent, Thickness = 8, Transparency = 0.78, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, glow)
	local ripple: Frame = new("Frame", { Name = "Ripple", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Interactable = false, ZIndex = 2 }, root)
	local rippleCorner = corner(ripple)
	local rippleStroke: UIStroke = new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ripple)

	-- arrow: Daniil's PNG (white, points UP; rotated 180 when it sits above the window = points down at the button)
	local arrow: ImageLabel = new("ImageLabel", {
		Name = "Arrow",
		BackgroundTransparency = 1,
		Image = C.ArrowImage,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Interactable = false,
		ZIndex = 4,
	}, root)

	local label: TextLabel = new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		FontFace = Style.Font,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = C.TextSize,
		Text = "",
		AutomaticSize = Enum.AutomaticSize.XY,
		Interactable = false,
		ZIndex = 5,
	}, root)
	new("UIStroke", { Color = P.Ink, Thickness = 3.5, LineJoinMode = Enum.LineJoinMode.Round }, label)
	local labelScale: UIScale = new("UIScale", { Scale = 1 }, label)

	-- input blockers around the window (they swallow the click; a miss nudges the ring)
	local blockers: { TextButton } = {}
	local self: Self
	for i = 1, 4 do
		local bt: TextButton = new("TextButton", {
			Name = "Block" .. i,
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Selectable = false,
			ZIndex = 1,
		}, root)
		bt.Activated:Connect(function()
			if self then
				self.t = math.floor(self.t / C.RippleEvery + 1) * C.RippleEvery -- restart the ripple now (look here!)
				if self.onMiss then
					self.onMiss()
				end
			end
		end)
		blockers[i] = bt
	end

	local skip: TextButton = new("TextButton", {
		Name = "Skip",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = P.Panel,
		BackgroundTransparency = 0.25,
		AnchorPoint = Vector2.new(1, 0),
		ZIndex = 6,
	}, root)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, skip)
	new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.55, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, skip)
	local skipText: TextLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		FontFace = Style.Font,
		Text = C.SkipText,
		TextColor3 = P.Muted,
		TextScaled = true,
		ZIndex = 7,
	}, skip)
	new("UIPadding", { PaddingTop = UDim.new(0.22, 0), PaddingBottom = UDim.new(0.22, 0) }, skipText)
	new("UIStroke", { Color = P.Ink, Thickness = 2 }, skipText)
	local skipScale: UIScale = new("UIScale", { Scale = 1 }, skip)
	skip.MouseEnter:Connect(function()
		skipScale.Scale = 1.06
		skipText.TextColor3 = Color3.new(1, 1, 1)
	end)
	skip.MouseLeave:Connect(function()
		skipScale.Scale = 1
		skipText.TextColor3 = P.Muted
	end)
	skip.Activated:Connect(function()
		if o.onSkip then
			o.onSkip()
		end
	end)

	gui.Parent = pg
	self = setmetatable({
		gui = gui,
		root = root,
		hole = hole,
		dim = dim,
		holeCorner = holeCorner,
		ring = ring,
		ringStroke = ringStroke,
		ringCorner = ringCorner,
		ripple = ripple,
		rippleStroke = rippleStroke,
		rippleCorner = rippleCorner,
		arrow = arrow,
		label = label,
		labelScale = labelScale,
		blockers = blockers,
		skip = skip,
		skipText = skipText,
		getter = nil,
		text = nil,
		rect = nil,
		alpha = 0,
		t = 0,
		conns = {},
		onMiss = o.onMiss,
	}, Spotlight) :: any
	table.insert(self.conns, RunService.RenderStepped:Connect(function(dt: number)
		Spotlight._step(self, dt)
	end))
	return self
end

function Spotlight.SetTarget(self: Self, getter: (() -> GuiObject?)?, text: string?)
	self.getter = getter
	if text ~= self.text then
		self.text = text
		self.label.Text = text or ""
		if text then -- the words pop in (Back 0.28 s)
			self.labelScale.Scale = 0.86
			TweenService:Create(self.labelScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
end

local function target(self: Self): GuiObject?
	local g = self.getter
	if not g then
		return nil
	end
	local ok, t = pcall(g)
	if not ok or not t or not t.Parent then
		return nil
	end
	local inst = t :: GuiObject
	if inst.AbsoluteSize.X < 4 or inst.AbsoluteSize.Y < 4 then
		return nil
	end
	-- a hidden ScreenGui / invisible ancestor = not on screen
	local a: Instance? = inst
	while a and a:IsA("GuiObject") do
		if not (a :: GuiObject).Visible then
			return nil
		end
		a = a.Parent
	end
	if a and a:IsA("ScreenGui") and not (a :: ScreenGui).Enabled then
		return nil
	end
	return inst
end

function Spotlight._step(self: Self, dt: number)
	self.t += dt
	local cam = workspace.CurrentCamera
	local vp = self.root.AbsoluteSize
	if vp.X < 10 and cam then
		vp = cam.ViewportSize
	end
	local k = math.clamp(vp.Y / 900, 0.6, 1.25)
	local tg = target(self)
	local want = if tg then 1 else 0
	self.alpha += (want - self.alpha) * math.min(1, dt / C.FadeIn * 3)
	if math.abs(want - self.alpha) < 0.01 then
		self.alpha = want
	end
	local on = self.alpha > 0.001
	self.gui.Enabled = on or tg ~= nil
	-- blockers only while a target is shown (never trap the player on an empty dim)
	for _, bt in self.blockers do
		bt.Visible = tg ~= nil
	end
	-- SKIP (top right, under the Roblox top bar)
	local top = GuiService.TopbarInset.Max.Y
	local sw, sh = math.floor(104 * k + 0.5), math.floor(44 * k + 0.5)
	self.skip.Size = UDim2.fromOffset(math.max(sw, 72), math.max(sh, 34))
	self.skip.Position = UDim2.fromOffset(vp.X - C.Edge, math.max(top, 0) + 8)
	self.skip.Visible = tg ~= nil
	if not tg then
		self.dim.Transparency = 1 - (1 - C.DimT) * self.alpha
		self.ringStroke.Transparency = 1
		self.rippleStroke.Transparency = 1
		self.label.TextTransparency = 1 - self.alpha
		self.arrow.Visible = false
		return
	end
	local inst = tg :: GuiObject
	local origin = self.root.AbsolutePosition
	local pad = C.Pad * k
	local p = inst.AbsolutePosition - origin
	local s = inst.AbsoluteSize
	local wx, wy, ww, wh = p.X - pad, p.Y - pad, s.X + pad * 2, s.Y + pad * 2
	local r = self.rect
	if not r then
		-- first frame: the light closes in from a wider window (iris)
		local grow = math.max(vp.X, vp.Y) * 0.25
		r = { x = wx - grow, y = wy - grow, w = ww + grow * 2, h = wh + grow * 2 }
	end
	local a = 1 - math.exp(-C.Follow * dt)
	local rr = r :: { x: number, y: number, w: number, h: number }
	rr.x += (wx - rr.x) * a
	rr.y += (wy - rr.y) * a
	rr.w += (ww - rr.w) * a
	rr.h += (wh - rr.h) * a
	self.rect = rr
	local x, y, w, h = rr.x, rr.y, rr.w, rr.h

	local cr = math.min(C.Corner * k, h / 2)
	self.hole.Position = UDim2.fromOffset(x, y)
	self.hole.Size = UDim2.fromOffset(w, h)
	self.holeCorner.CornerRadius = UDim.new(0, cr)
	self.dim.Thickness = math.max(vp.X, vp.Y) * 2
	self.dim.Transparency = 1 - (1 - C.DimT) * self.alpha

	-- ring + pulse
	self.ring.Position = UDim2.fromOffset(x, y)
	self.ring.Size = UDim2.fromOffset(w, h)
	self.ringCorner.CornerRadius = UDim.new(0, cr)
	local pulse = 0.5 + 0.5 * math.sin(self.t * math.pi * 2 * C.RingHz)
	self.ringStroke.Thickness = math.max(2, 4 * k)
	self.ringStroke.Transparency = 1 - (1 - (C.RingT + C.RingPulse * pulse)) * self.alpha
	local rp = (self.t % C.RippleEvery) / C.RippleEvery
	local grow = C.RippleGrow * k * rp
	self.ripple.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
	self.ripple.Size = UDim2.fromOffset(w + grow * 2, h + grow * 2)
	self.rippleCorner.CornerRadius = UDim.new(0, cr + grow)
	self.rippleStroke.Transparency = 1 - (1 - (0.25 + 0.75 * rp)) * self.alpha

	-- blockers: top / bottom full width, left / right beside the window (overreach off-screen)
	local big = 400
	local b = self.blockers
	b[1].Position, b[1].Size = UDim2.fromOffset(-big, -big), UDim2.fromOffset(vp.X + big * 2, y + big)
	b[2].Position, b[2].Size = UDim2.fromOffset(-big, y + h), UDim2.fromOffset(vp.X + big * 2, math.max(0, vp.Y - (y + h)) + big)
	b[3].Position, b[3].Size = UDim2.fromOffset(-big, y), UDim2.fromOffset(x + big, h)
	b[4].Position, b[4].Size = UDim2.fromOffset(x + w, y), UDim2.fromOffset(math.max(0, vp.X - (x + w)) + big, h)

	-- words + arrow: above the window, or under it when there is no room above
	local ts = math.floor(C.TextSize * k + 0.5)
	self.label.TextSize = ts
	self.label.TextTransparency = 1 - self.alpha
	local aw, ah = C.ArrowSize * k, C.ArrowSize * k
	local gap = C.Gap * k
	local need = ts + ah + gap * 3
	local above = y - need > math.max(GuiService.TopbarInset.Max.Y, 0) + 8
	local bob = math.sin(self.t * math.pi * 2 * C.ArrowHz) * C.ArrowBob * k
	local cx = x + w / 2
	local lw = self.label.AbsoluteSize.X
	local lx = math.clamp(cx, C.Edge + lw / 2, vp.X - C.Edge - lw / 2)
	self.arrow.Visible = true
	self.arrow.Size = UDim2.fromOffset(aw, ah)
	if above then
		self.arrow.Rotation = 180
		self.arrow.Position = UDim2.fromOffset(cx, y - gap - ah / 2 - math.abs(bob))
		self.label.Position = UDim2.fromOffset(lx, y - gap * 2 - ah - ts / 2)
	else
		self.arrow.Rotation = 0
		self.arrow.Position = UDim2.fromOffset(cx, y + h + gap + ah / 2 + math.abs(bob))
		self.label.Position = UDim2.fromOffset(lx, y + h + gap * 2 + ah + ts / 2)
	end
	self.arrow.ImageTransparency = 1 - self.alpha
end

function Spotlight.Destroy(self: Self)
	for _, c in self.conns do
		c:Disconnect()
	end
	table.clear(self.conns)
	self.gui:Destroy()
end

return Spotlight
