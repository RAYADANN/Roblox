--!strict
-- Variant C «EXTREME ROCK» (loading v3): comic-style diagonal neon panels, speed lines, a big rider mid-air on a
-- starburst, everything hits on the beat (Config.BeatBPM): title punch, burst pulse, panel flash, small screen shake,
-- equalizer at the bottom (refs: Brawl Stars «Brawl Vice» 2026 — diagonal comic panels in neon-sunset colours with the
-- logo-sticker in the middle; Subway Surfers 2026 — hero in motion + sticker logo).
local Config = require(script.Parent.Parent.Config)
local Kit = require(script.Parent.Parent.Kit)
local new, rgb, WHITE = Kit.new, Kit.rgb, Kit.WHITE

local INK = rgb(16, 8, 32)
local V = {}

V.theme = {
	font = Kit.LUCKIEST,
	ink = INK,
	status = WHITE,
	percent = rgb(255, 236, 80),
	tip = rgb(150, 250, 255),
	barBg = INK,
	barStroke = WHITE,
	fill = { rgb(255, 236, 80), rgb(255, 120, 60), rgb(255, 50, 140) },
	slider = { rgb(120, 250, 255), rgb(70, 140, 255), rgb(170, 70, 255) },
	pos = UDim2.fromScale(0.5, 0.84),
	width = 600,
	rot = -2,
}

local SLANT = -16
local PANELS = {
	{ rgb(255, 60, 150), rgb(150, 30, 200) },
	{ rgb(40, 230, 230), rgb(30, 90, 220) },
	{ rgb(255, 160, 50), rgb(240, 50, 90) },
	{ rgb(150, 70, 255), rgb(60, 20, 160) },
	{ rgb(60, 240, 160), rgb(20, 140, 200) },
}

function V.build(self: any, root: Frame, content: Frame)
	new("Frame", { Name = "Ink", BackgroundColor3 = INK, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = root })
	-- diagonal panels separated by ink gaps
	self.panels = {}
	local n = #PANELS
	for i, c in PANELS do
		local p = new("Frame", {
			BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(-0.12 + (i - 0.5) * (1.24 / n), 0.5), Size = UDim2.fromScale(1.24 / n - 0.014, 1.7), Rotation = SLANT,
			ZIndex = 2, Parent = root,
		})
		local g = new("UIGradient", { Rotation = 90 - SLANT, Color = Kit.spread({ c[1], c[2] }), Parent = p })
		self.panels[i] = { f = p, g = g, ph = i * 1.3 }
	end
	-- halftone-ish dots on the panels (sparse grid, cheap)
	local rng = Random.new(5)
	for _ = 1, 26 do
		Kit.circle(root, rng:NextNumber(0.02, 0.05), WHITE, {
			Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber()), BackgroundTransparency = 0.82, ZIndex = 3,
		}, true)
	end
	-- beat flash overlay (over panels, under content)
	self.flashF = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = root })
	-- speed lines (direction of travel: up-right; lines stream down-left)
	self.lines = {}
	for i = 1, 30 do
		local len = rng:NextInteger(90, 320)
		local f = new("Frame", {
			BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(len, rng:NextInteger(3, 6)),
			Rotation = -22, BackgroundTransparency = rng:NextNumber(0.2, 0.6), ZIndex = 5, Parent = content,
		}, { Kit.corner() })
		self.lines[i] = { f = f, u = rng:NextNumber(), lane = rng:NextNumber(-0.7, 0.7), v = rng:NextNumber(0.5, 1.1) }
	end

	-- starburst behind the rider (two 8-point stars = 16 points)
	local burst = new("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromOffset(286, 286), ZIndex = 8, Parent = content,
	})
	-- ink outline = the same 16-point star a bit bigger behind
	for _, r in { 0, 22.5 } do
		local o = Kit.star(burst, 286, INK, 8, nil)
		o.Position = UDim2.fromScale(0.5, 0.5)
		o.Rotation = r
	end
	for _, r in { 0, 22.5 } do
		local b = Kit.star(burst, 268, rgb(255, 236, 80), 8, nil)
		b.Position = UDim2.fromScale(0.5, 0.5)
		b.Rotation = r
	end
	local b3 = Kit.star(burst, 190, rgb(255, 130, 60), 8, nil)
	b3.Position = UDim2.fromScale(0.5, 0.5)
	b3.Rotation = 11
	self.burst = burst
	self.burstScale = new("UIScale", { Parent = burst })

	-- rider (big, mid-air grab pose)
	local rb, scarf = Kit.rider(content, 10, {
		body = INK, jacket = rgb(255, 60, 150), rim = WHITE, rimT = 2.5, scarf = rgb(120, 250, 255),
		deck = { rgb(120, 250, 255), rgb(70, 140, 255), rgb(170, 70, 255) },
	})
	rb.AnchorPoint = Vector2.new(0.5, 0.6)
	self.rider, self.scarf = rb, scarf
	self.riderScale = new("UIScale", { Scale = 2.1, Parent = rb })
	-- rider motion streaks
	self.streaks = {}
	for i = 1, 4 do
		self.streaks[i] = new("Frame", {
			BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(150 - i * 22, 7),
			Rotation = -22, ZIndex = 9, Parent = content,
		}, { Kit.corner(), new("UIGradient", { Transparency = Kit.numSeq({ { 0, 1 }, { 1, 0.1 } }) }) })
	end

	-- title: white SNOWBOARD with a pink drop, UNIVERSE yellow→orange with a cyan drop; slanted
	local function tline(text: string, size: number, face: { Color3 }, drop: Color3): (Frame, UIScale)
		local holder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 0), ZIndex = 30, Parent = content })
		local d = Kit.label(text, size, Kit.BANGERS, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(7, 8), TextColor3 = drop, ZIndex = 30, Parent = holder })
		local ds = d:FindFirstChildOfClass("UIStroke") :: UIStroke
		ds.Thickness, ds.Color = size / 9, INK
		local f = Kit.label(text, size, Kit.BANGERS, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 31, Parent = holder })
		local fs = f:FindFirstChildOfClass("UIStroke") :: UIStroke
		fs.Thickness, fs.Color = size / 9, INK
		new("UIGradient", { Rotation = 90, Color = Kit.spread(face), Parent = f })
		return holder, new("UIScale", { Parent = holder })
	end
	self.t1, self.t1s = tline("SNOWBOARD", 128, { WHITE, rgb(230, 236, 255) }, rgb(255, 50, 140))
	self.t2, self.t2s = tline("UNIVERSE", 104, { rgb(255, 246, 120), rgb(255, 170, 40), rgb(255, 90, 60) }, rgb(40, 220, 255))

	-- equalizer along the bottom edge
	self.eq = {}
	for i = 1, 32 do
		local u = (i - 1) / 31
		self.eq[i] = new("Frame", {
			BackgroundColor3 = rgb(255, 60, 150):Lerp(rgb(40, 230, 230), u), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale((i - 0.5) / 32, 1), Size = UDim2.new(1 / 32, -6, 0.04, 0), BackgroundTransparency = 0.4, ZIndex = 6, Parent = root,
		}, { new("UIStroke", { Color = INK, Thickness = 2 }) })
	end
	self.lastBeat = -1
	self.kick = 0
	self.kickAt = -10
