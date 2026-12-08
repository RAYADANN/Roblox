--!nocheck
-- Lobby_Kit (builder-lobby, 13.11): общий кит лобби Bike для вариантов Lobby_A/B/C (купол V2, центр (0, 2522, -3230)).
-- Использование (Edit, execute_luau):
--   local SS = game.ServerStorage._TerrainData
--   local K = require(SS.Lobby_Kit:Clone())
--   K.build("A", require(SS.Lobby_A:Clone()))   -- собрать вариант (старый с тем же именем удаляется)
--   K.switch("B")                               -- сделать активным: workspace.Lobby ↔ ServerStorage.LobbyVariants
-- Код игры ищет workspace.Lobby (LeaderBoard / StatBoards / TrackService / CharacterService), поэтому активный
-- вариант всегда называется "Lobby" (атрибут Variant = "A"/"B"/"C"); в ServerStorage.LobbyVariants лежат Lobby_<X>.
-- Локальные координаты: O = (0, 2522, -3080); +Z = к краю/спуску (мир +Z); спавн (0, 0, -40).
local CS = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local K = {}
K.Y0 = 2522
K.O = CFrame.new(0, K.Y0, -3080)
K.SPAWN = Vector3.new(0, 0, -40)

local Mt = Enum.Material
local function mat(name, fb)
	local ok, m = pcall(function()
		return Mt[name]
	end)
	return if ok and m then m else fb
end
K.M = {
	Wood = Mt.WoodPlanks, Log = Mt.Wood, Metal = Mt.Metal, Plate = Mt.DiamondPlate, Rust = Mt.CorrodedMetal,
	Fabric = Mt.Fabric, Neon = Mt.Neon, Glass = Mt.Glass, Concrete = Mt.Concrete, Rock = Mt.Rock, Slate = Mt.Slate,
	Grass = Mt.Grass, Sand = Mt.Sandstone, Plastic = Mt.SmoothPlastic, Cobble = Mt.Cobblestone, Ground = Mt.Ground,
	Rubber = mat("Rubber", Mt.SmoothPlastic), Asphalt = mat("Asphalt", Mt.Concrete), Shingle = mat("RoofShingles", Mt.Slate),
	Plaster = mat("Plaster", Mt.Concrete), Leather = mat("Leather", Mt.Fabric), Tile = mat("CeramicTiles", Mt.Concrete),
	Pebble = Mt.Pebble, Foil = Mt.Foil, Marble = Mt.Marble, Brick = Mt.Brick,
}
local rgb = Color3.fromRGB
K.C = {
	WoodL = rgb(196, 152, 104), Wood = rgb(152, 108, 70), WoodD = rgb(96, 66, 44), WoodG = rgb(132, 118, 102),
	Steel = rgb(140, 145, 152), MetalD = rgb(52, 55, 62), Black = rgb(24, 25, 28), Rubber = rgb(30, 30, 32),
	Orange = rgb(255, 120, 24), Red = rgb(200, 48, 40), Navy = rgb(22, 34, 58), Teal = rgb(24, 150, 140),
	Yellow = rgb(255, 196, 40), Straw = rgb(214, 182, 106), StrawD = rgb(170, 138, 72), Canvas = rgb(228, 216, 190),
	Cream = rgb(244, 236, 220), White = rgb(240, 240, 236), Pine = rgb(46, 84, 52), PineD = rgb(34, 64, 42),
	PineL = rgb(64, 104, 60), Trunk = rgb(92, 64, 44), Rock = rgb(124, 116, 106), RockD = rgb(92, 86, 80),
	Sand = rgb(196, 112, 72), SandL = rgb(222, 150, 98), SandD = rgb(150, 82, 56), Moss = rgb(86, 108, 58),
	Gold = rgb(255, 196, 60), Glass = rgb(160, 200, 220), Asphalt = rgb(70, 72, 76), Concrete = rgb(168, 164, 156),
	Green = rgb(60, 200, 90), Blue = rgb(40, 130, 255),
}
K.RARITY = { Common = rgb(190, 190, 190), Uncommon = rgb(80, 210, 90), Rare = rgb(50, 150, 255), Epic = rgb(176, 84, 255), Legendary = rgb(255, 170, 28), Mythic = rgb(255, 59, 92), Secret = rgb(60, 20, 80) }

-- Линии V2 (слева направо по X) → Id в PlayConfig зоны 1 (порядок PlayConfig — тоже слева направо).
K.LINES = {
	{ Id = "Cornice", Name = "ROOTS", Diff = "red", tx = -58 },
	{ Id = "Left", Name = "NORTH SHORE", Diff = "blue", tx = -30 },
	{ Id = "Center", Name = "FLOW", Diff = "green", tx = 7 },
	{ Id = "Right", Name = "DIRT JUMPS", Diff = "blue", tx = 29 },
	{ Id = "Pillows", Name = "SLOPESTYLE", Diff = "red", tx = 58 },
}
K.DIFF = { green = rgb(60, 200, 90), blue = rgb(40, 130, 255), red = rgb(230, 50, 50) }

-- Robux-велосипеды (BikeConfig Source = "Robux"). model = что ставим (у Celestial модели ещё нет).
K.PREMIUM = {
	{ Id = "NeonViper", Name = "NEON VIPER", Rarity = "Epic", Price = 199, model = "NeonViper" },
	{ Id = "RocketRider", Name = "ROCKET RIDER", Rarity = "Legendary", Price = 449, model = "RocketRider" },
	{ Id = "Phantom", Name = "PHANTOM", Rarity = "Mythic", Price = 799, model = "Phantom" },
	{ Id = "Celestial", Name = "CELESTIAL", Rarity = "Mythic", Price = 1499, model = "FrostCrystal", placeholder = true },
}
K.CASHBIKES = { "Rookie", "Dusty", "Parkline", "Mossback", "Sandstorm", "Gravity", "NeonRush", "Dragon" }

-- ── базовые ──────────────────────────────────────────────────────────────────────────────────────
function K.at(x, y, z, yaw)
	return K.O * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end
-- CFrame в точке (x,y,z), лицом (Front) к точке (tx, tz) на той же высоте
function K.face(x, y, z, tx, tz)
	local p = K.O * Vector3.new(x, y, z)
	local t = K.O * Vector3.new(tx, y, tz)
	return CFrame.lookAt(p, t)
