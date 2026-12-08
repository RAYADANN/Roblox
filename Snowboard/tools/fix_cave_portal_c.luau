--!nocheck
-- level-v5b: ОТКРЫТЫЙ ВХОД в ледяную пещеру карты C по главной линии (Daniil 22:59: «ледяная стена, туннель закрыт»).
-- Причина: у входного портала (между TrackNode 130 и 131, z≈5553) Terrain C оставлял глухую пробку Glacier
-- ~8 st от пола до свода (колонки между «траншеей» портала и телом пещеры в export_c_v4.py не попадают в holes).
-- ЗАПУСКАТЬ ПОСЛЕ STEP "terrain" в build_terrain_c.luau (после любой пересборки Terrain C). Идемпотентно.
-- 1) carve: воздух туннельным профилем вдоль главной (низ = линия +0.5): вход 130.3→132.3 ширина 80→64, высота 50→46;
--    выход 149.5→150.8 64×44 (порог level-v4).
-- 2) floorSet: пол ровно «линия −1» (как везде на главной) на 128..132, 146.3..150, 150..154.5, ±30 st + 8 st плавный край.
--    Калибровка: поверхность smooth terrain ≈ vy + 4·occ + 2 → occ = (yf − vy − 2)/4.
-- ВАЖНО: Raycast в том же вызове видит старую геометрию — проверять отдельным вызовом.
local TN = workspace.Mountain.Zone1.TrackNodes
local T = workspace.Terrain
local function P(i) local a = math.floor(i) return TN["Node" .. a].Position:Lerp(TN["Node" .. (a + 1)].Position, i - a) end
local function carve(i0, i1, w0, w1, h0, h1)
	local L = (P(i1) - P(i0)).Magnitude
	local steps = math.max(2, math.ceil(L / 3))
	for k = 0, steps do
		local t = k / steps
		local i = i0 + (i1 - i0) * t
		local p, q = P(i), P(i + 0.2)
		local fwd = Vector3.new(q.X - p.X, 0, q.Z - p.Z).Unit
		local w, h = w0 + (w1 - w0) * t, h0 + (h1 - h0) * t
		local c = p + Vector3.new(0, 0.5 + h / 2, 0)
		T:FillBlock(CFrame.lookAt(c, c + fwd), Vector3.new(w, h, 6), Enum.Material.Air)
	end
end
local function floorSet(i0, i1, half, fade, mat)
	local N = math.max(8, math.ceil((i1 - i0) * 8))
	local pts = {}
	for k = 0, N do pts[k] = P(i0 + (i1 - i0) * k / N) end
	local mn, mx = pts[0], pts[0]
	for k = 1, N do mn = mn:Min(pts[k]); mx = mx:Max(pts[k]) end
	local reg = Region3.new(mn - Vector3.new(half + fade + 4, 16, half + fade + 4), mx + Vector3.new(half + fade + 4, 12, half + fade + 4)):ExpandToGrid(4)
	local m, o = T:ReadVoxels(reg, 4)
	local base = reg.CFrame.Position - reg.Size / 2
	for x = 1, o.Size.X do
		for z = 1, o.Size.Z do
			local w = Vector3.new(base.X + (x - 0.5) * 4, 0, base.Z + (z - 0.5) * 4)
			local best, bd, ok = nil, 1e9, false
			for k = 0, N - 1 do
				local a, b = pts[k], pts[k + 1]
				local ah = Vector3.new(a.X, 0, a.Z)
				local s = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				local tr = (w - ah):Dot(s) / s:Dot(s)
				local t = math.clamp(tr, 0, 1)
				local d = (w - (ah + s * t)).Magnitude
				-- колонки за концами участка не трогаем (иначе яма перед участком и ступень после)
				if d < bd then bd = d; best = a:Lerp(b, t); ok = not ((k == 0 and tr < 0) or (k == N - 1 and tr > 1)) end
			end
			if ok and bd <= half + fade then
				local wgt = bd <= half and 1 or 1 - (bd - half) / fade
				local yf = best.Y - 1
				for y = 1, o.Size.Y do
					local vy = base.Y + (y - 1) * 4
					if vy >= yf - 12 and vy <= yf + 8 then
						local want = math.clamp((yf - vy - 2) / 4, 0, 1)
						local old = o[x][y][z]
						local nv = old + (want - old) * wgt
						if math.abs(nv - old) > 0.01 then
							if old < 0.02 and nv > 0 then m[x][y][z] = mat end
							o[x][y][z] = nv
							if nv < 0.02 then o[x][y][z] = 0; m[x][y][z] = Enum.Material.Air end
						end
					end
				end
			end
		end
	end
	T:WriteVoxels(reg, 4, m, o)
end
carve(130.3, 132.3, 80, 64, 50, 46); task.wait()
carve(149.5, 150.8, 64, 64, 44, 44); task.wait()
floorSet(128.0, 132.0, 30, 8, Enum.Material.Ice); task.wait()
floorSet(146.3, 150.0, 30, 8, Enum.Material.Ice); task.wait()
floorSet(150.0, 154.5, 30, 8, Enum.Material.Ice)
return "cave portals C: open (проверка лучами — отдельным вызовом)"
