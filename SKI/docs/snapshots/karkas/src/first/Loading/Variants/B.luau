--!strict
-- Variant B «UNIVERSE» (loading v3): a snowy planet-mountain in space, a rider circles it on an orbit with a comet tail
-- (refs: Brawl-o-ween 2026 — glowing vortex as the focal point, cold teal + hot accent; Brawl Stars posters — one strong
-- focal object; RIVALS — dark backdrop + bright logo). Asymmetric poster: planet left, title + bar right.
local Kit = require(script.Parent.Parent.Kit)
local new, rgb, WHITE = Kit.new, Kit.rgb, Kit.WHITE

local INK = rgb(14, 10, 40)
local V = {}

V.theme = {
	font = Kit.FREDOKA,
	ink = INK,
	status = rgb(220, 226, 255),
	percent = rgb(120, 240, 255),
	tip = rgb(255, 226, 150),
	barBg = rgb(18, 14, 52),
	barStroke = rgb(160, 140, 255),
	fill = { rgb(150, 250, 255), rgb(90, 160, 255), rgb(170, 90, 255) },
	slider = { rgb(255, 214, 90), rgb(255, 120, 70), rgb(236, 64, 120) },
	pos = UDim2.fromScale(0.69, 0.66),
	width = 470,
}

local PX, PY, PR = 0.31, 0.53, 0.30 -- planet centre (screen fractions) and radius (fraction of screen height)
local TILT = math.rad(-14)
local DOTS = 44
local TRAIL = 16

