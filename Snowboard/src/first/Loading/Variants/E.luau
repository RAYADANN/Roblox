--!strict
-- Variant E «MINIMAL PREMIUM» (loading v4, 17.11): RIVALS 2026 — dark calm background, ONE big extruded logo in the
-- centre, almost nothing else. Our touch: a thin glowing slope line draws across the bottom and a tiny rider carves
-- along it (jumps off the crest), one quiet tip. Thin bar under the logo. ~120 objects, no images, no 3D.
local Kit = require(script.Parent.Parent.Kit)
local new, rgb, WHITE = Kit.new, Kit.rgb, Kit.WHITE

local BG_TOP, BG_BOT = rgb(10, 12, 26), rgb(22, 30, 64)
local ACCENT = rgb(110, 220, 255)
local HEAVY = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)
local BOLD = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
local V = {}

V.theme = {
	font = BOLD,
	ink = rgb(6, 8, 18),
	status = rgb(150, 165, 200),
	percent = WHITE,
	tip = rgb(150, 165, 200),
	barBg = rgb(255, 255, 255),
	barBgT = 0.88,
	barStroke = WHITE,
	barStrokeT = 0,
	barH = 6,
	barPad = 0,
	barCorner = 3,
	fill = { ACCENT, ACCENT },
	slider = { WHITE },
	pos = UDim2.fromScale(0.5, 0.595),
	width = 520,
	statusSize = 21,
	percentSize = 21,
	tipSize = 23,
}

local SEG = 56 -- slope line segments
local LINE_Y = 0.83 -- base of the slope (screen fraction)
local RIDE_TIME = 7 -- s for the rider to cross the screen

-- slope profile across the screen: gentle downhill with two rolls and one kicker (u = 0..1 → design px offset)
local function profile(u: number, H: number): number
	local y = -H * 0.07 + u * H * 0.10 -- downhill left → right
	y += math.sin(u * math.pi * 3.2) * H * 0.022
	local kick = math.exp(-((u - 0.58) / 0.045) ^ 2) -- kicker bump
	return y - kick * H * 0.045
end

