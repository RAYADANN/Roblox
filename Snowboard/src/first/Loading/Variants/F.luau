--!strict
-- Variant F «SNOW COMIC» (loading v4, 17.11): Brawl Stars «Brawl Vice» 2026 — bright diagonal comic plates with the
-- action inside, sticker logo in the middle; but WHITE snow instead of neon night. Plates hold our FX icons (Uber riders,
-- landings, finishers — images already in Roblox, CosmeticConfig.Icon), they pop in turn like comic frames.
-- Tilted bouncy logo with a colour drop, tip in a speech bubble, chunky striped bar that pulses. ~170 objects.
local ContentProvider = game:GetService("ContentProvider")
local Kit = require(script.Parent.Parent.Kit)
local new, rgb, WHITE = Kit.new, Kit.rgb, Kit.WHITE

local INK = rgb(24, 22, 52)
local PINK, CYAN, YELLOW, VIOLET = rgb(255, 72, 150), rgb(40, 200, 255), rgb(255, 214, 40), rgb(140, 90, 255)
local V = {}

V.theme = {
	font = Kit.FREDOKA,
	ink = INK,
	status = INK,
	percent = PINK,
	tip = INK,
	barBg = WHITE,
	barBgT = 0,
	barStroke = INK,
	barStrokeT = 5,
	barH = 40,
	barPad = 5,
	barCorner = 12,
	fill = { rgb(255, 120, 190), PINK, rgb(220, 40, 120) },
	slider = { WHITE },
	pos = UDim2.fromScale(0.5, 0.875),
	width = 600,
	statusSize = 24,
	percentSize = 34,
	tipSize = 22,
	readyText = "GO!",
}

-- plates: { centre x, centre y (screen fraction), width, height (design px), colour, icons }
local PLATES = {
	{ 0.16, 0.30, 420, 300, CYAN, { "rbxassetid://136784729033965", "rbxassetid://135109354950126" } }, -- Frost Nova · Thunderstrike
	{ 0.85, 0.28, 420, 300, PINK, { "rbxassetid://72297578046936", "rbxassetid://132850732884093" } }, -- Phoenix Spiral · Starburst
	{ 0.13, 0.76, 400, 270, YELLOW, { "rbxassetid://127120276992239", "rbxassetid://101866082641423" } }, -- Supernova · Star Slam
	{ 0.88, 0.75, 400, 270, VIOLET, { "rbxassetid://136115040349146", "rbxassetid://136284222640458" } }, -- Black Hole · Big Boom
}
local TILT = -14
local BEAT = 0.55 -- s between comic «pops»

function V.layout(self: any, block: Frame)
	-- status + % above the bar (ink on white), tip inside a speech bubble ABOVE everything at the bottom
	(self.status:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1
	self.percent.Position = UDim2.new(1, -2, 0, -12)
	self.track.Position = UDim2.fromOffset(0, 32)
	local tip = self.tipText :: TextLabel
	;(tip:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1
	tip.AutomaticSize = Enum.AutomaticSize.None
	tip.Size = UDim2.fromOffset(584, 58)
	tip.TextYAlignment = Enum.TextYAlignment.Center
	local bubble = new("Frame", {
		Name = "Bubble", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -18),
		Size = UDim2.fromOffset(620, 72), ZIndex = 60, Parent = block,
	}, {
		Kit.corner(18), new("UIStroke", { Color = INK, Thickness = 4 }),
	})
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	tip.Position = UDim2.fromScale(0.5, 0.5)
	tip.Parent = bubble
	-- bubble tail
	new("Frame", {
		BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 2),
		Size = UDim2.fromOffset(22, 22), Rotation = 45, ZIndex = 59, Parent = bubble,
	}, { new("UIStroke", { Color = INK, Thickness = 4 }) })
	self.bubble = bubble
	-- status/percent/bubble: whole block sits a bit lower; striped fill (barber pole)
	self.stripes = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 63, Parent = self.fill })
	self.stripeRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 2000, 1, 0), ZIndex = 63, Parent = self.stripes })
	for i = 0, 40 do
		new("Frame", {
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, i * 44, 0.5, 0), Size = UDim2.new(0, 14, 2, 0), Rotation = 35, ZIndex = 63, Parent = self.stripeRow,
		})
	end
	self.blockScale = new("UIScale", { Parent = block })
end