end
function K.model(par, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = par
	return m
end
function K.folder(par, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = par
	return f
end
-- part(parent, name, size, cframe, color, material, opts{cls, shape, nocol, t, noshadow, refl})
function K.P(par, name, size, cf, color, material, o)
	local p = Instance.new(o and o.cls or "Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color or K.C.Wood
	p.Material = material or Mt.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if o then
		if o.shape then
			p.Shape = o.shape
		end
		if o.nocol then
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
		end
		if o.t then
			p.Transparency = o.t
		end
		if o.noshadow then
			p.CastShadow = false
		end
		if o.refl then
			p.Reflectance = o.refl
		end
	end
	p.Name = name
	p.Parent = par
	return p
end
local P = K.P
-- цилиндр с осью вдоль Y мира/локали cf
function K.cyl(par, name, h, d, cf, color, material, o)
	o = o or {}
	o.shape = Enum.PartType.Cylinder
	return P(par, name, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.pi / 2), color, material, o)
end
-- балка между двумя точками (мировые Vector3)
function K.beam(par, name, a, b, w, h, color, material, o)
	local len = (b - a).Magnitude
	return P(par, name, Vector3.new(w, h, len), CFrame.lookAt((a + b) / 2, b), color, material, o)
end
function K.light(part, kind, color, brightness, range, o)
	local l = Instance.new(kind or "PointLight")
	l.Color = color
	l.Brightness = brightness or 1
	l.Range = range or 16
	l.Shadows = false
	if o and o.face then
		l.Face = o.face
	end
	if o and o.angle then
		l.Angle = o.angle
	end
	l.Parent = part
	return l
end

-- ── текст ───────────────────────────────────────────────────────────────────────────────────────
-- text(part, face, text, {font, color, stroke, strokeT, bg, bgT, rot, pad, ppS, grad, light})
function K.text(part, face, text, o)
	o = o or {}
	local g = Instance.new("SurfaceGui")
	g.Name = "Text_" .. face.Name
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	-- TextScaled упирается в 100 px: для крупных табличек снижаем плотность, чтобы текст заполнял высоту
	local ps = part.Size
	local faceH = if face == Enum.NormalId.Top or face == Enum.NormalId.Bottom then ps.Z else ps.Y
	local faceW = if face == Enum.NormalId.Left or face == Enum.NormalId.Right then ps.Z else ps.X
	local textH = (if o.rot then faceW else faceH) * (1 - (o.pad or 0.1) * 1.4)
	local lines = select(2, string.gsub(text, "\n", "")) + 1
	g.PixelsPerStud = o.ppS or math.clamp(96 * lines / math.max(textH, 0.1), 3, 40)
	g.LightInfluence = o.light or 0.35
	g.Brightness = o.bright or 1
	g.MaxDistance = o.maxDist or 400
	g.Parent = part
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundTransparency = o.bg and (o.bgT or 0) or 1
	f.BackgroundColor3 = o.bg or Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.Parent = g
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	local pad = o.pad or 0.1
	if o.rot then
		t.Rotation = o.rot
		local ps = part.Size
		local w, h
		if face == Enum.NormalId.Front or face == Enum.NormalId.Back then
			w, h = ps.X, ps.Y
		elseif face == Enum.NormalId.Left or face == Enum.NormalId.Right then
			w, h = ps.Z, ps.Y
		else
			w, h = ps.X, ps.Z
		end
		t.Size = UDim2.fromScale((h / w) * (1 - pad), (w / h) * (1 - pad))
	else
		t.Size = UDim2.fromScale(1 - pad, 1 - pad * 1.4)
	end
	t.Text = text
	t.TextScaled = true
	t.Font = o.font or Enum.Font.GothamBlack
	t.TextColor3 = o.color or K.C.White
	t.Parent = f
	if o.stroke then
		local s = Instance.new("UIStroke")
		s.Color = o.stroke
		s.Thickness = o.strokeW or 3
		s.Transparency = o.strokeT or 0
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = t
	end
	if o.grad then
		local gr = Instance.new("UIGradient")
		gr.Color = ColorSequence.new(o.grad[1], o.grad[2])
		gr.Rotation = 90
		gr.Parent = t
	end
	return g, t
end
-- двусторонняя табличка
function K.text2(part, text, o)
	K.text(part, Enum.NormalId.Front, text, o)
	K.text(part, Enum.NormalId.Back, text, o)
end
-- BillboardGui (в студах). lines = { {text, color, font, scale(доля высоты)} }
function K.billboard(adornee, name, w, h, offsetY, lines, o)
	o = o or {}
	local b = Instance.new("BillboardGui")
	b.Name = name
	b.Size = UDim2.fromScale(w, h)
	b.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
	b.LightInfluence = 0
	b.MaxDistance = o.maxDist or 120
	b.AlwaysOnTop = false
	b.Parent = adornee
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = b
	for i, l in lines do
		local t = Instance.new("TextLabel")
		t.LayoutOrder = i
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, l[4] or 0.33)
		t.Text = l[1]
		t.TextScaled = true
		t.Font = l[3] or Enum.Font.LuckiestGuy
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Parent = b
		local gr = Instance.new("UIGradient")
		local c = l[2] or K.C.White
		gr.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c:Lerp(Color3.new(1, 1, 1), 0.55)),
			ColorSequenceKeypoint.new(0.55, c),
			ColorSequenceKeypoint.new(1, c:Lerp(Color3.new(0, 0, 0), 0.2)),
		})
		gr.Rotation = 90
		gr.Parent = t
		local s = Instance.new("UIStroke")
		s.Color = rgb(20, 16, 28)
		s.Thickness = l[5] or 3
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = t
	end
	return b
end

-- ── служебные (теги/атрибуты для кода) ───────────────────────────────────────────────────────────
local function hidden(p)
	p.Transparency = 1
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end
-- Зона LobbyInteract (вход персонажа → окно Opens)
function K.zone(par, name, cf, size, opens, label, extra)
	local z = hidden(P(par, name, size, cf, K.C.Orange, Mt.SmoothPlastic))
	CS:AddTag(z, "LobbyInteract")
	z:SetAttribute("Opens", opens)
	if label then
		z:SetAttribute("Label", label)
	end
	for k, v in extra or {} do
		z:SetAttribute(k, v)
	end
	return z
