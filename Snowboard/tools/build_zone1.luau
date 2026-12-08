--!nocheck
-- tools/build_zone1.luau — ПЕРЕСБОРКА участка 1 «Bunny Slope» (level-designer, 09.11).
-- Исходники: zone1_lib.luau (кривая трассы, палитра, хелперы), zone1_stages.luau (поверхность/борта/тело горы/остров),
-- zone1_props.luau (маркеры StartGate/Finish/TrackNode, элементы, декор), seam_check_zone1.luau (стыки), zone1_plot.py (схема).
-- Порядок (каждый шаг — отдельный вызов execute_luau, Edit; большие постройки частями):
--   0) workspace.Mountain.Zone1:Destroy() (если пересобираешь с нуля; Mountain.Valley не трогать)
--   1) вставить этот файл целиком → ставит ModuleScript'ы ServerStorage._LevelTools.Zone1Build / Zone1Props
--   2) local S=require(game.ServerStorage._LevelTools.Zone1Build)
--      S.surface(-220,600); S.surface(600,1800); S.surface(1800,3100); S.surface(3100,4620)   -- 4 вызова
--      S.island(); S.body(-220,2300); S.body(2300,4620)
--   3) local P=require(game.ServerStorage._LevelTools.Zone1Props); P.markers(); P.elements(); P.decor()
--   4) seam_check_zone1.luau → ожидаемо steps≈27 (0.31–0.36, по краям крутого поворота s≈3500), miss 0
--   5) build_lobby.luau (лобби + свет + Baseplate цвет)
-- Таблицы SLOPE/HEAD/HALF/OFF в zone1_lib — главные ручки раскладки (уклон, повороты, ширина, развилка).
local f = game.ServerStorage:FindFirstChild("_LevelTools") or Instance.new("Folder"); f.Name = "_LevelTools"; f.Parent = game.ServerStorage
for _, n in { "Zone1Build", "Zone1Props" } do local o = f:FindFirstChild(n); if o then o:Destroy() end end
local b = Instance.new("ModuleScript"); b.Name = "Zone1Build"; b.Source = [===[--!nocheck
-- tools/zone1_lib.luau — общая геометрия участка 1 «Bunny Slope» (level-designer, 09.11).
-- Центральная линия трассы строится по таблицам уклона и курса (s = горизонтальная дистанция, studs).
-- Используется build_zone1.luau. Запуск: см. шапку build_zone1.luau.
local CS = game:GetService("CollectionService")
local L = {}
L.LEN = 4500          -- длина участка по центру (studs, горизонт.)
L.N = 4620            -- + выкат к лобби
L.BACK = 220          -- плато над стартом (s < 0)
L.GROUND = 1          -- верх площадки лобби
L.ZEND = 120          -- z конца выката (северный край лобби)
L.T = 4               -- толщина плиты трассы
L.SEG = 10            -- длина сегмента поверхности
L.BW, L.BH = 8, 6     -- борт-сугроб: ширина скоса, высота (+4 гребень)
L.SHW = 60            -- полка (плечо) за бортом, на T ниже трассы
L.START_S, L.FINISH_S = 30, 4455

-- уклон (град) и курс (град) по доле f = s/LEN, сглаживание smoothstep между точками
L.SLOPE = {{0,1},{0.025,2},{0.05,8},{0.15,9},{0.2,13},{0.38,15},{0.45,17},{0.66,17},{0.72,19},{0.8,22},{0.86,22},{0.9,18},{0.92,15},{0.935,15},{0.945,24},{0.97,24},{1.0,4},{1.02,0},{2,0}}
L.HEAD  = {{0,0},{0.05,0},{0.1,18},{0.15,8},{0.22,-12},{0.3,-22},{0.36,-5},{0.42,0},{0.48,8},{0.62,8},{0.7,0},{0.76,-20},{0.82,5},{0.88,22},{0.92,8},{0.95,8},{1.0,0},{2,0}}
-- полуширина основной линии (влево и вправо от центра)
L.HALF  = {{0,60},{0.03,60},{0.13,58},{0.17,52},{0.40,50},{0.42,46},{0.69,46},{0.72,48},{0.95,46},{0.985,60},{1.1,64}}
-- смещение рискованной линии вправо от основной (развилка 42–69%)
L.OFF   = {{0,0},{0.42,0},{0.47,94},{0.64,94},{0.69,0},{2,0}}
L.RISKY_HALF = 20

function L.cp(t, f)
	if f <= t[1][1] then return t[1][2] end
	for i = 1, #t - 1 do
		local a, b = t[i], t[i + 1]
		if f <= b[1] then
			local u = (f - a[1]) / (b[1] - a[1]); u = u * u * (3 - 2 * u)
			return a[2] + (b[2] - a[2]) * u
		end
	end
	return t[#t][2]
end

-- центр трассы: pts[s] (s = -BACK..N), верх поверхности снега
local pts = {}
do
	local raw = {}
	local x, y, z = 0, 0, 0
	raw[0] = Vector3.zero
	for s = 1, L.N do
		local f = (s - 0.5) / L.LEN
		local h = math.rad(L.cp(L.HEAD, f)); local a = math.rad(L.cp(L.SLOPE, f))
		x += math.sin(h); z += math.cos(h); y -= math.tan(a)
		raw[s] = Vector3.new(x, y, z)
	end
	for s = 1, L.BACK do raw[-s] = Vector3.new(0, 0, -s) end
	local e = raw[L.N]
	for s = -L.BACK, L.N do
		local r = raw[s]
		pts[s] = Vector3.new(r.X - e.X, r.Y - e.Y + L.GROUND, -(r.Z - e.Z) + L.ZEND)
	end
end
function L.P(s)
	s = math.clamp(s, -L.BACK, L.N)
	local i = math.floor(s); local k = s - i
	if i >= L.N then return pts[L.N] end
	return pts[i]:Lerp(pts[i + 1], k)
end
function L.half(s) return L.cp(L.HALF, s / L.LEN) end
function L.off(s) return L.cp(L.OFF, s / L.LEN) end
function L.lw(s) return L.half(s) end
function L.rw(s) return math.max(L.half(s), L.off(s) + L.RISKY_HALF) end
-- кадр склона в точке s, смещение x вправо: Look = вниз по склону, Up = нормаль (без крена)
function L.frame(s, x)
	local a, b = L.P(s - 2), L.P(s + 2)
	local d = (b - a).Unit
	local r = d:Cross(Vector3.yAxis).Unit
	local u = r:Cross(d)
	return CFrame.fromMatrix(L.P(s) + r * (x or 0), r, u), r, u, d
end
-- вертикальный кадр (для деревьев, ворот): курс вниз по склону
function L.upright(s, x, yaw)
	local _, r, _, d = L.frame(s, 0)
	local p = L.P(s) + r * (x or 0)
	local h = Vector3.new(d.X, 0, d.Z).Unit
	return CFrame.lookAt(p, p + h) * CFrame.Angles(0, yaw or 0, 0)
end

-- палитра (style-guide Snowboard + Kart)
L.C = {
	Snow = Color3.fromRGB(244, 248, 252), SnowShade = Color3.fromRGB(226, 236, 246),
	Ice = Color3.fromRGB(168, 221, 245), Rock = Color3.fromRGB(160, 80, 63), Rock2 = Color3.fromRGB(138, 63, 51),
	Pine = Color3.fromRGB(47, 107, 58), Pine2 = Color3.fromRGB(60, 127, 69), Trunk = Color3.fromRGB(107, 74, 47),
	Path = Color3.fromRGB(184, 180, 200), Boost = Color3.fromRGB(255, 140, 26), Blue = Color3.fromRGB(47, 140, 255),
	Pickup = Color3.fromRGB(95, 211, 255), Wood = Color3.fromRGB(150, 105, 70), Dark = Color3.fromRGB(45, 45, 55),
	Grey = Color3.fromRGB(150, 150, 165),
}
local FACES = { "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface" }
function L.part(cls, size, cf, color, parent, name, tags)
	local p = Instance.new(cls or "Part")
	p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = Enum.Material.Plastic
	for _, f in FACES do p[f] = Enum.SurfaceType.Studs end
	p.Name = name or p.ClassName
	if tags then for _, t in tags do CS:AddTag(p, t) end end
	p.Parent = parent
	return p
end
function L.marker(size, cf, parent, name, tags)
	local p = L.part("Part", size, cf, Color3.new(1, 1, 1), parent, name, tags)
	p.Transparency = 1; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false
	return p
end
function L.folder(parent, name)
	local f = parent:FindFirstChild(name)
	if f then f:Destroy() end
	f = Instance.new("Folder"); f.Name = name; f.Parent = parent
	return f
end
-- точка на краю коридора: s, смещение вправо x (по кадру центральной линии)
function L.at(s, x)
	local _, r = L.frame(s, 0)
	return L.P(s) + r * x
end
-- клин вдоль ломаной кромки xf(s) между s0..s1, поднимается в сторону side (+1 вправо / -1 влево)
function L.edgeWedge(s0, s1, xf, side, h, bw, color, parent, name, tags)
	local E0, E1 = L.at(s0, xf(s0)), L.at(s1, xf(s1))
	local e = (E1 - E0).Unit
	local n = e:Cross(Vector3.yAxis).Unit * side
	local up = (side > 0) and n:Cross(e) or e:Cross(n)
	local len = (E1 - E0).Magnitude + 1
	local pos = (E0 + E1) / 2 + n * (bw / 2) + up * (h / 2)
	local cf = CFrame.fromMatrix(pos, up:Cross(n), up, n)
	return L.part("WedgePart", Vector3.new(len, h, bw), cf, color, parent, name, tags), E0, E1, e, n, up
end
-- брус вдоль кромки, сдвинутый наружу на off (от кромки до центра бруса)
function L.edgeBlock(s0, s1, xf, side, off, w, h, color, parent, name, tags)
	local E0, E1 = L.at(s0, xf(s0)), L.at(s1, xf(s1))
	local e = (E1 - E0).Unit
	local n = e:Cross(Vector3.yAxis).Unit * side
	local up = (side > 0) and n:Cross(e) or e:Cross(n)
	local len = (E1 - E0).Magnitude + 1
	local pos = (E0 + E1) / 2 + n * off + up * (h / 2)
	return L.part("Part", Vector3.new(w, h, len), CFrame.lookAt(pos, pos + e, up), color, parent, name, tags)
end
function L.zone()
	local m = workspace:FindFirstChild("Mountain")
	if not m then m = Instance.new("Model"); m.Name = "Mountain"; m.Parent = workspace end
	local z = m:FindFirstChild("Zone1")
	if not z then z = Instance.new("Model"); z.Name = "Zone1"; z:SetAttribute("Zone", 1); z.Parent = m end
	return z
end
function L.sign(part, face, text, color, bg)
	local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20; g.LightInfluence = 0.2; g.Parent = part
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = bg and 0 or 1
	if bg then t.BackgroundColor3 = bg end
	t.Text = text; t.TextScaled = true; t.Font = Enum.Font.FredokaOne; t.TextColor3 = color or Color3.new(1, 1, 1)
	t.Parent = g
	local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = Color3.fromRGB(30, 40, 60); s.Parent = t
	return g
end
-- ===== этапы сборки участка 1 (используют L из zone1_lib) =====
local S = {}
local C = L.C
local Z
local function F(name) local f = Z:FindFirstChild(name); if not f then f = Instance.new("Folder"); f.Name = name; f.Parent = Z end; return f end

-- плита поверхности между s0..s1, по x от xa до xb (вправо), верх = плоскость склона
local function slab(s0, s1, xa, xb, color, parent, tags, mat)
	local sm = (s0 + s1) / 2
	local cf = L.frame(sm, (xa + xb) / 2)
	local len = (L.P(s1) - L.P(s0)).Magnitude + 5
	local p = L.part("Part", Vector3.new(xb - xa, L.T, len), cf * CFrame.new(0, -L.T / 2, 0), color, parent, "Slab", tags)
	if mat then p.Material = mat end
	p.CastShadow = false
	return p
end

-- 1) поверхность + борта + плечи. Аргументы: диапазон s
function S.surface(a, b)
	Z = L.zone()
	local surf, walls, sh = F("Surface"), F("Walls"), F("Shoulders")
	local ICE0, ICE1 = 0.535 * L.LEN, 0.575 * L.LEN
	local n = 0
	local s = a
	for _ = 1, 2000 do
		if s >= b then break end
		local s1 = math.min(s + L.SEG, b)
		local sm = (s + s1) / 2
		local lw, rw = L.lw(sm), L.rw(sm)
		local off = L.off(sm)
		if sm > ICE0 and sm < ICE1 and off > 60 then
			local ia, ib = off - 18, off + 18
			slab(s, s1, -lw, ia, C.Snow, surf, { "Snow" })
			slab(s, s1, ia, ib, C.Ice, surf, { "Ice" }, Enum.Material.Plastic).Name = "IceSlab"
			if rw > ib then slab(s, s1, ib, rw, C.Snow, surf, { "Snow" }) end
		else
			slab(s, s1, -lw, rw, C.Snow, surf, { "Snow" })
		end
		-- борта (SoftWall) + плечи
		L.edgeWedge(s, s1, function(q) return -L.lw(q) end, -1, L.BH, L.BW, C.SnowShade, walls, "SoftWall", { "SoftWall" })
		L.edgeWedge(s, s1, L.rw, 1, L.BH, L.BW, C.SnowShade, walls, "SoftWall", { "SoftWall" })
		local lo = L.edgeBlock(s, s1, function(q) return -L.lw(q) end, -1, L.BW + L.SHW / 2 - 0.5, L.SHW + 1, L.BH + 8, C.Snow, sh, "Shoulder")
		lo.CFrame = lo.CFrame * CFrame.new(0, -8, 0)
		local ro = L.edgeBlock(s, s1, L.rw, 1, L.BW + L.SHW / 2 - 0.5, L.SHW + 1, L.BH + 8, C.Snow, sh, "Shoulder")
		ro.CFrame = ro.CFrame * CFrame.new(0, -8, 0)
		lo.CastShadow = false; ro.CastShadow = false
		n += 1
		s = s1
		if n % 40 == 0 then task.wait() end
	end
	return "surface " .. a .. ".." .. b .. " segs " .. n
end

-- 2) тело горы: вертикальные блоки + клин сверху, шаг 40, и 2 яруса шире/ниже
function S.body(a, b)
	Z = L.zone()
	local bd = F("Body")
	local STEP = 40
	local n = 0
	local s = a
	for _ = 1, 500 do
		if s >= b then break end
		local s1 = math.min(s + STEP, b)
		local P0, P1 = L.P(s), L.P(s1)
		local hz = Vector3.new(P1.X - P0.X, 0, P1.Z - P0.Z)
		local hl = hz.Magnitude
		local d = hz.Unit
		local mid = (P0 + P1) / 2
		local half = (L.lw((s + s1) / 2) + L.rw((s + s1) / 2)) / 2 + L.BW + L.SHW - 4
		local cx = (L.rw((s + s1) / 2) - L.lw((s + s1) / 2)) / 2
		local r = d:Cross(Vector3.yAxis)
		for tier = 0, 2 do
			local w = (half * 2) + tier * 140
			local top = math.min(P0.Y, P1.Y) - L.T - 0.5 - tier * 45
			local drop = math.abs(P0.Y - P1.Y)
			if top > 2 then
				local bottom = 0
				local h = top - bottom
				local col = (tier == 0) and (((n % 2) == 0) and C.Rock or C.Rock2) or ((tier == 1) and C.SnowShade or C.Snow)
				local base = Vector3.new(mid.X, 0, mid.Z) + r * cx
				local blk = L.part("Part", Vector3.new(w, h, hl + 2), CFrame.lookAt(base + Vector3.new(0, bottom + h / 2, 0), base + Vector3.new(0, bottom + h / 2, 0) + d), col, bd, "Body" .. tier)
				blk.CastShadow = tier == 0
				if drop > 0.5 then
					-- клин: высокая сторона вверх по склону (против d)
					local wp = base + Vector3.new(0, top + drop / 2, 0)
					local wcf = CFrame.lookAt(wp, wp + d) -- Z = -d → высота растёт против d (вверх по склону)
					L.part("WedgePart", Vector3.new(w, drop, hl + 2), wcf, col, bd, "BodyCap" .. tier).CastShadow = false
				end
			end
		end
		n += 1
		s = s1
		if n % 10 == 0 then task.wait() end
	end
	return "body " .. a .. ".." .. b .. " blocks " .. n
end

-- 3) остров развилки (между основной и рискованной линиями)
function S.island()
	Z = L.zone()
	local isl = L.folder(Z, "ForkIsland")
	local function ia(q) return L.half(q) end
	local function ib(q) return L.off(q) - L.RISKY_HALF end
	local s, n = 0.43 * L.LEN, 0
	for _ = 1, 200 do
		if s >= 0.685 * L.LEN then break end
		local s1 = s + L.SEG
		local gap = ib(s) - ia(s)
		local gap1 = ib(s1) - ia(s1)
		if gap > 13 and gap1 > 13 then
			L.edgeWedge(s, s1, ia, 1, L.BH, 6, C.SnowShade, isl, "SoftWall", { "SoftWall" })
			L.edgeWedge(s, s1, ib, -1, L.BH, 6, C.SnowShade, isl, "SoftWall", { "SoftWall" })
			local m = (s + s1) / 2
			local xa, xb = ia(m) + 6, ib(m) - 6
			if xb - xa > 1 then
				local cf = L.frame(m, (xa + xb) / 2)
				local len = (L.P(s1) - L.P(s)).Magnitude + 1.5
				L.part("Part", Vector3.new(xb - xa + 1, L.BH, len), cf * CFrame.new(0, L.BH / 2, 0), C.Snow, isl, "IslandTop", { "SoftWall" })
			end
			n += 1
		end
		s = s1
	end
	return "island segs " .. n
