--!nocheck
-- tools/build_lobby.luau — лобби у подножия (level-designer, 09.11). Пересборка: вставить целиком в execute_luau (Edit).
-- Лобби: z -110..120, x -120..120, верх площадки y=1. Гора (Zone1) начинается на z>120 и уходит вверх по +z.
-- Выкат с финиша Zone1 приходит в центр северного края (x=0, z=120), центральная полоса x∈[-30,30] свободна.
local CS = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local W = workspace
local old = W:FindFirstChild("Lobby"); if old then
	local sp = old:FindFirstChild("SpawnLocation"); if sp then sp.Parent = W end
	old:Destroy()
end
local Lobby = Instance.new("Model"); Lobby.Name = "Lobby"; Lobby.Parent = W
local C = {
	Snow = Color3.fromRGB(244, 248, 252), SnowShade = Color3.fromRGB(226, 236, 246), Path = Color3.fromRGB(184, 180, 200),
	Path2 = Color3.fromRGB(168, 164, 186), Rock = Color3.fromRGB(160, 80, 63), Wood = Color3.fromRGB(150, 105, 70),
	Boost = Color3.fromRGB(255, 140, 26), Blue = Color3.fromRGB(47, 140, 255), Grey = Color3.fromRGB(150, 150, 165),
	Pine = Color3.fromRGB(47, 107, 58), Trunk = Color3.fromRGB(107, 74, 47),
}
local FACES = { "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface" }
local function part(size, cf, color, parent, name, cls)
	local p = Instance.new(cls or "Part"); p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = Enum.Material.Plastic; for _, f in FACES do p[f] = Enum.SurfaceType.Studs end
	p.Name = name; p.Parent = parent; return p
end
local function sign(p, face, text, bg)
	local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 20; g.LightInfluence = 0.2; g.Parent = p
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = text; t.TextScaled = true
	t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.new(1, 1, 1); t.Parent = g
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0.06, 0); pad.PaddingRight = UDim.new(0.06, 0); pad.PaddingTop = UDim.new(0.1, 0); pad.PaddingBottom = UDim.new(0.1, 0); pad.Parent = t
	local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = Color3.fromRGB(30, 40, 60); s.Parent = t
end
-- указатель: плашка на двух столбах, смотрит на точку look
local function board(parent, pos, look, w, text, color)
	local cf = CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z))
	for side = -1, 1, 2 do part(Vector3.new(1.5, 10, 1.5), cf * CFrame.new(side * (w / 2 - 1), 5, 0), C.Wood, parent, "Post") end
	local b = part(Vector3.new(w, 5, 1), cf * CFrame.new(0, 10, 0), color, parent, "Sign")
	sign(b, Enum.NormalId.Front, text); return b
end
local SPAWN = Vector3.new(0, 1, -55)

-- площадка: снег + дорожки
local ground = Instance.new("Folder"); ground.Name = "Ground"; ground.Parent = Lobby
part(Vector3.new(240, 2, 232), CFrame.new(0, 0, 4), C.Snow, ground, "Plaza")
part(Vector3.new(60, 0.4, 232), CFrame.new(0, 1.2, 4), C.Path, ground, "MainPath")       -- центр (выкат)
part(Vector3.new(180, 0.4, 26), CFrame.new(0, 1.2, -55), C.Path, ground, "CrossPath")   -- поперёк через спавн
-- борта-сугробы по периметру (кроме северного края — там гора/выкат)
for _, d in { { Vector3.new(4, 4, 232), Vector3.new(-122, 2, 4) }, { Vector3.new(4, 4, 232), Vector3.new(122, 2, 4) }, { Vector3.new(248, 4, 4), Vector3.new(0, 2, -114) } } do
	part(d[1], CFrame.new(d[2]), C.SnowShade, ground, "Rim")
end

-- спавн
local sp = W:FindFirstChild("SpawnLocation")
if sp then
	sp.Parent = Lobby; sp.Anchored = true; sp.Size = Vector3.new(14, 1, 14)
	sp.CFrame = CFrame.lookAt(SPAWN + Vector3.new(0, 1, 0), SPAWN + Vector3.new(0, 1, 100))
	sp.Color = C.Blue; sp.Material = Enum.Material.Plastic; sp.TopSurface = Enum.SurfaceType.Studs
	local dec = sp:FindFirstChildOfClass("Decal"); if dec then dec.Transparency = 0.6 end
end

-- площадки-основания под точки интереса
local function station(name, tag, attrs, center, size, color, label, signColor)
	local m = Instance.new("Model"); m.Name = name; m.Parent = Lobby
	local base = part(Vector3.new(size.X, 1, size.Y), CFrame.new(center + Vector3.new(0, 1.5, 0)), color, m, "Base")
	CS:AddTag(base, tag)
	for k, v in attrs do base:SetAttribute(k, v) end
	local edge = part(Vector3.new(size.X + 2, 0.6, size.Y + 2), CFrame.new(center + Vector3.new(0, 1.2, 0)), C.Path2, m, "Edge")
	board(m, center + Vector3.new(0, 2, 0) + (center - SPAWN).Unit * (size.Y / 2 - 2) * Vector3.new(1, 0, 1), SPAWN, math.min(size.X - 4, 22), label, signColor)
	return m, base