end
-- SpawnLocation + LobbyReturn + 5 DropIn (Zone=1, Line=Id PlayConfig) на краю у старта линий V2.
-- deckY — высота пола старта над Y0; centerZ — z центров коробок; width — шаг между дорожками.
function K.core(root, o)
	o = o or {}
	local sys = K.folder(root, "System")
	local sp = Instance.new("SpawnLocation")
	sp.Name = "SpawnLocation"
	sp.Anchored = true
	sp.Size = Vector3.new(12, 1, 12)
	sp.CFrame = K.at(K.SPAWN.X, (o.spawnY or 0) + 0.5, K.SPAWN.Z, 180) -- лицом к +Z (к спуску)
	sp.Transparency = 1
	sp.CanCollide = false
	sp.CanQuery = false
	sp.Duration = 0
	sp.Neutral = true
	local d = sp:FindFirstChildOfClass("Decal")
	if d then
		d:Destroy()
	end
	sp.Parent = sys
	local ret = hidden(P(sys, "LobbyReturn", Vector3.new(4, 1, 4), K.at(0, (o.deckY or 0) + 3, o.returnZ or 0, 180), K.C.Blue))
	CS:AddTag(ret, "LobbyReturn")
	local cz = o.centerZ or 53
	local step = o.step or 14
	for i, L in K.LINES do
		local x = (i - 3) * step
		local pos = K.O * Vector3.new(x, (o.deckY or 0) + 5, cz)
		local tgt = Vector3.new(L.tx, pos.Y, -2772)
		local p = hidden(P(sys, "DropIn" .. i, Vector3.new(step - 1, 10, o.depth or 10), CFrame.lookAt(pos, tgt), K.C.Orange))
		CS:AddTag(p, "DropIn")
		p:SetAttribute("Zone", 1)
		p:SetAttribute("Line", L.Id)
		p:SetAttribute("LineName", L.Name)
	end
	return sys
end

-- ── пропсы ──────────────────────────────────────────────────────────────────────────────────────
local function rnd(seed)
	return Random.new(seed or 1)
end
K.rnd = rnd
-- сосна: ствол + ярусы-конусы из клиньев (6 сегментов). h ≈ полная высота.
function K.pine(par, x, z, h, seed, y)
	local r = rnd(seed)
	local m = K.model(par, "Pine")
	local base = K.O * Vector3.new(x, (y or 0) - 0.5, z)
	local trunkH = h * 0.32
	K.cyl(m, "Trunk", trunkH + 1, math.max(1.2, h * 0.055), CFrame.new(base + Vector3.new(0, (trunkH + 1) / 2, 0)), K.C.Trunk, Mt.Wood)
	local tiers = h > 22 and 4 or 3
	local yaw0 = r:NextNumber() * math.pi
	for t = 1, tiers do
		local k = (t - 1) / tiers
		local rad = h * (0.36 - 0.26 * k) * r:NextNumber(0.92, 1.08)
		local th = h * 0.36 * (1 - 0.25 * k)
		local y0 = trunkH * 0.75 + (h - trunkH * 0.75 - th) * (t - 1) / math.max(1, tiers - 1) * 0.92
		local col = (if t % 2 == 0 then K.C.Pine else K.C.PineD):Lerp(K.C.PineL, r:NextNumber(0, 0.35))
		local n = 6
		for s = 1, n do
			local a = yaw0 + t * 0.5 + (s / n) * math.pi * 2
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local c = base + Vector3.new(0, y0 + th / 2, 0)
			local w = 2 * rad * math.tan(math.pi / n) * 1.04
			-- WedgePart: высокая грань сзади (+Z), скат к -Z → LookVector наружу
			P(m, "Needles", Vector3.new(w, th, rad), CFrame.lookAt(c + dir * rad / 2, c + dir * rad), col, Mt.Grass, { cls = "WedgePart", noshadow = false })
		end
	end
	return m
end
-- кольцо сосен по дуге (между углами a0..a1 в градусах, вокруг центра cx,cz, радиус r)
function K.forest(par, cx, cz, r, a0, a1, n, seed, minH, maxH)
	local R = rnd(seed)
	for i = 1, n do
		local a = math.rad(a0 + (a1 - a0) * (i - 0.5) / n + R:NextNumber(-4, 4))
		local rr = r + R:NextNumber(-10, 14)
		local h = R:NextNumber(minH or 26, maxH or 46)
		K.pine(par, cx + math.cos(a) * rr, cz + math.sin(a) * rr, h, seed * 100 + i)
		if R:NextNumber() < 0.6 then -- кластер: + маленькая рядом
			K.pine(par, cx + math.cos(a) * (rr - 7) + R:NextNumber(-3, 3), cz + math.sin(a) * (rr - 7), h * R:NextNumber(0.4, 0.6), seed * 100 + i + 50)
		end
	end
end
-- камень (кластер 3: большой + средний + маленький)
function K.rocks(par, x, z, s, seed, color, material)
	local R = rnd(seed)
	local m = K.model(par, "Rocks")
	for i, k in { 1, 0.6, 0.35 } do
		local sz = Vector3.new(s * k * R:NextNumber(1, 1.5), s * k * R:NextNumber(0.5, 0.8), s * k * R:NextNumber(0.9, 1.3))
		local ox = if i == 1 then 0 else (if i == 2 then s * 0.75 else -s * 0.6)
		local oz = if i == 1 then 0 else R:NextNumber(-s * 0.5, s * 0.5)
		local cf = K.O * CFrame.new(x + ox, sz.Y * 0.35, z + oz) * CFrame.Angles(R:NextNumber(-0.25, 0.25), R:NextNumber(0, 6.28), R:NextNumber(-0.25, 0.25))
		P(m, "Rock", sz, cf, (color or K.C.Rock):Lerp(K.C.RockD, R:NextNumber(0, 0.5)), material or Mt.Rock)
	end
	return m
end
-- тюк сена
function K.hay(par, cf)
	local m = K.model(par, "HayBale")
	P(m, "Bale", Vector3.new(4.2, 2.4, 2.4), cf * CFrame.new(0, 1.2, 0), K.C.Straw, Mt.Fabric)
	for _, ox in { -1.2, 1.2 } do
		P(m, "Twine", Vector3.new(0.18, 2.46, 2.46), cf * CFrame.new(ox, 1.2, 0), K.C.StrawD, Mt.Fabric, { nocol = true })
	end
	return m
end
-- стопка тюков 3+2
function K.hayStack(par, cf)
	local m = K.model(par, "HayStack")
	for i = -1, 1 do
		K.hay(m, cf * CFrame.new(i * 4.3, 0, 0) * CFrame.Angles(0, math.rad(i * 3), 0))
	end
	for i = -0.5, 0.5 do
		K.hay(m, cf * CFrame.new(i * 4.3, 2.4, 0.2) * CFrame.Angles(0, math.rad(i * 8), 0))
	end
	return m
