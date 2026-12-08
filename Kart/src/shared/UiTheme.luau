--!nonstrict
-- UiTheme (shared, ui 05.11): ONE source of the game's UI look — palette, gradients, outlines and motion taken
-- from Daniil's shop video reference (docs/references/shop/shop_01..08.png + shop_video.mkv, colours by pipette,
-- see docs/reports/ui_shop.md and docs/reports/ui_palette.md). Every screen (KartShop, KartLobby, KartDeath,
-- CombatHud) reads its colours / gradients / animation knobs from here.
-- Later the whole UI moves to React-Lua and this table becomes its theme: keep it PURE DATA + tiny helpers that
-- know nothing about concrete screens (ApplyGradient, Shine, ShineLoop, Appear, HoverPress).
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local rgb = Color3.fromRGB
local T = {}

-- palette ----------------------------------------------------------------------------------------------------------
T.Color = {
	White = rgb(255, 255, 255),
	Ink = rgb(20, 20, 35), -- text outline / dark edges (SHOP title, tab labels)
	InkDeep = rgb(8, 18, 45), -- dark navy of the screen dim
	Panel = rgb(22, 34, 78), -- dark navy plate (HUD chips, bars) = the dim over a scene, opaque
	PanelHi = rgb(44, 58, 118),
	TextMuted = rgb(205, 205, 222), -- inactive tab text
	Edge = rgb(255, 255, 255), -- light rim of pills / cards (with EdgeT)
	Gold = rgb(255, 205, 70), -- VIP header
	Red = rgb(235, 70, 60),
	RibbonRed = rgb(204, 38, 53), -- POPULAR / BEST VALUE ribbon
	RibbonEdge = rgb(120, 20, 30),
	RibbonText = rgb(255, 232, 150),
}
T.Alpha = {
	Dim = 0.3, -- screen darkening
	Edge = 0.35, -- light rim on pills / chips
	DotsDim = 0.86, -- dots over the dim
	DotsCard = 0.8, -- dots on cards / pills
}

