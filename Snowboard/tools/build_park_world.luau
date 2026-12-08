--!nocheck
-- tools/build_park_world.luau — level-designer v2 (10.11): гора вокруг новой трассы (стопочные склоны до 4600 studs высоты),
-- финишная площадка внизу, пики за лобби, лес/скалы/proxy через builder World. Ставит ModuleScript _LevelTools.ParkWorld.
-- Вызовы: local G=require(game.ServerStorage._LevelTools.ParkWorld); G.flanks(-300,4000); G.flanks(4000,8000); G.flanks(8000,11960);
--   G.back(); G.finish(); G.peaks(); G.forest(-300,4000,1); G.forest(4000,8000,2); G.forest(8000,11960,3); G.outcrops(); G.proxy()
local f = game.ServerStorage._LevelTools
local o = f:FindFirstChild("ParkWorld"); if o then o:Destroy() end
local b = Instance.new("ModuleScript"); b.Name = "ParkWorld"; b.Source = [===[--!nocheck
local L = require(game.ServerStorage._LevelTools.Zone1Build).L
local W = require(game.ServerStorage._BuilderTools.World)
local C = W.C
local G = {}
local function wedge(parent, T, e, n, H, run, len, col, name)
	local Zv = -n; local X = e; local Y = Zv:Cross(X)
	if Y.Y < 0 then X = -X; Y = -Y end
	local c = T - Y * (H / 2) - Zv * (run / 2)
	local p = W.part("WedgePart", Vector3.new(len, H, run), CFrame.fromMatrix(c, X, Y, Zv), col, parent, name)
	return p
end
function G.outer(s, side)
	if s < 0 then return side * (L.PLATEAU_HALF - 3) end
	return side * (L.half(s) + L.BW + L.SHW - 3)
end
-- склоны горы по обе стороны: ярусы клиньев до земли (каждый ≤1900 по высоте)
function G.flanks(a, b)
	local Fl = W.folder(W.massif(), "Flanks")
	local s, n = a, 0
	for _ = 1, 300 do
		if s >= b then break end
		local s1 = math.min(s + 60, b)
		if L.CLIFF_S and s < L.CLIFF_S and s1 > L.CLIFF_S then s1 = L.CLIFF_S end
		if s == L.CLIFF_S then s1 = math.min(s + 61, b) end
		for side = -1, 1, 2 do
			local E0, E1 = L.at(s, G.outer(s, side)), L.at(s1, G.outer(s1, side))
			local e = (E1 - E0).Unit
			local n2 = Vector3.new(e.X, 0, e.Z).Unit:Cross(Vector3.yAxis) * side
			local T = (E0 + E1) / 2 + Vector3.new(0, 5.5, 0)
			local len = (E1 - E0).Magnitude + 22
			local rem = T.Y + 40
			for layer = 1, 4 do
				if rem <= 1 then break end
				local H = math.min(rem, 1900)
				local ang = math.rad(34 + math.noise(s / 380, side * 3.7, layer) * 30 + ((n % 2 == 0) and 1.5 or -1.5))
				local run = math.clamp(H / math.tan(ang), 12, 2040)
				local col = (math.noise(s / 260, side * 1.3, 2.1 + layer) > 0.12) and C.Shade or C.Snow
				wedge(Fl, T, e, n2, H, run, len + run * 0.09 * layer, col, "Flank").CastShadow = true
				T = T + n2 * run - Vector3.new(0, H, 0)
				rem -= H
			end
		end
		n += 1; s = s1
		if n % 15 == 0 then task.wait() end
	end
	return "flanks " .. a .. ".." .. b .. " " .. n
end
-- задняя стенка вершины (за лобби) — склон вниз назад
function G.back()
	local Fl = W.folder(W.massif(), "Flanks")
	local s = -L.BACK
	local _, r, _, d = L.frame(s, 0)
	local dh = Vector3.new(d.X, 0, d.Z).Unit
	local hw = L.PLATEAU_HALF + 10
	local T = L.P(s) + Vector3.new(0, 1, 0)
	local rem = T.Y + 40
	for layer = 1, 4 do
		if rem <= 1 then break end
		local H = math.min(rem, 1900)
		local run = H / math.tan(math.rad(48 - layer * 4))
		wedge(Fl, T, r, -dh, H, run, hw * 2 + run * 0.8, C.Shade, "BackFlank")
		T = T - dh * run - Vector3.new(0, H, 0)
		rem -= H
		hw += run * 0.4
	end
	return "back"
end
-- финишная площадка на месте старого лобби + арка FINISH
function G.finish()
	local M = workspace.Mountain
	local old = M:FindFirstChild("FinishArea"); if old then old:Destroy() end
	local A = Instance.new("Model"); A.Name = "FinishArea"; A.Parent = M
	local pz = W.part("Part", Vector3.new(300, 2, 260), CFrame.new(0, 0, -10), C.Snow, A, "FinishPlaza")
	pz.CastShadow = false
	game:GetService("CollectionService"):AddTag(pz, "Snow")
	local arch = W.arch(A, L.upright(L.FINISH_S, 0), 2.4, true, "FINISH", 2 * L.half(L.FINISH_S) + 2 * L.BW + 6)
	for _, x in arch:GetDescendants() do if x:IsA("BasePart") then x.CanCollide = false; x.CanQuery = false end end
	local rng = Random.new(91)
	for i = 1, 18 do
		local side = (i % 2 == 0) and 1 or -1
		local p = Vector3.new(side * rng:NextNumber(120, 145), 1, rng:NextNumber(-130, 100))
		W.decoAll(W.pine(A, CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rng:NextNumber() < 0.5 and "L" or "M", true, rng:NextNumber(1.2, 1.8), false, C.Pine))
	end
	for k = -17, 17 do
		local p = Vector3.new(k * 8.4, 1, -138)
		W.fence(A, CFrame.new(p), 1)
	end
	return "finish"
end
-- пики за вершиной (силуэт) — в Massif.Summit (W.peak отодвигает их от трассы/лобби)
function G.peaks()
	local Sm = W.folder(W.massif(), "Summit")
	for _, c in Sm:GetChildren() do c:Destroy() end
	local rng = Random.new(4626)
	local top = L.P(-L.BACK)
	local _, r, _, d = L.frame(-L.BACK, 0)
	local dh = Vector3.new(d.X, 0, d.Z).Unit
	local function at(back, side) return top - dh * back + r * side end
	local list = { { 1500, 0, 1300, 1500 }, { 900, -1500, 700, 1400 }, { 1100, 1600, 900, 1500 }, { -1200, -1800, -200, 1300 }, { -1500, 1900, 100, 1300 } }
	for _, q in list do
		local p = at(q[1], q[2])
		W.mountain(Sm, p.X, p.Z, top.Y + q[3], Vector3.new(q[4], q[4] * 0.93, q[4] * 0.93), rng:NextNumber(0, 6), rng, 3)
	end
	return "peaks " .. #Sm:GetChildren()
end
function G.forest(a, b, seed) return W.forest(a, b, seed) end
-- скальные выходы на склонах (малые + крупные)
function G.outcrops(seed, count, big)
	local M = W.massif()
	local tgt = big and W.folder(M, "Cliffs") or W.folder(workspace.Mountain, "Outcrops", "Model")
	local params = W.rp({ M.Flanks })
	local rng = Random.new(seed)
	local n = 0
	for i = 1, count do
		local s = rng:NextNumber(-250, L.N - 200)
		local side = rng:NextNumber() < 0.5 and -1 or 1
		local _, r = L.frame(s, 0)
		local base = L.at(s, G.outer(s, side))
		local u = big and rng:NextNumber(150, 900) or rng:NextNumber(25, 300)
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
				local bb = W.part("Part", Vector3.new(sz * k * 1.1, sz * k * 0.75, sz * k * 0.9), cf * CFrame.new(off) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, 1.5), rng:NextNumber(-0.15, 0.15)), ((i + j) % 2 == 0) and C.Rock or C.Rock2, m, "Rock")
				if j == 1 then W.part("Part", Vector3.new(bb.Size.X * 0.82, sz * 0.12, bb.Size.Z * 0.82), bb.CFrame * CFrame.new(0, bb.Size.Y / 2 + sz * 0.02, 0), C.Snow, m, "Cap").CastShadow = false end
			end
			W.decoAll(m)
			m.Parent = tgt
			n += 1
		end
		if i % 25 == 0 then task.wait() end
	end
	return "outcrops " .. n
