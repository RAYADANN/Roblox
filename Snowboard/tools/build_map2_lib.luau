--!nocheck
-- level-v4: билдер Terrain КАРТЫ 2 «CANYONS» (копия build_terrain_c_lib; синкается Rojo в ServerStorage._TerrainData.M2_build)
-- ВАЖНО: Terrain:Clear() НЕ вызывать — на месте карта C. Пишет только свой регион X 6464..9536.
-- Данные: ServerStorage._TerrainData.C_hm_XX / C_cave / C_layout (генератор tools/level_v3/export_c.py).
-- Колонка c,r: X ∈ [XMIN+4c, +4), y ∈ [YMIN+4r, +4), мир Z = Z0 − y. Верх (top) — мировой Y; depth — толщина корки.
local ES = game:GetService("EncodingService")
local T = {}
local XMIN, YMIN, Z0 = 6464, -900, 12032 -- XMIN мировой (локальный −1536 + XOFF 8000)
local NC, NR, RPM = 768, 3250, 256
T.NC, T.NR = NC, NR
local MATS = { Enum.Material.Snow, Enum.Material.Rock, Enum.Material.Slate, Enum.Material.Glacier, Enum.Material.Ice, Enum.Material.Ground }
local AIR = Enum.Material.Air
local cache, holes = {}, nil
local function TD() return game.ServerStorage:WaitForChild("_TerrainData") end
local function unpack(m)
	return ES:DecompressBuffer(ES:Base64Decode(buffer.fromstring(m.d)), Enum.CompressionAlgorithm.Zstd)
end
function T.mod(k)
	if cache[k] then return cache[k] end
	local m = require(TD():WaitForChild(string.format("M2_hm_%02d", k)):Clone()) -- terrain-c2: Clone — обход кэша require после переэкспорта
	local e = { r0 = m.r0, nr = m.nr, nc = m.nc, b = unpack(m) }
	cache[k] = e
	return e
end
function T.holes()
	if true then return {} end -- карта 2 без пещеры
	if holes then return holes end
	local m = require(TD():WaitForChild("C_cave"):Clone())
	local b = unpack(m)
	holes = {}
	for i = 0, m.n - 1 do
		local o = i * 10
		local r, c = buffer.readu16(b, o), buffer.readu16(b, o + 2)
		holes[r * NC + c] = { buffer.readu16(b, o + 4) / 8, buffer.readu16(b, o + 6) / 8, buffer.readu16(b, o + 8) }
	end
	return holes
end
-- top (мировой Y), mat-байт, depth (studs)
function T.col(r, c)
	local e = T.mod(r // RPM)
	local n = e.nr * e.nc
	local i = (r - e.r0) * e.nc + c
	return buffer.readu16(e.b, i * 2) / 8, buffer.readu8(e.b, n * 2 + i), buffer.readu8(e.b, n * 3 + i) * 4
end
function T.colAt(x, z) -- мировые X,Z → r,c
	local c = math.floor((x - XMIN) / 4)
	local r = math.floor((Z0 - z - YMIN) / 4)
	return r, c
end
function T.heightAt(x, z)
	local r, c = T.colAt(x, z)
	if r < 0 or r >= NR or c < 0 or c >= NC then return nil end
	return (T.col(r, c))
end
-- запись одного чанка (rows r0..r0+n-1, cols c0..c0+m-1)
function T.chunk(r0, c0, n, m)
	local H = T.holes()
	local tops, mats, deps, hmin, hmax = {}, {}, {}, math.huge, -math.huge
	for dr = 0, n - 1 do
		for dc = 0, m - 1 do
			local h, mb, d = T.col(r0 + dr, c0 + dc)
			local k = dr * m + dc
			tops[k], mats[k], deps[k] = h, mb, d
			local hb = H[(r0 + dr) * NC + c0 + dc]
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
			local h, mb, d = tops[k], mats[k], deps[k]
			local surf, side = MATS[mb % 16] or MATS[1], MATS[mb // 16] or MATS[2]
			local hole = H[(r0 + dr) * NC + c0 + ix - 1]
			local b = h - d
			local hb, ht, ice
			if hole then hb, ht, ice = hole[1], hole[2], hole[3] == 1; b = math.min(b, hb - 24) end
			local iyA = math.max(1, (b - y0) // 4 + 1)
			local iyB = math.min(ny, (h - y0) // 4 + 1)
			for iy = iyA, iyB do
				local vy = y0 + 4 * (iy - 1)
				local o = math.clamp((h - vy) / 4, 0, 1)
				local mat = (h - vy - 2 < 8) and surf or side
				if hole then
					if vy + 2 > hb and vy + 2 < ht then
						o = 0
					elseif vy < hb and vy + 4 > hb then
						o = math.min(o, math.clamp((hb - vy) / 4, 0.05, 1)); mat = ice and MATS[5] or MATS[4]
					elseif vy < ht and vy + 4 > ht then
						o = math.min(o, math.clamp((vy + 4 - ht) / 4, 0.05, 1)); mat = MATS[4]
					elseif math.abs(vy + 2 - hb) < 8 then
						mat = ice and MATS[5] or MATS[4]
					elseif math.abs(vy + 2 - ht) < 10 then
						mat = MATS[4]
					end
				end
				if o > 0.02 then mx[iy][iz] = mat; ox[iy][iz] = o end
			end
		end
	end
	workspace.Terrain:WriteVoxels(region, 4, MA, OC)
	return m * n * ny
end
-- чанки по 32×32 колонки; idx 0..(rowsChunks*colChunks−1)
T.CH = 32
T.NRC, T.NCC = math.ceil(NR / 32), math.ceil(NC / 32)
function T.run(i0, i1, budget)
	local t0, vox, last = os.clock(), 0, i0 - 1
	for i = i0, math.min(i1, T.NRC * T.NCC - 1) do
		local rc, cc = i // T.NCC, i % T.NCC
		local r0, c0 = rc * 32, cc * 32
		vox += T.chunk(r0, c0, math.min(32, NR - r0), math.min(32, NC - c0))
		last = i
		if i % 6 == 0 then task.wait() end
		if os.clock() - t0 > (budget or 20) then break end
	end
	return last, vox, os.clock() - t0
end
function T.colors()
	local t = workspace.Terrain
	t:SetMaterialColor(Enum.Material.Snow, Color3.fromRGB(236, 243, 252))
	t:SetMaterialColor(Enum.Material.Glacier, Color3.fromRGB(150, 214, 245))
	t:SetMaterialColor(Enum.Material.Ice, Color3.fromRGB(176, 226, 255))
	t:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(120, 104, 112))
	t:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(96, 98, 118))
	t:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(110, 98, 86))
end
return T
