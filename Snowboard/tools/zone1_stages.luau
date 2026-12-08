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
