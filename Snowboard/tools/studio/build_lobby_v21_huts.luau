-- builder-lobby-v21: лавки LOCKER / SHOP / DAILY в ряд напротив DROP IN (z 12214, лицом к −Z), зоны Zone_Locker/Zone_Shop/Zone_Daily.
-- Запуск в Edit одним вызовом execute_luau (≈700 Parts, без yield-проблем) ПОСЛЕ PART 2 из tools/studio/build_lobby_v21.luau. Не проверялся целиком одним прогоном (в сессии собран теми же функциями по шагам).
local CS = game:GetService("CollectionService")
local L = workspace.Lobby
local Y0 = 4880.9
local rgb = Color3.fromRGB
local M = Enum.Material
local SNOW = rgb(246, 250, 255)
local WOOD = { rgb(140, 90, 52), rgb(126, 80, 46), rgb(150, 98, 58) }
local A = game.ReplicatedStorage.Assets
local LUCKY = "rbxasset://fonts/families/LuckiestGuy.json"
local THEMES = {
	{ key = "LOCKER", opens = "Locker", x = 26, roof = rgb(46, 120, 215), roofDk = rgb(30, 80, 160), mat = rgb(110, 190, 255), txt = { rgb(220, 245, 255), rgb(110, 190, 255) } },
	{ key = "SHOP", opens = "CashShop", zone = "Zone_Shop", x = 0, roof = rgb(215, 48, 52), roofDk = rgb(150, 28, 34), mat = rgb(255, 205, 80), txt = { rgb(255, 245, 170), rgb(255, 190, 40) } },
	{ key = "DAILY", opens = "Daily", x = -26, roof = rgb(220, 70, 170), roofDk = rgb(150, 40, 120), mat = rgb(255, 120, 190), txt = { rgb(255, 225, 245), rgb(255, 110, 190) } },
}

local function mk(parent, cls, props)
	local p = Instance.new(cls)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do p[k] = v end
	p.Parent = parent
	return p
end
local function nc(t)
	t.CanCollide = false
	t.CastShadow = false
	return t
end
local function sgText(part, face, text, cols, stroke)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.15
	g.Brightness = 1.3
	g.MaxDistance = 260
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Text = text
	l.TextScaled = true
	l.FontFace = Font.new(LUCKY)
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Parent = g
	if cols then
		local gr = Instance.new("UIGradient")
		gr.Rotation = 90
		gr.Color = ColorSequence.new(cols[1], cols[2])
		gr.Parent = l
	end
	if stroke then
		local s = Instance.new("UIStroke")
		s.Color = stroke
		s.Thickness = 6
		s.Parent = l
	end
	g.Parent = part
	return l
end
local function asModel(src, parent, name)
	local m = Instance.new("Model")
	m.Name = name
	local c = src:Clone()
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
		elseif d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("BaseScript") then
			d:Destroy()
		end
	end
	for _, d in c:GetChildren() do d.Parent = m end
	c:Destroy()
	m.PrimaryPart = m:FindFirstChild("Handle") or m:FindFirstChildWhichIsA("BasePart", true)
	m.Parent = parent
	return m
end
local function placeM(m, scale, cf)
	m:ScaleTo(scale)
	local bc = m:GetBoundingBox()
	m:PivotTo(cf * bc:ToObjectSpace(m:GetPivot()))
end

