--!strict
-- Variant D «BOARD SHOWCASE» (loading v4, 17.11): our real board icons (product renders already in Roblox) ride a
-- tilted conveyor through a spotlight, the card in the spotlight grows and shows its name. Sticker logo on top
-- (Grow a Garden 2026: sticker-logo + coloured tip + THICK bar with the counter inside), deep violet → magenta stage.
-- Light: ~150 objects, images = 8 product icons (docs/products.md «Иконки 15.11»), one Heartbeat (Screen), no 3D.
local ContentProvider = game:GetService("ContentProvider")
local Kit = require(script.Parent.Parent.Kit)
local new, rgb, WHITE = Kit.new, Kit.rgb, Kit.WHITE

local INK = rgb(30, 10, 60)
local V = {}

V.theme = {
	font = Kit.FREDOKA,
	ink = INK,
	status = WHITE,
	percent = WHITE,
	tip = rgb(255, 232, 120),
	barBg = rgb(36, 12, 70),
	barBgT = 0,
	barStroke = WHITE,
	barStrokeT = 4,
	barH = 50,
	barPad = 5,
	barCorner = 16,
	fill = { rgb(150, 255, 230), rgb(70, 220, 255), rgb(40, 150, 255) },
	slider = { WHITE },
	pos = UDim2.fromScale(0.5, 0.86),
	width = 660,
	percentSize = 30,
	tipSize = 28,
	percentFmt = "LOADING  %d%%",
	readyText = "LET'S RIDE!",
}

-- product icons (square renders with their own backdrop) + display names
local CARDS = {
	{ "rbxassetid://82911586603065", "CELESTIAL" },
	{ "rbxassetid://98937394445122", "COMET" },
	{ "rbxassetid://74091494173753", "NEON VIPER" },
	{ "rbxassetid://121048336336047", "PHANTOM" },
	{ "rbxassetid://111115859593428", "AURORA" },
	{ "rbxassetid://107539299301084", "TIGER" },
	{ "rbxassetid://95970861662261", "NEON TRAIL" },
	{ "rbxassetid://102281057800968", "VOID TRAIL" },
}
local CARD, GAP = 176, 54 -- design px
local SPEED = 70 -- px / s along the belt
local BELT_Y, BELT_ROT = 0.535, -6

function V.layout(self: any, block: Frame)
	-- GaG: % inside the thick bar, coloured tip ABOVE the bar, no status line
	self.status.Visible = false
	local p = self.percent :: TextLabel
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Position = UDim2.fromScale(0.5, 0.5)
	p.ZIndex = 66
	p.Parent = self.track
	self.track.Position = UDim2.fromOffset(0, 40)
	local tip = self.tipText :: TextLabel
	tip.Position = UDim2.new(0.5, 0, 0, -2)
	tip.Size = UDim2.fromOffset(900, 0)
	block.Size = UDim2.fromOffset(660, 90)
end

