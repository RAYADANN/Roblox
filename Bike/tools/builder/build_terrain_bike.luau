--!nocheck
-- builder-terrain (Bike, 13.11): рельеф C «Пик» Snowboard на Terrain + замена материалов под тему Bike.
-- Раскладка [решение lead]: верх и лобби — горный лес (Grass/Ground/Mud, камни Rock/Slate), ниже — красный каньон (Sand/Sandstone, скалы Rock/Sandstone). Снега/льда нет.
-- Данные: ServerStorage._TerrainData (C_hm_XX, C_cave, C_layout) через C_build (только чтение колонок).
-- Запуск через MCP execute_luau (Edit), по шагам:
--   1) этот файл целиком (кладёт билдер в _G.BikeTB, чистит Terrain и красит материалы при START=0);
--   2) повторять: local B=_G.BikeTB; return B.run(i, i+400, 25)  — i = last+1, пока last < B.N-1 (≈4.3k чанков 32×32);
--   3) B.portals() — открыть вход/выход пещеры по главной (аналог Snowboard fix_cave_portal_c.luau, узлы из C_layout.nodes).
local TD = game.ServerStorage:WaitForChild("_TerrainData")
local T = require(TD.C_build)
local B = {}
local XMIN, YMIN, Z0 = -2304, -1700, 12032
local NC, NR = T.NC, T.NR
local M = Enum.Material
local AIR = M.Air
-- Высоты (мировой Y): лобби ≈4879, финиш ≈159, пик ≈6757.
B.FOREST_LO, B.FOREST_HI = 2400, 3400 -- полоса перехода лес → каньон (рваная, с шумом)
B.PEAK = 5600 -- выше лобби: скальный пик с грунтом
local function nz(x, z, s, f) return math.noise(x / s, z / s, f) end
function B.isForest(h, x, z)
	local t = (h - B.FOREST_LO) / (B.FOREST_HI - B.FOREST_LO) + 0.35 * nz(x, z, 260, 1.7) + 0.12 * nz(x, z, 60, 4.1)
	return t > 0.5
end
local function hgt(r, c)
	return (T.col(math.clamp(r, 0, NR - 1), math.clamp(c, 0, NC - 1)))
end
-- коды данных C: 1 Snow (склон), 2 Rock, 3 Slate, 4 Glacier, 5 Ice, 6 Ground
function B.pick(h, sCode, dCode, grad, x, z)
	local n1, n2 = nz(x, z, 90, 2.3), nz(x, z, 35, 7.9)
	if B.isForest(h, x, z) then
		local side = (dCode == 3) and M.Slate or M.Rock
		local surf
		if sCode == 2 then surf = (n2 > -0.1) and M.Ground or M.Rock
		elseif sCode == 3 then surf = M.Slate
		elseif sCode == 4 or sCode == 5 then surf = M.Rock
		elseif h > B.PEAK then surf = (grad > 0.9 or n1 > 0.15) and M.Rock or M.Ground
		elseif grad > 1.8 then surf = M.Rock
		elseif grad > 1.05 then surf = (n2 > 0.35) and M.Rock or M.Ground
		elseif n1 > 0.22 then surf = M.Ground
		elseif n1 > 0.13 and n2 < 0.05 then surf = M.Mud -- тёмная кромка вокруг пятен грунта
		else surf = M.Grass end
		return surf, side, M.Mud, M.Rock
	else
		local side = (dCode == 3) and M.Rock or M.Sandstone
		local surf
		if sCode == 2 or sCode == 3 then surf = M.Sandstone
		elseif sCode == 4 or sCode == 5 then surf = M.Sandstone
		elseif grad > 1.2 then surf = M.Sandstone
		elseif grad > 0.7 then surf = (n2 > -0.1) and M.Sandstone or M.Sand
		elseif n1 > 0.3 and n2 > 0.1 then surf = M.Sandstone
		else surf = M.Sand end
		return surf, side, M.Sand, M.Sandstone
	end
