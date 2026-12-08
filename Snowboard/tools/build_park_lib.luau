--!nocheck
-- tools/build_park_lib.luau — level-designer v2 (10.11): Zone1 «трасса-парк» + лобби на вершине (GDD §3-bis, contracts v4).
-- Ставит ModuleScript ServerStorage._LevelTools.Zone1Build (тот же API L, что v1: builder World/Dress работают с ним).
-- Профиль трассы — таблица PROFILE (сегменты {длина, уклон_нач, уклон_кон}); {0,"CLIFF"} = вертикальный обрыв CLIFF_H.
-- s = горизонтальная дистанция от края лобби (DropIn) вниз; s<0 — плато лобби. Порядок сборки: tools/build_park_steps.luau.
local f = game.ServerStorage:FindFirstChild("_LevelTools") or Instance.new("Folder"); f.Name = "_LevelTools"; f.Parent = game.ServerStorage
local o = f:FindFirstChild("Zone1Build"); if o then o:Destroy() end
local b = Instance.new("ModuleScript"); b.Name = "Zone1Build"; b.Source = [===[--!nocheck
local CS = game:GetService("CollectionService")
local L = {}
L.VERSION = "park-v2"
L.BACK, L.N = 300, 11960    -- плато лобби (s<0), конец трассы (вход на финишную площадку)
L.LEN = L.N
L.GROUND, L.ZEND = 1, 120   -- конец трассы = (0, 1, 120), как у v1 (финишная площадка на месте старого лобби)
L.T, L.SEG = 4, 10
L.BW, L.BH, L.SHW = 8, 6, 60
L.START_S, L.FINISH_S = 20, 11650
L.PLATEAU_HALF = 175
L.CLIFF_H = 40
-- v5 SSX: прыжки рассчитаны на AirGravity = 60 (зависание); при 120 полёт вдвое короче
L.PROFILE = {
	{40,0,3},{80,3,24},{300,24,15},{600,15,12},                                   -- 0..1020 drop-in x5, S, rollers, box, rails; ярус T1 слева
	{80,12,8},{300,8,8},{60,8,26},{500,26,48},{260,48,13},                        -- 1020..2220 L1 (стол 8°, посадка 26→48°)
	{900,13,13},{60,13,10},{150,10,10},{60,10,24},{300,24,32},{220,32,13},        -- 2220..3910 сад рейлов, слалом, M-пара; ярус T2 справа
	{800,13,12},{80,12,6},{350,6,6},{60,6,28},{560,28,52},{300,52,13},            -- 3910..6060 ХАФПАЙП, XL
	{1000,13,13},{80,13,4},{300,4,4},{0,"CLIFF"},{520,32,52},{200,52,54},{300,54,13}, -- 6060..8460 кочки/лёд/слалом; ярус T4 → перила над обрывом; CLIFF
	{900,13,12},{80,12,8},{300,8,8},{60,8,26},{500,26,48},{260,48,13},            -- 8460..10560 S, длинный рейл, rollers; ярус T5 слева; L2
	{700,13,11},{300,11,6},{200,6,2},{200,2,0},                                   -- 10560..11960 сад рейлов, S-тройка, финиш
}
L.HEAD = { {-400,0},{200,0},{450,8},{900,8},{1250,0},{2250,0},{2500,-10},{2700,-10},{2900,0},{3950,0},{6100,0},{6400,12},
	{6700,12},{6950,0},{8500,0},{8800,-12},{9100,-12},{9350,0},{10600,0},{10850,10},{11100,0},{13000,0} }
L.HALF = { {-400,150},{0,150},{350,150},{600,120},{3900,120},{3950,110},{4550,110},{4600,120},{11400,120},{11500,130},{13000,130} }
L.OFF = { {-1e5,0},{1e5,0} }; L.RISKY_HALF = 20     -- v1-совместимость (развилки v1 нет)
L.ICE = { {6200, 6400, -100, -30} }                 -- {s0, s1, xa, xb}
L.PIPE = { 3950, 4550, 60 }                         -- хафпайп: s0, s1, разгон стенок
L.PIPE_ANG = { 10, 22, 34, 46, 55, 61 }             -- рёбра стенки (°), каждое 8 studs → стенка ≈28 studs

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
local SEGS = {}
do
	local acc = 0
	for _, sg in L.PROFILE do
		if sg[2] == "CLIFF" then L.CLIFF_S = acc else table.insert(SEGS, { acc, acc + sg[1], sg[2], sg[3] }); acc += sg[1] end
	end
end
function L.slope(s)
	if s <= 0 then return 0 end
	for _, g in SEGS do if s <= g[2] then return g[3] + (g[4] - g[3]) * (s - g[1]) / (g[2] - g[1]) end end
	return 0
end
local pts, dirs = {}, {}
do
	local raw, rd = {}, {}
	local x, y, z = 0, 0, 0
	raw[-L.BACK] = Vector3.zero
	for s = -L.BACK, L.N - 1 do
		local h = math.rad(L.cp(L.HEAD, s + 0.5)); local a = math.rad(L.slope(s + 0.5))
		local st = Vector3.new(math.sin(h), -math.tan(a), math.cos(h))
		x += st.X; y += st.Y; z += st.Z
		if s == L.CLIFF_S then y -= L.CLIFF_H end
		raw[s + 1] = Vector3.new(x, y, z); rd[s] = st
	end
	rd[L.N] = rd[L.N - 1]
	local e = raw[L.N]
	for s = -L.BACK, L.N do
		local r = raw[s]
		pts[s] = Vector3.new(r.X - e.X, r.Y - e.Y + L.GROUND, -(r.Z - e.Z) + L.ZEND)
		local d = rd[s]; dirs[s] = Vector3.new(d.X, d.Y, -d.Z).Unit
	end
end
function L.P(s)
	s = math.clamp(s, -L.BACK, L.N)
	local i = math.floor(s); local k = s - i
	if i >= L.N then return pts[L.N] end
	return pts[i]:Lerp(pts[i + 1], k)
end
function L.D(s)
	s = math.clamp(s, -L.BACK, L.N)
	local i = math.floor(s); local k = s - i
	if i >= L.N then return dirs[L.N] end
	return dirs[i]:Lerp(dirs[i + 1], k).Unit
end
function L.half(s) return L.cp(L.HALF, s) end
function L.off(s) return 0 end
function L.lw(s) return L.half(s) end
function L.rw(s) return L.half(s) end
-- кадр склона: Look = вниз по склону, Up = нормаль (без крена), x вправо
function L.frame(s, x)
	local d = L.D(s)
	local r = d:Cross(Vector3.yAxis).Unit
	local u = r:Cross(d)
	return CFrame.fromMatrix(L.P(s) + r * (x or 0), r, u), r, u, d
end
function L.upright(s, x, yaw)
	local _, r, _, d = L.frame(s, 0)
	local p = L.P(s) + r * (x or 0)
	local h = Vector3.new(d.X, 0, d.Z).Unit
	return CFrame.lookAt(p, p + h) * CFrame.Angles(0, yaw or 0, 0)
end
function L.at(s, x)
	local _, r = L.frame(s, 0)
	return L.P(s) + r * x
end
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
	for _, fc in FACES do p[fc] = Enum.SurfaceType.Studs end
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
	local fo = parent:FindFirstChild(name)
	if fo then fo:Destroy() end
	fo = Instance.new("Folder"); fo.Name = name; fo.Parent = parent
	return fo
end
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
	local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = Color3.fromRGB(30, 40, 60); st.Parent = t
	return g
end

-- ===== этапы: поверхность / тело горы / обрыв =====
local S = {}
local C = L.C
local Z
local function F(name) local fo = Z:FindFirstChild(name); if not fo then fo = Instance.new("Folder"); fo.Name = name; fo.Parent = Z end; return fo end
local function slab(s0, s1, xa, xb, color, parent, tags, name)
	local sm = (s0 + s1) / 2
	local A, B = L.P(s0), L.P(s1)
	local e = (B - A).Unit
	local _, r = L.frame(sm, 0)
	local up = r:Cross(e).Unit
	local len = (B - A).Magnitude + 2
	local c = (A + B) / 2 + r * ((xa + xb) / 2) - up * (L.T / 2)
	local p = L.part("Part", Vector3.new(xb - xa, L.T, len), CFrame.fromMatrix(c, r, up), color, parent, name or "Slab", tags)
	p.CastShadow = false
	return p
end
S.slab = slab
local BREAKS = { 0 }
if L.CLIFF_S then table.insert(BREAKS, L.CLIFF_S) end
for _, z in L.ICE do table.insert(BREAKS, z[1]); table.insert(BREAKS, z[2]) end
local function segEnd(s, b)
	local best = L.SEG
	for _, len in { 30, 20 } do
		if math.abs(L.slope(s + len) - L.slope(s)) < 0.7 and math.abs(L.cp(L.HEAD, s + len) - L.cp(L.HEAD, s)) < 0.7
			and math.abs(L.half(s + len) - L.half(s)) < 0.5 then best = len; break end
	end
	if math.abs(L.slope(s + 10) - L.slope(s)) > 4 or math.abs(L.cp(L.HEAD, s + 10) - L.cp(L.HEAD, s)) > 0.4 then best = 5 end
	local e = math.min(s + best, b)
	for _, bp in BREAKS do if s < bp and e > bp then e = bp end end
	return e
end
function S.surface(a, b)
	Z = L.zone()
	local surf, walls, sh = F("Surface"), F("Walls"), F("Shoulders")
	local n, s = 0, a
	for _ = 1, 3000 do
		if s >= b then break end
		if s == L.CLIFF_S then s += 1 end
		local s1 = segEnd(s, b)
		local sm = (s + s1) / 2
		if s < 0 then
			slab(s, s1, -L.PLATEAU_HALF, L.PLATEAU_HALF, C.Snow, surf, { "Snow" }, "Plateau")
		else
			local lw, rw = L.lw(sm), L.rw(sm)
			local tags = { "Snow" }
			local cliffLip = L.CLIFF_S and s1 <= L.CLIFF_S and s1 > L.CLIFF_S - 40
			if cliffLip then tags = { "Snow", "Cliff" } end
			local ice
			for _, z in L.ICE do if sm > z[1] and sm < z[2] then ice = z end end
			if ice then
				slab(s, s1, -lw, ice[3], C.Snow, surf, tags)
				slab(s, s1, ice[3], ice[4], C.Ice, surf, { "Ice" }, "IceSlab")
				slab(s, s1, ice[4], rw, C.Snow, surf, tags)
			else
				local p = slab(s, s1, -lw, rw, C.Snow, surf, tags)
				if cliffLip then p.Name = "CliffLip"; p:SetAttribute("Drop", L.CLIFF_H) end
			end
			local pk = S.pipeK(sm)
			if pk > 0 then
				S.pipeWalls(s, s1, F("Pipe"), sh)
			else
				L.edgeWedge(s, s1, function(q) return -L.lw(q) end, -1, L.BH, L.BW, C.SnowShade, walls, "SoftWall", { "SoftWall" })
				L.edgeWedge(s, s1, L.rw, 1, L.BH, L.BW, C.SnowShade, walls, "SoftWall", { "SoftWall" })
				local lo = L.edgeBlock(s, s1, function(q) return -L.lw(q) end, -1, L.BW + L.SHW / 2 - 0.5, L.SHW + 1, L.BH + 8, C.Snow, sh, "Shoulder")
				lo.CFrame = lo.CFrame * CFrame.new(0, -8, 0)
				local ro = L.edgeBlock(s, s1, L.rw, 1, L.BW + L.SHW / 2 - 0.5, L.SHW + 1, L.BH + 8, C.Snow, sh, "Shoulder")
				ro.CFrame = ro.CFrame * CFrame.new(0, -8, 0)
				lo.CastShadow = false; ro.CastShadow = false
			end
		end
		n += 1
		s = s1
		if n % 40 == 0 then task.wait() end
	end
	return "surface " .. a .. ".." .. b .. " segs " .. n
end
-- хафпайп: стенки из рёбер PIPE_ANG (по 6 studs), высота плавно растёт на входе/выходе (k 0..1)
function S.pipeK(s)
	local p = L.PIPE
	if not p or s <= p[1] or s >= p[2] then return 0 end
	local k = math.min((s - p[1]) / p[3], (p[2] - s) / p[3], 1)
	return k * k * (3 - 2 * k)
end
function S.pipeWalls(s, s1, pf, sh)
	local sm = (s + s1) / 2
	local k = S.pipeK(sm)
	for side = -1, 1, 2 do
		local q0, q1 = L.at(s, side * L.half(s)), L.at(s1, side * L.half(s1))
		local e = (q1 - q0).Unit
		local len = (q1 - q0).Magnitude + 1
		local _, r, u = L.frame(sm, 0)
		local out = r * side
		local Q = (q0 + q1) / 2
		for i, a in L.PIPE_ANG do
			local ar = math.rad(a * k)
			local t = (out * math.cos(ar) + u * math.sin(ar)).Unit
			local nrm = e:Cross(t).Unit
			if nrm:Dot(u) < 0 then nrm = -nrm end
			local Qn = Q + t * 8
			local xv = t; local yv = nrm
			if xv:Cross(yv):Dot(e) < 0 then xv = -xv end
			local pos = (Q + Qn) / 2 - nrm * 1
			local p = L.part("Part", Vector3.new(8.6, 2, len), CFrame.fromMatrix(pos, xv, yv), (i % 2 == 0) and C.SnowShade or C.Snow, pf, "PipeWall", { "Snow" })
			p.CastShadow = false
			Q = Qn
		end
		-- полка за стенкой на уровне её верха
		local hTop = (Q - (q0 + q1) / 2):Dot(u)
		local o = (Q - (q0 + q1) / 2):Dot(out)
		local c = Q + out * (L.SHW / 2) - u * ((L.BH + 8) / 2 - 0.0)
		local blk = L.part("Part", Vector3.new(L.SHW + 1, L.BH + 8, len), CFrame.lookAt(c, c + e, u), C.Snow, sh, "Shoulder")
		blk.CastShadow = false
	end
end
-- тело горы под трассой: блоки по 40 (стопкой ≤2000) + клин сверху
function S.body(a, b)
	Z = L.zone()
	local bd = F("Body")
	local n, s = 0, a
	for _ = 1, 600 do
		if s >= b then break end
		if s == L.CLIFF_S then s += 1 end
		local s1 = math.min(s + 40, b)
		if L.CLIFF_S and s < L.CLIFF_S and s1 > L.CLIFF_S then s1 = L.CLIFF_S end
		local P0, P1 = L.P(s), L.P(s1)
		local hz = Vector3.new(P1.X - P0.X, 0, P1.Z - P0.Z)
		local d = hz.Unit
		local mid = (P0 + P1) / 2
		local sm = (s + s1) / 2
		local half = (s < 0) and L.PLATEAU_HALF or ((L.lw(sm) + L.rw(sm)) / 2 + L.BW + L.SHW - 4)
		local w = half * 2
		local top = math.min(P0.Y, P1.Y) - L.T - 0.5
		local drop = math.abs(P0.Y - P1.Y)
		local base = Vector3.new(mid.X, 0, mid.Z)
		local col = ((n % 2) == 0) and C.Rock or C.Rock2
		local y0 = 0
		for _ = 1, 3 do
			if y0 >= top - 0.5 then break end
			local h = math.min(2000, top - y0)
			local c = base + Vector3.new(0, y0 + h / 2, 0)
			L.part("Part", Vector3.new(w, h, hz.Magnitude + 2), CFrame.lookAt(c, c + d), col, bd, "Body0").CastShadow = false
			y0 += h
		end
		if drop > 0.5 then
			local wp = base + Vector3.new(0, top + drop / 2, 0)
			L.part("WedgePart", Vector3.new(w, drop, hz.Magnitude + 2), CFrame.lookAt(wp, wp + d), col, bd, "BodyCap0").CastShadow = false
		end
		n += 1
		s = s1
		if n % 10 == 0 then task.wait() end
	end
	return "body " .. a .. ".." .. b .. " blocks " .. n
end
-- обрыв: скальная стенка (кроме левого жёлоба шириной CHUTE_W) + валуны по кромке
S.CHUTE_W = 50
function S.cliff()
	Z = L.zone()
	local cf = L.folder(Z, "CliffFace")
	local s = L.CLIFF_S
	local top, bot = L.P(s), L.P(s + 1)
	local _, r, _, d = L.frame(s, 0)
	local dh = Vector3.new(d.X, 0, d.Z).Unit
	local H = top.Y - bot.Y + 14
	local outer = L.rw(s) + L.BW + L.SHW
	local spans = { { -outer, -L.lw(s) }, { -L.lw(s) + S.CHUTE_W, outer } }
	local rng = Random.new(5310)
	local n = 0
	for _, sp in spans do
		local xa, xb = sp[1], sp[2]
		local c = top + r * ((xa + xb) / 2) + dh * 0.6 + Vector3.new(0, -0.5 - H / 2, 0)
		L.part("Part", Vector3.new(xb - xa, H, 3), CFrame.lookAt(c, c + dh), C.Rock, cf, "CliffWall")
		local x = xa + 6
		for _ = 1, 40 do
			if x > xb - 6 then break end
			local sz = rng:NextNumber(7, 13)
			local p = top + r * x + dh * (1 + sz * 0.35) + Vector3.new(0, -6 - sz / 2 - rng:NextNumber(0, 6), 0)
			L.part("Part", Vector3.new(sz * 1.3, sz, sz), CFrame.lookAt(p, p + dh) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(-0.3, 0.3), 0), (n % 2 == 0) and C.Rock or C.Rock2, cf, "CliffRock")
			n += 1
			x += sz * 1.15
		end
	end
	for _, p in cf:GetChildren() do p.CanCollide = true end
	return "cliff rocks " .. n
end
S.L = L
return S
]===]; b.Parent = f
-- builder World держит L в кэше require: переустанавливаем его копией, чтобы он подхватил новую кривую
local bt = game.ServerStorage:FindFirstChild("_BuilderTools")
if bt then for _, n in { "World", "Dress" } do local m = bt:FindFirstChild(n); if m then local c = m:Clone(); m:Destroy(); c.Parent = bt end end end
local L = require(b).L
return ("park lib ok: N=%d cliff=%s top=%s end=%s"):format(L.N, tostring(L.CLIFF_S), tostring(L.P(-L.BACK)), tostring(L.P(L.N)))