end
S.L = L
return S
]===]; b.Parent = f
local p = Instance.new("ModuleScript"); p.Name = "Zone1Props"; p.Source = [===[--!nocheck
-- tools/zone1_props.luau — элементы трассы участка 1 (служебные маркеры, кочки, ускорители, пикапы,
-- трамплины, препятствия, мягкие препятствия, ворота). Требует модуль Zone1Build (ServerStorage._LevelTools).
local CS = game:GetService("CollectionService")
local S = require(game.ServerStorage._LevelTools.Zone1Build)
local L = S.L
local C = L.C
local P = {}
local function Z() return L.zone() end
local function tagAll(m, tag) for _, d in m:GetDescendants() do if d:IsA("BasePart") then CS:AddTag(d, tag) end end; if m:IsA("BasePart") then CS:AddTag(m, tag) end end
local function model(parent, name) local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m end
local function sf(s, x, dy) return L.frame(s, x) * CFrame.new(0, dy or 0, 0) end -- кадр на поверхности склона

-- ===== служебное: старт, финиш, ноды =====
function P.markers()
	local z = Z()
	for _, n in { "StartGate", "Finish", "TrackNodes" } do local o = z:FindFirstChild(n); if o then o:Destroy() end end
	local st = L.marker(Vector3.new(12, 6, 4), L.upright(L.START_S, 0) * CFrame.new(0, 3.5, 0), z, "StartGate", { "StartGate" })
	st:SetAttribute("Zone", 1)
	local fin = L.marker(Vector3.new(L.half(L.FINISH_S) * 2 + 4, 40, 8), L.upright(L.FINISH_S, 0) * CFrame.new(0, 18, 0), z, "Finish", { "Finish" })
	fin:SetAttribute("Zone", 1)
	local nf = Instance.new("Folder"); nf.Name = "TrackNodes"; nf.Parent = z
	local i = 0
	local s = L.START_S
	for _ = 1, 200 do
		if s > L.FINISH_S then break end
		i += 1
		local n = L.marker(Vector3.new(4, 4, 4), L.upright(s, 0) * CFrame.new(0, 3, 0), nf, "Node" .. i, { "TrackNode" })
		n:SetAttribute("Zone", 1); n:SetAttribute("Index", i)
		if s == L.FINISH_S then break end
		s = math.min(s + 50, L.FINISH_S)
	end
	return "nodes " .. i
end

-- ===== кочка: горб из двух клиньев (подъём/спуск), высота h, длина len, ширина w =====
local function bump(parent, s, x, w, len, h)
	local m = model(parent, "Bump")
	local f = L.frame(s, x)
	-- подъём: высокая сторона вниз по склону (к центру горба)
	-- кадр склона: +Z = вверх по склону. Верхняя половина растёт вниз по склону, нижняя — спадает
	L.part("WedgePart", Vector3.new(w, h, len / 2), f * CFrame.new(0, h / 2, len / 4) * CFrame.Angles(0, math.pi, 0), C.SnowShade, m, "BumpUp")
	L.part("WedgePart", Vector3.new(w, h, len / 2), f * CFrame.new(0, h / 2, -len / 4), C.SnowShade, m, "BumpDown")
	tagAll(m, "Bump")
	return m
end

-- ===== ускоритель: плита вровень со снегом + шевроны =====
local function booster(parent, s, x, w)
	local m = model(parent, "Booster")
	local f = L.frame(s, x)
	local base = L.part("Part", Vector3.new(w or 14, 0.4, 24), f * CFrame.new(0, -0.15, 0), C.Boost, m, "BoostPad")
	for k = 0, 2 do
		for side = -1, 1, 2 do
			local c = L.part("Part", Vector3.new(5, 0.3, 1.6), f * CFrame.new(side * 2.2, 0.1, -7 + k * 7) * CFrame.Angles(0, side * math.rad(35), 0), Color3.new(1, 1, 1), m, "Chevron")
			c.CanCollide = false; c.CanQuery = false
		end
	end
	tagAll(m, "Booster")
	return m
end

-- ===== пикап-снежинка =====
local function pickup(parent, s, x)
	local m = model(parent, "Pickup")
	local f = L.upright(s, x) * CFrame.new(0, 4.5, 0)
	for k = 0, 2 do
		local b = L.part("Part", Vector3.new(4, 0.8, 0.8), f * CFrame.Angles(0, 0, math.rad(60 * k)), C.Pickup, m, "Flake")
		b.CanCollide = false
	end
	local core = L.part("Part", Vector3.new(1.4, 1.4, 1.4), f, Color3.new(1, 1, 1), m, "Core"); core.CanCollide = false
	tagAll(m, "Pickup")
	return m
end

-- ===== трамплин: клин на склоне, кромка вровень, губа h =====
local function ramp(parent, s, x, w, len, h, name)
	local m = model(parent, name or "Ramp")
	local f = L.frame(s, x)
	L.part("WedgePart", Vector3.new(w, h, len), f * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, math.pi, 0), C.Snow, m, "Kicker")
	-- акцентная кромка-губа (синяя полоса), не выступает
	local lip = L.part("Part", Vector3.new(w, 0.4, 1.2), f * CFrame.new(0, h - 0.25, -len / 2 + 0.6) * CFrame.Angles(math.atan(h / len), 0, 0), C.Blue, m, "Lip")
	lip.CanCollide = false; lip.CanQuery = false
	-- боковые щёки
	for side = -1, 1, 2 do
		local ch = L.part("WedgePart", Vector3.new(1, h, len), f * CFrame.new(side * (w / 2 + 0.5), h / 2, 0) * CFrame.Angles(0, math.pi, 0), C.Blue, m, "Cheek")
	end
	tagAll(m, "Ramp")
	return m
end

-- ===== препятствия (Stud-заглушки, builder заменит) =====
local function tree(parent, s, x, sc, rng)
	local m = model(parent, "Tree")
	sc = sc or 1
	local f = L.upright(s, x, rng and rng:NextNumber(0, 1.5) or 0)
	L.part("Part", Vector3.new(2.5, 6, 2.5) * sc, f * CFrame.new(0, 2 * sc, 0), C.Trunk, m, "Trunk")
	local col = (rng and rng:NextNumber() < 0.5) and C.Pine2 or C.Pine
	local y = 5 * sc
	for k, wd in { 14, 10.5, 7, 3.5 } do
		L.part("Part", Vector3.new(wd, 4, wd) * sc, f * CFrame.new(0, y + 2 * sc, 0), col, m, "Crown" .. k)
		-- снежная шапка на каждом ярусе
		local cap = L.part("Part", Vector3.new(wd - 1.5, 0.8, wd - 1.5) * sc, f * CFrame.new(0, y + 4.4 * sc, 0), C.Snow, m, "Cap")
		y += 4 * sc
	end
	return m
end
local function rock(parent, s, x, sc, rng)
	local m = model(parent, "Rock")
	local f = L.upright(s, x, rng:NextNumber(0, 1.5))
	L.part("Part", Vector3.new(9, 6, 8) * sc, f * CFrame.new(0, 2 * sc, 0), C.Rock, m, "R1")
	L.part("Part", Vector3.new(6, 4, 6) * sc, f * CFrame.new(2 * sc, 6 * sc, -1 * sc), C.Rock2, m, "R2")
	L.part("Part", Vector3.new(5, 0.8, 4) * sc, f * CFrame.new(1.5 * sc, 8.4 * sc, -1 * sc), C.Snow, m, "Cap")
	return m
end
local function snowman(parent, s, x)
	local m = model(parent, "Snowman")
	local f = L.upright(s, x, math.pi)
	L.part("Part", Vector3.new(6, 5, 6), f * CFrame.new(0, 2, 0), C.Snow, m, "Body")
	L.part("Part", Vector3.new(4.5, 4, 4.5), f * CFrame.new(0, 6.5, 0), C.Snow, m, "Chest")
	L.part("Part", Vector3.new(3.4, 3.4, 3.4), f * CFrame.new(0, 10.2, 0), C.Snow, m, "Head")
	L.part("Part", Vector3.new(0.8, 0.8, 2), f * CFrame.new(0, 10.2, -2.4), C.Boost, m, "Nose")
	L.part("Part", Vector3.new(3.8, 1, 3.8), f * CFrame.new(0, 12.3, 0), C.Dark, m, "Hat")
	return m
end
local function fence(parent, s, x, len)
	local m = model(parent, "Fence")
	local f = L.frame(s, x)
	for k = 0, math.floor(len / 6) do
		L.part("Part", Vector3.new(1, 5, 1), f * CFrame.new(-len / 2 + k * 6, 2, 0), C.Wood, m, "Post")
	end
	L.part("Part", Vector3.new(len, 1, 0.6), f * CFrame.new(0, 3.6, 0), C.Wood, m, "Rail")
	L.part("Part", Vector3.new(len, 1, 0.6), f * CFrame.new(0, 1.8, 0), C.Wood, m, "Rail")
	return m
end
local function obstacle(m) tagAll(m, "Obstacle"); return m end

-- ===== мягкие: сугроб, флажок =====
local function drift(parent, s, x, w)
	local m = model(parent, "Drift")
	local f = L.frame(s, x)
	L.part("Part", Vector3.new(w, 2.2, 6), f * CFrame.new(0, 0.6, 0), C.SnowShade, m, "Drift")
	L.part("Part", Vector3.new(w - 3, 1.2, 4), f * CFrame.new(0.6, 2.2, 0), C.Snow, m, "DriftTop")
	for _, d in m:GetChildren() do d.CanCollide = false end
	tagAll(m, "Soft")
	return m
end
local function flag(parent, s, x, color)
	local m = model(parent, "Flag")
	local f = L.upright(s, x)
	local pole = L.part("Part", Vector3.new(0.6, 9, 0.6), f * CFrame.new(0, 4, 0), Color3.new(1, 1, 1), m, "Pole")
	local cloth = L.part("Part", Vector3.new(3.5, 2.6, 0.3), f * CFrame.new(1.9, 7, 0), color, m, "Cloth")
	pole.CanCollide = false; cloth.CanCollide = false
	tagAll(m, "Soft")
	return m
end

-- ===== раскладка по секциям =====
function P.elements()
	local z = Z()
	local E = L.folder(z, "Elements")
	local rng = Random.new(1101)
	local LEN = L.LEN
	local function at(f) return f * LEN end
	local fB, fBo, fPk, fR, fO, fS = L.folder(E, "Bumps"), L.folder(E, "Boosters"), L.folder(E, "Pickups"), L.folder(E, "Ramps"), L.folder(E, "Obstacles"), L.folder(E, "Soft")
	-- секция 2 (15–40%): группы кочек, редкие ёлки у краёв, 1 ускоритель
	for _, g in { { 0.19, -16 }, { 0.27, 14 }, { 0.345, -6 } } do
		for k = 0, 3 do
			bump(fB, at(g[1]) + k * 22, g[2] + (k % 2) * 10 - 5, 26, 16, 1.8)
		end
	end
	booster(fBo, at(0.30), 0, 14)
	for _, t in { { 0.17, 1 }, { 0.21, -1 }, { 0.245, 1 }, { 0.29, -1 }, { 0.33, 1 }, { 0.37, -1 } } do
		local s = at(t[1])
		obstacle(tree(fO, s, t[2] * (L.half(s) - 7), 1, rng))
	end
	-- секция 3 (40–70%): развилка. Основная линия: широкая, кочки + трамплин 1. Рискованная (x=+94): 2 ускорителя, лёд, снежинки, трамплин 2
	for k = 0, 4 do bump(fB, at(0.50) + k * 24, -10 + (k % 2) * 16, 24, 16, 2) end
	ramp(fR, at(0.585), -8, 20, 18, 5, "Ramp1_Main")
	flag(fS, at(0.575), -30, C.Blue); flag(fS, at(0.575), 14, C.Blue)
	-- указатель развилки: флажки-ворота
	flag(fS, at(0.44), 40, C.Boost); flag(fS, at(0.45), 62, C.Boost)
	local OFF = 94
	booster(fBo, at(0.49), OFF, 12)
	booster(fBo, at(0.60), OFF, 12)
	for k = 0, 40 do
		local s = at(0.465) + k * 18
		if s > at(0.66) then break end
		local x = L.off(s) + math.sin(k * 0.45) * 8
		pickup(fPk, s, x)
	end
	ramp(fR, at(0.625), OFF, 16, 16, 5, "Ramp2_Risky")
	-- ёлки у краёв рискованной линии (узко, страшно)
	for k = 0, 6 do
		local s = at(0.48) + k * 95
		obstacle(tree(fO, s, OFF + ((k % 2 == 0) and 15 or -15), 0.8, rng))
	end
	-- секция 4 (70–100%): плотные препятствия, мягкие, финальный трамплин
	local layout = {
		{ 0.715, "tree", -28 }, { 0.725, "rock", 22 }, { 0.74, "snowman", -5 }, { 0.75, "fence", 26, 20 },
		{ 0.76, "tree", -32 }, { 0.77, "rock", -10 }, { 0.78, "tree", 30 }, { 0.79, "snowman", 12 },
		{ 0.80, "fence", -26, 22 }, { 0.81, "tree", 8 }, { 0.82, "rock", 32 }, { 0.83, "tree", -20 },
		{ 0.84, "snowman", 28 }, { 0.85, "tree", -34 }, { 0.86, "rock", 6 }, { 0.87, "fence", 24, 18 },
		{ 0.88, "tree", -24 }, { 0.89, "tree", 34 }, { 0.90, "rock", -8 }, { 0.91, "snowman", 22 },
	}
	for _, o in layout do
		local s, x = at(o[1]), o[3]
		local m
		if o[2] == "tree" then m = tree(fO, s, x, rng:NextNumber(0.9, 1.15), rng)
		elseif o[2] == "rock" then m = rock(fO, s, x, rng:NextNumber(0.8, 1.1), rng)
		elseif o[2] == "snowman" then m = snowman(fO, s, x)
		else m = fence(fO, s, x, o[4]) end
		obstacle(m)
	end
	for _, d in { { 0.73, 4 }, { 0.795, -16 }, { 0.835, 4 }, { 0.875, -6 }, { 0.905, 14 } } do drift(fS, at(d[1]), d[2], 16) end
	for _, g in { 0.755, 0.815, 0.865 } do
		flag(fS, at(g), -14, C.Blue); flag(fS, at(g) + 25, 14, C.Boost)
	end
	booster(fBo, at(0.925), 0, 16)
	ramp(fR, at(0.937), 0, 30, 26, 8, "Ramp3_Final")
	flag(fS, at(0.93), -22, C.Boost); flag(fS, at(0.93), 22, C.Boost)
	local n = 0
	for _, d in E:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	return "elements parts " .. n
end

-- ===== декор: стартовая арка, финишная арка, ёлки на плечах/склонах (без тегов) =====
function P.decor()
	local z = Z()
	local D = L.folder(z, "Decor")
	local rng = Random.new(2202)
	-- арка старта
	local function arch(s, w, col, text, name)
		local m = model(D, name)
		local f = L.upright(s, 0)
		for side = -1, 1, 2 do
			L.part("Part", Vector3.new(4, 22, 4), f * CFrame.new(side * (w / 2 + 2), 10, 0), col, m, "Pillar")
		end
		local beam = L.part("Part", Vector3.new(w + 8, 6, 4), f * CFrame.new(0, 23, 0), col, m, "Beam")
		L.sign(beam, Enum.NormalId.Back, text, Color3.new(1, 1, 1))
		L.sign(beam, Enum.NormalId.Front, text, Color3.new(1, 1, 1))
		return m
	end
	arch(L.START_S - 4, 36, C.Boost, "BUNNY SLOPE", "StartArch")
	arch(L.FINISH_S, L.half(L.FINISH_S) * 2 + 10, C.Blue, "FINISH", "FinishArch")
	-- стартовая площадка: борта-ограждения
	-- ёлки на плечах вдоль трассы (за бортом, кластеры по 3)
	local s = 40
	local nT = 0
	for _ = 1, 400 do
		if s > 4500 then break end
		for side = -1, 1, 2 do
			if rng:NextNumber() < 0.55 then
				local edge = (side < 0) and L.lw(s) or L.rw(s)
				local x = side * (edge + L.BW + rng:NextNumber(8, L.SHW - 10))
				local m = tree(D, s, x, rng:NextNumber(1.0, 1.5), rng)
				-- опустить на плечо (плечо ниже поверхности на ~1)
				m:PivotTo(m:GetPivot() + Vector3.new(0, L.BH - 0.5, 0))
				nT += 1
				if rng:NextNumber() < 0.5 then
					local m2 = tree(D, s + rng:NextNumber(6, 12), x + side * rng:NextNumber(6, 12), rng:NextNumber(0.6, 0.85), rng)
					m2:PivotTo(m2:GetPivot() + Vector3.new(0, L.BH - 0.5, 0)); nT += 1
				end
			end
		end
		s += rng:NextNumber(45, 85)
		task.wait()
	end
	return "decor trees " .. nT
end
return P
]===]; p.Parent = f
return "modules installed"