end
function B.chunk(r0, c0, n, m)
	local H = T.holes()
	local tops, sc, dc, deps, gr, hmin, hmax = {}, {}, {}, {}, {}, math.huge, -math.huge
	for dr = 0, n - 1 do
		for dcol = 0, m - 1 do
			local r, c = r0 + dr, c0 + dcol
			local h, mb, d = T.col(r, c)
			local k = dr * m + dcol
			tops[k], sc[k], dc[k], deps[k] = h, mb % 16, mb // 16, d
			gr[k] = math.max(math.abs(hgt(r, c + 1) - hgt(r, c - 1)), math.abs(hgt(r + 1, c) - hgt(r - 1, c))) / 8
			local hb = H[r * NC + c]
			local b = h - d
			if hb then b = math.min(b, hb[1] - 24) end
			if b < hmin then hmin = b end
			if h > hmax then hmax = h end
		end
	end
	local y0 = math.floor(hmin / 4) * 4
	local y1 = math.ceil(hmax / 4) * 4 + 4
	local ny = (y1 - y0) // 4
	local zMax = Z0 - YMIN - 4 * r0
	local zMin = zMax - 4 * n
	local region = Region3.new(Vector3.new(XMIN + 4 * c0, y0, zMin), Vector3.new(XMIN + 4 * (c0 + m), y1, zMax))
	local MA, OC = table.create(m), table.create(m)
	for ix = 1, m do
		local mx, ox = table.create(ny), table.create(ny)
		for iy = 1, ny do mx[iy] = table.create(n, AIR); ox[iy] = table.create(n, 0) end
		MA[ix], OC[ix] = mx, ox
		for iz = 1, n do
			local dr = n - iz
			local k = dr * m + (ix - 1)
			local h, d = tops[k], deps[k]
			local wx, wz = XMIN + 4 * (c0 + ix - 1) + 2, Z0 - YMIN - 4 * (r0 + dr) - 2
			local surf, side, floor, wall = B.pick(h, sc[k] == 0 and 1 or sc[k], dc[k], gr[k], wx, wz)
			local hole = H[(r0 + dr) * NC + c0 + ix - 1]
			local b = h - d
			local hb, ht
			if hole then hb, ht = hole[1], hole[2]; b = math.min(b, hb - 24) end
			local iyA = math.max(1, (b - y0) // 4 + 1)
			local iyB = math.min(ny, (h - y0) // 4 + 1)
			for iy = iyA, iyB do
				local vy = y0 + 4 * (iy - 1)
				local o = math.clamp((h - vy) / 4, 0, 1)
				local mat = (h - vy - 2 < 8) and surf or side
				if hole then
					if vy < hb and vy + 4 > hb then
						o = math.min(o, math.clamp((hb - vy) / 4, 0.05, 1)); mat = floor
					elseif vy < ht and vy + 4 > ht then
						o = math.min(o, math.clamp((vy + 4 - ht) / 4, 0.05, 1)); mat = wall
					elseif vy + 2 > hb and vy + 2 < ht then
						o = 0
					elseif math.abs(vy + 2 - hb) < 8 then
						mat = floor
					elseif math.abs(vy + 2 - ht) < 10 then
						mat = wall
					end
				end
				if o > 0.02 then mx[iy][iz] = mat; ox[iy][iz] = o end
			end
		end
	end
	workspace.Terrain:WriteVoxels(region, 4, MA, OC)
	return m * n * ny
end
B.NRC, B.NCC = math.ceil(NR / 32), math.ceil(NC / 32)
B.N = B.NRC * B.NCC
function B.run(i0, i1, budget)
	local t0, vox, last = os.clock(), 0, i0 - 1
	for i = i0, math.min(i1, B.N - 1) do
		local rc, cc = i // B.NCC, i % B.NCC
		local r0, c0 = rc * 32, cc * 32
		vox += B.chunk(r0, c0, math.min(32, NR - r0), math.min(32, NC - c0))
		last = i
		if i % 6 == 0 then task.wait() end
		if os.clock() - t0 > (budget or 20) then break end
	end
	return string.format("last %d / %d, vox %d, %.1f s", last, B.N - 1, vox, os.clock() - t0)
end
-- Цвета материалов по рефам (MAVRIX лес, Descenders Next каньон)
function B.colors()
	local t = workspace.Terrain
	t:SetMaterialColor(M.Grass, Color3.fromRGB(56, 80, 36)) -- тёмно-зелёная трава
	t:SetMaterialColor(M.Ground, Color3.fromRGB(108, 80, 54)) -- коричневый грунт трассы
	t:SetMaterialColor(M.Mud, Color3.fromRGB(78, 58, 42)) -- тёмная сырая земля
	t:SetMaterialColor(M.Rock, Color3.fromRGB(124, 104, 90)) -- тёпло-серый камень (лес и каньон)
	t:SetMaterialColor(M.Slate, Color3.fromRGB(92, 94, 92)) -- серые плиты леса
	t:SetMaterialColor(M.Sand, Color3.fromRGB(186, 104, 64)) -- красно-оранжевый песок
	t:SetMaterialColor(M.Sandstone, Color3.fromRGB(178, 88, 52)) -- красный песчаник
end
-- Вход/выход пещеры по главной (как Snowboard level-v5b), узлы — C_layout.nodes
function B.portals()
	local Lay = require(TD.C_layout:Clone())
	local function V(i) local p = Lay.nodes[i] return Vector3.new(p[1], p[2], p[3]) end
	local function P(i) local a = math.floor(i) return V(a):Lerp(V(a + 1), i - a) end
	local Te = workspace.Terrain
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
			Te:FillBlock(CFrame.lookAt(c, c + fwd), Vector3.new(w, h, 6), M.Air)
		end
	end
	local function floorSet(i0, i1, half, fade)
		local N = math.max(8, math.ceil((i1 - i0) * 8))
		local pts = {}
		for k = 0, N do pts[k] = P(i0 + (i1 - i0) * k / N) end
		local mn, mx = pts[0], pts[0]
		for k = 1, N do mn = mn:Min(pts[k]); mx = mx:Max(pts[k]) end
		local reg = Region3.new(mn - Vector3.new(half + fade + 4, 16, half + fade + 4), mx + Vector3.new(half + fade + 4, 12, half + fade + 4)):ExpandToGrid(4)
		local m, o = Te:ReadVoxels(reg, 4)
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
					if d < bd then bd = d; best = a:Lerp(b, t); ok = not ((k == 0 and tr < 0) or (k == N - 1 and tr > 1)) end
				end
				if ok and bd <= half + fade then
					local mat = B.isForest(best.Y, w.X, w.Z) and M.Mud or M.Sand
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
								if nv < 0.02 then o[x][y][z] = 0; m[x][y][z] = M.Air end
							end
						end
					end
				end
			end
		end
		Te:WriteVoxels(reg, 4, m, o)
	end
	carve(130.3, 132.3, 80, 64, 50, 46); task.wait()
	carve(149.5, 150.8, 64, 64, 44, 44); task.wait()
	floorSet(128.0, 132.0, 30, 8); task.wait()
	floorSet(146.3, 150.0, 30, 8); task.wait()
	floorSet(150.0, 154.5, 30, 8)
	return "portals open; nodes " .. #Lay.nodes
end
_G.BikeTB = B
local START = 0
if START == 0 then workspace.Terrain:Clear(); B.colors() end
return "BikeTB ready, chunks " .. B.N