function V.build(self: any, root: Frame, content: Frame)
	local space = new("Frame", { Name = "Space", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = root })
	new("UIGradient", { Rotation = 90, Color = Kit.colorSeq({ { 0, rgb(8, 6, 30) }, { 0.5, rgb(30, 16, 76) }, { 1, rgb(70, 26, 110) } }), Parent = space })
	-- nebula clouds (big soft discs) drifting
	self.nebula = {}
	for i, n in { { 0.78, 0.2, 0.9, rgb(160, 60, 220) }, { 0.12, 0.85, 0.8, rgb(40, 190, 220) }, { 0.95, 0.9, 0.7, rgb(240, 80, 160) } } do
		local d = Kit.circle(root, n[3], n[4], { Position = UDim2.fromScale(n[1], n[2]), BackgroundTransparency = 0.95, ZIndex = 2 }, true)
		for _, q in { 0.8, 0.62, 0.45, 0.3 } do -- soft falloff: stacked faint discs
			Kit.circle(d, q, n[4], { Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 0.93, ZIndex = 2 }, true)
		end
		self.nebula[i] = { f = d, x = n[1], y = n[2], ph = i * 2.1 }
	end
	-- stars, 2 parallax layers
	self.stars = {}
	local rng = Random.new(11)
	for i = 1, 70 do
		local far = i <= 46
		local s = if far then rng:NextInteger(2, 3) else rng:NextInteger(3, 5)
		local f = new("Frame", {
			BackgroundColor3 = if i % 7 == 0 then rgb(170, 230, 255) else WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(s, s), ZIndex = 3, Parent = root,
		}, { Kit.corner() })
		self.stars[i] = { f = f, x = rng:NextNumber(), y = rng:NextNumber(), v = if far then 0.004 else 0.012, ph = rng:NextNumber(0, 6.28), sp = rng:NextNumber(1, 3) }
	end
	-- a few big twinkles
	self.twinkles = {}
	for i = 1, 5 do
		local tw = Kit.twinkle(root, 26, WHITE, 3)
		tw.Position = UDim2.fromScale(rng:NextNumber(0.05, 0.95), rng:NextNumber(0.05, 0.5))
		self.twinkles[i] = { f = tw, ph = rng:NextNumber(0, 6.28) }
	end
	-- shooting star
	self.shoot = new("Frame", {
		BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(160, 3), Rotation = 24,
		BackgroundTransparency = 1, ZIndex = 4, Parent = content,
	}, { Kit.corner(), new("UIGradient", { Transparency = Kit.numSeq({ { 0, 1 }, { 1, 0 } }) }) })

	-- planet (layer order inside content: back orbit/rider 8 · glow 9 · peaks 10 · planet 11 · front orbit/rider 14)
	local pos = UDim2.fromScale(PX, PY)
	self.glows = {}
	for i, g in { { 1.34, 0.9 }, { 1.18, 0.82 }, { 1.07, 0.7 } } do
		self.glows[i] = Kit.circle(content, PR * 2 * g[1], rgb(120, 220, 255), { Position = pos, BackgroundTransparency = g[2], ZIndex = 9 }, true)
	end
	-- peaks ring: a square frame = the planet, peaks placed around its top arc, hidden below the rim by the planet disc
	local peaks = new("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Size = UDim2.fromScale(PR * 2, PR * 2), ZIndex = 10, Parent = content,
	})
	self.peaks = peaks
	for _, p in { { -64, 0.18 }, { -46, 0.26 }, { -27, 0.21 }, { -8, 0.34 }, { 13, 0.24 }, { 31, 0.29 }, { 49, 0.2 }, { 65, 0.16 } } do
		local a = math.rad(p[1])
		local s = p[2]
		local dir = Vector2.new(math.sin(a), -math.cos(a))
		local c = Vector2.new(0.5, 0.5) + dir * 0.44
		local m = new("Frame", {
			BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(c.X, c.Y),
			Size = UDim2.fromScale(s, s), Rotation = 45 + p[1], ZIndex = 10, Parent = peaks,
		}, { new("UIStroke", { Color = rgb(90, 120, 230), Thickness = 2 }) })
		new("UIGradient", { Rotation = 45, Color = Kit.colorSeq({ { 0, WHITE }, { 0.49, rgb(226, 238, 255) }, { 0.51, rgb(150, 176, 240) }, { 1, rgb(120, 140, 220) } }), Parent = m })
	end
	local planet = Kit.circle(content, PR * 2, WHITE, { Position = pos, ZIndex = 11 }, true)
	new("UIGradient", { Rotation = 50, Color = Kit.colorSeq({ { 0, rgb(236, 248, 255) }, { 0.3, rgb(150, 205, 255) }, { 0.65, rgb(70, 100, 220) }, { 1, rgb(40, 26, 120) } }), Parent = planet })
	new("UIStroke", { Color = rgb(170, 240, 255), Thickness = 4, Transparency = 0.2, Parent = planet })
	-- snow fields / craters on the surface (kept well inside the disc)
	for _, b in { { 0.4, 0.2, 0.5, 0.1, -14, WHITE, 0.1 }, { 0.3, 0.36, 0.34, 0.07, -14, WHITE, 0.35 }, { 0.58, 0.5, 0.56, 0.06, -14, rgb(200, 230, 255), 0.55 }, { 0.5, 0.68, 0.6, 0.05, -14, rgb(120, 150, 240), 0.6 }, { 0.56, 0.83, 0.4, 0.04, -14, rgb(90, 110, 220), 0.6 } } do
		new("Frame", {
			BackgroundColor3 = b[6], BackgroundTransparency = b[7], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(b[1], b[2]), Size = UDim2.fromScale(b[3], b[4]), Rotation = b[5], ZIndex = 11, Parent = planet,
		}, { Kit.corner() })
	end
	self.planet = planet

	-- orbit dots + rider + comet tail
	self.dots = {}
	for i = 1, DOTS do
		self.dots[i] = new("Frame", {
			BackgroundColor3 = rgb(200, 230, 255), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(7, 7),
			BackgroundTransparency = 0.2, ZIndex = 14, Parent = content,
		}, { Kit.corner() })
	end
	self.trail = {}
	for i = 1, TRAIL do
		local u = (i - 1) / (TRAIL - 1)
		self.trail[i] = new("Frame", {
			BackgroundColor3 = rgb(120, 240, 255):Lerp(rgb(255, 90, 200), u), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(18 - 12 * u, 18 - 12 * u), BackgroundTransparency = 0.1 + 0.8 * u, ZIndex = 14, Parent = content,
		}, { Kit.corner() })
	end
	self.hist = {}
	local rb, scarf = Kit.rider(content, 15, {
		body = rgb(26, 24, 70), jacket = rgb(255, 120, 60), rim = rgb(140, 240, 255), rimT = 2, scarf = rgb(255, 214, 90),
		deck = { rgb(255, 214, 90), rgb(255, 90, 140), rgb(170, 90, 255) },
	})
	rb.AnchorPoint = Vector2.new(0.5, 0.75)
	self.rider, self.scarf = rb, scarf
	self.riderScale = new("UIScale", { Parent = rb })
	self.theta = math.pi * 0.2

	-- title (right)
	local t1 = Kit.label("SNOWBOARD", 64, Kit.FREDOKA, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 30, Parent = content })
	;(t1:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 7
	;(t1:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = INK
	new("UIGradient", { Rotation = 90, Color = Kit.spread({ WHITE, rgb(210, 230, 255) }), Parent = t1 })
	-- UNIVERSE: glow copy behind + gradient face
	local glow = Kit.label("UNIVERSE", 108, Kit.FREDOKA, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 29, TextColor3 = rgb(120, 240, 255), TextTransparency = 0.2, Parent = content })
	local gs = glow:FindFirstChildOfClass("UIStroke") :: UIStroke
	gs.Thickness, gs.Color, gs.Transparency = 22, rgb(140, 90, 255), 0.55
	local t2 = Kit.label("UNIVERSE", 108, Kit.FREDOKA, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 31, Parent = content })
	;(t2:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 9
	;(t2:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = INK
	self.t2Grad = new("UIGradient", { Rotation = 0, Color = Kit.spread({ rgb(150, 250, 255), rgb(255, 255, 255), rgb(200, 150, 255), rgb(255, 120, 200) }), Parent = t2 })
	self.t1, self.t2, self.t2glow = t1, t2, glow
	self.tScale = new("UIScale", { Parent = t2 })
	self.gScale = new("UIScale", { Parent = glow })
end

local function orbitPoint(cx: number, cy: number, a: number, b: number, th: number): (number, number)
	local x, y = a * math.cos(th), b * math.sin(th)
	local c, s = math.cos(TILT), math.sin(TILT)
	return cx + x * c - y * s, cy + x * s + y * c
end

function V.step(self: any, t: number, dt: number, W: number, H: number)
	-- stars drift left (two speeds), twinkle
	for _, s in self.stars do
		s.x = (s.x - s.v * dt) % 1
		s.f.Position = UDim2.fromScale(s.x, s.y)
		s.f.BackgroundTransparency = 0.15 + 0.6 * (0.5 + 0.5 * math.sin(t * s.sp + s.ph))
	end
	for _, tw in self.twinkles do
		local u = math.max(0, math.sin(t * 0.9 + tw.ph))
		tw.f.Size = UDim2.fromOffset(6 + 26 * u, 6 + 26 * u)
		tw.f.Rotation = t * 30
	end
	for _, n in self.nebula do
		n.f.Position = UDim2.fromScale(n.x + math.sin(t * 0.12 + n.ph) * 0.02, n.y + math.cos(t * 0.1 + n.ph) * 0.02)
	end
	-- shooting star every ~5 s
	local sc = (t % 5.2) / 5.2
	if sc < 0.16 then
		local u = sc / 0.16
		self.shoot.Position = UDim2.fromScale(0.45 + u * 0.4, 0.04 + u * 0.18)
		self.shoot.BackgroundTransparency = math.sin(u * math.pi) < 0.1 and 1 or (1 - math.sin(u * math.pi))
	else
		self.shoot.BackgroundTransparency = 1
	end
	-- planet slow "spin": peaks ring rocks, glows breathe
	self.peaks.Rotation = math.sin(t * 0.35) * 3
	self.planet.Rotation = math.sin(t * 0.35) * 3
	for i, g in self.glows do
		g.BackgroundTransparency = ({ 0.9, 0.82, 0.7 })[i] + math.sin(t * 1.4 + i) * 0.04
	end

	-- orbit geometry (design px)
	local cx, cy, R = PX * W, PY * H, PR * H
	local a, b = R * 1.5, R * 0.42
	for i, d in self.dots do
		local th = (i - 1) / DOTS * math.pi * 2 + t * 0.15
		local x, y = orbitPoint(cx, cy, a, b, th)
		d.Position = UDim2.fromOffset(x, y)
		local front = math.sin(th) > 0
		d.ZIndex = if front then 14 else 8
		d.BackgroundTransparency = if front then 0.1 else 0.55
	end
	-- rider: faster on the front (closer to the camera), slower behind
	self.theta += dt * (1.0 + 0.35 * math.sin(self.theta))
	local th = self.theta
	local x, y = orbitPoint(cx, cy, a, b, th)
	local front = math.sin(th) > 0
	local depth = 0.5 + 0.5 * math.sin(th) -- 0 back .. 1 front
	local x2, y2 = orbitPoint(cx, cy, a, b, th + 0.02)
	local ang = math.deg(math.atan2(y2 - y, x2 - x))
	self.rider.Position = UDim2.fromOffset(x, y)
	-- keep the rider upright-ish: on the back half he rides "upside" the other way (mirror by flipping the tangent)
	local rot = (if math.cos(ang * math.pi / 180) < 0 then ang + 180 else ang) * 0.45
	local spin = 0
	local sp = (t % 4) / 4 -- a 360 every 4 s on the front pass
	if front and sp > 0.7 then
		spin = -360 * ((sp - 0.7) / 0.3)
	end
	self.rider.Rotation = rot + spin
	self.riderScale.Scale = 0.75 + 0.55 * depth
	self.rider.ZIndex = if front then 15 else 8
	self.scarf.Rotation = 10 + math.sin(t * 14) * 14
	-- comet tail (history of positions)
	table.insert(self.hist, 1, Vector2.new(x, y))
	if #self.hist > TRAIL * 2 then
		table.remove(self.hist)
	end
	for i, f in self.trail do
		local p = self.hist[math.min(#self.hist, i * 2)]
		f.Position = UDim2.fromOffset(p.X, p.Y)
		f.ZIndex = if front then 14 else 8
	end

	-- title block (right half)
	local tx = 0.69 * W
	self.t1.Position = UDim2.fromOffset(tx, 0.2 * H + math.sin(t * 1.2) * 3)
	local uy = 0.2 * H + 82 + math.sin(t * 1.2 + 0.5) * 3
	self.t2.Position = UDim2.fromOffset(tx, uy)
	self.t2glow.Position = UDim2.fromOffset(tx, uy)
	self.t2Grad.Offset = Vector2.new(math.sin(t * 0.6) * 0.25, 0)
	local p = 1 + math.sin(t * 2.2) * 0.02
	self.tScale.Scale, self.gScale.Scale = p, p * (1 + 0.02 * math.sin(t * 3))
	self.t1.Rotation, self.t2.Rotation, self.t2glow.Rotation = -3, -3, -3
end

return V
