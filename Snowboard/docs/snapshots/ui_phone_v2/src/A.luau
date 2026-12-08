--!strict
-- Variant A «POSTER» (loading v3): one hero object, like a season poster (refs: Brawl Stars Brawlidays 2026 — one bright
-- hero + saturated light; RIVALS — big extruded logo in the centre).
-- Bright blue sky with a rotating sunburst, soft radial glow, a big floating snowboard with a pulsing aura (rings + glow
-- + sparkles), snowy hills in front, 3D-extruded title SNOWBOARD / UNIVERSE with a shine sweep, light snowfall.
local Kit = require(script.Parent.Parent.Kit)
local new, rgb, WHITE = Kit.new, Kit.rgb, Kit.WHITE

local INK = rgb(22, 18, 64)
local V = {}

V.theme = {
	font = Kit.FREDOKA,
	ink = INK,
	status = rgb(255, 255, 255),
	percent = rgb(255, 226, 92),
	tip = rgb(255, 255, 255),
	barBg = rgb(28, 30, 96),
	barStroke = WHITE,
	fill = { rgb(255, 236, 120), rgb(255, 176, 60), rgb(255, 110, 70) },
	slider = { rgb(120, 236, 255), rgb(90, 120, 255), rgb(190, 90, 255) },
	pos = UDim2.fromScale(0.5, 0.835),
	width = 560,
}

local BOARD = { rgb(120, 236, 255), rgb(90, 120, 255), rgb(190, 90, 255), rgb(255, 90, 170) }
local RAYS = 10