function V.layout(self: any, block: Frame)
	-- status left, % right above a hairline bar; tip moves to the very bottom of the screen
	self.status.Position = UDim2.fromOffset(0, 8)
	self.percent.Position = UDim2.new(1, 0, 0, 8)
	self.track.Position = UDim2.fromOffset(0, 40)
	for _, l in { self.status, self.percent, self.tipText } do
		(l:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1
	end
	local tip = self.tipText :: TextLabel
	tip.Parent = self.content
	tip.AnchorPoint = Vector2.new(0.5, 1)
	tip.Position = UDim2.new(0.5, 0, 1, -22)
	tip.Size = UDim2.fromOffset(900, 0)
	tip.ZIndex = 61
	-- soft glow under the bar fill
	new("UIStroke", { Color = ACCENT, Thickness = 2, Transparency = 0.55, Parent = self.fill })
end

function V.build(self: any, root: Frame, content: Frame)
	local bg = new("Frame", { Name = "Bg", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = root })
	self.bgGrad = new("UIGradient", { Rotation = 90, Color = Kit.colorSeq({ { 0, BG_TOP }, { 0.65, rgb(16, 20, 44) }, { 1, BG_BOT } }), Parent = bg })
	-- slow «light leak» behind the logo (two huge soft discs drifting)
	self.leaks = {}
	-- soft falloff = 6 concentric, almost clear discs (no hard rim)
	for i, c in { { rgb(70, 110, 255), 900 }, { rgb(120, 230, 255), 600 } } do
		local holder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(c[2], c[2]), ZIndex = 2, Parent = content })
		for j = 1, 6 do
			Kit.circle(holder, 1 - (j - 1) * 0.15, c[1], { Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 0.965, ZIndex = 2 }, true)
		end
		self.leaks[i] = holder
	end
	-- vignette (top / bottom darkening)
	for _, v in { { 0, 0 }, { 1, 180 } } do
		local f = new("Frame", {
			BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, v[1]), Position = UDim2.fromScale(0, v[1]),
			Size = UDim2.fromScale(1, 0.32), ZIndex = 3, Parent = root,
		})
		new("UIGradient", { Rotation = 90 + v[2], Transparency = Kit.numSeq({ { 0, 0.35 }, { 1, 1 } }), Parent = f })
	end
	-- drifting specks (snow dust)
	self.specks = {}
	local rng = Random.new(5)
	for i = 1, 22 do
		local s = rng:NextInteger(2, 4)
		local f = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s, s), ZIndex = 4, Parent = root }, { Kit.corner() })
		self.specks[i] = { f = f, x = rng:NextNumber(), y = rng:NextNumber(), v = rng:NextNumber(0.006, 0.02), ph = rng:NextNumber(0, 6.28), a = rng:NextNumber(0.35, 0.8) }
	end

	-- logo: SNOWBOARD heavy extruded, UNIVERSE spaced small caps between two hairlines
	local t1, top1 = Kit.extruded(content, "SNOWBOARD", 112, HEAVY, {
		depth = 9, step = Vector2.new(0, 1.6), side = rgb(70, 86, 130), face = { WHITE, rgb(232, 240, 255), rgb(176, 196, 236) }, stroke = 0.01, ink = BG_TOP, z = 30,
	})
	self.t1 = t1
	for _, l in t1:GetChildren() do
		if l:IsA("TextLabel") then
			(l:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
		end
	end
	-- shine sweep on the top face
	local sh = Kit.label("SNOWBOARD", 112, HEAVY, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 32, TextColor3 = WHITE, Parent = t1 })
	;(sh:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	self.shine = new("UIGradient", { Rotation = 20, Transparency = Kit.numSeq({ { 0, 1 }, { 0.45, 1 }, { 0.5, 0.25 }, { 0.55, 1 }, { 1, 1 } }), Parent = sh })
	local _ = top1
	local t2 = Kit.label("U N I V E R S E", 30, HEAVY, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 30, TextColor3 = ACCENT, Parent = content })
	;(t2:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	self.t2 = t2
	self.rules = {}
	for i = -1, 1, 2 do
		local r = new("Frame", { BackgroundColor3 = ACCENT, BorderSizePixel = 0, AnchorPoint = Vector2.new(if i < 0 then 1 else 0, 0.5), Size = UDim2.fromOffset(0, 2), ZIndex = 30, Parent = content })
		new("UIGradient", { Transparency = Kit.numSeq(if i < 0 then { { 0, 1 }, { 1, 0 } } else { { 0, 0 }, { 1, 1 } }), Parent = r })
		self.rules[i] = r
	end
	self.logoScale = new("UIScale", { Parent = t1 })

	-- slope line: SEG thin segments (rebuilt positions each frame from the profile; drawn left→right at start)
	self.segs = {}
	self.glowSegs = {}
	for i = 1, SEG do
		self.glowSegs[i] = new("Frame", { BackgroundColor3 = ACCENT, BackgroundTransparency = 0.8, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 8, Parent = content })
		self.segs[i] = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 9, Parent = content })
	end
	-- tiny rider (silhouette) + light trail
	local rider = Kit.rider(content, 12, {
		body = rgb(14, 18, 36), rim = ACCENT, rimT = 1.5, scarf = rgb(255, 120, 90), deck = { ACCENT, rgb(120, 140, 255) }, jacket = rgb(30, 40, 80),
	})
	self.rider = rider
	self.riderScale = new("UIScale", { Scale = 0.6, Parent = rider })
	self.trail = {}
	for i = 1, 10 do
		self.trail[i] = Kit.circle(content, 8 - i * 0.5, ACCENT, { BackgroundTransparency = 0.3 + i * 0.065, ZIndex = 10 })
	end
	self.hist = {}
	self.drawStart = if self.preview then -100 else os.clock()
	self.fadeIn = if self.preview then nil else os.clock()
	if self.fadeIn then
		t1.Visible = true
		self.logoScale.Scale = 0.94
	end
end