end
-- покрышка (лежит), стопка n штук
function K.tires(par, cf, n, r)
	local m = K.model(par, "Tires")
	r = r or 1.6
	for i = 1, n do
		local c = cf * CFrame.new((i % 2) * 0.15, 0.45 + (i - 1) * 0.9, 0) * CFrame.Angles(0, i * 0.7, 0)
		K.cyl(m, "Tire", 0.9, r * 2, c, K.C.Rubber, K.M.Rubber)
		K.cyl(m, "Hole", 0.94, r * 1.05, c, rgb(12, 12, 13), Mt.SmoothPlastic, { nocol = true })
	end
	return m
end
-- покрышки стоймя вдоль ряда (бордюр)
function K.tireRow(par, a, b, r)
	local m = K.model(par, "TireRow")
	r = r or 1.4
	local len = (b - a).Magnitude
	local n = math.floor(len / (r * 2 + 0.2))
	local dir = (b - a).Unit
	for i = 0, n - 1 do
		local p = a + dir * (r + i * (len / n))
		local c = CFrame.lookAt(p + Vector3.new(0, r, 0), p + Vector3.new(0, r, 0) + dir)
		P(m, "Tire", Vector3.new(0.9, r * 2, r * 2), c, K.C.Rubber, K.M.Rubber, { shape = Enum.PartType.Cylinder })
	end
	return m
end
-- флаг-«перо» (feather flag) с брендом
function K.feather(par, x, z, color, text, textColor, seed, y)
	local m = K.model(par, "FeatherFlag")
	local base = K.O * CFrame.new(x, y or 0, z) * CFrame.Angles(0, (seed or 0) * 0.37, 0)
	K.cyl(m, "Pole", 15, 0.25, base * CFrame.new(0, 7.5, 0), K.C.Steel, Mt.Metal)
	P(m, "Base", Vector3.new(1.6, 0.4, 1.6), base * CFrame.new(0, 0.2, 0), K.C.MetalD, Mt.Metal)
	local f = P(m, "Flag", Vector3.new(2.6, 11, 0.12), base * CFrame.new(1.45, 8.6, 0) * CFrame.Angles(0, 0, math.rad(-1.5)), color, Mt.Fabric, { nocol = true })
	if text then
		K.text2(f, text, { rot = -90, font = Enum.Font.GothamBlack, color = textColor or K.C.White, pad = 0.08 })
	end
	P(m, "Top", Vector3.new(2.7, 0.6, 0.14), base * CFrame.new(1.45, 14.2, 0) * CFrame.Angles(0, 0, math.rad(-8)), color, Mt.Fabric, { nocol = true })
	return m
end
-- гирлянда-флажки между двумя точками (мировые), провис sag
function K.bunting(par, a, b, colors, sag, size)
	local m = K.model(par, "Bunting")
	sag = sag or 2
	size = size or 1.3
	local len = (b - a).Magnitude
	local n = math.max(4, math.floor(len / (size * 1.6)))
	local prev = a
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
		K.beam(m, "Rope", prev, p, 0.08, 0.08, rgb(60, 54, 46), Mt.Fabric, { nocol = true, noshadow = true })
		local mid = (prev + p) / 2
		local dir = (p - prev).Unit
		local c = CFrame.lookAt(mid, mid + dir)
		-- клин треугольником вниз: ось X — толщина
		P(m, "Pennant", Vector3.new(0.06, size, size * 0.9), c * CFrame.new(0, -size / 2, 0) * CFrame.Angles(math.pi, 0, 0), colors[(i % #colors) + 1], Mt.Fabric, { cls = "WedgePart", nocol = true, noshadow = true })
		prev = p
	end
	return m
end
-- гирлянда-лампочки (тёплые)
function K.stringLights(par, a, b, sag, color)
	local m = K.model(par, "StringLights")
	sag = sag or 2
	local len = (b - a).Magnitude
	local n = math.max(4, math.floor(len / 3.2))
	local prev = a
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
		K.beam(m, "Wire", prev, p, 0.06, 0.06, rgb(30, 30, 30), Mt.SmoothPlastic, { nocol = true, noshadow = true })
		local bulb = P(m, "Bulb", Vector3.new(0.45, 0.45, 0.45), CFrame.new(p - Vector3.new(0, 0.35, 0)), color or rgb(255, 214, 140), Mt.Neon, { shape = Enum.PartType.Ball, nocol = true, noshadow = true })
		if i % 4 == 0 then
			K.light(bulb, "PointLight", color or rgb(255, 200, 120), 0.6, 10)
		end
		prev = p
	end
	return m
end
-- баннер на ткани с рамкой из трубы (мировой cf центра, лицом Front)
function K.banner(par, cf, w, h, text, bg, fg, font, o)
	local m = K.model(par, "Banner")
	local b = P(m, "Cloth", Vector3.new(w, h, 0.12), cf, bg, Mt.Fabric, { nocol = true })
	K.text2(b, text, { font = font or Enum.Font.GothamBlack, color = fg or K.C.White, pad = (o and o.pad) or 0.18, stroke = o and o.stroke, strokeW = 2 })
	if not (o and o.noframe) then
		for _, sy in { -1, 1 } do
			K.cyl(m, "Pipe", w + 0.4, 0.22, cf * CFrame.new(0, sy * (h / 2 + 0.1), 0) * CFrame.Angles(0, 0, math.pi / 2), K.C.Steel, Mt.Metal, { nocol = true })
		end
	end
	return m
end
-- стойка-указатель на двух столбах с табличкой
function K.signPost(par, cf, w, h, text, bg, fg, font)
	local m = K.model(par, "SignPost")
	for _, s in { -1, 1 } do
		P(m, "Post", Vector3.new(0.8, h + 4, 0.8), cf * CFrame.new(s * (w / 2 - 0.6), (h + 4) / 2 - 1, 0), K.C.WoodD, Mt.Wood)
	end
	local b = P(m, "Board", Vector3.new(w, h, 0.5), cf * CFrame.new(0, 3 + h / 2, 0), bg, Mt.WoodPlanks)
	K.text2(b, text, { font = font or Enum.Font.PermanentMarker, color = fg or K.C.White, pad = 0.14 })
	return m
end
-- фонарь на столбе
function K.lamp(par, x, z, color, h, y)
	local m = K.model(par, "Lamp")
	h = h or 10
	local base = K.O * CFrame.new(x, y or 0, z)
	K.cyl(m, "Pole", h, 0.4, base * CFrame.new(0, h / 2, 0), K.C.MetalD, Mt.Metal)
	P(m, "Arm", Vector3.new(0.3, 0.3, 2), base * CFrame.new(0, h - 0.3, 0.8), K.C.MetalD, Mt.Metal)
	local bulb = P(m, "Lantern", Vector3.new(0.9, 1.2, 0.9), base * CFrame.new(0, h - 1.1, 1.6), color or rgb(255, 210, 140), Mt.Neon, { nocol = true })
	P(m, "Cap", Vector3.new(1.3, 0.3, 1.3), base * CFrame.new(0, h - 0.4, 1.6), K.C.MetalD, Mt.Metal)
	K.light(bulb, "PointLight", color or rgb(255, 196, 120), 1.2, 18)
	return m
end
-- скамья
function K.bench(par, cf)
	local m = K.model(par, "Bench")
	P(m, "Seat", Vector3.new(6, 0.35, 1.6), cf * CFrame.new(0, 1.8, 0), K.C.Wood, Mt.WoodPlanks)
	P(m, "Back", Vector3.new(6, 1.4, 0.3), cf * CFrame.new(0, 2.9, 0.75) * CFrame.Angles(math.rad(-10), 0, 0), K.C.Wood, Mt.WoodPlanks)
	for _, s in { -1, 1 } do
		P(m, "Leg", Vector3.new(0.35, 1.8, 1.4), cf * CFrame.new(s * 2.6, 0.9, 0), K.C.MetalD, Mt.Metal)
	end
	return m
end
-- ящик/крейт
function K.crate(par, cf, s, color)
	local m = K.model(par, "Crate")
	P(m, "Box", Vector3.new(s, s, s), cf * CFrame.new(0, s / 2, 0), color or K.C.WoodL, Mt.WoodPlanks)
	for _, y in { 0.08, 0.92 } do
		P(m, "Band", Vector3.new(s + 0.08, s * 0.1, s + 0.08), cf * CFrame.new(0, s * y, 0), K.C.WoodD, Mt.Wood, { nocol = true })
	end
	return m
end
-- бочка
function K.barrel(par, cf, color)
	local m = K.model(par, "Barrel")
	K.cyl(m, "Body", 3.2, 2.4, cf * CFrame.new(0, 1.6, 0), color or K.C.Wood, Mt.Wood)
	for _, y in { 0.5, 2.7 } do
		K.cyl(m, "Hoop", 0.18, 2.5, cf * CFrame.new(0, y, 0), K.C.MetalD, Mt.Metal, { nocol = true })
	end
	return m
end

-- ── велосипеды ──────────────────────────────────────────────────────────────────────────────────
-- клон Assets.Bikes.<id>, масштаб s, поставить колёсами на высоту groundY (мир), центр в pos, yaw
function K.bike(par, id, pos, yaw, s, o)
	local src = RS:FindFirstChild("Assets") and RS.Assets:FindFirstChild("Bikes") and RS.Assets.Bikes:FindFirstChild(id)
	if not src then
		warn("[Lobby] no bike model", id)
		return nil
	end
	local m = src:Clone()
	m.Name = "Bike_" .. id
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	if s and s ~= 1 then
		m:ScaleTo(m:GetScale() * s)
	end
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw or 0), 0) * (o and o.tilt or CFrame.identity))
	local cf, sz = m:GetBoundingBox()
	local bottom = cf.Position.Y - sz.Y / 2
	-- точнее: минимум по углам частей
	local minY = math.huge
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local h = d.Size / 2
			for _, c in { Vector3.new(h.X, h.Y, h.Z), Vector3.new(-h.X, h.Y, h.Z), Vector3.new(h.X, -h.Y, h.Z), Vector3.new(h.X, h.Y, -h.Z), Vector3.new(-h.X, -h.Y, h.Z), Vector3.new(h.X, -h.Y, -h.Z), Vector3.new(-h.X, h.Y, -h.Z), Vector3.new(-h.X, -h.Y, -h.Z) } do
				minY = math.min(minY, (d.CFrame * c).Y)
			end
		end
	end
	if minY < math.huge then
		bottom = minY
	end
	m:PivotTo(m:GetPivot() + Vector3.new(0, pos.Y - bottom, 0))
	m:SetAttribute("BikeId", id)
	if o and o.showcase then
		m:SetAttribute("AuraMode", "Showcase")
		CS:AddTag(m, "BikeAura")
	end
	m.Parent = par
	return m
