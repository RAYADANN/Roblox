-- lobby_v3 BladeHub: общая библиотека сборки (вставляется в начало каждого шага execute_luau)
local SS = game:GetService("ServerStorage")
local store = SS:FindFirstChild("Lobby_v2")
local O = CFrame.new(6000, 1500, 0) -- центр подиума (пол y=0)
local IMG = {
	tile = "rbxassetid://71489111435591", wall = "rbxassetid://139424940349482", emblem = "rbxassetid://80930739249696",
	chevron = "rbxassetid://123319024059103", grid = "rbxassetid://132135478107514",
	glow = "rbxassetid://75205968507181", padring = "rbxassetid://70528149814400", beam = "rbxassetid://109134380434167",
}
local C = function(h) return Color3.fromHex(h) end
local PAL = {
	floor = C("#3E4963"), floorIn = C("#4A5675"), wall = C("#D5DCE7"), wallDark = C("#2B3350"), pillar = C("#EEF2F8"),
	trim = C("#5F6E8E"), navy = C("#1C2540"), cyan = C("#3AD5FF"), blue = C("#2F7CFF"), red = C("#E0283A"),
	yellow = C("#FFC21A"), white = C("#FFFFFF"), ceil = C("#E3E8F0"),
}
local hub = workspace:FindFirstChild("BladeHub") -- сборка в Workspace, по готовности переносится в ServerStorage.Lobby_v2.BladeHub
local function grp(parent, name)
	local g = parent:FindFirstChild(name)
	if not g then g = Instance.new("Model"); g.Name = name; g.Parent = parent end
	return g
end
local function P(parent, name, size, cf, color, mat, opt)
	opt = opt or {}
	local p = Instance.new("Part")
	p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = O * cf; p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if opt.shape then p.Shape = opt.shape end
	p.CanCollide = opt.collide == true
	p.CanQuery = opt.collide == true
	p.CanTouch = false
	p.CastShadow = opt.shadow ~= false
	if opt.tr then p.Transparency = opt.tr end
	p.Parent = parent
	return p
end
local UP = CFrame.Angles(0, 0, math.rad(90)) -- цилиндр Roblox лежит по X → стоя
local function cyl(parent, name, d, h, pos, color, mat, opt)
	opt = opt or {}; opt.shape = Enum.PartType.Cylinder
	return P(parent, name, Vector3.new(h, d, d), CFrame.new(pos) * UP, color, mat, opt)
end
local function tex(part, id, face, su, sv, color, tr)
	local t = Instance.new("Texture")
	t.Texture = id; t.Face = face; t.StudsPerTileU = su; t.StudsPerTileV = sv
	if color then t.Color3 = color end
	t.Transparency = tr or 0
	t.Parent = part
	return t
end
local function decal(part, id, face, color, tr)
	local d = Instance.new("Decal"); d.Texture = id; d.Face = face
	if color then d.Color3 = color end
	d.Transparency = tr or 0; d.Parent = part; return d
end
local function light(part, kind, color, brightness, range, extra)
	local l = Instance.new(kind); l.Color = color; l.Brightness = brightness; l.Range = range
	l.Shadows = false
	for k, v in pairs(extra or {}) do l[k] = v end
	l.Parent = part; return l
end
local KIT = store and store:FindFirstChild("_Kit3")
local function kit(parent, name, size, cf, color, mat, opt)
	local src = KIT and KIT:FindFirstChild(name, true)
	assert(src, "kit part " .. name)
	local m = src:Clone()
	m.Anchored = true; m.Size = size; m.CFrame = O * cf; m.Color = color
	m.Material = mat or Enum.Material.SmoothPlastic
	opt = opt or {}
	m.CanCollide = opt.collide == true; m.CanQuery = opt.collide == true; m.CanTouch = false
	m.CastShadow = opt.shadow ~= false
	m.Name = opt.name or name
	m.Parent = parent
	return m
end
local function gui(part, face, ppu)
	local g = Instance.new("SurfaceGui")
	g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = ppu or 40
	g.LightInfluence = 0; g.Brightness = 1.6; g.MaxDistance = 220; g.ZOffset = 0.1
	g.Parent = part; return g
end
local function label(parent, text, pos, size, font, color, stroke, sw, anchor, xa)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1; t.Text = text; t.Position = pos; t.Size = size
	t.FontFace = font; t.TextColor3 = color; t.TextScaled = true
	t.AnchorPoint = anchor or Vector2.zero
	t.TextXAlignment = xa or Enum.TextXAlignment.Center
	if stroke then local s = Instance.new("UIStroke"); s.Color = stroke; s.Thickness = sw or 4; s.LineJoinMode = Enum.LineJoinMode.Round; s.Parent = t end
	t.Parent = parent; return t
end
local FONT_LG = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
local FONT_B = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)