function V.build(self: any, root: Frame, content: Frame)
	-- stage: violet top → magenta bottom
	local bg = new("Frame", { Name = "Stage", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = root })
	new("UIGradient", { Rotation = 90, Color = Kit.colorSeq({ { 0, rgb(38, 14, 100) }, { 0.5, rgb(104, 30, 170) }, { 1, rgb(196, 46, 156) } }), Parent = bg })
	-- slow diagonal light bands (conveyor feel)
	self.bands = {}
	for i = 1, 5 do
		local b = new("Frame", {
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, 70 + i * 22, 3, 0), Rotation = 24, ZIndex = 2, Parent = content,
		})
		self.bands[i] = { f = b, o = i / 5 }
	end
	-- spotlight glow in the centre of the belt
	self.glow = {}
	for i, g in { { 560, 0.9, rgb(255, 140, 240) }, { 400, 0.8, rgb(255, 200, 250) }, { 250, 0.72, WHITE } } do
		self.glow[i] = Kit.circle(content, g[1], g[3], { Position = UDim2.fromScale(0.5, BELT_Y), BackgroundTransparency = g[2], ZIndex = 3 })
	end
	-- belt rail (dark strip under the cards)
	local rail = new("Frame", {
		Name = "Rail", BackgroundColor3 = rgb(24, 6, 50), BackgroundTransparency = 0.45, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, BELT_Y), Size = UDim2.new(2, 0, 0, CARD * 0.62), Rotation = BELT_ROT, ZIndex = 4, Parent = content,
	})
	new("UIStroke", { Color = rgb(255, 150, 240), Thickness = 3, Transparency = 0.4, Parent = rail })
	-- cards
	self.cards = {}
	local imgs = {}
	for i = 1, 12 do
		local c = CARDS[(i - 1) % #CARDS + 1]
		local holder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(CARD, CARD), ZIndex = 6, Parent = content })
		local sc = new("UIScale", { Parent = holder })
		new("Frame", { -- drop shadow
			BackgroundColor3 = INK, BackgroundTransparency = 0.5, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 10), Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = holder,
		}, { Kit.corner(28) })
		local img = new("ImageLabel", {
			BackgroundColor3 = rgb(80, 30, 140), BorderSizePixel = 0, Image = c[1], ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = holder,
		}, { Kit.corner(28), new("UIStroke", { Color = WHITE, Thickness = 6 }) })
		table.insert(imgs, img)
		-- shine sweep on each card
		local sh = new("UIGradient", {
			Rotation = 30, Transparency = Kit.numSeq({ { 0, 1 }, { 0.44, 1 }, { 0.5, 0.45 }, { 0.56, 1 }, { 1, 1 } }),
			Parent = new("Frame", { BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = img }, { Kit.corner(28) }),
		})
		self.cards[i] = { f = holder, s = sc, sh = sh, name = c[2], idx = i - 1 }
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(imgs)
		end)
	end)
	-- name pill of the card in the spotlight
	local pill = new("Frame", {
		BackgroundColor3 = rgb(255, 214, 70), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X, ZIndex = 20, Parent = content,
	}, {
		Kit.corner(), new("UIStroke", { Color = INK, Thickness = 4 }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }),
	})
	self.pillText = Kit.label("", 30, Kit.LUCKIEST, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 2), ZIndex = 21, TextColor3 = INK, Parent = pill })
	;(self.pillText:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1
	self.pill = pill
	self.pillScale = new("UIScale", { Parent = pill })
	self.lastName = ""
	self.pillAt = -10

	-- sparkles
	self.sparks = {}
	local rng = Random.new(11)
	for i = 1, 14 do
		local s = Kit.twinkle(content, 24, if i % 3 == 0 then rgb(255, 230, 120) else WHITE, 5)
		self.sparks[i] = { f = s, x = rng:NextNumber(0.03, 0.97), y = rng:NextNumber(0.05, 0.95), ph = rng:NextNumber(0, 6.28), sp = rng:NextNumber(1, 2) }
	end

	-- sticker logo: ink outer line + thick white sticker edge + gradient face
	local function sticker(text: string, size: number, face: { Color3 }): (Frame, TextLabel)
		return Kit.sticker(content, text, size, face, INK, 30)
	end
	self.t1 = sticker("SNOWBOARD", 96, { rgb(170, 245, 255), rgb(70, 190, 255), rgb(40, 110, 240) })
	self.t2 = sticker("UNIVERSE", 66, { rgb(255, 245, 140), rgb(255, 190, 50), rgb(255, 110, 60) })
	self.t1s = new("UIScale", { Parent = self.t1 })
	self.t2s = new("UIScale", { Parent = self.t2 })
	-- little board badge between the words (our board icon as the «garden sprout» of the logo)
	local badge = new("ImageLabel", {
		BackgroundColor3 = rgb(90, 30, 150), BorderSizePixel = 0, Image = CARDS[1][1], ScaleType = Enum.ScaleType.Crop, AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(78, 78), ZIndex = 33, Parent = content,
	}, { Kit.corner(20), new("UIStroke", { Color = INK, Thickness = 4 }) })
	self.badge = badge
	if not self.preview then
		self.t1s.Scale, self.t2s.Scale = 0.3, 0.3
		self.intro = os.clock()
	end
end

local function backOut(u: number): number
	local c1 = 1.70158
	return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2
end

function V.step(self: any, t: number, dt: number, W: number, H: number)
	-- bands drift right
	for _, b in self.bands do
		local x = ((b.o + t * 0.03) % 1.2) - 0.1
		b.f.Position = UDim2.fromScale(x, 0.5)
	end
	for i, g in self.glow do
		local d = ({ 560, 400, 250 })[i] * (1 + math.sin(t * 2 + i) * 0.04)
		g.Size = UDim2.fromOffset(d, d)
	end
	-- belt: cards move left along a tilted line through the centre; spotlight scale near the middle
	local step = CARD + GAP
	local n = #self.cards
	local span = step * n
	local cx, cy = W / 2, H * BELT_Y
	local ang = math.rad(BELT_ROT)
	local best, bestD = nil, math.huge
	for _, c in self.cards do
		local s = ((c.idx * step - t * SPEED) % span) - span / 2 -- along the belt, centred
		local x, y = cx + s * math.cos(ang), cy + s * math.sin(ang)
		local d = math.abs(s)
		local k = math.clamp(1 - d / (step * 1.1), 0, 1)
		k = k * k * (3 - 2 * k)
		c.f.Position = UDim2.fromOffset(x, y - k * 18 + math.sin(t * 3 + c.idx) * 3)
		c.f.Rotation = BELT_ROT + (1 - k) * (if s < 0 then -4 else 4)
		c.s.Scale = 0.86 + k * 0.44
		local front = k > 0.5
		if front ~= c.front then -- re-layer only when it changes
			c.front = front
			local z = if front then 12 else 6
			for _, d2 in c.f:GetDescendants() do
				if d2:IsA("GuiObject") then
					d2.ZIndex = z + (if d2:IsA("ImageLabel") then 1 elseif d2.Parent ~= c.f then 2 else 0)
				end
			end
		end
		c.sh.Offset = Vector2.new(((t * 0.5 + c.idx * 0.13) % 1.6) - 0.8, 0)
		if d < bestD then
			best, bestD = c, d
		end
	end
	-- name pill under the spotlight card
	if best and not self.done and best.name ~= self.lastName then
		self.lastName = best.name
		self.pillText.Text = best.name
		self.pillAt = if self.preview then t - 1 else t
	end
	local pu = math.clamp((t - self.pillAt) / 0.3, 0, 1)
	self.pillScale.Scale = 0.6 + 0.4 * backOut(pu)
	self.pill.Position = UDim2.new(0.5, 0, BELT_Y, CARD * 0.66 + 26)
	self.pill.Rotation = BELT_ROT * 0.5
	-- sparkles
	for _, s in self.sparks do
		local tw = 0.5 + 0.5 * math.sin(t * s.sp * 2 + s.ph)
		s.f.Position = UDim2.fromScale(s.x, s.y)
		s.f.Size = UDim2.fromOffset(6 + 18 * tw, 6 + 18 * tw)
		s.f.Rotation = t * 30
	end
	-- logo: wobble like a sticker, punch-in at start
	self.t1.Position = UDim2.new(0.5, 0, 0.135, math.sin(t * 1.4) * 3)
	self.t2.Position = UDim2.new(0.5, 30, 0.262, math.sin(t * 1.4 + 0.7) * 3)
	self.t1.Rotation = -3 + math.sin(t * 1.1) * 1.2
	self.t2.Rotation = -3 + math.sin(t * 1.1 + 0.5) * 1.2
	self.badge.Position = UDim2.new(0.5, -262, 0.272, math.sin(t * 2) * 4)
	self.badge.Rotation = -14 + math.sin(t * 2.4) * 6
	if self.intro then
		local u = math.clamp((os.clock() - self.intro) / 0.5, 0, 1)
		local u2 = math.clamp((os.clock() - self.intro - 0.12) / 0.5, 0, 1)
		self.t1s.Scale = 0.3 + 0.7 * backOut(u)
		self.t2s.Scale = 0.3 + 0.7 * backOut(u2)
		if u2 >= 1 then
			self.intro = nil
		end
	end
end

function V.complete(self: any)
	self.done = true
	self.pillText.Text = "LET'S GO!"
	self.pillAt = os.clock()
end

return V