end

-- ── витрина Robux-велосипедов: поворотный постамент ───────────────────────────────────────────────
-- style: "timber" | "neon" | "stone"; cf — центр основания (мир), лицом к зрителю; item = K.PREMIUM[i]
function K.premiumItem(par, item, cf, style, o)
	o = o or {}
	local m = K.model(par, "Item_" .. item.Id)
	local col = K.RARITY[item.Rarity] or K.C.Gold
	local baseH = o.baseH or 2.2
	local R = o.radius or 6
	if style == "timber" then
		K.cyl(m, "Base", baseH, R * 2 + 1.2, cf * CFrame.new(0, baseH / 2, 0), K.C.WoodD, Mt.WoodPlanks)
		K.cyl(m, "Trim", 0.3, R * 2 + 1.5, cf * CFrame.new(0, baseH - 0.15, 0), K.C.MetalD, Mt.Metal)
	elseif style == "stone" then
		K.cyl(m, "Base", baseH, R * 2 + 1.4, cf * CFrame.new(0, baseH / 2, 0), K.C.Sand, Mt.Sandstone)
		K.cyl(m, "Trim", 0.4, R * 2 + 1.0, cf * CFrame.new(0, baseH + 0.2, 0), K.C.SandD, Mt.Sandstone)
		baseH += 0.4
	else -- neon
		K.cyl(m, "Base", baseH, R * 2 + 1.2, cf * CFrame.new(0, baseH / 2, 0), rgb(26, 28, 36), Mt.SmoothPlastic, { refl = 0.15 })
	end
	local ring = K.cyl(m, "Ring", 0.5, R * 2 + 0.4, cf * CFrame.new(0, baseH + 0.15, 0), col, Mt.Neon, { nocol = true })
	K.light(ring, "PointLight", col, 1.6, 16)
	local spin = K.model(m, "Spin")
	local top = K.cyl(spin, "DiscTop", 0.5, R * 2 - 0.6, cf * CFrame.new(0, baseH + 0.3, 0), if style == "stone" then K.C.SandL else rgb(36, 38, 46), if style == "stone" then Mt.Sandstone else Mt.DiamondPlate)
	local bikeY = (cf * CFrame.new(0, baseH + 0.55, 0)).Position
	local b = K.bike(spin, item.model, bikeY, 90 + (o.yaw or 0), o.scale or 1.55, { showcase = true })
	if b then
		b:SetAttribute("BikeId", item.Id)
		if item.placeholder then
			b:SetAttribute("Placeholder", "model " .. item.model .. " stands in for " .. item.Id)
		end
	end
	spin.WorldPivot = top.CFrame * CFrame.Angles(0, 0, -math.pi / 2)
	spin:SetAttribute("Turntable", true)
	spin:SetAttribute("SpinSpeed", o.spinSpeed or 32)
	local hl = Instance.new("Highlight")
	hl.FillTransparency = 1
	hl.OutlineColor = col
	hl.OutlineTransparency = 0.25
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = b or spin
	-- засветка на полу
	P(m, "Glow", Vector3.new(0.05, R * 2 + 5, R * 2 + 5), cf * CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2), col, Mt.Neon, { shape = Enum.PartType.Cylinder, nocol = true, t = 0.82, noshadow = true })
	-- ценник
	local anchor = hidden(P(m, "SignAnchor", Vector3.new(1, 1, 1), cf * CFrame.new(0, baseH + (o.signY or 8.5), 0), col))
	anchor:SetAttribute("ProductKey", "Bike." .. item.Id)
	K.billboard(anchor, "PriceSign", 11, 6.2, 0, {
		{ item.Name, col, Enum.Font.LuckiestGuy, 0.4, 3 },
		{ string.upper(item.Rarity), col, Enum.Font.FredokaOne, 0.22, 2 },
		{ "ONLY " .. utf8.char(0xE002) .. item.Price, K.C.Green, Enum.Font.LuckiestGuy, 0.36, 3 },
	}, { maxDist = 110 })
	-- зона прямой покупки (LobbyInteract v9): Product = Bike.<Id>
	local zcf = cf * CFrame.new(0, 5, -(R + 3.5))
	K.zone(m, "Zone_" .. item.Id, zcf, Vector3.new(R * 2, 12, 7), "Shop", "TAP TO BUY", { Section = "Bikes", Product = "Bike." .. item.Id })
	return m
