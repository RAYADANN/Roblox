--!strict
-- Loading.Kit (loading v3, 12.11): shared UI-shape helpers for the loading screen variants (no images, Frames only).
local Kit = {}

local rgb = Color3.fromRGB
Kit.rgb = rgb
Kit.WHITE = Color3.new(1, 1, 1)
Kit.INK = rgb(20, 20, 45)
Kit.FREDOKA = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)
Kit.LUCKIEST = Font.new("rbxasset://fonts/families/LuckiestGuy.json", Enum.FontWeight.Regular)
Kit.BANGERS = Font.new("rbxasset://fonts/families/Bangers.json", Enum.FontWeight.Regular)

function Kit.new(class: string, props: { [string]: any }, children: { Instance }?): any
	local o = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = o
	end
	if props.Parent then
		o.Parent = props.Parent
	end
	return o
end
local new = Kit.new

function Kit.corner(r: number?): UICorner
	return new("UICorner", { CornerRadius = if r then UDim.new(0, r) else UDim.new(1, 0) })
end

function Kit.colorSeq(points: { { any } }): ColorSequence
	local kp = {}
	for _, p in points do
		table.insert(kp, ColorSequenceKeypoint.new(p[1], p[2]))
	end
	return ColorSequence.new(kp)
end

function Kit.numSeq(points: { { number } }): NumberSequence
	local kp = {}
	for _, p in points do
		table.insert(kp, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(kp)
end

-- evenly spread colours → gradient
function Kit.spread(colors: { Color3 }): ColorSequence
	local kp = {}
	for i, c in colors do
		table.insert(kp, { (i - 1) / math.max(1, #colors - 1), c })
	end
	if #colors == 1 then
		table.insert(kp, { 1, colors[1] })
	end
	return Kit.colorSeq(kp)
end

-- text with a round ink outline (auto width)
function Kit.label(text: string, size: number, font: Font, props: { [string]: any }?): TextLabel
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = font,
		Text = text,
		TextSize = size,
		TextColor3 = Kit.WHITE,
		Size = UDim2.fromOffset(0, size + 6),
		AutomaticSize = Enum.AutomaticSize.X,
	}, { new("UIStroke", { Color = Kit.INK, Thickness = math.max(2, size / 12), LineJoinMode = Enum.LineJoinMode.Round }) })
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end

-- circle of a given design-px diameter (or scale of the parent's height with rel = true)
function Kit.circle(parent: Instance, d: number, color: Color3, props: { [string]: any }?, rel: boolean?): Frame
	local f = new("Frame", {
		BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Size = if rel then UDim2.fromScale(d, d) else UDim2.fromOffset(d, d),
		SizeConstraint = if rel then Enum.SizeConstraint.RelativeYY else Enum.SizeConstraint.RelativeXY,
		Parent = parent,
	}, { Kit.corner() })
	for k, v in props or {} do
		(f :: any)[k] = v
	end
	return f
end

-- a snowboard deck: pill with a gradient + rim
function Kit.board(w: number, h: number, colors: { Color3 }, rim: Color3?, rimT: number?): Frame
	return new("Frame", { BackgroundColor3 = Kit.WHITE, Size = UDim2.fromOffset(w, h), BorderSizePixel = 0 }, {
		Kit.corner(),
		new("UIStroke", { Color = rim or Kit.INK, Thickness = rimT or 2.5 }),
		new("UIGradient", { Color = Kit.spread(colors) }),
	})
end

-- big title with a fake 3D extrusion: `depth` dark copies stepped down-right under a gradient top face.
-- Returns holder (zero-size, centred on its Position: move/scale/rotate the holder) and the top label.
function Kit.extruded(parent: Instance, text: string, size: number, font: Font, o: {
	depth: number, step: Vector2, side: Color3, face: { Color3 }, stroke: number?, ink: Color3?, z: number,
}): (Frame, TextLabel)
	local holder = new("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 0), ZIndex = o.z, Parent = parent,
	})
	local ink = o.ink or Kit.INK
	local sw = o.stroke or math.max(3, size / 11)
	for i = o.depth, 1, -1 do
		local l = Kit.label(text, size, font, {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(o.step.X * i, o.step.Y * i), ZIndex = o.z,
			TextColor3 = o.side, Parent = holder,
		})
		local st = l:FindFirstChildOfClass("UIStroke") :: UIStroke
		st.Thickness = sw
		st.Color = ink
	end
	local top = Kit.label(text, size, font, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = o.z + 1, Parent = holder })
	local ts = top:FindFirstChildOfClass("UIStroke") :: UIStroke
	ts.Thickness = sw
	ts.Color = ink
	new("UIGradient", { Rotation = 90, Color = Kit.spread(o.face), Parent = top })
	return holder, top
end

-- rider silhouette on a board, built around a 100×100 box whose bottom-centre is the board contact point
function Kit.rider(parent: Instance, z: number, c: { body: Color3, rim: Color3, rimT: number?, scarf: Color3, deck: { Color3 }, jacket: Color3? }): (Frame, Frame)
	local box = new("Frame", {
		Name = "Rider", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(100, 100), ZIndex = z, Parent = parent,
	})
	local function part(size: Vector2, pos: Vector2, rot: number, r: number?, col: Color3?): Frame
		return new("Frame", {
			BackgroundColor3 = col or c.body, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size.X, size.Y),
			Position = UDim2.fromOffset(pos.X, pos.Y), Rotation = rot, ZIndex = z, Parent = box,
		}, { Kit.corner(r), new("UIStroke", { Color = c.rim, Thickness = c.rimT or 1.5, Transparency = 0.15 }) })
	end
	part(Vector2.new(10, 30), Vector2.new(36, 78), 24) -- back leg
	part(Vector2.new(10, 30), Vector2.new(62, 78), -24) -- front leg
	part(Vector2.new(20, 34), Vector2.new(49, 50), -12, 8, c.jacket) -- torso
	part(Vector2.new(58, 8), Vector2.new(50, 42), -14, nil, c.jacket) -- arms
	part(Vector2.new(19, 19), Vector2.new(53, 24), 0) -- head
	local scarf = new("Frame", {
		BackgroundColor3 = c.scarf, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(20, 6),
		Position = UDim2.fromOffset(46, 36), Rotation = 10, ZIndex = z, Parent = box,
	}, { Kit.corner() })
	local deck = Kit.board(92, 12, c.deck, c.rim, 2)
	deck.AnchorPoint = Vector2.new(0.5, 1)
	deck.Position = UDim2.fromOffset(50, 100)
	deck.ZIndex = z
	deck.Parent = box
	return box, scarf