function V.build(self: any, root: Frame, content: Frame)
	-- sky
	local sky = new("Frame", { Name = "Sky", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = root })
	new("UIGradient", { Rotation = 90, Color = Kit.colorSeq({ { 0, rgb(26, 40, 150) }, { 0.45, rgb(58, 120, 255) }, { 0.75, rgb(120, 190, 255) }, { 1, rgb(190, 230, 255) } }), Parent = sky })

	-- sunburst: bars through the centre (each = 2 opposite rays), the holder spins
	local rays = new("Frame", {
		Name = "Rays", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		SizeConstraint = Enum.SizeConstraint.RelativeXX, Size = UDim2.fromScale(1.6, 1.6), ZIndex = 2, Parent = root,
	})
	for i = 0, RAYS - 1 do
		local bar = new("Frame", {
			BackgroundColor3 = if i % 2 == 0 then WHITE else rgb(160, 230, 255), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.05), Rotation = i * 180 / RAYS, ZIndex = 2, Parent = rays,
		})
		new("UIGradient", { Transparency = Kit.numSeq({ { 0, 1 }, { 0.2, 0.86 }, { 0.46, 0.8 }, { 0.5, 1 }, { 0.54, 0.8 }, { 0.8, 0.86 }, { 1, 1 } }), Parent = bar })
	end
	self.rays = rays

	-- soft radial glow behind the hero (stacked discs)
	self.glow = {}
	for i, g in { { 1.25, 0.9, rgb(160, 240, 255) }, { 0.9, 0.82, rgb(200, 250, 255) }, { 0.6, 0.72, WHITE } } do
		self.glow[i] = Kit.circle(root, g[1], g[3], { Position = UDim2.fromScale(0.5, 0.52), BackgroundTransparency = g[2], ZIndex = 3 }, true)
	end

	-- aura rings (expand + fade, staggered)
	self.rings = {}
	for i = 1, 3 do
		local r = new("Frame", {
			BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), ZIndex = 4, Parent = content,
		}, { Kit.corner(), new("UIStroke", { Color = rgb(150, 245, 255), Thickness = 6 }) })
		self.rings[i] = r
	end

	-- hero board
	local hero = new("Frame", {
		Name = "Hero", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(600, 128), ZIndex = 6, Parent = content,
	})
	local shadow = new("Frame", {
		BackgroundColor3 = INK, BackgroundTransparency = 0.55, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 10, 0.5, 14), Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = hero,
	}, { Kit.corner() })
	local deck = new("Frame", {
		BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = hero,
	}, { Kit.corner(), new("UIStroke", { Color = WHITE, Thickness = 6 }) })
	self.deckGrad = new("UIGradient", { Color = Kit.spread(BOARD), Parent = deck })
	local _ = shadow
	-- inner panel + chevrons + emblem star
	new("Frame", {
		BackgroundColor3 = INK, BackgroundTransparency = 0.78, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -40, 1, -36), ZIndex = 8, Parent = deck,
	}, { Kit.corner() })
	for i = -1, 1, 2 do
		for j = 0, 2 do
			new("Frame", {
				BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, i * (120 + j * 34), 0.5, 0),
				Size = UDim2.fromOffset(34, 34), Rotation = 45, ZIndex = 9, Parent = deck,
			}, { new("UIStroke", { Color = WHITE, Thickness = 5, Transparency = 0.15 + j * 0.25 }) })
		end
	end
	local emblem = Kit.star(deck, 74, rgb(255, 226, 92), 10, INK, 4)
	emblem.Position = UDim2.fromScale(0.5, 0.5)
	self.emblem = emblem
	-- bindings
	for i = -1, 1, 2 do
		new("Frame", {
			BackgroundColor3 = INK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, i * 205, 0.5, 0),
			Size = UDim2.fromOffset(40, 94), Rotation = i * 12, ZIndex = 9, Parent = deck,
		}, { Kit.corner(12), new("UIStroke", { Color = rgb(255, 90, 170), Thickness = 3 }) })
	end
	-- deck shine (sweeping white band)
	self.deckShine = new("UIGradient", {
		Rotation = 20, Transparency = Kit.numSeq({ { 0, 1 }, { 0.44, 1 }, { 0.5, 0.35 }, { 0.56, 1 }, { 1, 1 } }),
		Parent = new("Frame", { BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 11, Parent = deck }, { Kit.corner() }),
	})
	self.hero = hero

	-- sparkles around the board
	self.sparks = {}
	local rng = Random.new(7)
	for i = 1, 10 do
		local s = Kit.twinkle(content, rng:NextInteger(18, 34), if i % 3 == 0 then rgb(255, 236, 120) else WHITE, 12)
		self.sparks[i] = { f = s, a = rng:NextNumber(0, 6.28), r = rng:NextNumber(330, 420), ph = rng:NextNumber(0, 6.28), sp = rng:NextNumber(1.2, 2.4) }
	end

	-- snowy hills in front (big discs rising from the bottom)
	for _, h in { { 0.12, 1.08, 0.7 }, { 0.88, 1.1, 0.8 }, { 0.5, 1.32, 0.95 } } do
		local d = Kit.circle(root, h[3], WHITE, { Position = UDim2.fromScale(h[1], h[2]), ZIndex = 14 }, true)
		new("UIGradient", { Rotation = 90, Color = Kit.colorSeq({ { 0, WHITE }, { 0.25, rgb(214, 236, 255) }, { 1, rgb(170, 205, 245) } }), Parent = d })
		new("UIStroke", { Color = rgb(150, 190, 240), Thickness = 3, Parent = d })
	end

	-- title: SNOWBOARD / UNIVERSE, extruded
	local t1, top1 = Kit.extruded(content, "SNOWBOARD", 104, Kit.LUCKIEST, {
		depth = 6, step = Vector2.new(1.5, 2.2), side = rgb(40, 30, 120), face = { WHITE, rgb(220, 244, 255), rgb(140, 210, 255) }, ink = INK, z = 30,
	})
	local t2, top2 = Kit.extruded(content, "UNIVERSE", 76, Kit.LUCKIEST, {
		depth = 6, step = Vector2.new(1.5, 2.2), side = rgb(150, 50, 40), face = { rgb(255, 246, 150), rgb(255, 196, 60), rgb(255, 120, 50) }, ink = INK, z = 30,
	})
	self.t1, self.t2 = t1, t2
	self.t1Scale = new("UIScale", { Parent = t1 })
	self.t2Scale = new("UIScale", { Parent = t2 })
	-- shine sweep on both faces
	self.shines = {}
	for _, top in { top1, top2 } do
		local g = top:FindFirstChildOfClass("UIGradient") :: UIGradient
		local _ = g
		local sh = Kit.label(top.Text, top.TextSize, Kit.LUCKIEST, {
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 32, TextColor3 = WHITE, Parent = top.Parent,
		})
		;(sh:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1
		local sg = new("UIGradient", { Rotation = 15, Transparency = Kit.numSeq({ { 0, 1 }, { 0.42, 1 }, { 0.5, 0.1 }, { 0.58, 1 }, { 1, 1 } }), Parent = sh })
		table.insert(self.shines, sg)
	end

	-- snowfall (front)
	self.flakes = {}
	for i = 1, 26 do
		local s = rng:NextInteger(4, 9)
		local f = new("Frame", {
			BackgroundColor3 = WHITE, BorderSizePixel = 0, BackgroundTransparency = rng:NextNumber(0.1, 0.45), Size = UDim2.fromOffset(s, s),
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 40, Parent = root,
		}, { Kit.corner() })
		self.flakes[i] = { f = f, x = rng:NextNumber(), y = rng:NextNumber(), v = 0.03 + s * 0.008, ph = rng:NextNumber(0, 6.28) }
	end

	-- intro: title punches in
	if not self.preview then
		self.t1Scale.Scale, self.t2Scale.Scale = 0.4, 0.4
		task.delay(0.05, function()
			self.intro = os.clock()
		end)
	end
end

local function backOut(u: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (u - 1) ^ 3 + c1 * (u - 1) ^ 2
end

function V.step(self: any, t: number, dt: number, W: number, H: number)
	self.rays.Rotation = (t * 6) % 360
	for i, g in self.glow do
		g.Size = UDim2.fromScale(({ 1.25, 0.9, 0.6 })[i] * (1 + math.sin(t * 1.6 + i) * 0.03), ({ 1.25, 0.9, 0.6 })[i] * (1 + math.sin(t * 1.6 + i) * 0.03))
	end
	-- hero float + rock
	local bob = math.sin(t * 1.8) * 10
	self.hero.Position = UDim2.new(0.5, 0, 0.52, bob)
	self.hero.Rotation = -11 + math.sin(t * 1.1) * 3
	self.deckGrad.Offset = Vector2.new(math.sin(t * 0.7) * 0.15, 0)
	self.deckShine.Offset = Vector2.new(((t * 0.45) % 1.8) - 0.9, 0)
	self.emblem.Rotation = math.sin(t * 2) * 10
	-- aura rings
	for i, r in self.rings do
		local u = ((t * 0.55) + (i - 1) / 3) % 1
		local d = 300 + u * 520
		r.Size = UDim2.fromOffset(d * 1.25, d * 0.55)
		r.Position = UDim2.new(0.5, 0, 0.52, bob)
		r.Rotation = self.hero.Rotation
		;(r:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 0.15 + 0.85 * u
	end
	-- sparkles orbit loosely and twinkle
	for _, s in self.sparks do
		local a = s.a + t * 0.25
		s.f.Position = UDim2.new(0.5, math.cos(a) * s.r, 0.52, math.sin(a) * s.r * 0.42 + bob)
		local tw = 0.5 + 0.5 * math.sin(t * s.sp * 2 + s.ph)
		s.f.Size = UDim2.fromOffset(8 + 26 * tw, 8 + 26 * tw)
		s.f.Rotation = t * 40
	end
	-- title
	local y1, y2 = 0.155, 0.285
	self.t1.Position = UDim2.new(0.5, 0, y1, math.sin(t * 1.3) * 3)
	self.t2.Position = UDim2.new(0.5, 0, y2, math.sin(t * 1.3 + 0.6) * 3)
	self.t1.Rotation, self.t2.Rotation = -2, -2
	if self.intro then
		local u = math.clamp((os.clock() - self.intro) / 0.5, 0, 1)
		local u2 = math.clamp((os.clock() - self.intro - 0.12) / 0.5, 0, 1)
		self.t1Scale.Scale = 0.4 + 0.6 * backOut(u)
		self.t2Scale.Scale = 0.4 + 0.6 * backOut(u2)
		if u2 >= 1 then
			self.intro = nil
		end
	else
		local p = 1 + math.sin(t * 2.2) * 0.02
		self.t1Scale.Scale, self.t2Scale.Scale = p, p
	end
	for i, g in self.shines do
		local cyc = (t * 0.33 + i * 0.05) % 1 -- sweep once every 3 s
		g.Offset = Vector2.new(-1 + cyc * 4, 0)
	end
	-- snow
	for _, s in self.flakes do
		s.y += s.v * dt
		if s.y > 1.05 then
			s.y, s.x = -0.05, math.random()
		end
		s.f.Position = UDim2.fromScale(s.x + math.sin(t * 1.2 + s.ph) * 0.012, s.y)
	end
end

function V.complete(self: any)
	self.flash = os.clock()
	for _, r in self.rings do
		(r:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = rgb(255, 236, 120)
	end
end

return V