end
-- полоса-заглушка трассы для вида издалека (внутри плит; видна, когда стриминг выгрузил Zone1)
function G.proxy()
	local P = W.folder(W.massif(), "TrackProxy")
	for _, c in P:GetChildren() do c:Destroy() end
	local s, n = -300, 0
	for _ = 1, 400 do
		if s >= L.N then break end
		local s1 = math.min(s + 40, L.N)
		if L.CLIFF_S and s < L.CLIFF_S and s1 > L.CLIFF_S then s1 = L.CLIFF_S end
		if s == L.CLIFF_S then s = s + 1; s1 = math.min(s + 40, L.N) end
		local sm = (s + s1) / 2
		local w = (sm < 0) and (L.PLATEAU_HALF * 2 - 6) or (2 * (L.half(sm) + L.BW + L.SHW) - 6)
		local A, B = L.P(s), L.P(s1)
		local e = (B - A).Unit
		local _, r = L.frame(sm, 0)
		local up = r:Cross(e).Unit
		local p = W.part("Part", Vector3.new(w, 2.5, (B - A).Magnitude + 2), CFrame.fromMatrix((A + B) / 2 - up * 2.6, r, up), C.Snow, P, "Proxy")
		W.deco(p); p.CastShadow = false
		n += 1; s = s1
	end
	return "proxy " .. n
end
return G
]===]; b.Parent = f
return "ParkWorld installed"