end
-- ворота участков (подъёмники) — северо-запад, рядом с горой
local function liftGate(zone, center, open, text)
	local m, base = station("Lift" .. zone, "LobbyStart", { Zone = zone, Locked = not open }, center, Vector2.new(26, 22), open and C.Path or C.Grey, text, open and C.Boost or C.Grey)
	local cf = CFrame.lookAt(center, Vector3.new(SPAWN.X, center.Y, SPAWN.Z))
	local col = open and C.Boost or C.Grey
	for side = -1, 1, 2 do part(Vector3.new(3, 18, 3), cf * CFrame.new(side * 10, 11, 4), col, m, "GatePillar") end
	local top = part(Vector3.new(24, 4, 3), cf * CFrame.new(0, 21, 4), col, m, "GateBeam")
	sign(top, Enum.NormalId.Front, open and "RIDE" or "LOCKED")
	-- триггер (невидимый объём в проёме ворот) — код слушает Touched по тегу LobbyStart
	local trig = part(Vector3.new(17, 10, 4), cf * CFrame.new(0, 7, 4), Color3.new(1, 1, 1), m, "Trigger")
	trig.Transparency = 1; trig.CanCollide = false; trig.CanQuery = false; trig.CastShadow = false
	CS:AddTag(trig, "LobbyStart"); trig:SetAttribute("Zone", zone); trig:SetAttribute("Locked", not open)
	CS:RemoveTag(base, "LobbyStart") -- тег — только на триггере (одна точка на зону)
	base:SetAttribute("Zone", nil); base:SetAttribute("Locked", nil)
	return m
end
liftGate(1, Vector3.new(-62, 0, 78), true, "BUNNY SLOPE")
liftGate(2, Vector3.new(-92, 0, 30), false, "PINE RIDGE")
liftGate(3, Vector3.new(-92, 0, -14), false, "ICE CANYON")

-- магазины и прочее — восток
station("BoardShop", "BoardShop", {}, Vector3.new(66, 0, 62), Vector2.new(36, 28), C.Path, "BOARDS", C.Blue)
station("RobuxShop", "RobuxShop", {}, Vector3.new(90, 0, 10), Vector2.new(24, 22), C.Path, "SHOP", C.Boost)
station("LeaderBoard", "LeaderBoard", {}, Vector3.new(60, 0, -40), Vector2.new(26, 12), C.Path, "TOP RIDERS", C.Blue)
station("DailyReward", "DailyReward", {}, Vector3.new(-50, 0, -70), Vector2.new(16, 16), C.Path, "DAILY", C.Blue)

-- ёлки по краям площадки (кластеры по 3), не перекрывают вид на гору
local rng = Random.new(77)
local function tree(pos, sc)
	local m = Instance.new("Model"); m.Name = "Tree"; m.Parent = Lobby
	local cf = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0)
	part(Vector3.new(2.5, 6, 2.5) * sc, cf * CFrame.new(0, 3 * sc, 0), C.Trunk, m, "Trunk")
	local y = 5 * sc
	for _, wd in { 14, 10.5, 7, 3.5 } do
		part(Vector3.new(wd, 4, wd) * sc, cf * CFrame.new(0, y + 2 * sc, 0), C.Pine, m, "Crown")
		part(Vector3.new(wd - 1.5, 0.8, wd - 1.5) * sc, cf * CFrame.new(0, y + 4.4 * sc, 0), C.Snow, m, "Cap")
		y += 4 * sc
	end
end
for _, c in { Vector3.new(-108, 1, -98), Vector3.new(108, 1, -98), Vector3.new(-110, 1, 104), Vector3.new(110, 1, 104), Vector3.new(0, 1, -104), Vector3.new(110, 1, -50) } do
	tree(c, 1.3); tree(c + Vector3.new(rng:NextNumber(-12, -8), 0, rng:NextNumber(6, 10)), 0.9); tree(c + Vector3.new(rng:NextNumber(8, 12), 0, rng:NextNumber(-10, -6)), 0.65)
end

-- свет: светлый снежный день
Lighting.ClockTime = 13.5; Lighting.Brightness = 3; Lighting.GeographicLatitude = 35
Lighting.Ambient = Color3.fromRGB(120, 130, 150); Lighting.OutdoorAmbient = Color3.fromRGB(150, 165, 190)
Lighting.EnvironmentDiffuseScale = 0.6; Lighting.EnvironmentSpecularScale = 0.4
Lighting.ExposureCompensation = 0.1
local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
atm.Density = 0.28; atm.Offset = 0.15; atm.Color = Color3.fromRGB(205, 225, 245); atm.Decay = Color3.fromRGB(150, 185, 225); atm.Glare = 0.2; atm.Haze = 1.2
local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect"); if dof then dof.Enabled = false end
local bloom = Lighting:FindFirstChildOfClass("BloomEffect"); if bloom then bloom.Intensity = 0.5; bloom.Threshold = 1.5; bloom.Size = 24 end
local cc = Lighting:FindFirstChild("SnowCC") or Instance.new("ColorCorrectionEffect"); cc.Name = "SnowCC"; cc.Parent = Lighting
cc.Brightness = 0.02; cc.Contrast = 0.08; cc.Saturation = 0.12; cc.TintColor = Color3.fromRGB(250, 252, 255)

-- Baseplate: остаётся (с Texture), снежный цвет — это земля долины вокруг лобби
local bp = W:FindFirstChild("Baseplate")
if bp then bp.Color = C.SnowShade end
local n = 0; for _, d in Lobby:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return "lobby parts " .. n