T.Assets = {
	Dots = "rbxassetid://82527333109471", -- Daniil's dot/stud tile
	Bucks = "rbxassetid://139435282900609", -- BUCKS icon: one bill (Daniil's AnimeTycoon moneyIcon, ui-hud2 07.11)
	BucksStack = "rbxassetid://138510376717252", -- BUCKS: stack of bills (AnimeTycoon moneyX2)
	Gift = "rbxassetid://75637736664555", -- HUD gift (was the Rewards stand-in)
	Inventory = "rbxassetid://126129522706340",
	Settings = "rbxassetid://115912306287445",
	Rewards = "rbxassetid://86513022775059", -- calendar
	Level = "rbxassetid://93974426901715",
	Flame = "rbxassetid://139422193244350", -- daily-reward streak
}

-- section colours of the video: pill (horizontal, left → right), card (vertical, top → bottom), header text
T.Section = {
	Blue = { -- «Bundles»: blue → purple
		Pill = { rgb(136, 189, 248), rgb(129, 129, 227), rgb(100, 70, 172) },
		Card = { rgb(130, 194, 255), rgb(140, 137, 241), rgb(145, 85, 243) },
		Header = rgb(125, 199, 253),
	},
	Orange = { -- «Gamepasses»: yellow → orange
		Pill = { rgb(245, 215, 110), rgb(232, 150, 78), rgb(168, 82, 60) },
		Card = { rgb(254, 196, 89), rgb(254, 149, 74), rgb(250, 103, 62) },
		Header = rgb(255, 186, 84),
	},
	Turquoise = { -- «Codes» pill / «Battlepass» header
		Pill = { rgb(124, 238, 181), rgb(66, 185, 149), rgb(40, 116, 106) },
		Card = { rgb(109, 203, 218), rgb(75, 167, 210), rgb(35, 116, 177) },
		Header = rgb(130, 241, 200),
	},
	Pink = { -- «Potions» pill (frame of the pill moving — colours estimated)
		Pill = { rgb(240, 170, 205), rgb(205, 130, 190), rgb(150, 100, 170) },
		Card = { rgb(252, 160, 205), rgb(240, 110, 175), rgb(215, 70, 150) },
		Header = rgb(250, 170, 215),
	},
	Green = { -- «Cash»
		Pill = { rgb(166, 242, 77), rgb(110, 204, 75), rgb(59, 150, 60) },
		Card = { rgb(166, 242, 77), rgb(123, 209, 66), rgb(59, 168, 44) }, -- = KartShop Bucks cards
		Header = rgb(165, 240, 75),
		Outline = rgb(25, 60, 20),
	},
}

-- buttons
T.Button = {
	Buy = { Fill = { rgb(145, 232, 88), rgb(110, 204, 75), rgb(70, 176, 72) }, Edge = rgb(35, 85, 35), Light = rgb(175, 245, 130), TextStroke = rgb(30, 80, 30) },
	Close = { Fill = { rgb(248, 108, 110), rgb(210, 56, 64) }, Edge = rgb(90, 20, 30), Light = rgb(255, 160, 160), TextStroke = rgb(90, 20, 30) },
	Gift = { Fill = { rgb(100, 199, 246), rgb(38, 146, 206) }, Edge = rgb(10, 30, 60) },
}

-- text: white with a dark outline; section titles in the section colour
T.Text = {
	Color = rgb(255, 255, 255),
	Stroke = rgb(20, 20, 35),
	Muted = rgb(205, 205, 222),
}

-- light overlay on top of a fill (pill / stud tile look): white → grey, multiplied
T.Overlay = { rgb(255, 255, 255), rgb(150, 150, 150) }

-- motion (the shop's open / card / button feel; attributes on a ScreenGui with the same name override live)
T.Motion = {
	OpenTime = 0.34, -- window pops in: scale OpenScaleFrom → 1, Back
	OpenScaleFrom = 0.92,
	FadeTime = 0.22, -- dim / content fade-in
	CloseTime = 0.14, -- fade + scale to CloseScaleTo, Quad In
	CloseScaleTo = 0.95,
	CardInTime = 0.45,
	CardStagger = 0.05,
	HoverScale = 1.05,
	CardHoverScale = 1.03, -- shop card hover (ui-fix 06.11: 1.04 was clipped by the scroll)
	PressScale = 0.93,
	HoverTime = 0.1,
	PressTime = 0.08,
	ReleaseTime = 0.2, -- release bounces back (Back)
	TabTime = 0.2,
}
T.ShineCfg = {
	Time = 0.75, -- one sweep, s
	PauseMin = 2,
	PauseMax = 4,
	Stagger = 0.4, -- start offset between shines
	Rotation = 20,
	Peak = 0.55, -- band transparency at its centre
	HalfCard = 0.06, -- band half width on cards
	HalfButton = 0.12, -- on buttons / pills
}
T.DotsCfg = { Speed = 10, CardSpeed = 6, Angle = 45 }

-- helpers ------------------------------------------------------------------------------------------------------------
function T.Seq(colors: { Color3 }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local k = {}
	for i, c in colors do
		table.insert(k, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	return ColorSequence.new(k)
end

-- set (or create) the UIGradient «UIGradient» of `o`: colours evenly spaced, rotation 90 = top → bottom
function T.ApplyGradient(o: Instance, colors: { Color3 }, rotation: number?): UIGradient
	local g = o:FindFirstChild("UIGradient")
	if not (g and g:IsA("UIGradient")) then
		g = Instance.new("UIGradient")
		g.Name = "UIGradient"
		g.Parent = o
	end
	g.Color = T.Seq(colors)
	g.Rotation = rotation or 90
	return g
end

local function band(half: number, peak: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5 - half, 1), NumberSequenceKeypoint.new(0.5, peak),
		NumberSequenceKeypoint.new(0.5 + half, 1), NumberSequenceKeypoint.new(1, 1),
	})
end
T.Band = band

-- «Shine» overlay inside `parent` (white frame, same corner, narrow band in its UIGradient). Idempotent.
function T.Shine(parent: GuiObject, z: number?, half: number?): Frame
	local s = parent:FindFirstChild("Shine")
	if not s then
		s = Instance.new("Frame")
		s.Name = "Shine"
		s.BorderSizePixel = 0
		s.BackgroundColor3 = T.Color.White
		s.BackgroundTransparency = 0
		s.Size = UDim2.fromScale(1, 1)
		s.Interactable = false
		local pc = parent:FindFirstChildOfClass("UICorner")
		if pc then
			local c = Instance.new("UICorner")
			c.CornerRadius = pc.CornerRadius
			c.Parent = s
		end
		local g = Instance.new("UIGradient")
		g.Rotation = T.ShineCfg.Rotation
		g.Transparency = band(half or T.ShineCfg.HalfButton, T.ShineCfg.Peak)
		g.Offset = Vector2.new(-1, 0)
		g.Parent = s
		s.Parent = parent
	end
	s.ZIndex = z or s.ZIndex
	return s
end

-- runs the sweeps of a list of UIGradients (Offset -1 → 1, random pause). knob(name, default) reads live overrides.
-- Returns stop(). active() == false pauses (e.g. the screen is hidden).
function T.ShineLoop(grads: { UIGradient }, knob: ((string, number) -> number)?, active: (() -> boolean)?): () -> ()
	local k = knob or function(_, d)
		return d
	end
	local now0 = os.clock()
	local st = {}
	for i, g in grads do
		g.Offset = Vector2.new(-1, 0)
		st[i] = now0 + 0.6 + (i - 1) * k("ShineStagger", T.ShineCfg.Stagger) + math.random() * 0.4
	end
	local function ease(x)
		return x < 0.5 and 2 * x * x or 1 - (-2 * x + 2) ^ 2 / 2
	end
	local conn = RunService.Heartbeat:Connect(function()
		if active and not active() then
			return
		end
		local now = os.clock()
		local dur = k("ShineTime", T.ShineCfg.Time)
		for i, g in grads do
			if now >= st[i] then
				local x = (now - st[i]) / dur
				if x >= 1 then
					g.Offset = Vector2.new(-1, 0)
					local lo = k("ShinePauseMin", T.ShineCfg.PauseMin)
					st[i] = now + lo + math.random() * math.max(0, k("ShinePauseMax", T.ShineCfg.PauseMax) - lo)
				else
					g.Offset = Vector2.new(-1 + 2 * ease(x), 0)
				end
			end
		end
	end)
	return function()
		conn:Disconnect()
	end
end

local function tw(o: Instance, t: number, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
T.Tween = tw

local function scaleOf(o: GuiObject, name: string): UIScale
	local s = o:FindFirstChild(name)
	if not (s and s:IsA("UIScale")) then
		s = Instance.new("UIScale")
		s.Name = name
		s.Parent = o
	end
	return s
end

-- appear like the shop opens: fade in + scale OpenScaleFrom → 1 (Back). CanvasGroup fades as one piece; any other
-- frame fades its descendants back to their own (template) transparency. UIScale «Appear» (scales around AnchorPoint).
local baseT = setmetatable({}, { __mode = "k" })
local FADE_PROPS = {
	GuiObject = { "BackgroundTransparency" },
	TextLabel = { "TextTransparency" }, TextButton = { "TextTransparency" }, TextBox = { "TextTransparency" },
	ImageLabel = { "ImageTransparency" }, ImageButton = { "ImageTransparency" },
	UIStroke = { "Transparency" },
}
local function fadeList(o: Instance)
	local out = {}
	local function add(x: Instance)
		local b = baseT[x]
		if not b then
			b = {}
			for cls, props in FADE_PROPS do
				if x:IsA(cls) then
					for _, p in props do
						b[p] = (x :: any)[p]
					end
				end
			end
			baseT[x] = b
		end
		if next(b) then
			table.insert(out, { x, b })
		end
	end
	add(o)
	for _, d in o:GetDescendants() do
		if not d:IsA("UIGradient") and d.Name ~= "Shine" and not (d.Parent and d.Parent.Name == "Shine") then
			add(d)
		end
	end
	return out
end
function T.Appear(o: GuiObject, opts: { time: number?, from: number?, fade: number? }?)
	opts = opts or {}
	local s = scaleOf(o, "Appear")
	s.Scale = opts.from or T.Motion.OpenScaleFrom
	tw(s, opts.time or T.Motion.OpenTime, { Scale = 1 }, Enum.EasingStyle.Back)
	local ft = opts.fade or T.Motion.FadeTime
	if o:IsA("CanvasGroup") then
		o.GroupTransparency = 1
		tw(o, ft, { GroupTransparency = 0 })
		return
	end
	for _, e in fadeList(o) do
		local x, b = e[1], e[2]
		local goal = {}
		for p, v in b do
			(x :: any)[p] = 1
			goal[p] = v
		end
		tw(x, ft, goal)
	end
end
-- the shop's close: fade out + scale to CloseScaleTo (Quad In); done() after
function T.Disappear(o: GuiObject, done: (() -> ())?)
	local ct = T.Motion.CloseTime
	local s = scaleOf(o, "Appear")
	tw(s, ct, { Scale = T.Motion.CloseScaleTo }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	if o:IsA("CanvasGroup") then
		tw(o, ct, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	else
		for _, e in fadeList(o) do
			local goal = {}
			for p in e[2] do
				goal[p] = 1
			end
			tw(e[1], ct, goal, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end
	task.delay(ct + 0.01, function()
		s.Scale = 1
		if not o:IsA("CanvasGroup") then
			for _, e in fadeList(o) do
				for p, v in e[2] do
					(e[1] :: any)[p] = v
				end
			end
		else
			o.GroupTransparency = 0
		end
		if done then
			done()
		end
	end)
end

-- shop button feel: hover grows (PC), press squeezes, release bounces back. `target` = what scales (default the
-- button; give it AnchorPoint 0.5 to scale from the centre), `scale` = existing UIScale to drive (else «Hover»).
function T.HoverPress(button: GuiButton, target: GuiObject?, scale: UIScale?, knob: ((string, number) -> number)?)
	local k = knob or function(_, d)
		return d
	end
	local s = scale or scaleOf(target or button, "Hover")
	local hov = false
	local function rest()
		return hov and k("HoverScale", T.Motion.HoverScale) or 1
	end
	local function isPress(i: InputObject)
		return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
	end
	button.MouseEnter:Connect(function()
		hov = true
		tw(s, T.Motion.HoverTime, { Scale = rest() })
	end)
	button.MouseLeave:Connect(function()
		hov = false
		tw(s, T.Motion.HoverTime + 0.02, { Scale = 1 })
	end)
	button.InputBegan:Connect(function(i)
		if isPress(i) then
			tw(s, T.Motion.PressTime, { Scale = k("PressScale", T.Motion.PressScale) })
		end
	end)
	button.InputEnded:Connect(function(i)
		if isPress(i) then
			if i.UserInputType == Enum.UserInputType.Touch then
				hov = false
			end
			tw(s, T.Motion.ReleaseTime, { Scale = rest() }, Enum.EasingStyle.Back)
		end
	end)
	return s
end


-- dots outside the shop window (lobby tiles, death buttons): same on-screen size as in the shop (ui-fix 06.11, Daniil:
-- dots bigger everywhere). Every ImageLabel with Daniil's dot texture and ScaleType Tile under `root` gets
-- TileSize = DotsRef × min(screenW / 1295, screenH / 826) — the shop window scale. skip(o) → true leaves one alone.
-- Re-applied when the viewport changes. Returns a disconnect function.
T.DotsRef = 260 -- reference px, = KartShop Dim / card dots
function T.FitDots(root: Instance, skip: ((Instance) -> boolean)?): () -> ()
	local function apply()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1295, 826)
		local t = math.max(8, T.DotsRef * math.min(vp.X / 1295, vp.Y / 826))
		for _, o in root:GetDescendants() do
			if o:IsA("ImageLabel") and o.Image == T.Assets.Dots and o.ScaleType == Enum.ScaleType.Tile and not (skip and skip(o)) then
				o.TileSize = UDim2.fromOffset(t, t)
			end
		end
	end
	apply()
	local conns = {}
	local function hook()
		local cam = workspace.CurrentCamera
		if cam then
			table.insert(conns, cam:GetPropertyChangedSignal("ViewportSize"):Connect(apply))
		end
	end
	hook()
	table.insert(conns, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		hook()
		apply()
	end))
	return function()
		for _, c in conns do
			c:Disconnect()
		end
	end
end

-- windows (ui-react 07.11, Daniil: «окна в одном стиле, но различаются — цвет + раскладка, иначе игрок не поймёт, где он»).
-- Every React window (src/client/ui) takes its accent from here: Title = header text colour, Pill = active tab pill
-- (left → right), Panel = window panels / deck row (top → bottom), Edge = dark rim of those panels, Glow = bright
-- highlight (equipped / selected ring), Size = design canvas (px, scaled to the screen as a whole), Layout = how it is laid out.
T.Windows = {
	RobuxShop = { -- KartShop (still the old template; moves to React later): blue → purple, vertical tabs on the left
		Title = rgb(125, 199, 253),
		Pill = T.Section.Blue.Pill,
		Panel = T.Section.Blue.Card,
		Edge = rgb(30, 40, 90),
		Glow = rgb(170, 215, 255),
		Size = Vector2.new(1295, 826),
		Layout = "vertical tabs left, card grid right",
	},
	BucksShop = { -- bucks shop: green → gold, wide offer row on top + grid
		Title = rgb(255, 222, 92),
		Pill = { rgb(255, 226, 110), rgb(176, 220, 80), rgb(70, 160, 60) },
		Panel = { rgb(250, 222, 96), rgb(168, 214, 72), rgb(62, 162, 56) },
		Edge = rgb(40, 80, 25),
		Glow = rgb(255, 238, 140),
		Size = Vector2.new(1295, 826),
		Layout = "tabs on top + bucks balance, deal of the day on top, case of the tab below (5 rewards, x1/x3/x10)",
	},
	Inventory = { -- turquoise, tab pills on top, big preview panel on the left, one page per tab
		Title = rgb(130, 241, 200),
		Pill = T.Section.Turquoise.Pill,
		Panel = T.Section.Turquoise.Card,
		Edge = rgb(14, 64, 78),
		Glow = rgb(120, 255, 225),
		Size = Vector2.new(1295, 826),
		Layout = "tab pills on top, preview left, page grid right",
	},
	Settings = { -- neutral dark blue, compact list in the centre
		Title = rgb(196, 214, 255),
		Pill = { rgb(110, 128, 190), rgb(70, 86, 150), rgb(44, 56, 110) },
		Panel = { rgb(58, 72, 132), rgb(40, 52, 104), rgb(28, 38, 82) },
		Edge = rgb(12, 18, 45),
		Glow = rgb(170, 190, 255),
		Size = Vector2.new(760, 560),
		Layout = "compact centred list of rows",
	},
	Rewards = { -- pink → orange, 12 playtime slots in a 3×4 grid
		Title = rgb(255, 176, 150),
		Pill = { rgb(255, 170, 200), rgb(250, 130, 130), rgb(240, 120, 60) },
		Panel = { rgb(255, 160, 205), rgb(255, 130, 120), rgb(250, 120, 55) },
		Edge = rgb(100, 30, 40),
		Glow = rgb(255, 210, 170),
		Size = Vector2.new(1100, 860),
		Layout = "4x3 vertical playtime cards (shop card shape), countdown, claim the first unlocked slot, Skip All",
	},
	DailyRewards = { -- same pink → orange calendar, no lobby button (auto-opens on join)
		Title = rgb(255, 176, 150),
		Pill = { rgb(255, 170, 200), rgb(250, 130, 130), rgb(240, 120, 60) },
		Panel = { rgb(255, 160, 205), rgb(255, 130, 120), rgb(250, 120, 55) },
		Edge = rgb(100, 30, 40),
		Glow = rgb(255, 210, 170),
		Size = Vector2.new(1100, 700),
		Layout = "7-day calendar (3x2 grid + tall day 7), streak + big CLAIM",
	},
}

return T
