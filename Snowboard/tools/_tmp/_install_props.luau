local f=game.ServerStorage._LevelTools
local old=f:FindFirstChild("Zone1Props") if old then old:Destroy() end
local m=Instance.new("ModuleScript") m.Name="Zone1Props" m.Source=[===[--!nocheck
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
]===] m.Parent=f
local P=require(m)
return P.markers()