function V.build(self: any, root: Frame, content: Frame)
	-- snow-white paper with a pale blue tint at the bottom
	local bg = new("Frame", { Name = "Snow", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = root })
	new("UIGradient", { Rotation = 90, Color = Kit.colorSeq({ { 0, rgb(250, 252, 255) }, { 0.6, rgb(232, 244, 255) }, { 1, rgb(200, 228, 255) } }), Parent = bg })
	-- halftone dots (comic print), drifting slowly
	local dots = new("Frame", { Name = "Dots", BackgroundTransparency = 1, Size = UDim2.new(1, 120, 1, 120), ZIndex = 2, Parent = content })
	for gy = 0, 9 do
		for gx = 0, 16 do
			local d = 6 + (gy / 9) * 10
			Kit.circle(dots, d, rgb(170, 210, 250), {
				Position = UDim2.new(gx / 16, (gy % 2) * 40, gy / 9, 0), BackgroundTransparency = 0.35, ZIndex = 2,
			})
		end
	end
	self.dots = dots
	-- speed lines from the centre (thin ink rays, very light)
	self.lines = {}
	local rng = Random.new(3)
	for i = 1, 18 do
		local a = (i / 18) * 360 + rng:NextNumber(-6, 6)
		local l = new("Frame", {
			BackgroundColor3 = rgb(120, 170, 230), BackgroundTransparency = 0.55, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
			Size = UDim2.fromOffset(rng:NextInteger(140, 260), rng:NextInteger(3, 6)), Rotation = a, ZIndex = 3, Parent = content,
		}, { Kit.corner() })
		self.lines[i] = { f = l, a = math.rad(a), ph = rng:NextNumber(0, 1), len = l.Size.X.Offset }
	end

	-- plates
	self.plates = {}
	local imgs = {}
	for i, p in PLATES do
		local holder = new("Frame", {
			BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(p[3], p[4]), Rotation = TILT, ZIndex = 10, Parent = content,
		})
		new("Frame", { -- hard comic shadow
			BackgroundColor3 = INK, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 12), Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = holder,
		}, { Kit.corner(22) })
		local plate = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 11, Parent = holder }, {
			Kit.corner(22), new("UIStroke", { Color = INK, Thickness = 6 }),
			new("UIGradient", { Rotation = 90, Color = Kit.colorSeq({ { 0, p[5]:Lerp(WHITE, 0.25) }, { 1, p[5] } }) }),
		})
		-- burst behind the icons
		local burst = Kit.star(plate, p[4] * 0.95, p[5]:Lerp(WHITE, 0.55), 12)
		burst.Position = UDim2.fromScale(0.5, 0.5)
		local icons = {}
		for j, id in p[6] do
			local im = new("ImageLabel", {
				BackgroundTransparency = 1, Image = id, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(p[4] * 0.92, p[4] * 0.92),
				Position = UDim2.fromScale(if j == 1 then 0.36 else 0.68, if j == 1 then 0.46 else 0.56), Rotation = -TILT, ZIndex = 13 + j, Parent = plate,
			})
			table.insert(imgs, im)
			icons[j] = { f = im, s = new("UIScale", { Parent = im }) }
		end
		self.plates[i] = { f = holder, p = p, icons = icons, s = new("UIScale", { Parent = holder }), burst = burst }
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(imgs)
		end)
	end)

	-- logo: tilted sticker with a coloured drop (pink → cyan), «SNOWBOARD» big, «UNIVERSE» on a yellow ribbon
	local logo = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 0), ZIndex = 30, Parent = content })
	self.logo = logo
	self.logoScale = new("UIScale", { Parent = logo })
	local function word(text: string, size: number, y: number, face: { Color3 }, drop: Color3)
		for _, layer in { { Vector2.new(10, 10), INK, 20 }, { Vector2.new(6, 6), drop, 14 }, { Vector2.zero, WHITE, 14 } } do
			local l = Kit.label(text, size, Kit.BANGERS, {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(layer[1].X, y + layer[1].Y), ZIndex = 30, TextColor3 = layer[2], Parent = logo,
			})
			local st = l:FindFirstChildOfClass("UIStroke") :: UIStroke
			st.Thickness, st.Color = layer[3], layer[2]
		end
		local top = Kit.label(text, size, Kit.BANGERS, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, y), ZIndex = 32, Parent = logo })
		local ts = top:FindFirstChildOfClass("UIStroke") :: UIStroke
		ts.Thickness, ts.Color = 4, INK
		new("UIGradient", { Rotation = 90, Color = Kit.spread(face), Parent = top })
	end
	word("SNOWBOARD", 150, -38, { rgb(120, 230, 255), CYAN, rgb(30, 120, 240) }, PINK)
	-- ribbon
	new("Frame", {
		BackgroundColor3 = YELLOW, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(20, 66), Size = UDim2.fromOffset(330, 62),
		Rotation = -3, ZIndex = 31, Parent = logo,
	}, { Kit.corner(10), new("UIStroke", { Color = INK, Thickness = 5 }) })
	local u = Kit.label("UNIVERSE", 58, Kit.BANGERS, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(20, 68), Rotation = -3, ZIndex = 33, TextColor3 = INK, Parent = logo })
	;(u:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1

	-- falling snow (fat flakes with ink rims — comic style)
	self.flakes = {}
	for i = 1, 18 do
		local s = rng:NextInteger(6, 11)
		local f = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s, s), ZIndex = 40, Parent = root }, {
			Kit.corner(), new("UIStroke", { Color = rgb(150, 190, 240), Thickness = 1.5, Transparency = 0.4 }),
		})
		self.flakes[i] = { f = f, x = rng:NextNumber(), y = rng:NextNumber(), v = 0.04 + s * 0.004, ph = rng:NextNumber(0, 6.28) }
	end
	self.born2 = if self.preview then -100 else os.clock()