function V.step(self: any, t: number, dt: number, W: number, H: number)
	-- light leaks drift slowly
	self.leaks[1].Position = UDim2.new(0.5, math.sin(t * 0.21) * 160, 0.42, math.cos(t * 0.17) * 40)
	self.leaks[2].Position = UDim2.new(0.5, math.cos(t * 0.26) * 220, 0.46, math.sin(t * 0.2) * 50)
	for _, s in self.specks do
		s.y -= s.v * dt
		if s.y < -0.02 then
			s.y, s.x = 1.02, math.random()
		end
		s.f.Position = UDim2.fromScale(s.x + math.sin(t * 0.6 + s.ph) * 0.01, s.y)
		s.f.BackgroundTransparency = 1 - s.a * (0.6 + 0.4 * math.sin(t * 1.5 + s.ph))
	end
	-- logo: very slow breathe + shine every 4 s
	local y = H * 0.36
	self.t1.Position = UDim2.fromOffset(W / 2, y)
	if self.fadeIn then
		local u = math.clamp((os.clock() - self.fadeIn) / 0.8, 0, 1)
		self.logoScale.Scale = 0.94 + 0.06 * (1 - (1 - u) ^ 3)
		if u >= 1 then
			self.fadeIn = nil
		end
	else
		self.logoScale.Scale = 1 + math.sin(t * 0.9) * 0.008
	end
	self.shine.Offset = Vector2.new(((t * 0.25) % 1) * 3 - 1.5, 0)
	self.t2.Position = UDim2.fromOffset(W / 2, y + 84)
	local tw = self.t2.AbsoluteSize.X / math.max(self.k, 0.01)
	local rl = 150
	self.rules[-1].Position = UDim2.fromOffset(W / 2 - tw / 2 - 18, y + 84)
	self.rules[1].Position = UDim2.fromOffset(W / 2 + tw / 2 + 18, y + 84)
	self.rules[-1].Size = UDim2.fromOffset(rl, 2)
	self.rules[1].Size = UDim2.fromOffset(rl, 2)

	-- slope line (draws itself over 1.2 s at start)
	local base = H * LINE_Y
	local drawn = math.clamp((os.clock() - self.drawStart) / 1.2, 0, 1)
	if self.preview then
		drawn = 1
	end
	local function pt(u: number): Vector2
		return Vector2.new(u * (W + 40) - 20, base + profile(u, H))
	end
	for i = 1, SEG do
		local u0, u1 = (i - 1) / SEG, i / SEG
		local a, b = pt(u0), pt(u1)
		local mid, d = (a + b) / 2, b - a
		local vis = u1 <= drawn
		local len = d.Magnitude + 0.5
		local rot = math.deg(math.atan2(d.Y, d.X))
		local seg, glow = self.segs[i], self.glowSegs[i]
		seg.Visible, glow.Visible = vis, vis
		seg.Position, glow.Position = UDim2.fromOffset(mid.X, mid.Y), UDim2.fromOffset(mid.X, mid.Y)
		seg.Size, glow.Size = UDim2.fromOffset(len, 2), UDim2.fromOffset(len, 8)
		seg.Rotation, glow.Rotation = rot, rot
		-- fade the line out towards both screen edges
		local edge = math.min(u0, 1 - u1) * 6
		seg.BackgroundTransparency = 1 - 0.9 * math.clamp(edge, 0, 1)
		glow.BackgroundTransparency = 1 - 0.12 * math.clamp(edge, 0, 1)
	end
	-- rider: rides the line, takes off from the kicker (ballistic arc), lands back on the line
	local u = (t / RIDE_TIME) % 1
	local p = pt(u)
	local ahead = pt(math.min(u + 0.01, 1))
	local rot = math.deg(math.atan2(ahead.Y - p.Y, ahead.X - p.X))
	local airU0, airU1 = 0.585, 0.70
	local lift = 0
	if u > airU0 and u < airU1 then
		local a = (u - airU0) / (airU1 - airU0)
		local p0, p1 = pt(airU0), pt(airU1)
		local lin = p0.Y + (p1.Y - p0.Y) * a
		local arc = lin - math.sin(a * math.pi) * H * 0.09
		lift = p.Y - arc
		rot = -12 + a * 30 + (if math.floor(t / RIDE_TIME) % 2 == 0 then a * 360 else 0) -- every 2nd pass: a 360 spin
	end
	local rp = Vector2.new(p.X, p.Y - lift)
	self.rider.Position = UDim2.fromOffset(rp.X, rp.Y)
	self.rider.Rotation = rot
	local vis = drawn >= 1 or self.preview
	self.rider.Visible = vis
	-- trail = last positions
	table.insert(self.hist, 1, rp)
	if #self.hist > 30 then
		table.remove(self.hist)
	end
	for i, c in self.trail do
		local h = self.hist[math.min(#self.hist, i * 3)] or rp
		c.Position = UDim2.fromOffset(h.X, h.Y - 3)
		c.Visible = vis and (#self.hist > i * 3)
	end
end

function V.complete(self: any)
	self.fill.BackgroundColor3 = WHITE
end

return V