end
-- скрипт вращения (клиент): модели с атрибутом Turntable крутятся вокруг своего Pivot
K.SPIN_SRC = [[
-- ShowcaseSpin (builder-lobby, клиент): модели с атрибутом Turntable = true крутятся вокруг WorldPivot (SpinSpeed °/с).
-- Только когда камера ближе 260 studs. Сервер ничего не крутит.
local RunService = game:GetService("RunService")
local root = script.Parent
local items, dirty = {}, true
local function scan()
	table.clear(items)
	for _, d in root:GetDescendants() do
		if d:IsA("Model") and d:GetAttribute("Turntable") == true then
			table.insert(items, { m = d, base = d:GetPivot(), speed = math.rad(tonumber(d:GetAttribute("SpinSpeed")) or 32) })
		end
	end
	dirty = false
end
root.DescendantAdded:Connect(function() dirty = true end)
local t = 0
RunService.RenderStepped:Connect(function(dt)
	if dirty then scan() end
	t += dt
	local cam = workspace.CurrentCamera
	if not cam then return end
	local cp = cam.CFrame.Position
	for _, it in items do
		if it.m.Parent and (cp - it.base.Position).Magnitude < 260 then
			it.m:PivotTo(it.base * CFrame.Angles(0, it.speed * t, 0))
		end
	end
end)
]]
function K.spinScript(root)
	local s = Instance.new("Script")
	s.Name = "ShowcaseSpin"
	s.RunContext = Enum.RunContext.Client
	s.Source = K.SPIN_SRC
	s.Parent = root
	return s
end

-- ── пьедесталы топ-3 (PodiumService: тег Podium, Rank, Board) ─────────────────────────────────────
-- style: "timber" | "race" | "stone"; cf — центр (лицом к зрителю: Front)
function K.podium(par, cf, style, o)
	o = o or {}
	local m = K.model(par, "Podiums")
	local spec = { { rank = 2, x = 6.5, h = 3.2 }, { rank = 1, x = 0, h = 4.8 }, { rank = 3, x = -6.5, h = 2.2 } } -- +X точки = слева у зрителя
	for _, s in spec do
		local c = cf * CFrame.new(s.x, 0, 0)
		local body, top
		if style == "stone" then
			body = P(m, "Block" .. s.rank, Vector3.new(6, s.h, 6), c * CFrame.new(0, s.h / 2, 0), K.C.Sand:Lerp(K.C.SandD, s.rank * 0.12), Mt.Sandstone)
		elseif style == "race" then
			body = P(m, "Block" .. s.rank, Vector3.new(6, s.h, 6), c * CFrame.new(0, s.h / 2, 0), rgb(26, 28, 36), Mt.SmoothPlastic)
			P(m, "Stripe", Vector3.new(6.05, 0.5, 6.05), c * CFrame.new(0, s.h - 0.6, 0), if s.rank == 1 then K.C.Gold elseif s.rank == 2 then rgb(200, 205, 215) else rgb(205, 127, 50), Mt.Neon, { nocol = true })
		else
			body = P(m, "Block" .. s.rank, Vector3.new(6, s.h, 6), c * CFrame.new(0, s.h / 2, 0), K.C.Wood, Mt.WoodPlanks)
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					P(m, "Corner", Vector3.new(0.5, s.h, 0.5), c * CFrame.new(sx * 2.9, s.h / 2, sz * 2.9), K.C.MetalD, Mt.Metal, { nocol = true })
				end
			end
		end
		local medal = if s.rank == 1 then K.C.Gold elseif s.rank == 2 then rgb(206, 212, 222) else rgb(205, 127, 50)
		top = P(m, "Spot" .. s.rank, Vector3.new(5.2, 0.4, 5.2), c * CFrame.new(0, s.h + 0.2, 0), medal, Mt.Metal, { refl = 0.1 })
		CS:AddTag(top, "Podium")
		top:SetAttribute("Rank", s.rank)
		top:SetAttribute("Board", o.board or "AllTime")
		local plate = P(m, "Num" .. s.rank, Vector3.new(3, 2.4, 0.2), c * CFrame.new(0, s.h * 0.5, -3.05), medal, Mt.Metal, { nocol = true })
		K.text(plate, Enum.NormalId.Front, tostring(s.rank), { font = Enum.Font.LuckiestGuy, color = rgb(30, 24, 20), pad = 0.05 })
		local _ = body
	end
	return m
end