end

local function backOut(u: number): number
	local c1 = 2.2
	return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2
end

function V.step(self: any, t: number, dt: number, W: number, H: number)
	local age = os.clock() - self.born2
	self.dots.Position = UDim2.fromOffset(-((t * 12) % 80), -((t * 6) % 80))
	-- speed lines pulse outwards from the logo
	local cx, cy = W / 2, H * 0.47
	for _, l in self.lines do
		local u = (t * 0.6 + l.ph) % 1
		local r = 300 + u * 420
		l.f.Position = UDim2.fromOffset(cx + math.cos(l.a) * r, cy + math.sin(l.a) * r * 0.62)
		l.f.BackgroundTransparency = 0.5 + 0.5 * u
	end
	-- plates: slide in from their side at start (staggered), then bob; one plate «pops» per beat
	local beat = math.floor(t / BEAT)
	local bu = (t % BEAT) / BEAT
	for i, pl in self.plates do
		local p = pl.p
		local inU = math.clamp((age - 0.1 - i * 0.08) / 0.45, 0, 1)
		local fromX = if p[1] < 0.5 then -0.4 else 1.4
		local x = fromX + (p[1] - fromX) * backOut(inU)
		-- keep plates inside the screen edge on wide phones: pin by their outer edge to the screen side
		local px = x * W
		pl.f.Position = UDim2.fromOffset(px, p[2] * H + math.sin(t * 1.6 + i) * 6)
		local hit = (beat % #self.plates) + 1 == i
		local pop = if hit then math.max(0, 1 - bu * 2.2) else 0
		pl.s.Scale = 1 + pop * 0.06
		pl.burst.Rotation = t * 25 * (if i % 2 == 0 then -1 else 1)
		for j, ic in pl.icons do
			ic.s.Scale = 1 + (if hit and j == 1 + (beat // #self.plates) % 2 then pop * 0.18 else 0) + math.sin(t * 2 + i + j) * 0.02
		end
	end
	-- logo: punch in, then bounce on every beat
	local lu = math.clamp(age / 0.5, 0, 1)
	local bounce = math.max(0, 1 - bu * 3) * 0.035
	self.logoScale.Scale = (0.3 + 0.7 * backOut(lu)) * (1 + bounce)
	self.logo.Position = UDim2.fromOffset(cx, H * 0.43 + math.sin(t * 1.5) * 4)
	self.logo.Rotation = -7 + math.sin(t * 1.2) * 1.5
	-- bar: stripes run, block pulses on the beat, bubble wobbles
	if self.stripeRow then
		self.stripeRow.Position = UDim2.fromOffset(-((t * 60) % 44), 0)
		self.blockScale.Scale = 1 + math.max(0, 1 - bu * 3) * 0.025
		self.bubble.Rotation = math.sin(t * 2) * 1.2
	end
	-- snow
	for _, s in self.flakes do
		s.y += s.v * dt
		if s.y > 1.05 then
			s.y, s.x = -0.05, math.random()
		end
		s.f.Position = UDim2.fromScale(s.x + math.sin(t * 1.3 + s.ph) * 0.012, s.y)
	end
end

function V.complete(self: any)
	self.fill.BackgroundColor3 = WHITE
end

return V
