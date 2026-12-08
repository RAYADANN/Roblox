local SS = game:GetService("ServerStorage")
local root = SS:FindFirstChild("Lobby_v2")
local KIT = root:FindFirstChild("_Kit")
local IMG = {}
for _, k in { "tile", "glow", "padring", "beam" } do IMG[k] = root:GetAttribute("img_" .. k) end
local function rgb(h) return Color3.fromHex(h) end
local function P(parent, name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = typeof(color) == "string" and rgb(color) or color
	p.Material = mat or Enum.Material.SmoothPlastic; p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false; p.CanQuery = false; p.CanTouch = false
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end
local function M(parent, kitName, size, cf, color, mat, name)
	local m = KIT[kitName]:Clone()
	m.Name = name or kitName; m.Size = size; m.CFrame = cf
	m.Color = typeof(color) == "string" and rgb(color) or color
	m.Material = mat or Enum.Material.SmoothPlastic; m.Anchored = true
	m.CastShadow = false; m.CanQuery = false; m.CanTouch = false
	m.Parent = parent
	return m
end
local function F(parent, name) local f = Instance.new("Model"); f.Name = name; f.Parent = parent; return f end
local function light(parent, kind, color, range, bright, props)
	local l = Instance.new(kind); l.Color = typeof(color) == "string" and rgb(color) or color
	l.Range = range; l.Brightness = bright; l.Shadows = false
	for k, v in props or {} do l[k] = v end
	l.Parent = parent; return l
end
local function decal(part, face, img, color, transp)
	local d = Instance.new("Decal"); d.Texture = img; d.Face = face
	d.Color3 = typeof(color) == "string" and rgb(color) or color; d.Transparency = transp or 0
	d.Parent = part; return d
end
-- vertical disc (cylinder axis = Y)
local function disc(parent, name, dia, h, cfAt, color, mat)
	return P(parent, name, Vector3.new(h, dia, dia), cfAt * CFrame.Angles(0, 0, math.rad(90)), color, mat, Enum.PartType.Cylinder)
end
local function sgui(part, face, ppS)
	local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppS or 40; g.LightInfluence = 0; g.Brightness = 1.6; g.AlwaysOnTop = false; g.Parent = part; return g
end
local function label(parent, text, pos, size, color, font, stroke, strokeColor, xa)
	local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Text = text
	t.Position = pos; t.Size = size; t.TextScaled = true; t.Font = font or Enum.Font.FredokaOne
	t.TextColor3 = typeof(color) == "string" and rgb(color) or color
	t.TextXAlignment = xa or Enum.TextXAlignment.Center
	if stroke then local s = Instance.new("UIStroke"); s.Thickness = stroke; s.Color = typeof(strokeColor) == "string" and rgb(strokeColor) or strokeColor; s.LineJoinMode = Enum.LineJoinMode.Round; s.Parent = t end
	t.Parent = parent; return t
end
local function frame(parent, pos, size, color, transp, corner)
	local f = Instance.new("Frame"); f.Position = pos; f.Size = size; f.BorderSizePixel = 0
	f.BackgroundColor3 = typeof(color) == "string" and rgb(color) or color; f.BackgroundTransparency = transp or 0
	if corner then local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, corner); c.Parent = f end
	f.Parent = parent; return f
end
local function knife(parent, id, scale, cf, name)
	local src = game.ReplicatedStorage.Assets.Knives:FindFirstChild(id)
	local m = src:Clone(); m.Name = name or ("Knife_" .. id)
	m:ScaleTo(m:GetScale() * scale)
	m:PivotTo(cf)
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false; d.CastShadow = false end end
	m.Parent = parent; return m
end