end

function V.step(self: any, t: number, dt: number, W: number, H: number)
	local spb = 60 / Config.BeatBPM
	local beat = math.floor(t / spb)
	local ph = (t % spb) / spb -- 0 at the hit
	if beat ~= self.lastBeat then
		self.lastBeat = beat
		self.kickAt = t
		self.kickBig = beat % 4 == 0
	end
	local since = t - self.kickAt
	local hit = math.exp(-since * 9) -- 1 at the hit, decays fast
	local big = if self.kickBig then 1 else 0.55

	-- panels shimmer, flash on the beat
	for _, p in self.panels do
		p.g.Offset = Vector2.new(0, math.sin(t * 0.8 + p.ph) * 0.15)
	end
	self.flashF.BackgroundTransparency = 1 - 0.16 * hit * big
	-- speed lines stream down-left along -22°
	local dir = Vector2.new(math.cos(math.rad(-22)), math.sin(math.rad(-22)))
	local nrm = Vector2.new(-dir.Y, dir.X)
	local diag = math.sqrt(W * W + H * H)
	for _, l in self.lines do
		l.u -= l.v * dt * (1 + hit * 0.6)
		if l.u < -0.6 then
			l.u = 0.6
			l.lane = math.random() * 1.4 - 0.7
		end
		local c = Vector2.new(W * 0.5, H * 0.5) + dir * (l.u * diag) + nrm * (l.lane * H)
		l.f.Position = UDim2.fromOffset(c.X, c.Y)
	end
	-- burst
	self.burst.Rotation = (t * 12) % 360
	self.burstScale.Scale = 0.88 * (1 + 0.12 * hit * big)
	-- rider: floats up-right on a loop, backflip on bar 4 of every 2 bars
	local bar = (t / (spb * 8)) % 1
	local cx, cy = 0.5 * W, 0.56 * H
	local fx = math.sin(t * 1.3) * 14
	local fy = math.sin(t * 2.1) * 10 - hit * 6
	local spin = 0
	if bar > 0.75 then
		local u = (bar - 0.75) / 0.25
		spin = -360 * (u * u * (3 - 2 * u))
	end
	self.rider.Position = UDim2.fromOffset(cx + fx, cy + fy)
	self.rider.Rotation = -14 + spin + math.sin(t * 2) * 4
	self.scarf.Rotation = 10 + math.sin(t * 16) * 16
	for i, s in self.streaks do
		s.Position = UDim2.fromOffset(cx + fx - 90 - i * 6, cy + fy + 40 + i * 24)
		s.BackgroundTransparency = 0.2 + i * 0.12
	end
	-- title punch + small shake on the kick
	self.t1.Position = UDim2.fromOffset(0.5 * W, 0.125 * H)
	self.t2.Position = UDim2.fromOffset(0.5 * W + 40, 0.125 * H + 92)
	self.t1.Rotation, self.t2.Rotation = -6, -6
	self.t1s.Scale = 1 + 0.07 * hit * big
	self.t2s.Scale = 1 + 0.07 * math.exp(-math.max(0, since - 0.06) * 9) * big
	if self.kickBig and since < 0.18 then
		local m = 5 * (1 - since / 0.18)
		self.shake = Vector2.new(math.random(-100, 100) / 100 * m, math.random(-100, 100) / 100 * m)
	else
		self.shake = Vector2.zero
	end
	-- equalizer
	for i, e in self.eq do
		local n = math.abs(math.sin(t * (3 + (i % 5)) + i * 1.7)) * 0.6 + 0.4
		e.Size = UDim2.new(1 / 32, -6, 0.025 + (0.035 + 0.06 * hit * big) * n, 0)
	end
	local _ = ph
end

function V.complete(self: any)
	self.kickAt = self.t or os.clock()
	self.kickBig = true
end

return V
