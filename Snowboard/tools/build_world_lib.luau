--!nocheck
-- tools/build_world_lib.luau — builder-world v1 (09.11). Ставит ModuleScript ServerStorage._BuilderTools.World.
-- Зависит от ServerStorage._LevelTools.Zone1Build (кривая трассы level-designer, L.P/L.at/L.lw/L.rw).
-- Порядок (каждый шаг — отдельный execute_luau, Edit) — см. tools/build_world_steps.luau.
local f = game.ServerStorage:FindFirstChild("_BuilderTools") or Instance.new("Folder"); f.Name = "_BuilderTools"; f.Parent = game.ServerStorage
local old = f:FindFirstChild("World"); if old then old:Destroy() end
local ms = Instance.new("ModuleScript"); ms.Name = "World"; ms.Source = [===[--!nocheck
local S = require(game.ServerStorage._LevelTools.Zone1Build)
local L = S.L
local W = { L = L }
local C = {
	Snow = Color3.fromRGB(244, 248, 252), Shade = Color3.fromRGB(220, 231, 245), Rock = Color3.fromRGB(160, 80, 63), Rock2 = Color3.fromRGB(132, 60, 50),
	Pine = Color3.fromRGB(47, 107, 58), Pine2 = Color3.fromRGB(58, 122, 66), Trunk = Color3.fromRGB(107, 74, 47),
	Wood = Color3.fromRGB(96, 64, 44), WoodL = Color3.fromRGB(150, 108, 72), Stone = Color3.fromRGB(184, 180, 200), Steel = Color3.fromRGB(150, 158, 180),
	Cyan = Color3.fromRGB(92, 242, 255), Pink = Color3.fromRGB(255, 79, 123), Red = Color3.fromRGB(222, 62, 62), Blue = Color3.fromRGB(47, 120, 230),
	Net = Color3.fromRGB(255, 96, 64), Orange = Color3.fromRGB(255, 140, 26), Dark = Color3.fromRGB(62, 50, 48), Cream = Color3.fromRGB(240, 232, 214),
	Far = Color3.fromRGB(214, 226, 242),
}
W.C = C
local function part(cls, size, cf, col, parent, name) return L.part(cls, size, cf, col, parent, name) end
local function deco(p) p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; return p end
W.part, W.deco = part, deco
local function folder(parent, name, cls)
	local x = parent:FindFirstChild(name)
	if not x then x = Instance.new(cls or "Folder"); x.Name = name; x.Parent = parent end
	return x
end
W.folder = folder
local function decoAll(m) for _, p in m:GetDescendants() do if p:IsA("BasePart") then deco(p) end end end
W.decoAll = decoAll

-- ===== Stud-заглушки кита (PropId = Id из docs/reports/3d_props.md, PrimaryPart = Root по низу) =====
local function stub(id, cf, k, w, d)
	local m = Instance.new("Model"); m.Name = id
	m:SetAttribute("PropId", id); m:SetAttribute("PropScale", k)
	local kv = typeof(k) == "Vector3" and k or Vector3.new(k, k, k)
	local r = part("Part", Vector3.new(w * kv.X, 0.2, d * kv.Z), cf, C.Snow, m, "Root")
	r.Transparency = 1; deco(r); r.CastShadow = false
	m.PrimaryPart = r
	return m, function(cls, size, off, col, name, rot)
		return part(cls, size * kv, cf * CFrame.new(off * kv) * (rot or CFrame.identity), col, m, name)
	end
end
local function sign(p, face, text, col, size)
	local g = L.sign(p, face, text, col or Color3.new(1, 1, 1))
	g.LightInfluence = 0
	return g
end

local PINE = { S = { 6.2, 8.3 }, M = { 8.2, 14.3 }, L = { 9.1, 22.3 } }
function W.pine(parent, cf, size, snow, k, lod, col)
	local dm = PINE[size]; local w, h = dm[1], dm[2]
	local m, add = stub("Pine_" .. size .. (snow and "_Snow" or ""), cf, k, w, w)
	local n = lod and 2 or 3
	local y0 = lod and h * 0.08 or h * 0.16
	if not lod then add("Part", Vector3.new(w * 0.17, y0 + 1, w * 0.17), Vector3.new(0, (y0 + 1) / 2 - 0.5, 0), C.Trunk, "Trunk") end
	local th = (h - y0) / n * 1.25
	for i = 0, n - 1 do
		local wi = w * (1 - i * (lod and 0.42 or 0.3))
		local bottom = y0 + i * (h - y0 - th) / math.max(n - 1, 1)
		local rot = CFrame.Angles(0, (i % 2 == 1) and math.rad(45) or 0, 0)
		add("Part", Vector3.new(wi, th, wi), Vector3.new(0, bottom + th / 2, 0), col or C.Pine, "Tier", rot)
		if snow then add("Part", Vector3.new(wi * 0.74, th * 0.32, wi * 0.74), Vector3.new(0, bottom + th - th * 0.14, 0), C.Snow, "Cap", rot) end
	end
	m.Parent = parent
	return m
end
function W.drift(parent, cf, id, k)
	local A = id == "Drift_A"
	local w, h, d = A and 13 or 21, A and 3.2 or 4.6, A and 6.5 or 7.2
	local m, add = stub(id, cf, k, w, d)
	local y = -0.8
	if A then
		add("Part", Vector3.new(w * 0.55, h, d), Vector3.new(0, y + h / 2, 0), C.Snow, "Hump")
		add("Part", Vector3.new(w * 0.3, h * 0.62, d * 0.8), Vector3.new(-w * 0.33, y + h * 0.31, 0.2), C.Shade, "Hump")
		add("Part", Vector3.new(w * 0.3, h * 0.5, d * 0.75), Vector3.new(w * 0.34, y + h * 0.25, -0.2), C.Shade, "Hump")
	else
		add("Part", Vector3.new(w * 0.36, h, d), Vector3.new(-w * 0.08, y + h / 2, 0), C.Snow, "Hump")
		add("Part", Vector3.new(w * 0.3, h * 0.75, d * 0.88), Vector3.new(w * 0.22, y + h * 0.375, 0.3), C.Snow, "Hump")
		add("Part", Vector3.new(w * 0.24, h * 0.55, d * 0.8), Vector3.new(-w * 0.36, y + h * 0.275, -0.3), C.Shade, "Hump")
		add("Part", Vector3.new(w * 0.14, h * 0.35, d * 0.65), Vector3.new(w * 0.43, y + h * 0.175, 0), C.Shade, "Hump")
	end
	decoAll(m); m.Parent = parent
	return m
end
function W.flag(parent, cf, red, k)
	local col = red and C.Red or C.Blue
	local m, add = stub(red and "Flag_Red" or "Flag_Blue", cf, k or 1, 2.6, 1.5)
	add("Part", Vector3.new(0.3, 6.6, 0.3), Vector3.new(-1.1, 3.3, 0), col, "Pole")
	add("Part", Vector3.new(2.2, 1.4, 0.15), Vector3.new(0.05, 5.6, 0), col, "Cloth")
	add("Part", Vector3.new(1.4, 0.4, 1.2), Vector3.new(-1.1, 0.1, 0), C.Snow, "Mound")
	decoAll(m); m.Parent = parent
	return m
end
function W.netting(parent, cf, k)
	local m, add = stub("Netting", cf, k or 1, 13.6, 2)
	for _, x in { -6.6, 0, 6.6 } do add("Part", Vector3.new(0.4, 4.7, 0.4), Vector3.new(x, 2.35, 0), C.Net, "Stand") end
	local p = add("Part", Vector3.new(13.4, 3.4, 0.12), Vector3.new(0, 2.7, 0), C.Net, "Mesh"); p.Transparency = 0.4; p.CastShadow = false
	add("Part", Vector3.new(13.6, 0.3, 0.3), Vector3.new(0, 4.5, 0), C.Net, "Rail")
	decoAll(m); m.Parent = parent
	return m
end
function W.fence(parent, cf, k)
	local m, add = stub("Fence", cf, k or 1, 8.4, 0.9)
	add("Part", Vector3.new(0.6, 3.8, 0.6), Vector3.new(-4, 1.9, 0), C.Wood, "Post")
	add("Part", Vector3.new(0.6, 3.8, 0.6), Vector3.new(0, 1.9, 0), C.Wood, "Post")
	add("Part", Vector3.new(8.4, 0.55, 0.3), Vector3.new(0, 1.6, 0), C.Wood, "Rail")
	add("Part", Vector3.new(8.4, 0.55, 0.3), Vector3.new(0, 3.1, 0), C.Wood, "Rail")
	add("Part", Vector3.new(8.4, 0.2, 0.45), Vector3.new(0, 3.45, 0), C.Snow, "Snow")
	m.Parent = parent
	return m
end
function W.snowman(parent, cf, k)
	local m, add = stub("Snowman", cf, k or 1, 5.2, 4.1)
	add("Part", Vector3.new(4.6, 3, 4.1), Vector3.new(0, 1.5, 0), C.Snow, "Base")
	add("Part", Vector3.new(3.4, 2.4, 3.2), Vector3.new(0, 4.1, 0), C.Snow, "Mid", CFrame.Angles(0, math.rad(45), 0))
	add("Part", Vector3.new(2.4, 2, 2.4), Vector3.new(0, 6.1, 0), C.Snow, "Head")
	add("Part", Vector3.new(3.4, 0.5, 3.4), Vector3.new(0, 5.25, 0), C.Red, "Scarf")
	add("Part", Vector3.new(2.6, 0.7, 2.6), Vector3.new(0, 7.3, 0), C.Red, "Hat")
	add("Part", Vector3.new(0.4, 0.4, 1.2), Vector3.new(0, 6.1, -1.6), C.Orange, "Nose")
	m.Parent = parent
	return m
end
-- двускатная крыша над шириной w (по X), глубиной d (по Z), от y0 до y1
local function roof(add, w, d, y0, y1, zc)
	local hw, rh = w / 2, y1 - y0
	for side = -1, 1, 2 do
		local wp = Vector3.new(side * hw / 2, y0 + rh / 2, zc)
		add("WedgePart", Vector3.new(d, rh, hw), wp, C.Wood, "Roof", CFrame.Angles(0, side > 0 and -math.pi / 2 or math.pi / 2, 0))
		local th = math.atan2(rh, hw); local sl = math.sqrt(hw * hw + rh * rh)
		local nrm = Vector3.new(side * math.sin(th), math.cos(th), 0)
		add("Part", Vector3.new(sl + 0.8, 0.9, d + 0.8), Vector3.new(side * hw / 2, y0 + rh / 2, zc) + nrm * 0.45, C.Snow, "RoofSnow", CFrame.Angles(0, 0, -side * th))
	end
end
function W.hut(parent, cf, k, text)
	local m, add = stub("Hut", cf, k, 13.1, 11)
	add("Part", Vector3.new(12, 5.75, 9.5), Vector3.new(0, 2.875, 0.5), C.Wood, "Walls")
	add("Part", Vector3.new(12.3, 0.5, 9.8), Vector3.new(0, 1.5, 0.5), C.WoodL, "Log")
	add("Part", Vector3.new(12.3, 0.5, 9.8), Vector3.new(0, 4.3, 0.5), C.WoodL, "Log")
	roof(add, 13.6, 11, 5.75, 9.8, 0.3)
	add("Part", Vector3.new(1.4, 2.6, 1.4), Vector3.new(3, 9.4, 2.4), C.Stone, "Chimney")
	add("Part", Vector3.new(8, 2.2, 0.2), Vector3.new(0, 4.0, -4.31), C.Dark, "Window")
	add("Part", Vector3.new(9, 0.6, 1.6), Vector3.new(0, 2.9, -4.9), C.WoodL, "Counter")
	add("Part", Vector3.new(10, 0.4, 2.6), Vector3.new(0, 5.7, -5.3), C.WoodL, "Awning", CFrame.Angles(math.rad(-14), 0, 0))
	local sp = add("Part", Vector3.new(4.8, 1.5, 0.3), Vector3.new(0, 7.3, -5.2), C.Cream, "SignPoint")
	if text then sign(sp, Enum.NormalId.Front, text, C.Wood) end
	m.Parent = parent
	return m
end
function W.startPad(parent, cf, k)
	local m, add = stub("StartPad", cf, k or 1, 15.2, 14.7)
	add("Part", Vector3.new(13, 0.6, 13), Vector3.new(0, 0.3, 0), C.Stone, "Stone")
	add("Part", Vector3.new(13, 0.6, 13), Vector3.new(0, 0.3, 0), C.Stone, "Stone", CFrame.Angles(0, math.rad(45), 0))
	add("Part", Vector3.new(10.6, 0.3, 10.6), Vector3.new(0, 0.7, 0), C.Snow, "Top")
	add("Part", Vector3.new(10.6, 0.3, 10.6), Vector3.new(0, 0.7, 0), C.Snow, "Top", CFrame.Angles(0, math.rad(45), 0))
	local r = 4.6; local bl = 2 * r * math.tan(math.rad(22.5)) + 0.3
	for i = 0, 7 do
		local a = math.rad(22.5 + i * 45)
		local p = add("Part", Vector3.new(bl, 0.2, 0.7), Vector3.new(math.sin(a) * r, 0.9, math.cos(a) * r), C.Cyan, "StartPad_Neon", CFrame.Angles(0, a, 0))
		p.Material = Enum.Material.Neon; p.CastShadow = false
	end
	local li = Instance.new("PointLight"); li.Color = C.Cyan; li.Range = 16; li.Brightness = 1.6; li.Parent = m:FindFirstChild("Top")
	m.Parent = parent
	return m
end
-- pass = ширина проезда в studs мира (кит: 16 / 20); столбы и высота масштабируются k
function W.arch(parent, cf, k, finish, text, passW)
	local W0k, H = finish and 26.2 or 22.2, finish and 15 or 14
	local pass0 = finish and 20 or 16
	local pass = (passW or pass0 * k) / k
	local pw = (W0k - pass0) / 2
	local W0 = pass + 2 * pw
	local m, add = stub(finish and "FinishArch" or "StartArch", cf, k, W0, 4.3)
	m:SetAttribute("PassWidth", pass * k)
	local px = pass / 2 + pw / 2
	local neon = finish and C.Pink or C.Cyan
	for side = -1, 1, 2 do
		add("Part", Vector3.new(pw + 0.6, 4.6, 4.3), Vector3.new(side * px, -0.7, 0), C.Stone, "Foot")
		add("Part", Vector3.new(pw, H - 1.6, 3.6), Vector3.new(side * px, (H - 1.6) / 2 + 0.8, 0), C.Wood, "Pillar")
		local n = add("Part", Vector3.new(0.3, H - 5, 1.2), Vector3.new(side * (pass / 2 + 0.15), (H - 5) / 2 + 1.6, 0), neon, "Neon")
		n.Material = Enum.Material.Neon; n.CastShadow = false
	end
	add("Part", Vector3.new(W0, 1.6, 4.3), Vector3.new(0, H - 1.4, 0), C.Wood, "Beam")
	add("Part", Vector3.new(W0 + 0.4, 0.6, 4.6), Vector3.new(0, H - 0.3, 0), C.Snow, "Snow")
	local bw, bh, by = math.min(pass - 2, 40), finish and 3.4 or 3, finish and 11.15 - 1 or 10.35 - 1
	local ban = add("Part", Vector3.new(bw, bh, 0.5), Vector3.new(0, by, -0.25), C.Cream, "SignPoint")
	local nb = add("Part", Vector3.new(bw, 0.3, 0.7), Vector3.new(0, by - bh / 2 - 0.3, -0.25), neon, "Neon")
	nb.Material = Enum.Material.Neon; nb.CastShadow = false
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = sign(ban, face, text, C.Wood)
		if finish then
			local t = g:FindFirstChildOfClass("TextLabel"); t.Size = UDim2.fromScale(1, 0.6); t.Position = UDim2.fromScale(0, 0.2)
			for row = 0, 1 do
				for i = 0, 23 do
					if (i + row) % 2 == 0 then
						local fr = Instance.new("Frame"); fr.BorderSizePixel = 0; fr.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
						fr.Size = UDim2.fromScale(1 / 24, 0.1); fr.Position = UDim2.fromScale(i / 24, row == 0 and 0 or 0.9); fr.Parent = g
					end
				end
			end
		end
	end
	m.Parent = parent
	return m
end
function W.liftTower(parent, cf, k)
	local m, add = stub("LiftTower", cf, k, 12.4, 5.3)
	add("Part", Vector3.new(3.4, 1.2, 3.4), Vector3.new(0, 0.2, 0), C.Stone, "Foot")
	add("Part", Vector3.new(1.6, 27.4, 1.6), Vector3.new(0, 14.2, 0), C.Steel, "Pole")
	add("Part", Vector3.new(0.9, 24, 0.25), Vector3.new(0, 13, -0.95), C.Dark, "Ladder")
	add("Part", Vector3.new(12.4, 1.2, 1.4), Vector3.new(0, 28.25, 0), C.Steel, "Arm")
	add("Part", Vector3.new(12.6, 0.4, 1.6), Vector3.new(0, 29.05, 0), C.Snow, "Snow")
	for _, x in { -5.6, 5.6 } do add("Part", Vector3.new(2.4, 0.8, 1.2), Vector3.new(x, 27.3, 0), C.Dark, "Roller") end
	m.Parent = parent
	return m
end
function W.liftChair(parent, cf, k)
	local m, add = stub("LiftChair", cf, k, 4.7, 2.2)
	add("Part", Vector3.new(0.7, 0.7, 0.9), Vector3.new(0, 0, 0), C.Dark, "Grip")
	add("Part", Vector3.new(0.3, 5.4, 0.3), Vector3.new(0, -2.9, 0.6), C.Steel, "Hanger")
	add("Part", Vector3.new(4.7, 0.5, 2.2), Vector3.new(0, -6.3, 0), C.Blue, "Seat")
	add("Part", Vector3.new(4.7, 1.8, 0.3), Vector3.new(0, -5.2, 1.0), C.Blue, "Back")
	add("Part", Vector3.new(4.7, 0.25, 0.25), Vector3.new(0, -4.3, -1.0), C.Steel, "Bar")
	decoAll(m); m.Parent = parent
	return m
end
function W.leaderBoard(parent, cf, k)
	local m, add = stub("LeaderBoardFrame", cf, k, 20.2, 3.2)
	for side = -1, 1, 2 do add("Part", Vector3.new(1.2, 13.4, 1.2), Vector3.new(side * 9.4, 6.7, 0), C.Wood, "Post") end
	add("Part", Vector3.new(18, 10.6, 0.6), Vector3.new(0, 7.8, 0.2), C.Wood, "Board")
	roof(add, 21, 3.4, 13.2, 16.4, 0)
	local sp = add("Part", Vector3.new(15, 8.6, 0.2), Vector3.new(0, 7.8, -0.2), C.Cream, "ScreenPlane")
	local g = Instance.new("SurfaceGui"); g.Name = "Screen"; g.Face = Enum.NormalId.Front; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30; g.LightInfluence = 0; g.Parent = sp
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 0.22); t.BackgroundTransparency = 1; t.Text = "LEADERBOARD"; t.TextScaled = true
	t.Font = Enum.Font.FredokaOne; t.TextColor3 = C.Wood; t.Parent = g
	for i = 1, 5 do
		local r = Instance.new("TextLabel"); r.Size = UDim2.fromScale(0.9, 0.13); r.Position = UDim2.fromScale(0.05, 0.12 + i * 0.145)
		r.BackgroundTransparency = 1; r.TextXAlignment = Enum.TextXAlignment.Left; r.TextScaled = true; r.Font = Enum.Font.FredokaOne
		r.TextColor3 = Color3.fromRGB(90, 80, 110); r.Text = i .. ".  ———"; r.Parent = g
	end
	m.Parent = parent
	return m
end
function W.billboard(parent, pos, text, ws, hs, col)
	local a = part("Part", Vector3.new(1, 1, 1), CFrame.new(pos), C.Snow, nil, "Sign_" .. text)
	a.Transparency = 1; deco(a); a.CastShadow = false
	local g = Instance.new("BillboardGui"); g.Size = UDim2.new(ws, 0, hs, 0); g.LightInfluence = 0; g.MaxDistance = 400; g.Parent = a
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = text; t.TextScaled = true
	t.Font = Enum.Font.FredokaOne; t.TextColor3 = col or Color3.new(1, 1, 1); t.Parent = g
	local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = Color3.fromRGB(28, 52, 96); s.Parent = t
	a.Parent = parent
	return a
end

-- ===== гора =====
function W.massif()
	local m = folder(workspace.Mountain, "Massif", "Model")
	pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
	return m
end
local function outerX(q, side) if side < 0 then return -(L.lw(q) + L.BW + L.SHW - 3) end return L.rw(q) + L.BW + L.SHW - 3 end
W.outerX = outerX
-- клин-склон: верхняя кромка T (вдоль e), спуск наружу n под углом
local function slopeWedge(parent, T, e, n, H, run, len, col, name)
	local Z = -n; local X = e; local Y = Z:Cross(X)
	if Y.Y < 0 then X = -X; Y = -Y end
	local c = T - Y * (H / 2) - Z * (run / 2)
	local p = part("WedgePart", Vector3.new(len, H, run), CFrame.fromMatrix(c, X, Y, Z), col, parent, name)
	return p
end
function W.flanks(a, b)
	local F = folder(W.massif(), "Flanks")
	local STEP = 60; local s = a; local n = 0
	for _ = 1, 200 do
		if s >= b then break end
		local s1 = math.min(s + STEP, b)
		for side = -1, 1, 2 do
			local E0, E1 = L.at(s, outerX(s, side)), L.at(s1, outerX(s1, side))
			local e = (E1 - E0).Unit
			local n2 = Vector3.new(e.X, 0, e.Z).Unit:Cross(Vector3.yAxis) * side
			local T = (E0 + E1) / 2 + Vector3.new(0, 5.5, 0)
			local H = math.min(T.Y + 60, 2040)
			local ang = math.rad(36 + math.noise(s / 380, side * 3.7, 0.5) * 30 + ((n % 2 == 0) and 1.5 or -1.5))
			local run = math.clamp(H / math.tan(ang), 12, 2040)
			ang = math.atan(H / run)
			local len = (E1 - E0).Magnitude + 18 + run * 0.09
			local col = (math.noise(s / 260, side * 1.3, 2.1) > 0.12) and C.Shade or C.Snow
			slopeWedge(F, T, e, n2, H, run, len, col, "Flank").CastShadow = true
			if T.Y > 160 and n % 2 == 0 then
				local fh = T.Y * (0.3 + 0.25 * (math.noise(s / 300, side, 4) + 0.5))
				local xf = (T.Y - fh) / math.tan(ang)
				local a2 = ang * 0.55
				local H2 = fh + 60
				local run2 = math.clamp(H2 / math.tan(a2), 12, 2040)
				slopeWedge(F, Vector3.new(0, fh, 0) + Vector3.new(T.X, 0, T.Z) + n2 * (xf - 25), e, n2, H2, run2, len * 2.3, (n % 4 == 0) and C.Snow or C.Shade, "Foothill")
			end
		end
		n += 1; s = s1
		if n % 20 == 0 then task.wait() end
	end
	return "flanks " .. n
end
-- пик: коробка, поставленная вершиной вверх
local R0
do local v = Vector3.new(1, 1, 1).Unit; R0 = CFrame.fromAxisAngle(v:Cross(Vector3.yAxis).Unit, math.acos(v:Dot(Vector3.yAxis))) end
function W.peak(parent, x, z, topY, sx, sy, sz, yaw, col)
	local rot = CFrame.Angles(0, yaw, 0) * R0
	local topOff = rot:VectorToWorldSpace(Vector3.new(sx, sy, sz) / 2).Y
	local p = part("Part", Vector3.new(sx, sy, sz), CFrame.new(x, topY - topOff, z) * rot, col, parent, "Peak")
	if parent.Name == "Summit" then W.clear(p) end
	return p
end
-- пик со скальными поясами (кирпич шахматкой)
function W.mountain(parent, x, z, topY, size, yaw, rng, rocks)
	W.peak(parent, x, z, topY, size.X, size.Y, size.Z, yaw, C.Snow)
	for i = 1, rocks or 2 do
		local a = rng:NextNumber(0, math.pi * 2); local d = size.Magnitude * rng:NextNumber(0.12, 0.2)
		local k = rng:NextNumber(0.38, 0.5)
		W.peak(parent, x + math.cos(a) * d, z + math.sin(a) * d, topY - size.Y * rng:NextNumber(0.28, 0.45), size.X * k, size.Y * k, size.Z * k, yaw + rng:NextNumber(-0.4, 0.4), (i % 2 == 0) and C.Rock2 or C.Rock)
	end
end
local function clear(p)
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { workspace.Mountain.Zone1, workspace.Lobby }
	for _ = 1, 60 do
		if #workspace:GetPartsInPart(p, op) == 0 then return true end
		p.CFrame = p.CFrame + Vector3.new(0, -40, 60)
	end
	return false
end
W.clear = clear
-- верх горы: наклонная «полка» над стартом Zone1 под будущие участки 2–3 (ЗАГЛУШКА — level-designer заменит при стройке Zone2/3)
-- профиль (z, y): плато старта → терраса Zone2/Zone3 → вершина
W.UPPER = { { 4852, 1253 }, { 6400, 1700 }, { 7900, 2250 }, { 8250, 2260 }, { 9700, 2900 }, { 10150, 3120 } }
W.UPPER_X, W.UPPER_HALF = -90, 620
function W.summit()
	local M = W.massif()
	local P = folder(M, "Summit")
	P:SetAttribute("Note", "placeholder: верх горы под Zone2/Zone3, заменить при стройке")
	local rng = Random.new(5151)
	local U, X0, HW = W.UPPER, W.UPPER_X, W.UPPER_HALF
	local n = 0
	for i = 1, #U - 1 do
		local z0, y0, z1, y1 = U[i][1], U[i][2], U[i + 1][1], U[i + 1][2]
		local pieces = math.ceil((z1 - z0) / 520)
		for k = 0, pieces - 1 do
			local za, zb = z0 + (z1 - z0) * k / pieces, z0 + (z1 - z0) * (k + 1) / pieces
			local ya, yb = y0 + (y1 - y0) * k / pieces, y0 + (y1 - y0) * (k + 1) / pieces
			local A, B = Vector3.new(X0, ya, za), Vector3.new(X0, yb, zb)
			local e = (B - A).Unit
			local up = Vector3.xAxis:Cross(e) -- нормаль полки
			if up.Y < 0 then up = -up end
			local len = (B - A).Magnitude + 6
			local th = 2000
			local c = (A + B) / 2 - up * (th / 2)
			local slab = part("Part", Vector3.new(HW * 2, th, len), CFrame.fromMatrix(c, Vector3.xAxis, up, -e), C.Snow, P, "Bench")
			slab.CastShadow = false
			-- боковые склоны полки
			for side = -1, 1, 2 do
				local T = (A + B) / 2 + Vector3.xAxis * side * HW
				local H = math.min(T.Y + 60, 2040)
				local ang = math.rad(40 + math.noise(za / 500, side * 2.3, 1.7) * 26 + ((n % 2 == 0) and 1.5 or -1.5))
				local run = math.clamp(H / math.tan(ang), 12, 2040)
				slopeWedge(P, T, e, Vector3.xAxis * side, H, run, len + 14, ((n + (side > 0 and 1 or 0)) % 3 == 0) and C.Snow or C.Shade, "BenchFlank")
			end
			n += 1
		end
	end
	-- вершина + скальные пояса (кирпич шахматкой) + боковые пики-ориентиры
	W.mountain(P, X0, 10650, 3950, Vector3.new(1500, 1400, 1400), 0.5, rng, 3)
	W.mountain(P, X0 - 1250, 9300, 3150, Vector3.new(1400, 1300, 1300), 1.1, rng, 2)
	W.mountain(P, X0 + 1300, 9700, 3350, Vector3.new(1500, 1300, 1400), 2.0, rng, 2)
	W.mountain(P, X0 - 1350, 6900, 2350, Vector3.new(1300, 1100, 1200), 2.4, rng, 2)
	W.mountain(P, X0 + 1400, 7300, 2500, Vector3.new(1300, 1200, 1200), 0.2, rng, 2)
	-- скалы-ступени на кромках полки (силуэт гребня)
	for i = 1, 14 do
		local t = (i - 0.5) / 14
		local z = U[1][1] + (U[#U][1] - U[1][1]) * t
		local yb = 0
		for j = 1, #U - 1 do if z >= U[j][1] and z <= U[j + 1][1] then yb = U[j][2] + (U[j + 1][2] - U[j][2]) * (z - U[j][1]) / (U[j + 1][1] - U[j][1]) end end
		for side = -1, 1, 2 do
			if rng:NextNumber() < 0.7 then
				local sz = rng:NextNumber(110, 260)
				W.peak(P, X0 + side * (HW + rng:NextNumber(-30, 120)), z + rng:NextNumber(-80, 80), yb + sz * rng:NextNumber(0.25, 0.55), sz, sz * 0.8, sz, rng:NextNumber(0, 6), ((i + side) % 2 == 0) and C.Rock or C.Rock2)
			end
		end
	end
	-- террасы будущих участков: деревянные ворота-заглушки (закрыты)
	for zi, z in { 7900, 9700 } do
		local yb = (zi == 1) and 2250 or 2900
		local cf = CFrame.new(X0, yb + 2, z) * CFrame.Angles(0, 0, 0)
		local g = W.arch(P, cf, 5, false, zi == 1 and "PINE RIDGE" or "ICE CANYON")
		g:SetAttribute("Note", "декор: будущий старт Zone" .. (zi + 1))
	end
	return "summit parts " .. #P:GetDescendants()
end
function W.backdrop()
	local B = folder(workspace.Mountain, "Backdrop", "Model")
	pcall(function() B.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
	local rng = Random.new(777)
	local n = 0
	for i = 0, 25 do
		local a = i / 26 * math.pi * 2 + rng:NextNumber(-0.08, 0.08)
		local r = rng:NextNumber(10500, 13500)
		local x, z = math.sin(a) * r, 4500 + math.cos(a) * r
		local sz = rng:NextNumber(1500, 2040)
		local top = (math.cos(a) > 0.3) and rng:NextNumber(2200, 3400) or rng:NextNumber(1100, 2200)
		W.peak(B, x, z, top, sz, sz * rng:NextNumber(0.7, 1), sz * rng:NextNumber(0.8, 1), rng:NextNumber(0, 6.28), (i % 3 == 0) and C.Snow or C.Far)
		if i % 2 == 0 then W.peak(B, x + rng:NextNumber(-600, 600), z + rng:NextNumber(-600, 600), top * 0.6, sz * 0.5, sz * 0.45, sz * 0.5, rng:NextNumber(0, 6.28), C.Rock2) end
		n += 1
	end
	-- дальняя земля под хребтами
	local G = folder(B, "FarGround")
	for gx = -6, 6 do
		for gz = -5, 9 do
			if not (gx >= -1 and gx <= 1 and gz >= 0 and gz <= 3) then
				local p = part("Part", Vector3.new(2048, 16, 2048), CFrame.new(gx * 2048, -8.2, gz * 2048), C.Snow, G, "FarGround")
				p.CastShadow = false
			end
		end
	end
	return "backdrop peaks " .. n
end
local function rp(list)
	local p = RaycastParams.new(); p.FilterType = Enum.RaycastFilterType.Include; p.FilterDescendantsInstances = list
	return p
end
W.rp = rp
function W.down(pos, params)
	return workspace:Raycast(pos + Vector3.new(0, 1500, 0), Vector3.new(0, -4000, 0), params)
end
function W.outcrops(seed, count, big)
	local M = W.massif()
	local tgt = big and folder(M, "Cliffs") or folder(workspace.Mountain, "Outcrops", "Model")
	local params = rp({ M.Flanks })
	local rng = Random.new(seed)
	local n = 0
	for i = 1, count do
		local s = rng:NextNumber(-200, 4380)
		local side = rng:NextNumber() < 0.5 and -1 or 1
		local _, r = L.frame(s, 0)
		local base = L.at(s, outerX(s, side))
		local u = big and rng:NextNumber(120, 700) or rng:NextNumber(25, 260)
		local h = W.down(base + r * side * u, params)
		if h and h.Normal.Y < 0.97 then
			local sz = big and rng:NextNumber(45, 140) or rng:NextNumber(10, 28)
			local up = h.Normal
			local fwd = (Vector3.new(r.X, 0, r.Z) * side):Cross(up)
			local cf = CFrame.lookAt(h.Position, h.Position + fwd, up) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0)
			local m = Instance.new("Model"); m.Name = "Outcrop"
			for j = 1, 3 do
				local k = ({ 1, 0.7, 0.45 })[j]
				local off = ({ Vector3.zero, Vector3.new(0.6, -0.1, 0.25), Vector3.new(-0.55, -0.15, -0.3) })[j] * sz
				local b = part("Part", Vector3.new(sz * k * 1.1, sz * k * 0.75, sz * k * 0.9), cf * CFrame.new(off) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, 1.5), rng:NextNumber(-0.15, 0.15)), ((i + j) % 2 == 0) and C.Rock or C.Rock2, m, "Rock")
				if j == 1 then
					local cap = part("Part", Vector3.new(b.Size.X * 0.82, sz * 0.12, b.Size.Z * 0.82), b.CFrame * CFrame.new(0, b.Size.Y / 2 + sz * 0.02, 0), C.Snow, m, "Cap")
					cap.CastShadow = false
				end
			end
			m.Parent = tgt
			n += 1
		end
		if i % 25 == 0 then task.wait() end
	end
	return "outcrops " .. n
end
-- лес: редкие ёлки на плечах у кромки + плотные рощи на склонах
function W.forest(a, b, seed)
	local Fo = folder(workspace.Mountain, "Forest", "Model")
	local M = W.massif()
	local pShoulder = rp({ workspace.Mountain.Zone1.Shoulders })
	local pFlank = rp({ M.Flanks })
	local rng = Random.new(seed)
	local s = a; local nT = 0
	for _ = 1, 300 do
		if s >= b then break end
		local sec = folder(Fo, "Sec" .. math.floor((s + 220) / 600), "Model")
		local _, r = L.frame(s, 0)
		for side = -1, 1, 2 do
			local edge = (side < 0) and L.lw(s) or L.rw(s)
			if rng:NextNumber() < 0.42 then
				local x = side * (edge + L.BW + rng:NextNumber(12, L.SHW - 6))
				local h = W.down(L.at(s, x), pShoulder)
				if h and h.Normal.Y > 0.8 then
					local big = rng:NextNumber() < 0.4
					W.pine(sec, CFrame.new(h.Position - Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), big and "M" or "S", rng:NextNumber() < 0.75, rng:NextNumber(1.0, 1.35), false, rng:NextNumber() < 0.5 and C.Pine or C.Pine2)
					nT += 1
				end
			end
			if rng:NextNumber() < 0.6 then
				local base = L.at(s, outerX(s, side))
				local u0 = rng:NextNumber(30, 420)
				local cnt = rng:NextInteger(5, 12)
				local rad = 18 + cnt * 4
				for _ = 1, cnt do
					local p = base + r * side * (u0 + rng:NextNumber(-rad, rad)) + Vector3.new(rng:NextNumber(-rad, rad), 0, rng:NextNumber(-rad, rad))
					local h = W.down(p, pFlank)
					if h and h.Normal.Y > 0.55 then
						local k = rng:NextNumber(1.5, 2.6)
						W.pine(sec, CFrame.new(h.Position - Vector3.new(0, 1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), rng:NextNumber() < 0.6 and "L" or "M", rng:NextNumber() < 0.7, k, true, rng:NextNumber() < 0.5 and C.Pine or C.Pine2)
						nT += 1
					end
				end
			end
		end
		s += rng:NextNumber(55, 105)
		task.wait()
	end
	for _, m in Fo:GetChildren() do pcall(function() m.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh end) end
	return "trees " .. nT
end
-- полоса-заглушка трассы для вида издалека (внутри плит, видна только когда участок выгружен стримингом)
function W.trackProxy()
	local P = folder(W.massif(), "TrackProxy")
	local s = -220; local n = 0
	for _ = 1, 200 do
		if s >= 4600 then break end
		local s1 = math.min(s + 40, 4620); local sm = (s + s1) / 2
		local lw, rw = L.lw(sm), L.rw(sm)
		local w = lw + rw + 2 * (L.BW + L.SHW) - 6
		local len = (L.P(s1) - L.P(s)).Magnitude + 2
		local p = part("Part", Vector3.new(w, 2.5, len), L.frame(sm, (rw - lw) / 2) * CFrame.new(0, -2.6, 0), C.Snow, P, "Proxy")
		deco(p); p.CastShadow = false
		n += 1; s = s1
	end
	return "proxy " .. n
end
function W.count(root)
	local c = {}
	for _, d in (root or workspace):GetDescendants() do
		local id = d:GetAttribute("PropId")
		if id then c[id] = (c[id] or 0) + 1 end
	end
	return c
end
return W
]===]; ms.Parent = f
return "World installed"