for _, T in THEMES do
	local hut = Instance.new("Model")
	hut.Name = "Hut_" .. T.key
	local front = Vector3.new(T.x, Y0, 12214)
	local base = CFrame.lookAt(front, front + Vector3.new(0, 0, -1)) -- LookVector → DROP IN
	local function C(x, y, f) return base * CFrame.new(x, y, -f) end -- f>0 = к площади
	local rnd = Random.new(#T.key * 7 + T.x)
	local S = Instance.new("Model", hut); S.Name = "Structure"
	local D = Instance.new("Model", hut); D.Name = "Dressing"
	local G = Instance.new("Model", hut); G.Name = "Goods"

	-- ── сруб ──
	mk(S, "Part", { Name = "Deck", Size = Vector3.new(18, 0.8, 11.6), CFrame = C(0, 0.4, -4.8), Material = M.WoodPlanks, Color = rgb(112, 74, 46) })
	mk(S, "Part", { Name = "Step", Size = Vector3.new(12, 0.45, 1.6), CFrame = C(0, 0.22, 1.2), Material = M.WoodPlanks, Color = rgb(128, 86, 52) })
	for i = 0, 7 do mk(S, "Part", { Name = "Log", Shape = Enum.PartType.Cylinder, Size = Vector3.new(17.8, 1.05, 1.05), CFrame = C(0, 1.3 + i, -9.4), Material = M.Wood, Color = WOOD[i % 3 + 1] }) end
	for _, sx in { -1, 1 } do
		for i = 0, 7 do mk(S, "Part", { Name = "Log", Shape = Enum.PartType.Cylinder, Size = Vector3.new(11.4, 1.05, 1.05), CFrame = C(sx * 8.3, 1.8 + i, -4.7) * CFrame.Angles(0, math.rad(90), 0), Material = M.Wood, Color = WOOD[(i + 1) % 3 + 1] }) end
		for i, len in { 8.9, 6.8, 4.6, 2.4 } do mk(S, "Part", { Name = "GableLog", Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 1.0, 1.0), CFrame = C(sx * 8.3, 8.8 + i, -4.8) * CFrame.Angles(0, math.rad(90), 0), Material = M.Wood, Color = WOOD[i % 3 + 1] }) end
		mk(S, "Part", { Name = "Post", Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 1.1, 1.1), CFrame = C(sx * 8.3, 4.9, -0.2) * CFrame.Angles(0, 0, math.rad(90)), Material = M.Wood, Color = rgb(110, 70, 40) })
	end
	for i = 0, 2 do mk(S, "Part", { Name = "CounterLog", Shape = Enum.PartType.Cylinder, Size = Vector3.new(16, 1.05, 1.05), CFrame = C(0, 1.3 + i, -0.3), Material = M.Wood, Color = WOOD[i % 3 + 1] }) end
	mk(S, "Part", { Name = "Counter", Size = Vector3.new(17.2, 0.5, 2.4), CFrame = C(0, 4.05, 0), Material = M.WoodPlanks, Color = rgb(186, 134, 84) })
	mk(S, "Part", { Name = "CounterTrim", Size = Vector3.new(17.4, 0.35, 0.3), CFrame = C(0, 3.75, 1.15), Material = M.SmoothPlastic, Color = T.roof, CanCollide = false })
	mk(S, "Part", { Name = "Header", Shape = Enum.PartType.Cylinder, Size = Vector3.new(17.8, 1.0, 1.0), CFrame = C(0, 9.0, -0.2), Material = M.Wood, Color = rgb(110, 70, 40) })
	mk(S, "Part", { Name = "Inner", Size = Vector3.new(15.6, 8.6, 0.3), CFrame = C(0, 5.1, -8.75), Material = M.WoodPlanks, Color = rgb(92, 60, 38), CanCollide = false })
	local th = math.atan2(4.6, 6.4)
	local slabL = math.sqrt(6.4 ^ 2 + 4.6 ^ 2) + 0.4
	for _, side in { 1, -1 } do
		local cf = C(0, 11.25, if side == 1 then -1.6 else -8.0) * CFrame.Angles(-side * th, 0, 0)
		mk(S, "Part", { Name = "Roof", Size = Vector3.new(19.6, 0.7, slabL), CFrame = cf, Material = M.WoodPlanks, Color = T.roof })
		mk(S, "Part", { Name = "RoofSnow", Size = Vector3.new(19.8, 0.7, slabL * 0.62), CFrame = cf * CFrame.new(0, 0.55, side * slabL * 0.19), Material = M.Snow, Color = SNOW, CanCollide = false })
		mk(S, "Part", { Name = "Fascia", Size = Vector3.new(19.8, 0.9, 0.35), CFrame = C(0, 8.45, if side == 1 then 1.75 else -11.35), Material = M.SmoothPlastic, Color = T.roofDk, CanCollide = false })
	end
	mk(S, "Part", { Name = "RidgeSnow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(20.2, 1.5, 1.5), CFrame = C(0, 13.55, -4.8), Material = M.Snow, Color = SNOW, CanCollide = false })
	for _ = 1, 5 do mk(S, "Part", nc { Name = "SnowLump", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6 * rnd:NextNumber(0.8, 1.3), CFrame = C(rnd:NextNumber(-8, 8), rnd:NextNumber(12.2, 12.9), rnd:NextNumber(-4.2, -3.2)), Material = M.Snow, Color = SNOW }) end

	-- ── сосульки, снежный козырёк, гирлянда, фонари, свет ──
	local x = -9.4
	while x <= 9.4 do
		local len = rnd:NextNumber(0.6, 2.0)
		mk(D, "CornerWedgePart", nc { Name = "Icicle", Size = Vector3.new(0.35, len, 0.35), CFrame = C(x, 8.05 - len / 2, 1.75) * CFrame.Angles(0, rnd:NextNumber(0, 6.28), math.pi), Material = M.Glass, Color = rgb(205, 238, 255), Transparency = 0.12, Reflectance = 0.1 })
		x += rnd:NextNumber(0.55, 1.1)
	end
	mk(D, "Part", nc { Name = "EaveSnow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(19.6, 0.7, 0.7), CFrame = C(0, 9.15, 1.55), Material = M.Snow, Color = SNOW })
	local bulbs = { rgb(255, 70, 80), rgb(255, 215, 60), rgb(80, 230, 110), rgb(80, 170, 255), rgb(255, 110, 210) }
	local prev
	for i = 0, 16 do
		local t = i / 16
		local p = C(-8.6 + 17.2 * t, 8.0 - (1 - (2 * t - 1) ^ 2), 1.95).Position
		if prev then mk(D, "Part", nc { Name = "Wire", Size = Vector3.new(0.08, 0.08, (p - prev).Magnitude), CFrame = CFrame.lookAt((prev + p) / 2, p), Material = M.SmoothPlastic, Color = rgb(30, 30, 30) }) end
		if i > 0 and i < 16 then mk(D, "Part", nc { Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.42, CFrame = CFrame.new(p - Vector3.new(0, 0.22, 0)), Material = M.Neon, Color = bulbs[i % 5 + 1] }) end
		prev = p
	end
	for _, sx in { -1, 1 } do
		local lp = C(sx * 8.3, 7.2, 0.9)
		mk(D, "Part", nc { Name = "Bracket", Size = Vector3.new(0.2, 0.2, 1.3), CFrame = C(sx * 8.3, 8.3, 0.45), Material = M.Metal, Color = rgb(40, 36, 34) })
		mk(D, "Part", nc { Name = "Chain", Size = Vector3.new(0.08, 0.6, 0.08), CFrame = C(sx * 8.3, 7.95, 0.95), Material = M.Metal, Color = rgb(40, 36, 34) })
		mk(D, "Part", nc { Name = "LanternCap", Size = Vector3.new(1.0, 0.25, 1.0), CFrame = lp * CFrame.new(0, 0.65, 0), Material = M.Metal, Color = rgb(45, 40, 36) })
		mk(D, "Part", nc { Name = "LanternFrame", Size = Vector3.new(0.85, 1.1, 0.85), CFrame = lp, Material = M.Glass, Color = rgb(255, 220, 150), Transparency = 0.45 })
		local glow = mk(D, "Part", nc { Name = "LanternGlow", Size = Vector3.new(0.5, 0.75, 0.5), CFrame = lp, Material = M.Neon, Color = rgb(255, 190, 90) })
		mk(D, "Part", nc { Name = "LanternBase", Size = Vector3.new(0.95, 0.2, 0.95), CFrame = lp * CFrame.new(0, -0.6, 0), Material = M.Metal, Color = rgb(45, 40, 36) })
		local pl = Instance.new("PointLight"); pl.Color = rgb(255, 190, 110); pl.Range = 12; pl.Brightness = 1.4; pl.Parent = glow
	end
	local il = mk(D, "Part", nc { Name = "InnerLight", Size = Vector3.one * 0.4, CFrame = C(0, 8.0, -4.5), Transparency = 1 })
	local ipl = Instance.new("PointLight"); ipl.Color = rgb(255, 200, 140); ipl.Range = 13; ipl.Brightness = 1.1; ipl.Parent = il

	-- ── вывеска-доска на коньке с «объёмными» буквами (тень + лицо с параллаксом) ──
	local sb = C(0, 15.6, -4.2)
	for _, sx in { -1, 1 } do mk(D, "Part", { Name = "SignPost", Size = Vector3.new(0.5, 3.2, 0.5), CFrame = C(sx * 5, 13.7, -4.4), Material = M.Wood, Color = rgb(90, 58, 36), CanCollide = false }) end
	mk(D, "Part", nc { Name = "SignBoard", Size = Vector3.new(14, 3.8, 0.6), CFrame = sb, Material = M.WoodPlanks, Color = rgb(96, 62, 38) })
	for _, yy in { 1.95, -1.95 } do mk(D, "Part", nc { Name = "SignTrim", Size = Vector3.new(14.4, 0.35, 0.75), CFrame = sb * CFrame.new(0, yy, 0), Material = M.SmoothPlastic, Color = T.roof }) end
	for _, sx in { -1, 1 } do mk(D, "Part", nc { Name = "SignTrim", Size = Vector3.new(0.35, 4.2, 0.75), CFrame = sb * CFrame.new(sx * 7.05, 0, 0), Material = M.SmoothPlastic, Color = T.roof }) end
	mk(D, "Part", nc { Name = "SignSnow", Size = Vector3.new(14.6, 0.5, 1.0), CFrame = sb * CFrame.new(0, 2.35, 0), Material = M.Snow, Color = SNOW })
	local sh = mk(D, "Part", nc { Name = "SignShadow", Size = Vector3.new(13, 3.2, 0.05), CFrame = sb * CFrame.new(0.12, -0.14, -0.36), Transparency = 1 })
	local fc = mk(D, "Part", nc { Name = "SignLetters", Size = Vector3.new(13, 3.2, 0.05), CFrame = sb * CFrame.new(0, 0, -0.6), Transparency = 1 })
	sgText(sh, Enum.NormalId.Front, T.key, nil, rgb(30, 18, 10)).TextColor3 = rgb(40, 24, 14)
	sgText(fc, Enum.NormalId.Front, T.key, T.txt, rgb(45, 28, 16))

	-- ── коврик-зона (визуал) + Part зоны (контракт «Зоны лобби v2») ──
	local zc = C(0, 0, 6)
	mk(D, "Part", nc { Name = "Doormat", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 10, 10), CFrame = zc * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Neon, Color = T.mat, Transparency = 0.15 })
	mk(D, "Part", nc { Name = "MatInner", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 8.8, 8.8), CFrame = zc * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2), Material = M.SmoothPlastic, Color = T.mat:Lerp(Color3.new(1, 1, 1), 0.55) })
	mk(D, "Part", nc { Name = "MatGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 13, 13), CFrame = zc * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Neon, Color = T.mat, Transparency = 0.82 })
	local lab = mk(D, "Part", nc { Name = "MatLabel", Size = Vector3.new(8, 0.05, 4), CFrame = zc * CFrame.new(0, 0.25, 0) * CFrame.Angles(0, math.rad(90), 0), Transparency = 1 })
	sgText(lab, Enum.NormalId.Top, T.key, nil, T.mat:Lerp(Color3.new(0, 0, 0), 0.55))
	local z = mk(L, "Part", { Name = T.zone or ("Zone_" .. T.opens), Size = Vector3.new(10, 10, 10), CFrame = zc * CFrame.new(0, 5, 0), Transparency = 1, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false })
	z:SetAttribute("Opens", T.opens)
	z:SetAttribute("Label", T.key)
	CS:AddTag(z, "LobbyInteract")

	-- ── ящики, лыжи с палками, сугробы у стыков ──
	local function crate(sz, cf)
		mk(D, "Part", { Name = "Crate", Size = sz, CFrame = cf, Material = M.WoodPlanks, Color = rgb(176, 124, 72) })
		for _, yy in { -1, 1 } do mk(D, "Part", nc { Name = "Band", Size = Vector3.new(sz.X + 0.08, 0.22, sz.Z + 0.08), CFrame = cf * CFrame.new(0, yy * (sz.Y / 2 - 0.2), 0), Material = M.Wood, Color = rgb(110, 72, 42) }) end
	end
	crate(Vector3.one * 2.6, C(10.6, 1.3, -1.2) * CFrame.Angles(0, math.rad(8), 0))
	crate(Vector3.one * 1.8, C(10.8, 3.5, -1.4) * CFrame.Angles(0, math.rad(-14), 0))
	crate(Vector3.one * 1.4, C(11.2, 0.7, 1.2) * CFrame.Angles(0, math.rad(25), 0))
	for i, col in { T.roof, rgb(255, 210, 60) } do
		mk(D, "Part", nc { Name = "Ski", Size = Vector3.new(0.12, 7, 0.45), CFrame = C(-10.1, 3.4, -1.5 - (i - 1) * 1.1) * CFrame.Angles(0, 0, math.rad(-14)), Material = M.SmoothPlastic, Color = col })
	end
	for i = 0, 1 do mk(D, "Part", nc { Name = "Pole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5.5, 0.18, 0.18), CFrame = C(-9.9, 2.7, -4.2 - i * 0.6) * CFrame.Angles(0, 0, math.rad(78)), Material = M.Metal, Color = rgb(60, 60, 70) }) end
	for _, p in { { -9.4, -9.8, 2.6 }, { 9.4, -9.8, 2.4 }, { -9.6, 0.4, 1.8 }, { 12.4, -3.4, 2.0 }, { -6, -10.6, 2.0 }, { 4, -10.7, 2.2 } } do
		mk(D, "Part", nc { Name = "SnowMound", Shape = Enum.PartType.Ball, Size = Vector3.one * p[3], CFrame = C(p[1], 0.05, p[2]), Material = M.Snow, Color = SNOW })
	end

	-- ── товар по теме ──
	if T.key == "SHOP" then
		local a = math.rad(12)
		local rot = CFrame.fromMatrix(Vector3.zero, Vector3.new(1, 0, 0), Vector3.new(0, math.sin(a), -math.cos(a)), Vector3.new(0, math.cos(a), math.sin(a)))
		for i, id in { "Dragon", "Thunder", "Glacier" } do
			local src = A.Boards:FindFirstChild(id)
			if src then
				local m = asModel(src, G, "Board_" .. id)
				m:ScaleTo(1.6)
				m:PivotTo(rot + m:GetPivot().Position)
				local cf, s = m:GetBoundingBox()
				local target = Vector3.new(T.x + (i - 2) * 4.4, Y0 + 1.0 + s.Z / 2 * math.cos(a), 12221.2)
				m:PivotTo(m:GetPivot() + (target - cf.Position))
			end
		end
		for i = 1, 7 do
			local sx = -6.5 + i * 1.7 + rnd:NextNumber(-0.3, 0.3)
			for k = 0, rnd:NextInteger(2, 6) - 1 do
				mk(G, "Part", nc { Name = "Coin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.28, 1.1, 1.1), CFrame = C(sx, 4.45 + k * 0.29, rnd:NextNumber(-0.4, 0.3)) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Metal, Color = rgb(255, 196, 45), Reflectance = 0.15 })
			end
		end
		local cc = C(11, 0, 2.4) * CFrame.Angles(0, math.rad(-20), 0)
		mk(G, "Part", { Name = "GoldCrate", Size = Vector3.new(2.6, 1.6, 2), CFrame = cc * CFrame.new(0, 0.8, 0), Material = M.WoodPlanks, Color = rgb(150, 98, 56) })
		for _ = 1, 10 do mk(G, "Part", nc { Name = "Gold", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 0.9, 0.9), CFrame = cc * CFrame.new(rnd:NextNumber(-0.9, 0.9), 1.7 + rnd:NextNumber(0, 0.35), rnd:NextNumber(-0.6, 0.6)) * CFrame.Angles(rnd:NextNumber(-0.5, 0.5), rnd:NextNumber(0, 6), math.pi / 2), Material = M.Metal, Color = rgb(255, 200, 50), Reflectance = 0.15 }) end
		local bc = L.Huts:FindFirstChild("_BigCoinKeep")
		if bc then
			bc.Name = "BigCoin"
			bc.Parent = G
			local p = C(0, 22.2, -4.2).Position
			bc:PivotTo(CFrame.new(p) * bc:GetPivot().Rotation)
			bc:SetAttribute("SpinCenter", p)
		end
	elseif T.key == "LOCKER" then
		mk(G, "Part", { Name = "Rail", Shape = Enum.PartType.Cylinder, Size = Vector3.new(11, 0.22, 0.22), CFrame = C(0, 7.6, -7.6), Material = M.Metal, Color = rgb(70, 70, 80) })
		for i, col in { rgb(255, 90, 60), rgb(70, 160, 255), rgb(255, 200, 50), rgb(120, 220, 120), rgb(200, 90, 255) } do
			local jx = -5 + i * 1.7
			local r = CFrame.Angles(0, math.rad(rnd:NextNumber(-8, 8)), 0)
			mk(G, "Part", nc { Name = "Hanger", Size = Vector3.new(1.6, 0.12, 0.12), CFrame = C(jx, 7.25, -7.6) * r, Material = M.Metal, Color = rgb(60, 60, 60) })
			mk(G, "Part", nc { Name = "Jacket", Size = Vector3.new(1.9, 2.6, 0.7), CFrame = C(jx, 5.85, -7.6) * r, Material = M.Fabric, Color = col })
			mk(G, "Part", nc { Name = "Zip", Size = Vector3.new(0.12, 2.5, 0.75), CFrame = C(jx, 5.85, -7.6) * r, Material = M.SmoothPlastic, Color = col:Lerp(Color3.new(1, 1, 1), 0.6) })
			for _, sx in { -1, 1 } do mk(G, "Part", nc { Name = "Sleeve", Size = Vector3.new(0.55, 2.3, 0.6), CFrame = C(jx + sx * 1.15, 5.8, -7.6) * r * CFrame.Angles(0, 0, sx * math.rad(6)), Material = M.Fabric, Color = col:Lerp(Color3.new(0, 0, 0), 0.12) }) end
		end
		for i, n in { "Helmet_Phoenix", "Helmet_Horns", "Helmet_Rookie" } do
			local hx = (i - 2) * 4.6
			mk(G, "Part", nc { Name = "Stand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.2, 1.2), CFrame = C(hx, 4.55, 0) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Wood, Color = rgb(90, 58, 36) })
			local src = A.Gear.Helmets:FindFirstChild(n)
			if src then placeM(asModel(src, G, n), 2.0, C(hx, 5.95, 0) * CFrame.Angles(0, math.rad(180 + (i - 2) * 20), 0)) end
		end
		local gs = A.Gear.Goggles:GetChildren()
		for i = 1, math.min(3, #gs) do placeM(asModel(gs[i], G, "Goggles"), 1.8, C(-7.3, 6.8 - i * 1.4, -3 - i * 1.3) * CFrame.Angles(0, math.rad(90), 0)) end
	else -- DAILY
		local gc = { { rgb(255, 90, 120), rgb(255, 230, 120) }, { rgb(80, 180, 255), rgb(255, 255, 255) }, { rgb(120, 220, 120), rgb(255, 90, 90) }, { rgb(200, 110, 255), rgb(255, 220, 80) }, { rgb(255, 200, 60), rgb(220, 60, 80) } }
		local function gift(sz, cf, c)
			mk(G, "Part", { Name = "Gift", Size = sz, CFrame = cf, Material = M.SmoothPlastic, Color = c[1], CanCollide = false })
			mk(G, "Part", nc { Name = "Ribbon", Size = Vector3.new(sz.X + 0.06, sz.Y + 0.06, sz.Z * 0.18), CFrame = cf, Material = M.SmoothPlastic, Color = c[2] })
			mk(G, "Part", nc { Name = "Ribbon", Size = Vector3.new(sz.X * 0.18, sz.Y + 0.06, sz.Z + 0.06), CFrame = cf, Material = M.SmoothPlastic, Color = c[2] })
			for _, sx in { -1, 1 } do mk(G, "Part", nc { Name = "Bow", Shape = Enum.PartType.Ball, Size = Vector3.one * sz.X * 0.28, CFrame = cf * CFrame.new(sx * sz.X * 0.13, sz.Y / 2 + sz.X * 0.1, 0), Material = M.SmoothPlastic, Color = c[2] }) end
		end
		gift(Vector3.new(1.6, 1.4, 1.6), C(-5.5, 5.0, 0) * CFrame.Angles(0, 0.3, 0), gc[1])
		gift(Vector3.new(1.2, 1.0, 1.2), C(-3.6, 4.8, 0.1) * CFrame.Angles(0, -0.4, 0), gc[2])
		gift(Vector3.new(1.4, 1.8, 1.4), C(4.6, 5.2, 0) * CFrame.Angles(0, 0.15, 0), gc[4])
		gift(Vector3.new(2.4, 2.0, 2.4), C(-12.2, 1.0, 0.8) * CFrame.Angles(0, 0.4, 0), gc[3])
		gift(Vector3.new(1.6, 1.4, 1.6), C(-12.0, 2.7, 0.7) * CFrame.Angles(0, -0.3, 0), gc[5])
		gift(Vector3.new(1.3, 1.1, 1.3), C(-10.6, 0.55, 2.6) * CFrame.Angles(0, 0.9, 0), gc[2])
		gift(Vector3.new(2.0, 2.4, 2.0), C(-4.5, 2.0, -6.8) * CFrame.Angles(0, 0.2, 0), gc[5])
		gift(Vector3.new(1.6, 1.6, 1.6), C(5, 1.6, -7) * CFrame.Angles(0, -0.3, 0), gc[1])
		local cal = mk(G, "Part", nc { Name = "Calendar", Size = Vector3.new(8, 4.6, 0.25), CFrame = C(0, 6.6, -8.5), Material = M.SmoothPlastic, Color = rgb(255, 248, 236) })
		mk(G, "Part", nc { Name = "CalendarTop", Size = Vector3.new(8.2, 1.0, 0.35), CFrame = C(0, 9.0, -8.45), Material = M.SmoothPlastic, Color = T.roof })
		local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.LightInfluence = 0.3; g.Parent = cal
		local grid = Instance.new("Frame", g); grid.BackgroundTransparency = 1; grid.Size = UDim2.fromScale(0.94, 0.86); grid.Position = UDim2.fromScale(0.03, 0.07)
		local ul = Instance.new("UIGridLayout", grid); ul.CellSize = UDim2.fromScale(0.23, 0.46); ul.CellPadding = UDim2.fromScale(0.02, 0.06)
		for d = 1, 8 do
			local c = Instance.new("TextLabel")
			c.BackgroundColor3 = if d <= 3 then rgb(255, 200, 230) else rgb(255, 255, 255)
			c.Text = if d <= 3 then d .. "\n✓" else tostring(d)
			c.TextScaled = true
			c.FontFace = Font.new(LUCKY)
			c.TextColor3 = if d <= 3 then rgb(200, 40, 120) else rgb(80, 60, 70)
			Instance.new("UICorner", c).CornerRadius = UDim.new(0.15, 0)
			local st = Instance.new("UIStroke", c); st.Color = rgb(220, 170, 200); st.Thickness = 3; st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			c.Parent = grid
		end
	end
	hut.Parent = L.Huts
end
