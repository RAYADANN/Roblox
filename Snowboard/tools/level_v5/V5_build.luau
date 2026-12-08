--!nocheck
-- level-v5: билдер Terrain карт v5 (по префиксу данных: V5A = Zone 2, V5C = Zone 3). Синкается в ServerStorage._TerrainData.V5_build.
-- Terrain:Clear() НЕ вызывать — рядом карта C. Пишет только свой регион (XMIN_W..XMIN_W+4·NC). Данные: tools/level_v5/export5.py.
-- local T = require(TD.V5_build:Clone()).new("V5A"); T.run(0, 1300, 20) ...
local ES = game:GetService("EncodingService")
local MATS = { Enum.Material.Snow, Enum.Material.Rock, Enum.Material.Slate, Enum.Material.Glacier, Enum.Material.Ice, Enum.Material.Ground }
local AIR = Enum.Material.Air
local B = {}
local function TD() return game.ServerStorage:WaitForChild("_TerrainData") end
local function unpack(m) return ES:DecompressBuffer(ES:Base64Decode(buffer.fromstring(m.d)), Enum.CompressionAlgorithm.Zstd) end
function B.new(prefix)
	local lay = require(TD():WaitForChild(prefix .. "_layout"):Clone())
	local meta = lay.meta
	local T = { prefix = prefix, meta = meta, lay = lay }
	local XMIN, YMIN, Z0, NC, NR, RPM = meta.XMIN_W, meta.YMIN, meta.Z0, meta.NC, meta.NR, 256
	T.NC, T.NR, T.XMIN, T.Z0, T.YMIN = NC, NR, XMIN, Z0, YMIN
	local cache = {}
	function T.mod(k)
		if cache[k] then return cache[k] end
		local m = require(TD():WaitForChild(string.format("%s_hm_%02d", prefix, k)):Clone())
		local e = { r0 = m.r0, nr = m.nr, nc = m.nc, b = unpack(m) }
		cache[k] = e
		return e
	end
	function T.col(r, c)
		local e = T.mod(r // RPM)
		local n = e.nr * e.nc
		local i = (r - e.r0) * e.nc + c
		return buffer.readu16(e.b, i * 2) / 8, buffer.readu8(e.b, n * 2 + i), buffer.readu8(e.b, n * 3 + i) * 4
	end
	function T.colAt(x, z) return math.floor((Z0 - z - YMIN) / 4), math.floor((x - XMIN) / 4) end
	function T.heightAt(x, z)
		local r, c = T.colAt(x, z)
		if r < 0 or r >= NR or c < 0 or c >= NC then return nil end
		return (T.col(r, c))
	end
	function T.chunk(r0, c0, n, m)
		local tops, mats, deps, hmin, hmax = {}, {}, {}, math.huge, -math.huge
		for dr = 0, n - 1 do
			for dc = 0, m - 1 do
				local h, mb, d = T.col(r0 + dr, c0 + dc)
				local k = dr * m + dc
				tops[k], mats[k], deps[k] = h, mb, d
				if h - d < hmin then hmin = h - d end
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
				local b = h - d
				local iyA = math.max(1, (b - y0) // 4 + 1)
				local iyB = math.min(ny, (h - y0) // 4 + 1)
				for iy = iyA, iyB do
					local vy = y0 + 4 * (iy - 1)
					local o = math.clamp((h - vy) / 4, 0, 1)
					local mat = (h - vy - 2 < 8) and surf or side
					if o > 0.02 then mx[iy][iz] = mat; ox[iy][iz] = o end
				end
			end
		end
		workspace.Terrain:WriteVoxels(region, 4, MA, OC)
		return m * n * ny
	end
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
	return T
end
return B