-- ── табло (LeaderBoard / TopSpenders / MostPlayed): модель name, внутри ScreenPlane (Front, 585×335) ───────
-- frame: "timber" | "truss" | "rock"
function K.board(par, name, cf, w, title, accent, frame, o)
	o = o or {}
	local m = K.model(par, name)
	local h = w * 335 / 585
	local lift = o.lift or 6
	local c = cf * CFrame.new(0, lift + h / 2, 0)
	local plane = P(m, "ScreenPlane", Vector3.new(w, h, 0.3), c, rgb(16, 22, 44), Mt.SmoothPlastic)
	-- заглушка «Screen» (код ui выключает её и рисует свою SurfaceGui в Play)
	local g = Instance.new("SurfaceGui")
	g.Name = "Screen"
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(585, 335)
	g.LightInfluence = 0
	g.Brightness = 1.3
	g.Parent = plane
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BorderSizePixel = 0
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.Parent = g
	local gr = Instance.new("UIGradient")
	gr.Color = ColorSequence.new(rgb(52, 70, 140), rgb(12, 18, 46))
	gr.Rotation = 90
	gr.Parent = bg
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Position = UDim2.fromOffset(20, 8)
	tl.Size = UDim2.new(1, -40, 0, 48)
	tl.Text = title
	tl.TextScaled = true
	tl.Font = Enum.Font.LuckiestGuy
	tl.TextColor3 = accent
	tl.Parent = bg
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = rgb(10, 12, 26)
	st.Parent = tl
	local medals = { K.C.Gold, rgb(206, 212, 222), rgb(205, 127, 50), rgb(120, 130, 160), rgb(120, 130, 160) }
	for i = 1, 5 do
		local r = Instance.new("Frame")
		r.Position = UDim2.fromOffset(20, 62 + (i - 1) * 53)
		r.Size = UDim2.new(1, -40, 0, 46)
		r.BackgroundColor3 = if i % 2 == 1 then rgb(40, 52, 104) else rgb(32, 42, 86)
		r.BorderSizePixel = 0
		r.Parent = bg
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 10)
		cr.Parent = r
		local n = Instance.new("TextLabel")
		n.BackgroundTransparency = 1
		n.Size = UDim2.new(0, 50, 1, 0)
		n.Text = tostring(i)
		n.TextScaled = true
		n.Font = Enum.Font.LuckiestGuy
		n.TextColor3 = medals[i]
		n.Parent = r
		local nm = Instance.new("TextLabel")
		nm.BackgroundTransparency = 1
		nm.Position = UDim2.fromOffset(60, 6)
		nm.Size = UDim2.new(1, -180, 1, -12)
		nm.Text = "—"
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.TextScaled = true
		nm.Font = Enum.Font.FredokaOne
		nm.TextColor3 = rgb(220, 226, 255)
		nm.Parent = r
	end
	-- рама
	local fc = if frame == "truss" then K.C.MetalD elseif frame == "rock" then K.C.WoodD else K.C.WoodD
	local fm = if frame == "truss" then Mt.Metal else Mt.Wood
	P(m, "FrameTop", Vector3.new(w + 1.6, 0.8, 0.9), c * CFrame.new(0, h / 2 + 0.4, 0.1), fc, fm)
	P(m, "FrameBottom", Vector3.new(w + 1.6, 0.8, 0.9), c * CFrame.new(0, -h / 2 - 0.4, 0.1), fc, fm)
	P(m, "FrameL", Vector3.new(0.8, h, 0.9), c * CFrame.new(-w / 2 - 0.4, 0, 0.1), fc, fm)
	P(m, "FrameR", Vector3.new(0.8, h, 0.9), c * CFrame.new(w / 2 + 0.4, 0, 0.1), fc, fm)
	P(m, "Back", Vector3.new(w, h, 0.4), c * CFrame.new(0, 0, 0.4), fc, fm)
	-- шапка-заголовок
	local hdr = P(m, "Header", Vector3.new(math.min(w * 0.7, 18), 2.4, 0.5), c * CFrame.new(0, h / 2 + 2.0, 0), o.headerBg or accent, if frame == "truss" then Mt.SmoothPlastic else Mt.WoodPlanks)
	K.text(hdr, Enum.NormalId.Front, o.header or title, { font = Enum.Font.GothamBlack, color = o.headerFg or rgb(24, 20, 16), pad = 0.12 })
	-- опоры
	local postH = lift + h + 3.2
	if frame == "truss" then
		for _, s in { -1, 1 } do
			for _, d in { -0.7, 0.7 } do
				P(m, "Truss", Vector3.new(0.35, postH, 0.35), cf * CFrame.new(s * (w / 2 - 1.5) + d, postH / 2, 0.9), K.C.Steel, Mt.Metal)
			end
			for y = 2, postH - 2, 3 do
				P(m, "Rung", Vector3.new(1.4, 0.2, 0.2), cf * CFrame.new(s * (w / 2 - 1.5), y, 0.9), K.C.Steel, Mt.Metal, { nocol = true })
			end
		end
	else
		for _, s in { -1, 1 } do
			P(m, "Post", Vector3.new(1.2, postH, 1.2), cf * CFrame.new(s * (w / 2 - 1.5), postH / 2, 0.9), K.C.WoodD, Mt.Wood)
			P(m, "Brace", Vector3.new(0.6, 6, 0.6), cf * CFrame.new(s * (w / 2 - 1.5), 2.5, 3) * CFrame.Angles(math.rad(-35), 0, 0), K.C.WoodD, Mt.Wood)
		end
	end
	return m
end

