--!nocheck
-- tools/build_park_props.luau — level-designer v2/v5 (10.11): элементы трассы-парка Zone1 (SSX).
-- Ставит ModuleScript ServerStorage._LevelTools.ParkProps. Требует Zone1Build (build_park_lib.luau) и _BuilderTools.World (визуал ёлок/флажков/арок).
-- LAYOUT — вся раскладка элементов (схема: docs/level/zone1_v2.md). Прыжки рассчитаны на AirGravity = 60.
local f = game.ServerStorage:FindFirstChild("_LevelTools")
local o = f:FindFirstChild("ParkProps"); if o then o:Destroy() end
local b = Instance.new("ModuleScript"); b.Name = "ParkProps"; b.Source = [===[--!nocheck
local CS = game:GetService("CollectionService")
local S = require(game.ServerStorage._LevelTools.Zone1Build)
local L = S.L
local C = L.C
local W = require(game.ServerStorage._BuilderTools.World)
local P = {}
local COL = { Wood = Color3.fromRGB(120, 82, 55), WoodL = Color3.fromRGB(196, 146, 96), Orange = Color3.fromRGB(255, 140, 26),
	Pink = Color3.fromRGB(255, 79, 123), Steel = Color3.fromRGB(150, 158, 180), Cyan = Color3.fromRGB(92, 242, 255),
	BoxTop = Color3.fromRGB(47, 140, 255), White = Color3.new(1, 1, 1), Pad = Color3.fromRGB(255, 196, 120), Red = Color3.fromRGB(230, 50, 50) }
P.COL = COL
P.G_AIR = 60
local function deco(p) p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; return p end
local function neon(p, c) p.Material = Enum.Material.Neon; p.Color = c; p.CastShadow = false; return p end
local function E(name)
	local z = L.zone()
	local e = z:FindFirstChild("Elements"); if not e then e = Instance.new("Folder"); e.Name = "Elements"; e.Parent = z end
	local fo = e:FindFirstChild(name); if not fo then fo = Instance.new("Folder"); fo.Name = name; fo.Parent = e end
	return fo
end
P.E = E
local function model(parent, name) local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m end
local function hdir(s) local d = L.D(s); return Vector3.new(d.X, 0, d.Z).Unit end
local function smooth(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end

-- насыпь над склоном: relH(s) над основной поверхностью по линии x, ширина w. sides: "slope" (38° снег) | "wall" (вертикаль, SoftWall-кожа) | nil
function P.mound(parent, s0, s1, x, w, relH, step, info, sides)
	local n, s = 0, s0
	for _ = 1, 1500 do
		if s >= s1 - 1e-6 then break end
		local sn = math.min(s + step, s1)
		if L.CLIFF_S and s < L.CLIFF_S + 1 and sn > L.CLIFF_S then sn = math.max(s + 0.5, L.CLIFF_S) end
		local hA, hB = relH(s), relH(sn)
		if hA > 0.02 or hB > 0.02 then
			local A = L.at(s, x) + Vector3.new(0, hA, 0)
			local B = L.at(sn, x) + Vector3.new(0, hB, 0)
			local e = (B - A).Unit
			local _, r = L.frame((s + sn) / 2, 0)
			local up = r:Cross(e).Unit
			local th = math.max(hA, hB) + 5
			local len = (B - A).Magnitude + 0.3
			local tags, col, name = info(s, sn)
			local p = L.part("Part", Vector3.new(w, th, len), CFrame.fromMatrix((A + B) / 2 - up * (th / 2), r, up), col, parent, name, tags)
			p.CastShadow = false
			local hh = math.max(hA, hB)
			if sides == "slope" and hh > 0.6 then
				hh += 2
				local run = hh / math.tan(math.rad(38))
				for side = -1, 1, 2 do
					local Zv = -r * side
					local Xv = up:Cross(Zv)
					local T = (A + B) / 2 + r * side * (w / 2)
					local c = T - up * (hh / 2) + r * side * (run / 2)
					L.part("WedgePart", Vector3.new(len, hh, run), CFrame.fromMatrix(c, Xv, up, Zv), C.SnowShade, parent, "Side", { "Snow" }).CastShadow = false
				end
			elseif sides == "wall" and hh > 1.5 then
				for side = -1, 1, 2 do
					local hs = hh + 4
					local c = (A + B) / 2 + r * side * (w / 2 + 0.6) - up * (hs / 2 + 0.6)
					local sk = L.part("Part", Vector3.new(1.2, hs, len), CFrame.fromMatrix(c, r, up), ((n + side) % 2 == 0) and C.Rock or C.Rock2, parent, "TierWall", { "SoftWall" })
					sk.CastShadow = false
				end
			end
			n += 1
		end
		s = sn
		if n % 60 == 0 then task.wait() end
	end
	return n
end

-- ===== кикеры (gap-прыжки на посадочные горы рельефа) =====
-- rho = поворот лица относительно склона (°), h = высота кромки, w = ширина. L/XL стоят на «столе» перед посадочной горой профиля.
P.KICK = { S = { rho = 10, h = 2.5, w = 22 }, M = { rho = 14, h = 8, w = 30 }, L = { rho = 20, h = 18, w = 40 }, XL = { rho = 22, h = 24, w = 48 }, T = { rho = 10, h = 4, w = 40 } }
function P.kickProfile(rho, h)
	local r = math.rad(rho)
	local Lk = h / (math.log(1 / math.cos(r)) / r)
	return Lk, function(u) u = math.clamp(u, 0, Lk); return Lk / r * math.log(1 / math.cos(r * u / Lk)) end
end
local function pole(parent, pos, col)
	deco(L.part("Part", Vector3.new(0.5, 8, 0.5), CFrame.new(pos + Vector3.new(0, 3, 0)), col or COL.Orange, parent, "Pole"))
	deco(L.part("Part", Vector3.new(0.7, 1.2, 0.7), CFrame.new(pos + Vector3.new(0, 7.4, 0)), COL.White, parent, "PoleTip"))
end
-- dress: кромка-брус, неон, доски задней стенки, вешки. base(s) = высота основания под кикером (для яруса)
local function dressKicker(m, s0, sLip, x, k, topAt)
	local A = L.at(sLip, x) + Vector3.new(0, topAt(sLip), 0)
	local dh = hdir(sLip)
	local _, r = L.frame(sLip, 0)
	local lip = L.part("Part", Vector3.new(k.w + 0.8, 0.8, 1.6), CFrame.lookAt(A - Vector3.new(0, 0.35, 0) - dh * 0.7, A - Vector3.new(0, 0.35, 0)), COL.WoodL, m, "Lip")
	deco(lip)
	neon(deco(L.part("Part", Vector3.new(k.w, 0.2, 0.8), CFrame.lookAt(A - Vector3.new(0, 1.1, 0) + dh * 0.15, A - Vector3.new(0, 1.1, 0) + dh), COL.Cyan, m, "LipNeon")), COL.Cyan)
	local hb = math.min(k.h + 2, topAt(sLip) + 2)
	local back = L.part("Part", Vector3.new(k.w, hb, 0.8), CFrame.lookAt(A - Vector3.new(0, hb / 2 - 0.2, 0) + dh * 0.45, A - Vector3.new(0, hb / 2 - 0.2, 0) + dh * 2), COL.Wood, m, "BackBoards")
	deco(back)
	for side = -1, 1, 2 do
		pole(m, L.at(sLip, x + side * (k.w / 2 + 2)) + Vector3.new(0, topAt(sLip) - 1, 0))
		pole(m, L.at(s0 + 4, x + side * (k.w / 2 + 2)) + Vector3.new(0, topAt(s0 + 4) - 1, 0))
	end
end
-- пикапы-«хлебные крошки» по дуге полёта (v=135, AirGravity=G_AIR)
function P.arc(sLip, x, h, phiDeg, count, dt)
	local par = E("Pickups")
	local lip = L.at(sLip, x) + Vector3.new(0, h, 0)
	local dh = hdir(sLip)
	local ph = math.rad(phiDeg)
	local vx, vy = 135 * math.cos(ph) - 10 * math.sin(ph), 135 * math.sin(ph) + 10 * math.cos(ph)
	for i = 1, count do
		local t = i * dt
		P.pickup(par, lip + dh * (vx * t) + Vector3.new(0, vy * t - P.G_AIR / 2 * t * t + 5, 0))
	end
end
function P.pickup(par, pos)
	local m = model(par, "Pickup")
	local cf = CFrame.new(pos)
	for k = 0, 2 do
		local bb = L.part("Part", Vector3.new(4, 0.8, 0.8), cf * CFrame.Angles(0, 0, math.rad(60 * k)), C.Pickup, m, "Flake")
		bb.CanCollide = false
	end
	local core = L.part("Part", Vector3.new(1.4, 1.4, 1.4), cf, COL.White, m, "Core"); core.CanCollide = false
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then CS:AddTag(d, "Pickup") end end
	return m
end
-- «зебра» разгона перед прыжком (SSX: читается за 30–40 studs): оранжево-красные полосы поперёк линии
function P.zebra(parent, sA, sB, x, w, relH)
	local s, i = sA, 0
	for _ = 1, 30 do
		if s > sB then break end
		local fr = L.frame(s, x) * CFrame.new(0, 0.06 + (relH and relH(s) or 0), 0)
		deco(L.part("Part", Vector3.new(w, 0.12, 2.6), fr, (i % 2 == 0) and COL.Red or COL.Orange, parent, "Zebra")).CastShadow = false
		s += 6; i += 1
	end
end
function P.kicker(size, sLip, x)
	local k = P.KICK[size]
	local Lk, rh = P.kickProfile(k.rho, k.h)
	local s0 = sLip - Lk
	local m = model(E("Ramps"), "Kicker_" .. size)
	m:SetAttribute("Size", size)
	P.mound(m, s0, sLip, x, k.w, function(s) return rh(s - s0) end, (size == "S") and 4 or 3, function() return { "Ramp" }, C.Snow, "Face" end, "slope")
	for _, p in m:GetChildren() do if p.Name == "Face" then p:SetAttribute("Size", size) end end
	dressKicker(m, s0, sLip, x, k, function(s) return rh(s - s0) end)
	if size ~= "S" then P.zebra(m, s0 - 42, s0 - 4, x, k.w) end
	if size == "L" or size == "XL" or size == "M" then
		local phi = k.rho - L.slope(sLip - 1)
		P.arc(sLip, x, k.h, phi, 7, 0.35)
		-- вешки «посадка тут»: синие на кромке посадочной горы
		local sk = sLip + ((size == "XL") and 220 or (size == "L") and 180 or 80)
		for side = -1, 1, 2 do pole(m, L.at(sk + 40, x + side * (k.w / 2 + 6)) - Vector3.new(0, 1, 0), COL.BoxTop) end
	end
	return m
end
-- ===== верхний ярус (рискованная линия выше): насыпь со стенками-скалами, подъём, полка, в конце кикер или перила над обрывом =====
function P.tier(name, x, sA, sB, sLip, H, w, endKind)
	local k = P.KICK.T
	local Lk, rh = P.kickProfile(k.rho, k.h)
	local sK = sLip - Lk
	local m = model(E("Tiers"), name)
	m:SetAttribute("Risky", true)
	local function relH(s)
		local base = H * smooth((s - sA) / (sB - sA))
		if endKind == "kicker" and s > sK then base += rh(s - sK) end
		return base
	end
	local function info(s, sn)
		if endKind == "kicker" and s >= sK - 0.01 then return { "Ramp" }, C.Snow, "Face" end
		return { "Snow" }, C.Snow, "TierTop"
	end
	P.mound(m, sA, sLip, x, w, relH, 6, info, "wall")
	for _, p in m:GetChildren() do if p.Name == "Face" then p:SetAttribute("Size", "L") end end
	P.zebra(m, ((endKind == "kicker") and sK or sLip) - 42, ((endKind == "kicker") and sK or sLip) - 4, x, w - 2, relH)
	if endKind == "kicker" then
		dressKicker(m, sK, sLip, x, { w = w, h = H + k.h }, relH)
		P.arc(sLip, x, H + k.h, k.rho - L.slope(sLip - 1), 7, 0.35)
	end
	-- флажки-указатели у въезда на ярус
	for side = -1, 1, 2 do pole(m, L.at(sA + 30, x + side * (w / 2 + 3)), COL.Orange) end
	return m, relH
end
-- ===== перила / бокс =====
function P.rail(kind, s, x, len, hgt, parent, noEntry)
	hgt = hgt or ((kind == "Rail") and 3 or 2)
	local wid = (kind == "Rail") and 1.2 or 4
	local m = model(parent or E("Rails"), kind)
	if not noEntry then
		local ein = (kind == "Rail") and 22 or 16
		P.mound(m, s - ein, s, x, (kind == "Rail") and 6 or 8, function(q) return hgt * smooth((q - (s - ein)) / ein) end, 4, function() return { "Snow" }, C.SnowShade, "Entry" end, "slope")
	end
	local A = L.at(s, x) + Vector3.new(0, hgt, 0)
	local B = L.at(s + len, x) + Vector3.new(0, hgt, 0)
	return P.bar(m, kind, A, B, wid, s + len / 2)
end
function P.bar(m, kind, A, B, wid, smid, legDown)
	local e = (B - A).Unit
	local _, r = L.frame(smid, 0)
	local up = r:Cross(e).Unit
	local th = (kind == "Rail") and 1 or 2
	local bar = L.part("Part", Vector3.new(wid, th, (B - A).Magnitude), CFrame.fromMatrix((A + B) / 2 - up * (th / 2), r, up), (kind == "Rail") and COL.Pink or COL.BoxTop, m, kind, { kind })
	bar.Material = Enum.Material.SmoothPlastic
	for _, fc in { "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface" } do bar[fc] = Enum.SurfaceType.Smooth end
	m:SetAttribute("Length", (B - A).Magnitude)
	if kind == "Box" then
		for side = -1, 1, 2 do
			neon(deco(L.part("Part", Vector3.new(0.3, 0.4, (B - A).Magnitude - 1), bar.CFrame * CFrame.new(side * (wid / 2 + 0.1), 0.2, 0), COL.White, m, "Stripe")), COL.White)
		end
	else
		local n = math.max(2, math.floor((B - A).Magnitude / 18) + 1)
		for i = 0, n - 1 do
			local p = A:Lerp(B, (i + 0.5) / n) - up * 1
			local hgt = legDown or 3
			deco(L.part("Part", Vector3.new(0.7, hgt, 0.7), CFrame.new(p - Vector3.new(0, hgt / 2, 0)), COL.Steel, m, "Leg"))
		end
		neon(deco(L.part("Part", Vector3.new(1.3, 0.2, (B - A).Magnitude), bar.CFrame * CFrame.new(0, -0.55, 0), COL.Pink, m, "RailGlow")), COL.Pink)
	end
	return m, bar
end
-- ===== роллеры: ряд малых кикеров =====
function P.rollers(s, x, n, pitch)
	for i = 0, n - 1 do
		local m = P.kicker("S", s + i * pitch, x)
		m.Name = "Roller"
	end
end
-- ===== ускоритель =====
function P.booster(s, x)
	local m = model(E("Boosters"), "Booster")
	local fr = L.frame(s, x)
	L.part("Part", Vector3.new(16, 0.4, 26), fr * CFrame.new(0, -0.1, 0), COL.Pad, m, "BoostPad", { "Booster" })
	for k = -1, 1 do
		for side = -1, 1, 2 do
			local a = L.part("Part", Vector3.new(7, 0.15, 1.8), fr * CFrame.new(side * 2.6, 0.16, k * 7.5) * CFrame.Angles(0, -side * math.rad(35), 0), COL.Orange, m, "Arrow")
			neon(deco(a), COL.Orange)
		end
	end
	for side = -1, 1, 2 do neon(deco(L.part("Part", Vector3.new(0.6, 0.15, 26), fr * CFrame.new(side * 7.7, 0.16, 0), COL.Orange, m, "Edge")), COL.Orange) end
	return m
end
-- ===== кочки (moguls) =====
function P.moguls(s0, s1, xa, xb)
	local par = E("Bumps")
	local row, s, n = 0, s0, 0
	for _ = 1, 40 do
		if s > s1 then break end
		local x = xa + ((row % 2 == 0) and 0 or 10)
		for _ = 1, 10 do
			if x > xb then break end
			local m = model(par, "Bump")
			local fr = L.frame(s, x)
			L.part("WedgePart", Vector3.new(14, 2.2, 9), fr * CFrame.new(0, 1.1, 4.5) * CFrame.Angles(0, math.pi, 0), C.SnowShade, m, "BumpUp", { "Bump" })
			L.part("WedgePart", Vector3.new(14, 2.2, 9), fr * CFrame.new(0, 1.1, -4.5), C.SnowShade, m, "BumpDown", { "Bump" })
			x += 22; n += 1
		end
		row += 1; s += 26
	end
	return n
end
-- ===== препятствия (NEAR MISS): ёлки/камни, флажки Soft =====
function P.tree(s, x, k)
	local par = E("Obstacles")
	local m = model(par, "Tree")
	local base = L.at(s, x)
	local col = L.marker(Vector3.new(3.5, 18, 3.5), CFrame.new(base + Vector3.new(0, 8, 0)), m, "Hit", { "Obstacle" })
	col.CanCollide = true; col.CanQuery = true
	local v = W.pine(m, CFrame.new(base - Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, (s * 7 + x) % 6.28, 0), "M", true, k or 1.3, false, C.Pine)
	W.decoAll(v)
	return m
end
function P.rock(s, x, sz)
	local m = model(E("Obstacles"), "Rock")
	local base = L.at(s, x)
	local r1 = L.part("Part", Vector3.new(sz * 1.2, sz * 0.8, sz), CFrame.new(base + Vector3.new(0, sz * 0.3, 0)) * CFrame.Angles(0.1, (s + x) % 3, 0.08), C.Rock, m, "Rock", { "Obstacle" })
	L.part("Part", Vector3.new(sz * 0.7, sz * 0.6, sz * 0.7), r1.CFrame * CFrame.new(sz * 0.45, -sz * 0.1, sz * 0.2), C.Rock2, m, "Rock", { "Obstacle" })
	deco(L.part("Part", Vector3.new(sz * 0.9, 0.8, sz * 0.75), r1.CFrame * CFrame.new(0, sz * 0.42, 0), C.Snow, m, "Cap"))
	return m
end
function P.flag(s, x, red)
	local m = model(E("Soft"), "Flag")
	local base = L.at(s, x)
	local hit = L.marker(Vector3.new(1.5, 6, 1.5), CFrame.new(base + Vector3.new(0, 3, 0)), m, "Hit", { "Soft" })
	hit.CanQuery = true
	local v = W.flag(m, CFrame.new(base), red, 1.1)
	W.decoAll(v)
	return m
end
function P.slalom(s0, s1, xa, xb, seed)
	local rng = Random.new(seed)
	local s, i, n = s0, 0, 0
	for _ = 1, 40 do
		if s > s1 then break end
		local lane = (i % 2 == 0) and -1 or 1
		local x1 = (lane < 0) and rng:NextNumber(xa, (xa + xb) / 2 - 20) or rng:NextNumber((xa + xb) / 2 + 20, xb)
		if rng:NextNumber() < 0.7 then P.tree(s, x1, rng:NextNumber(1.1, 1.5)) else P.rock(s, x1, rng:NextNumber(6, 10)) end
		n += 1
		if rng:NextNumber() < 0.45 then
			local x2 = x1 - lane * rng:NextNumber(55, 75)
			if x2 > xa and x2 < xb then P.tree(s + rng:NextNumber(-10, 10), x2, rng:NextNumber(1.1, 1.5)); n += 1 end
		end
		if i % 2 == 0 then P.flag(s + 18, x1 - lane * 26, lane < 0) end
		s += rng:NextNumber(55, 75); i += 1
	end
	return n
end
-- ===== жёлоб у обрыва (безопасная линия): спуск 36° с кромки до посадочной горы =====
function P.chute()
	local s0 = L.CLIFF_S
	local top = L.P(s0).Y
	local x = -L.lw(s0) + S.CHUTE_W / 2
	local m = model(E("Cliff"), "Chute")
	local function relH(s)
		if s <= s0 then return 0 end
		return math.max(0, top - (s - s0) * math.tan(math.rad(36)) - L.P(s).Y)
	end
	P.mound(m, s0, s0 + 400, x, S.CHUTE_W, relH, 4, function() return { "Snow" }, C.Snow, "ChuteTop" end, nil)
	-- кромка обрыва: красный неон «опасно» + зебра на подъезде (кроме жёлоба)
	local xa, xb = -L.lw(s0) + S.CHUTE_W, L.rw(s0)
	local A = L.at(s0, (xa + xb) / 2) + Vector3.new(0, 0.1, 0)
	local dh = hdir(s0)
	neon(deco(L.part("Part", Vector3.new(xb - xa, 0.3, 1.2), CFrame.lookAt(A - dh * 0.6, A + dh), COL.Red, m, "DangerEdge")), COL.Red)
	P.zebra(m, s0 - 46, s0 - 8, (xa + xb) / 2, xb - xa - 4)
	return m
end
-- ===== служебное =====
function P.markers()
	local z = L.zone()
	for _, n in { "StartGate", "Finish", "TrackNodes", "DropIns" } do local x = z:FindFirstChild(n); if x then x:Destroy() end end
	local st = L.marker(Vector3.new(12, 6, 4), L.upright(L.START_S, 0) * CFrame.new(0, 3.5, 0), z, "StartGate", { "StartGate" })
	st:SetAttribute("Zone", 1)
	local fin = L.marker(Vector3.new(L.half(L.FINISH_S) * 2 + 4, 40, 8), L.upright(L.FINISH_S, 0) * CFrame.new(0, 18, 0), z, "Finish", { "Finish" })
	fin:SetAttribute("Zone", 1)
	local nf = Instance.new("Folder"); nf.Name = "TrackNodes"; nf.Parent = z
	local i, s = 0, 0
	for _ = 1, 400 do
		if s > L.FINISH_S then break end
		i += 1
		local n = L.marker(Vector3.new(4, 4, 4), L.upright(s, 0) * CFrame.new(0, 3, 0), nf, "Node" .. i, { "TrackNode" })
		n:SetAttribute("Zone", 1); n:SetAttribute("Index", i)
		if s == L.FINISH_S then break end
		s = math.min(s + 50, L.FINISH_S)
	end
	-- DropIn: 5 участков по краю вершины, 40 x 16 x 30 (s −2..28) — ≤30 studs до стоящего на краю игрока
	local df = Instance.new("Folder"); df.Name = "DropIns"; df.Parent = z
	for j, x in { -96, -48, 0, 48, 96 } do
		local d = L.marker(Vector3.new(44, 16, 30), L.upright(13, x) * CFrame.new(0, 6, 0), df, "DropIn" .. j, { "DropIn" })
		d:SetAttribute("Zone", 1); d:SetAttribute("Line", ({ "TierLeft", "Left", "Center", "Right", "RightEdge" })[j])
	end
	return "nodes " .. i
end
-- ===== раскладка (схема в docs/level/zone1_v2.md) =====
P.LAYOUT = {
	-- 0..1020: разгон
	{ "S", 560, -40 }, { "S", 580, 10 }, { "S", 560, 60 },
	{ "rollers", 700, 85, 2, 200 }, { "Box", 760, 10, 60 }, { "Rail", 930, -40, 70 }, { "Rail", 930, 40, 70 },
	-- L1 (стол 1100..1400, кромка 1220) + боковой S + ярус T1 слева
	{ "L", 1220, 0 }, { "S", 1250, 92 },
	{ "tier", "T1_Left", -98, 160, 600, 1260, 40, 40, "kicker" },
	-- 2220..3120: сад рейлов, слалом; M-пара на столе 3180..3330; ярус T2 справа
	{ "Rail", 2400, -60, 70 }, { "Box", 2400, 0, 70 }, { "Rail", 2400, 60, 80 },
	{ "slalom", 2620, 3000, -105, 55, 11 },
	{ "M", 3250, -55 }, { "M", 3250, 15 },
	{ "tier", "T2_Right", 98, 2500, 2950, 3290, 40, 40, "kicker" },
	-- 3910..4710: ХАФПАЙП 3950..4550 (рельеф), ускоритель; XL на столе 4790..5140 (кромка 4920) + боковые S
	{ "booster", 4620, 0 },
	{ "XL", 4920, 0 }, { "S", 4950, -88 }, { "S", 4950, 88 },
	-- 6060..7060: кочки, лёд (рельеф), слалом, рейл+бокс; ярус T4 справа → перила над обрывом
	{ "moguls", 6130, 6330, 25, 105 }, { "slalom", 6480, 6800, -105, 40, 22 },
	{ "Rail", 6900, -55, 70 }, { "Box", 6900, 25, 60 },
	{ "tier", "T4_Right", 98, 6950, 7300, 7440, 40, 34, "rail" },
	-- 8460..9360: S-пара, длинный рейл, роллеры, бокс; ярус T5 слева; L2 на столе 9440..9740 (кромка 9560)
	{ "S", 8600, -50 }, { "S", 8600, 50 }, { "Rail", 8780, 0, 100 }, { "rollers", 9000, 80, 2, 200 }, { "Box", 9060, -40, 60 },
	{ "tier", "T5_Left", -98, 8900, 9250, 9600, 40, 40, "kicker" },
	{ "L", 9560, 0 }, { "S", 9590, 92 },
	-- 10560..11260: финальный сад рейлов, S-тройка
	{ "Box", 10760, -60, 60 }, { "Rail", 10740, 0, 90 }, { "Rail", 10760, 60, 60 },
	{ "S", 11080, -60 }, { "S", 11100, 0 }, { "S", 11080, 60 },
}
function P.build(i0, i1)
	local out = {}
	for i = i0, math.min(i1, #P.LAYOUT) do
		local it = P.LAYOUT[i]
		local k = it[1]
		if P.KICK[k] then P.kicker(k, it[2], it[3])
		elseif k == "Rail" or k == "Box" then P.rail(k, it[2], it[3], it[4])
		elseif k == "rollers" then P.rollers(it[2], it[3], it[4], it[5])
		elseif k == "booster" then P.booster(it[2], it[3])
		elseif k == "moguls" then P.moguls(it[2], it[3], it[4], it[5])
		elseif k == "slalom" then P.slalom(it[2], it[3], it[4], it[5], it[6])
		elseif k == "tier" then
			local m, relH = P.tier(it[2], it[3], it[4], it[5], it[6], it[7], it[8], it[9])
			if it[9] == "rail" then
				-- перила над пропастью: с конца яруса на 110 studs над обрывом, опора-пилон внизу
				local s0 = it[6]
				local A = L.at(s0 - 24, it[3]) + Vector3.new(0, relH(s0 - 24) + 0.0, 0)
				local B = A + hdir(s0) * 110 - Vector3.new(0, 110 * math.tan(math.rad(4)), 0)
				P.bar(m, "Rail", A, B, 1.2, s0 + 30, 3)
				local pyl = B - Vector3.new(0, 1, 0)
				local hh = pyl.Y - L.P(s0 + 86).Y + 6
				deco(L.part("Part", Vector3.new(2.5, hh, 2.5), CFrame.new(pyl - Vector3.new(0, hh / 2, 0)), COL.Steel, m, "Pylon"))
			end
		end
		table.insert(out, k)
		if i % 4 == 0 then task.wait() end
	end
	return #out
end
return P
]===]; b.Parent = f
return "ParkProps installed"