end

-- 8-point star (two squares) — sparkles, bursts
function Kit.star(parent: Instance, d: number, color: Color3, z: number, stroke: Color3?, strokeT: number?): Frame
	local holder = new("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(d, d), ZIndex = z, Parent = parent,
	})
	for i = 0, 1 do
		local sq = new("Frame", {
			BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.72, 0.72), Rotation = i * 45, ZIndex = z, Parent = holder,
		})
		if stroke then
			new("UIStroke", { Color = stroke, Thickness = strokeT or 3, LineJoinMode = Enum.LineJoinMode.Miter, Parent = sq })
		end
	end
	return holder
end

-- thin 4-point twinkle (cross of two slim diamonds)
function Kit.twinkle(parent: Instance, d: number, color: Color3, z: number): Frame
	local holder = new("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(d, d), ZIndex = z, Parent = parent,
	})
	for i = 0, 1 do
		new("Frame", {
			BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(if i == 0 then 0.16 else 1, if i == 0 then 1 else 0.16), ZIndex = z, Parent = holder,
		}, { Kit.corner() })
	end
	return holder
end

-- sticker logo word (variant D, cutscene overlay): ink outer line + thick white sticker edge + gradient face
function Kit.sticker(parent: Instance, text: string, size: number, face: { Color3 }, ink: Color3, z: number?): (Frame, TextLabel)
	local zi = z or 30
	local h = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 0), ZIndex = zi, Parent = parent })
	for _, layer in { { 22, ink, Vector2.new(0, 7) }, { 22, ink, Vector2.zero }, { 13, Kit.WHITE, Vector2.zero } } do
		local l = Kit.label(text, size, Kit.LUCKIEST, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(layer[3].X, layer[3].Y), ZIndex = zi, TextColor3 = layer[2], Parent = h })
		local st = l:FindFirstChildOfClass("UIStroke") :: UIStroke
		st.Thickness, st.Color = layer[1], layer[2]
	end
	local top = Kit.label(text, size, Kit.LUCKIEST, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = zi + 1, Parent = h })
	local ts = top:FindFirstChildOfClass("UIStroke") :: UIStroke
	ts.Thickness, ts.Color = 4, ink
	new("UIGradient", { Rotation = 90, Color = Kit.spread(face), Parent = top })
	return h, top
end

return Kit