-- ── здание-лавка (BIKES / SHOP / LOCKER) ─────────────────────────────────────────────────────────
-- cf — центр пола, Front = фасад (к зрителю). o: w, d, h, wall, wallMat, roof, roofMat, sign, signBg, signFg, signFont,
-- glass (стеклянный фасад), shutter (рол-ворота), awning (цвет полос), porch.
function K.building(par, name, cf, o)
	local m = K.model(par, name)
	local w, d, h = o.w or 22, o.d or 16, o.h or 12
	local wc, wm = o.wall or K.C.Wood, o.wallMat or Mt.WoodPlanks
	P(m, "Floor", Vector3.new(w + 2, 1, d + 2), cf * CFrame.new(0, 0.3, 0), o.floor or K.C.WoodD, o.floorMat or Mt.WoodPlanks)
	-- стены: задняя, боковые; фасад — проём
	P(m, "WallBack", Vector3.new(w, h, 0.8), cf * CFrame.new(0, h / 2 + 0.8, d / 2), wc, wm)
	for _, s in { -1, 1 } do
		P(m, "WallSide", Vector3.new(0.8, h, d), cf * CFrame.new(s * w / 2, h / 2 + 0.8, 0), wc, wm)
		-- угловые стойки
		P(m, "Corner", Vector3.new(1.2, h + 0.4, 1.2), cf * CFrame.new(s * w / 2, h / 2 + 0.8, -d / 2), o.trim or K.C.WoodD, Mt.Wood)
		P(m, "CornerB", Vector3.new(1.2, h + 0.4, 1.2), cf * CFrame.new(s * w / 2, h / 2 + 0.8, d / 2), o.trim or K.C.WoodD, Mt.Wood)
	end
	-- фасад: простенки по краям + верхняя перемычка
	local open = o.open or (w - 6)
	local side = (w - open) / 2
	for _, s in { -1, 1 } do
		P(m, "Front", Vector3.new(side, h, 0.8), cf * CFrame.new(s * (w / 2 - side / 2), h / 2 + 0.8, -d / 2), wc, wm)
	end
	P(m, "Lintel", Vector3.new(open, 2.4, 0.8), cf * CFrame.new(0, h - 0.4, -d / 2), wc, wm)
	if o.glass then
		local gl = P(m, "Glass", Vector3.new(open, h - 3.2, 0.2), cf * CFrame.new(0, (h - 3.2) / 2 + 0.8, -d / 2), K.C.Glass, Mt.Glass, { t = 0.65, nocol = false })
		gl.Reflectance = 0.1
		-- дверь-проём в стекле: стекло без коллизии посередине
		gl.CanCollide = false
	end
	if o.shutter then
		for y = 0, 2 do
			P(m, "Shutter", Vector3.new(open, 0.5, 0.3), cf * CFrame.new(0, h - 2.4 - y * 0.55, -d / 2 - 0.2), K.C.Steel, Mt.Metal, { nocol = true })
		end
	end
	-- крыша (двускатная, конёк вдоль X)
	local rc, rm = o.roof or K.C.MetalD, o.roofMat or K.M.Shingle
	local over = 1.6
	local rise = o.rise or 4
	local halfD = d / 2 + over
	local slope = math.sqrt(halfD * halfD + rise * rise)
	local ang = math.atan2(rise, halfD)
	for _, s in { -1, 1 } do
		P(m, "Roof", Vector3.new(w + over * 2, 0.6, slope), cf * CFrame.new(0, h + 0.8 + rise / 2, s * halfD / 2) * CFrame.Angles(s * ang, 0, 0), rc, rm)
	end
	P(m, "Ridge", Vector3.new(w + over * 2 + 0.2, 0.5, 0.9), cf * CFrame.new(0, h + 0.85 + rise, 0), o.trim or K.C.WoodD, Mt.Wood)
	-- фронтон (треугольники из клиньев)
	for _, s in { -1, 1 } do
		for _, zf in { -1, 1 } do
			P(m, "Gable", Vector3.new(0.8, rise, d / 2), cf * CFrame.new(s * w / 2, h + 0.8 + rise / 2, zf * d / 4) * CFrame.Angles(0, if zf == 1 then math.pi else 0, 0), wc, wm, { cls = "WedgePart" })
		end
	end
	-- вывеска над фасадом
	if o.sign then
		local sw = o.signW or math.min(w - 2, 16)
		local sb = P(m, "Sign", Vector3.new(sw, 3.6, 0.6), cf * CFrame.new(0, h + 0.8 + (o.signY or 1.2), -d / 2 - 1.4) * CFrame.Angles(math.rad(-6), 0, 0), o.signBg or K.C.Navy, o.signMat or Mt.WoodPlanks)
		K.text(sb, Enum.NormalId.Front, o.sign, { font = o.signFont or Enum.Font.GothamBlack, color = o.signFg or K.C.Orange, pad = 0.14, stroke = o.signStroke, strokeW = 2, light = o.signNeon and 0 or 0.35 })
		if o.signNeon then
			P(m, "SignEdge", Vector3.new(sw + 0.5, 4.1, 0.4), cf * CFrame.new(0, h + 0.8 + (o.signY or 1.2), -d / 2 - 1.15) * CFrame.Angles(math.rad(-6), 0, 0), o.signNeon, Mt.Neon, { nocol = true })
			K.light(sb, "SurfaceLight", o.signNeon, 1.5, 12, { face = Enum.NormalId.Front, angle = 70 })
		end
	end
	-- маркиза в полоску
	if o.awning then
		local n = 8
		local aw = (w + 1) / n
		for i = 1, n do
			local x = -w / 2 - 0.5 + aw * (i - 0.5)
			P(m, "Awning", Vector3.new(aw, 0.25, 4.5), cf * CFrame.new(x, h - 1.8, -d / 2 - 2.0) * CFrame.Angles(math.rad(-20), 0, 0), if i % 2 == 0 then o.awning else K.C.Cream, Mt.Fabric, { nocol = true })
		end
	end
	-- тёплый свет внутри
	local l = P(m, "InnerLight", Vector3.new(1, 0.3, 1), cf * CFrame.new(0, h + 0.2, 0), rgb(255, 214, 160), Mt.Neon, { nocol = true })
	K.light(l, "PointLight", rgb(255, 200, 140), 1.2, math.max(w, d))
	return m
end

-- ── сборка / переключение ──────────────────────────────────────────────────────────────────────
function K.build(letter, fn)
	local name = "Lobby_" .. letter
	local store = SS:FindFirstChild("LobbyVariants") or K.folder(SS, "LobbyVariants")
	for _, c in { store:FindFirstChild(name), workspace:FindFirstChild(name) } do
		if c then
			c:Destroy()
		end
	end
	local active = workspace:FindFirstChild("Lobby")
	if active and active:GetAttribute("Variant") == letter then
		active:Destroy()
	end
	local root = Instance.new("Model")
	root.Name = name
	root:SetAttribute("Variant", letter)
	root.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	fn(K, root)
	K.spinScript(root)
	root.Parent = store
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return name .. " built: " .. n .. " parts"
end
-- сделать вариант активным: текущий workspace.Lobby (если это вариант) → ServerStorage.LobbyVariants.Lobby_<X>;
-- выбранный → workspace.Lobby. Чужое workspace.Lobby без атрибута Variant не трогаем (ошибка).
function K.switch(letter)
	local store = SS:FindFirstChild("LobbyVariants") or K.folder(SS, "LobbyVariants")
	local cur = workspace:FindFirstChild("Lobby")
	if cur then
		local v = cur:GetAttribute("Variant")
		if not v then
			error("workspace.Lobby без атрибута Variant — не вариант builder-lobby, не трогаю")
		end
		if v == letter then
			return "already active " .. letter
		end
		cur.Name = "Lobby_" .. v
		cur.Parent = store
	end
	local nxt = store:FindFirstChild("Lobby_" .. letter)
	if not nxt then
		error("нет ServerStorage.LobbyVariants.Lobby_" .. letter)
	end
	nxt.Name = "Lobby"
	nxt.Parent = workspace
	return "active: " .. letter
end

return K
