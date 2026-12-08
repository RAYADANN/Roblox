--!nocheck
-- builder-V3 (Bike, 13.11): карта V3 «Месы» на Terrain + серый блокаут рамп, РЯДОМ с V2 (для сравнения).
-- Данные: ServerStorage._TerrainData.V3_hm_XX / V3_layout (генератор tools/builder/v3_export.py из tools/level_bike_v1/v3.py; Rojo синкает tools/terrain_data).
-- Мир: X = x схемы + 10000, Z = y схемы − 2900 (вниз по склону = +Z), Y = высота схемы + 300.
-- Карта X ∈ [7800, 12200], Z ∈ [−3500, 3600]. V2 (X ±2600) НЕ трогается: Terrain:Clear() НЕТ, пишутся только регионы V3.
-- Запуск через MCP execute_luau (Edit), по шагам:
--   1) этот файл целиком (кладёт билдер в _G.BikeV3, ничего не стирает);
--   2) повторять: return _G.BikeV3.run(i, i+300)  — i = last+1, пока last < N−1 (≈2k чанков 32×32 колонки);
--   3) return _G.BikeV3.blockout()  — серые Parts в workspace.Map_V3.Blockout (теги Ramp/Quarter/Rail/Step, атрибут Size;
--      настилы/мост/вышка — Step + Kind=NorthShore/Tower).
-- Материалы/цвета и свет не трогает (SetMaterialColor и Lighting остаются как в place).
local ES = game:GetService("EncodingService")
local CS = game:GetService("CollectionService")
local TD = game.ServerStorage:WaitForChild("_TerrainData")
local Te = workspace.Terrain
local B = {}
B.L = require(TD:WaitForChild("V3_layout"):Clone())
local NC, NR, RPM = B.L.nc, B.L.nr, 128
local XMIN, ZMIN = B.L.xmin, B.L.zmin
assert(XMIN >= 6000, "V3 должен стоять в X > 6000")
local CH = 32
local M = Enum.Material
local AIR = M.Air
local MATS = { M.Grass, M.Ground, M.Mud, M.Rock, M.Slate, M.Sand, M.Sandstone, M.Sand }
local cache = {}
local function mod(k)
	if cache[k] then return cache[k] end
	local m = require(TD:WaitForChild(string.format("V3_hm_%02d", k)):Clone())
	local e = { r0 = m.r0, nr = m.nr, nc = m.nc, b = ES:DecompressBuffer(ES:Base64Decode(buffer.fromstring(m.d)), Enum.CompressionAlgorithm.Zstd) }
	cache[k] = e
	return e
