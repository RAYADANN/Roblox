local ss=game:GetService("ServerStorage")
local f=ss:FindFirstChild("_LevelTools") or Instance.new("Folder") f.Name="_LevelTools" f.Parent=ss
local old=f:FindFirstChild("Zone1Build") if old then old:Destroy() end
local m=Instance.new("ModuleScript") m.Name="Zone1Build" m.Source=[===[--!nocheck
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
]===] m.Parent=f
local S=require(m)
return "ok "..#m.Source.." P(0)="..tostring(S.L.P(0)).." P(4500)="..tostring(S.L.P(4500))