end
local WATER = B.L.water
local function col(r, c)
	local e = mod(r // RPM)
	local n = e.nr * e.nc
	local i = (r - e.r0) * e.nc + c
	local mb = buffer.readu8(e.b, n * 2 + i)
	return buffer.readu16(e.b, i * 2) / 8, mb % 16, mb // 16, buffer.readu8(e.b, n * 3 + i) * 4
end
B.col = col
local NCH_C = math.ceil(NC / CH)
B.N = math.ceil(NR / CH) * NCH_C
function B.chunk(idx)
	local r0 = (idx // NCH_C) * CH
	local c0 = (idx % NCH_C) * CH
	local n = math.min(CH, NR - r0)
	local m = math.min(CH, NC - c0)
	local tops, sc, dc, deps = {}, {}, {}, {}
	local ymin, ymax = math.huge, -math.huge
	for dr = 0, n - 1 do
		for dcol = 0, m - 1 do
			local h, s, d, dp = col(r0 + dr, c0 + dcol)
			local k = dr * m + dcol
			tops[k], sc[k], dc[k], deps[k] = h, s, d, dp
			if h - dp < ymin then ymin = h - dp end
			local hh = (s == 8) and math.max(h, WATER) or h
			if hh > ymax then ymax = hh end
		end
	end
	local y0 = math.floor(ymin / 4) * 4
	local y1 = math.ceil(ymax / 4) * 4 + 4
	local ny = (y1 - y0) // 4
	local region = Region3.new(Vector3.new(XMIN + 4 * c0, y0, ZMIN + 4 * r0), Vector3.new(XMIN + 4 * (c0 + m), y1, ZMIN + 4 * (r0 + n)))
	local MA, OC = table.create(m), table.create(m)
	for ix = 1, m do
		local mx, ox = table.create(ny), table.create(ny)
		for iy = 1, ny do mx[iy] = table.create(n, AIR); ox[iy] = table.create(n, 0) end
		MA[ix], OC[ix] = mx, ox
		for iz = 1, n do
			local k = (iz - 1) * m + (ix - 1)
			local h, s, d, dp = tops[k], sc[k], dc[k], deps[k]
			local surf, side = MATS[s] or M.Grass, MATS[d] or M.Rock
			local iyA = math.max(1, (h - dp - y0) // 4 + 1)
			local iyB = math.min(ny, (h - y0) // 4 + 1)
			for iy = iyA, iyB do
				local vy = y0 + 4 * (iy - 1)
				local o = math.clamp((h - vy) / 4, 0, 1)
				if o > 0 then
					mx[iy][iz] = (h - vy - 2 < 8) and surf or side
					ox[iy][iz] = o
				end
			end
			if s == 8 and h < WATER then -- река: вода над дном
				for iy = math.max(1, iyB), ny do
					local vy = y0 + 4 * (iy - 1)
					if vy + 2 < WATER and ox[iy][iz] < 1 then
						mx[iy][iz] = M.Water; ox[iy][iz] = 1
					end
				end
			end
		end
	end
	Te:WriteVoxels(region, 4, MA, OC)
end
function B.run(i0, i1)
	i1 = math.min(i1, B.N - 1)
	local t0 = os.clock()
	for i = i0, i1 do
		B.chunk(i)
		if os.clock() - t0 > 0.05 then task.wait(); t0 = os.clock() end
	end
	return "last " .. i1 .. " / " .. (B.N - 1)
end

-- ---------- блокаут (рампы Blender ещё не утверждены) ----------
local SIZES = {
	Ramp = { S = Vector3.new(14, 4, 12), M = Vector3.new(18, 8, 20), L = Vector3.new(26, 14, 32) },
	Quarter = { M = Vector3.new(30, 10, 12) },
	Rail = { M = Vector3.new(2, 2, 40) },
	Step = { M = Vector3.new(30, 6, 16) },
}
local RP = RaycastParams.new()
RP.FilterType = Enum.RaycastFilterType.Include
RP.FilterDescendantsInstances = { Te }
local function ground(x, z)
	local r = workspace:Raycast(Vector3.new(x, 4500, z), Vector3.new(0, -4700, 0), RP)
	return r and r.Position.Y or nil
end
B.ground = ground
local function mk(cls, tag, size, sz, cf, parent, name)
	local p = Instance.new(cls)
	p.Name = name
	p.Anchored = true
	p.Material = M.SmoothPlastic
	p.Color = Color3.fromRGB(163, 162, 165)
	p.Transparency = 0.3
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = sz
	p.CFrame = cf
	p:SetAttribute("Size", size)
	CS:AddTag(p, tag)
	p.Parent = parent
	return p
end
local function deck(f, seg, name, lift, kind)
	-- сегмент настила: от (s1,s2,s3) к (s4,s5,s6), высота = земля + lift (или заданная высота моста)
	local p = mk("Part", "Step", "M", Vector3.new(9, 1.5, 1), CFrame.new(), f, name)
	local a = Vector3.new(seg[1], seg[2] + lift[1], seg[3])
	local bb = Vector3.new(seg[4], seg[5] + lift[2], seg[6])
	p.Size = Vector3.new(9, 1.5, (bb - a).Magnitude + 0.5)
	p.CFrame = CFrame.lookAt((a + bb) / 2, bb)
	p:SetAttribute("Kind", kind)
	return p
end
function B.blockout()
	local map = workspace:FindFirstChild("Map_V3") or Instance.new("Folder")
	map.Name = "Map_V3"; map.Parent = workspace
	local old = map:FindFirstChild("Blockout")
	if old then old:Destroy() end
	local f = Instance.new("Folder"); f.Name = "Blockout"
	local cnt = {}
	for _, b in B.L.blockout do
		local dir = Vector3.new(b.dx, 0, b.dz).Unit
		local x, z = b.x, b.z
		local ya, yb = ground(x - dir.X * 10, z - dir.Z * 10), ground(x + dir.X * 10, z + dir.Z * 10)
		local y = ground(x, z) or b.y
		local fwd = (ya and yb) and Vector3.new(dir.X * 20, yb - ya, dir.Z * 20).Unit or dir
		local sz = SIZES[b.tag][b.size]
		cnt[b.tag] = (cnt[b.tag] or 0) + 1
		local name = string.format("%s_%s_%02d", b.tag, b.size, cnt[b.tag])
		local up = fwd:Cross(Vector3.yAxis):Cross(fwd).Unit * -1
		if up.Y < 0 then up = -up end
		local base = Vector3.new(x, y, z)
		local p
		if b.tag == "Ramp" or b.tag == "Quarter" then
			-- высокая сторона WedgePart = локальная +Z → смотрим против хода (lookVector = −fwd)
			local cf = CFrame.lookAt(base + up * (sz.Y / 2 - 0.5), base + up * (sz.Y / 2 - 0.5) - fwd, up)
			p = mk("WedgePart", b.tag, b.size, sz, cf, f, name)
		elseif b.tag == "Rail" then
			local c = base + up * 3
			p = mk("Part", b.tag, b.size, sz, CFrame.lookAt(c, c + fwd, up), f, name)
		else
			local c = base + up * (sz.Y / 2 - 1)
			p = mk("Part", b.tag, b.size, sz, CFrame.lookAt(c, c + fwd, up), f, name)
		end
		p:SetAttribute("Line", b.line)
		p:SetAttribute("Note", b.label)
	end
	task.wait()
	-- north-shore в лесу: мостки 7 st над землёй, в конце деревянный дроп
	local nShore = 0
	for si, seg in B.L.shore do
		for j, s in seg do
			local g0 = ground(s[1], s[3]) or s[2]
			local g1 = ground(s[4], s[6]) or s[5]
			deck(f, { s[1], g0, s[3], s[4], g1, s[6] }, string.format("Shore_%d_%02d", si, j), { (j == 1) and 0 or 7, 7 }, "NorthShore")
			nShore += 1
		end
	end
	-- мост главной через реку (высота по прямой между берегами)
	for j, s in B.L.bridge do
		local p = deck(f, s, string.format("Bridge_%02d", j), { 1, 1 }, "NorthShore")
		p.Size = Vector3.new(14, 1.5, p.Size.Z)
		p:SetAttribute("Note", "мост главной через реку")
		nShore += 1
	end
	-- старт-вышка (только блокаут): площадка над кромкой DropIn, разгонный скат вниз по склону
	local T = B.L.tower
	local tf = Instance.new("Folder"); tf.Name = "StartTower"; tf.Parent = f
	local gx, gz = T.x, T.z
	local g = ground(gx, gz) or T.y
	local top = math.max(T.lobby_y, g) + 24 -- площадка на 24 st выше лобби
	local function tpart(name, sz, cf, cls)
		local p = mk(cls or "Part", "Step", "M", sz, cf, tf, name)
		p:SetAttribute("Kind", "Tower")
		return p
	end
	-- опоры (4 столба) и площадка 24×24
	for i, o in { Vector3.new(-10, 0, -10), Vector3.new(10, 0, -10), Vector3.new(-10, 0, 10), Vector3.new(10, 0, 10) } do
		local gy = ground(gx + o.X, gz + o.Z) or g
		local h = top - gy
		tpart("Leg_" .. i, Vector3.new(2, h, 2), CFrame.new(gx + o.X, gy + h / 2, gz + o.Z))
	end
	tpart("Platform", Vector3.new(24, 2, 24), CFrame.new(gx, top - 1, gz))
	-- лестница-трап с лобби (сзади, −Z) на площадку
	local back = Vector3.new(gx, T.lobby_y, gz - 80)
	local fr = Vector3.new(gx, top, gz - 12)
	tpart("AccessDeck", Vector3.new(8, 1.5, (fr - back).Magnitude), CFrame.lookAt((back + fr) / 2, fr))
	-- разгонный скат вперёд (+Z) до земли, ~30°
	local runLen = 24 / math.tan(math.rad(30))
	local endZ = gz + 12 + runLen
	local ge = ground(gx, endZ) or (g - 10)
	local a = Vector3.new(gx, top, gz + 12)
	local bb = Vector3.new(gx, ge + 0.5, endZ)
	tpart("Inrun", Vector3.new(12, 1.5, (bb - a).Magnitude), CFrame.lookAt((a + bb) / 2, bb))
	f.Parent = map
	local s = {}
	for k, v in cnt do table.insert(s, k .. "=" .. v) end
	return "blockout: " .. table.concat(s, ", ") .. ", shore/bridge segs " .. nShore .. ", tower parts " .. #tf:GetChildren() .. ", top Y " .. math.floor(top)
end

_G.BikeV3 = B
return "BikeV3 ready, chunks " .. B.N .. " (Terrain не стирается)"
