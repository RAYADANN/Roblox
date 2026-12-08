-- builder-ramps 14.11: рампы v2 вместо блокаута карты V2 (повторяемо).
-- Вставить целиком в командную строку Studio (Edit), затем по шагам (каждый — отдельным вызовом):
--   _G.BikeRamps.snapshot()  — workspace.Map_V2.Blockout → ServerStorage._snapshots.Blockout_V2 (теги снимаются в атрибут _Tags,
--                              чтобы GetTagged не видел блокаут). Повторный запуск берёт блокаут из снапшота.
--   _G.BikeRamps.shore()     — СНАЧАЛА: 3 north-shore линии (NS_Straight по полилинии из V2_layout, шаг 15.6, тангаж по рельефу,
--                              высота +7, опоры 4/7/10 под каждым стыком, NS_Drop в конце) + step-down (Step_M_02) как настил с дропом.
--   _G.BikeRamps.place()     — Ramp S/M/L, Quarter, Rail, Step (копии Assets.Ramps, Anchored) в workspace.Map_V2.Ramps.
--                              Квотер, перекрывший настил/рампу, сдвигается вбок (±8…32). Под рампой — площадка Terrain (R.pad).
--   _G.BikeRamps.decor()     — workspace.Map_V2.Ramps.Decor: баннеры/тюки/покрышки/камни/флажки у RampL/RampM/Step и у старта.
--   _G.BikeRamps.report()    — лог: тангаж/крен, bur (рельеф над полотном), fl (зазор под дном), сдвиги.
--   _G.BikeRamps.rayAll() / fix(model) — проверка лучами и сглаживание Terrain у въезда (builder-ramps-fix, см. внизу)
--   _G.BikeRamps.restore()   — вернуть блокаут на карту и удалить Ramps (откат; правки Terrain от R.pad не откатываются).
-- Посадка: ход как у блокаута, кромка (Lip) в точке кромки блокаута, тангаж по рельефу вдоль хода, крен по косогору ≤10°;
-- въезд (Entry) на 0.15 ниже рельефа; висящий борт опускается до 0.85 (юбка модели уходит под землю), остальное — досыпка R.pad.
-- ⚠ CollisionFidelity у *_Col берётся из шаблона Assets.Ramps. После исправления шаблонов — перезапустить shore()+place()+decor().
-- ⚠ build_map_v2.luau (пересборка Terrain) стирает площадки R.pad — после неё снова place().
local CS = game:GetService("CollectionService")
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local Te = workspace.Terrain
local A = RS.Assets.Ramps
local L = require(SS._TerrainData.V2_layout)
local R = { log = {} }

local RP = RaycastParams.new()
RP.FilterType = Enum.RaycastFilterType.Include
RP.FilterDescendantsInstances = { Te }
RP.IgnoreWater = true
local function ground(x, z)
	local r = workspace:Raycast(Vector3.new(x, 4000, z), Vector3.new(0, -4200, 0), RP)
	return r and r.Position.Y or nil
end
R.ground = ground
local ROLL_MAX = 10 -- град.
local function flat(v) return Vector3.new(v.X, 0, v.Z).Unit end

-- точки шаблона (Attachments в <Id>_Mesh) + bbox в пространстве корня
local PT = {}
local function pts(id)
	if PT[id] then return PT[id] end
	local m = A[id]
	local piv = m:GetPivot()
	local t = {}
	for _, d in m:GetDescendants() do
		if d:IsA("Attachment") then t[d.Name] = piv:PointToObjectSpace(d.WorldPosition) end
	end
	local cf, size = m:GetBoundingBox()
	local c = piv:PointToObjectSpace(cf.Position)
	t._min, t._max = c - size / 2, c + size / 2
	PT[id] = t
	return t
end
R.pts = pts

local function folder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then f = Instance.new("Folder"); f.Name = name; f.Parent = parent end
	return f
end

local function spawnModel(id, cf, parent, name, attrs)
	local m = A[id]:Clone()
	m.Name = name or id
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored = true end
	end
	m:PivotTo(cf)
	if attrs then for k, v in attrs do m:SetAttribute(k, v) end end
	m.Parent = parent
	return m
end

-- посадка модели: anchorLocal (точка модели) → anchorXZ мира, ход = fwd (гориз.), тангаж по рельефу.
-- mode "entry": точка Entry на 0.15 ниже рельефа, затем опускание висящих бортов до 0.85.
-- mode "feet": самая высокая точка из samples касается рельефа (−0.1).
local function seat(id, anchorLocal, anchorXZ, fwd, mode, opt)
	opt = opt or {}
	local t = pts(id)
	local yaw = CFrame.lookAt(Vector3.zero, fwd)
	local zF, zB = t._max.Z, t._min.Z
	local function w(cfr, lp) return cfr * lp end
	-- тангаж: рельеф у переднего (по ходу, −Z) и заднего краёв
	local probe = yaw * Vector3.new(0, 0, zF)
	local probe2 = yaw * Vector3.new(0, 0, zB)
	local a0 = anchorXZ - yaw * Vector3.new(anchorLocal.X, 0, anchorLocal.Z)
	local gF = ground(a0.X + probe.X, a0.Z + probe.Z)
	local gB = ground(a0.X + probe2.X, a0.Z + probe2.Z)
	if not (gF and gB) then return nil, "no ground" end
	local pitch = math.atan2(gB - gF, zF - zB)
	pitch = math.clamp(pitch, math.rad(opt.minPitch or -32), math.rad(opt.maxPitch or 12))
	local rot = yaw * CFrame.Angles(pitch, 0, 0)
	-- крен по поперечному уклону (±ROLL_MAX): иначе на косогоре один борт висит, другой в земле
	if not opt.noRoll then
		local hwR = (t._max.X - t._min.X) / 2 * 0.8
		local zm = anchorLocal.Z
		local r0 = anchorXZ - (rot * anchorLocal) * Vector3.new(1, 0, 1)
		local pl = CFrame.new(r0) * rot * Vector3.new(-hwR, 0, zm)
		local pr = CFrame.new(r0) * rot * Vector3.new(hwR, 0, zm)
		local pe = t.Entry and t.Entry.Z or zF
		local ql = CFrame.new(r0) * rot * Vector3.new(-hwR, 0, pe)
		local qr = CFrame.new(r0) * rot * Vector3.new(hwR, 0, pe)
		local gl1, gr1, gl2, gr2 = ground(pl.X, pl.Z), ground(pr.X, pr.Z), ground(ql.X, ql.Z), ground(qr.X, qr.Z)
		if gl1 and gr1 and gl2 and gr2 then
			local roll = math.atan2(((gr1 - gl1) + (gr2 - gl2)) / 2, 2 * hwR)
			roll = math.clamp(roll, -math.rad(ROLL_MAX), math.rad(ROLL_MAX))
			rot = rot * CFrame.Angles(0, 0, roll)
		end
	end
	local root = anchorXZ - (rot * anchorLocal) * Vector3.new(1, 0, 1)
	local cf0 = CFrame.new(root.X, 0, root.Z) * rot
	-- сетка дна
	local hw = (t._max.X - t._min.X) / 2 * 0.9
	local samples = {}
	for _, x in { -hw, 0, hw } do
		for i = 0, 5 do
			table.insert(samples, Vector3.new(x, 0, zB + (zF - zB) * (0.04 + 0.92 * i / 5)))
		end
	end
	if opt.samples then samples = opt.samples end
	local y
	if mode == "entry" then
		local e = w(cf0, t.Entry or Vector3.new(0, 0, zF))
		local gE = ground(e.X, e.Z)
		y = gE - 0.15 - e.Y
	else
		local best = -math.huge
		for _, s in samples do
			local p = w(cf0, s)
			local g = ground(p.X, p.Z) or p.Y
			best = math.max(best, p.Y - g)
		end
		y = -best - (opt.sink or 0.1)
	end
	local cf = CFrame.new(0, y, 0) * cf0
	-- висение / утопание
	local maxGap, minGap = -math.huge, math.huge
	for _, s in samples do
		local p = cf * s
		local g = ground(p.X, p.Z)
		if g then
			maxGap = math.max(maxGap, p.Y - g)
			minGap = math.min(minGap, p.Y - g)
		end
	end
	if mode == "entry" and maxGap > 0.25 then
		local d = math.min(maxGap - 0.25, 0.85)
		cf = CFrame.new(0, -d, 0) * cf
		maxGap -= d; minGap -= d
	end
	local rl = math.deg(math.asin(math.clamp(cf.RightVector.Y, -1, 1)))
	return cf, { pitch = math.deg(pitch), roll = rl, maxGap = maxGap, minGap = minGap }
end
R.seat = seat

-- ---------------- снапшот блокаута ----------------
function R.snapshot()
	local snaps = folder(SS, "_snapshots")
	local snap = snaps:FindFirstChild("Blockout_V2")
	local bo = workspace.Map_V2:FindFirstChild("Blockout")
	if bo and not snap then
		for _, p in bo:GetChildren() do
			local tags = CS:GetTags(p)
			p:SetAttribute("_Tags", table.concat(tags, ","))
			for _, tg in tags do CS:RemoveTag(p, tg) end
		end
		bo.Name = "Blockout_V2"
		bo.Parent = snaps
		return "blockout → ServerStorage._snapshots.Blockout_V2 (" .. #bo:GetChildren() .. ")"
	elseif bo and snap then
		return "⚠ и на карте, и в снапшоте есть блокаут — разберись вручную"
	end
	return snap and ("снапшот уже есть (" .. #snap:GetChildren() .. ")") or "блокаута нет"
end

function R.restore()
	local snap = SS._snapshots:FindFirstChild("Blockout_V2")
	if not snap then return "нет снапшота" end
	for _, p in snap:GetChildren() do
		for tg in string.gmatch(p:GetAttribute("_Tags") or "", "[^,]+") do CS:AddTag(p, tg) end
	end
	snap.Name = "Blockout"; snap.Parent = workspace.Map_V2
	local r = workspace.Map_V2:FindFirstChild("Ramps"); if r then r:Destroy() end
	return "restored"
end

local function blockout() return SS._snapshots.Blockout_V2 end


-- ---------------- площадка под рампой (Terrain) ----------------
-- досыпка под наклонной плоскостью дна (материал рельефа) + вырезка рельефа над дном внутри пятна модели.
-- Точность Terrain ~1 воксель (4 studs): остаток проверяет R.check().
local ID = { Ramp_S = "RampS", Ramp_M = "RampM", Ramp_L = "RampL", Quarter = "Quarter", Step = "Step" }
local function idOf(m) return ID[m.Name:match("^(%a+_%a)_") or ""] or ID[m.Name:match("^(%a+)_")] end
R.idOf = idOf
function R.pad(m)
	local id = idOf(m); if not id then return end
	local t = pts(id); local cf = m:GetPivot()
	local cx, cz = (t._min.X + t._max.X) / 2, (t._min.Z + t._max.Z) / 2
	local w, len = t._max.X - t._min.X, t._max.Z - t._min.Z
	local c = cf * Vector3.new(cx, 0, cz)
	local hit = workspace:Raycast(c + Vector3.new(0, 80, 0), Vector3.new(0, -200, 0), RP)
	local mat = (hit and hit.Material ~= Enum.Material.Water) and hit.Material or Enum.Material.Ground
	Te:FillBlock(cf * CFrame.new(cx, -7.25, cz), Vector3.new(w + 3, 14, len + 1), mat)
	Te:FillBlock(cf * CFrame.new(cx, 15.15, cz), Vector3.new(w - 0.4, 30, len - 0.5), Enum.Material.Air)
	return mat.Name
end
-- bur: насколько рельеф выше полотна (*_Col) от въезда до кромки; fl: максимальный зазор под дном (висение)
function R.check(m)
	local id = idOf(m); local t = pts(id); local cf = m:GetPivot()
	local cols = {}
	for _, p in m:GetChildren() do if p.Name:find("_Col") then table.insert(cols, p) end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = cols
	local bur = -1e9
	local z1, z2 = t.Entry.Z - 1.5, t.Lip.Z + 0.5
	local hw = id == "Quarter" and 6 or (t._max.X - t._min.X) / 2 * 0.35
	for i = 0, 10 do
		local z = z1 + (z2 - z1) * i / 10
		for _, x in { -hw, 0, hw } do
			local p = cf * Vector3.new(x, 0, z); local gT = ground(p.X, p.Z)
			local r = workspace:Raycast(Vector3.new(p.X, p.Y + 60, p.Z), Vector3.new(0, -120, 0), rp)
			if r and gT then bur = math.max(bur, gT - r.Position.Y) end
		end
	end
	local hw2 = (t._max.X - t._min.X) / 2 * 0.9; local fl = -1e9
	for _, x in { -hw2, 0, hw2 } do
		for i = 0, 5 do
			local z = t._min.Z + (t._max.Z - t._min.Z) * (0.04 + 0.92 * i / 5)
			local p = cf * Vector3.new(x, 0, z); local g = ground(p.X, p.Z)
			if g then fl = math.max(fl, p.Y - g) end
		end
	end
	return bur, fl
end

-- ---------------- рампы ----------------
local KICK = { Ramp = { S = "RampS", M = "RampM", L = "RampL" }, Quarter = { M = "Quarter" } }
local function overlaps(m, ignore)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { workspace.Map_V2.Ramps }
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name:find("_Col") then
			for _, h in workspace:GetPartBoundsInBox(p.CFrame, p.Size, op) do
				if not h:IsDescendantOf(m) and h.Name:find("_Col") and not (ignore and h:IsDescendantOf(ignore)) then return h end
			end
		end
	end
	return nil
end

function R.place()
	local map = workspace.Map_V2
	local old = map:FindFirstChild("Ramps")
	if old then
		for _, c in old:GetChildren() do if c.Name ~= "Shore" and c.Name ~= "Decor" then c:Destroy() end end
	end
	local rf = folder(map, "Ramps")
	R.log.place = {}
	local list = blockout():GetChildren()
	table.sort(list, function(a, b) -- квотеры последними (их сдвигаем при перекрытии)
		local qa, qb = a.Name:find("^Quarter") ~= nil, b.Name:find("^Quarter") ~= nil
		if qa ~= qb then return qb end
		return a.Name < b.Name
	end)
	local t0 = os.clock()
	for _, p in list do
		if p.Name:find("^Shore") then continue end
		local tag = p:GetAttribute("_Tags")
		local size = p:GetAttribute("Size")
		local attrs = { Src = p.Name, Line = p:GetAttribute("Line"), Note = p:GetAttribute("Note") }
		local cf, info, id
		local up = p.CFrame.UpVector
		if KICK[tag] then
			id = KICK[tag][size] or KICK[tag].M
			local fwd = flat(-p.CFrame.LookVector)
			local base = p.Position - up * (p.Size.Y / 2 - 0.5)
			local lip = base + (-p.CFrame.LookVector) * p.Size.Z / 2
			cf, info = seat(id, pts(id).Lip, Vector3.new(lip.X, 0, lip.Z), fwd, "entry")
		elseif tag == "Rail" then
			id = "Rail"
			local fwd = flat(p.CFrame.LookVector)
			local base = p.Position - up * 3
			cf, info = seat(id, Vector3.zero, Vector3.new(base.X, 0, base.Z), fwd, "feet",
				{ samples = { Vector3.new(0, 0, 10.5), Vector3.new(0, 0, -10.5) }, sink = 0.2, noRoll = true })
		elseif tag == "Step" and (p:GetAttribute("Note") == "step-down") then
			continue -- step-down на north-shore линии: ставит R.shore() (настил + дроп)
		elseif tag == "Step" then
			id = "Step"
			local fwd = flat(p.CFrame.LookVector)
			local base = p.Position - up * 2
			local t = pts(id)
			cf, info = seat(id, (t.Lip + t.Landing) / 2 * Vector3.new(1, 0, 1), Vector3.new(base.X, 0, base.Z), fwd, "entry")
		end
		if cf then
			local m = spawnModel(id, cf, rf, p.Name:gsub("_M_", "_" .. size .. "_"), attrs)
			-- квотер на развилке: при перекрытии с соседним элементом — сдвиг вбок (±6…30)
			if tag == "Quarter" and overlaps(m) then
				local moved = false
				local right = cf.RightVector * Vector3.new(1, 0, 1)
				for _, dx in { 8, -8, 16, -16, 24, -24, 32, -32 } do
					local lipW = cf * pts(id).Lip + right.Unit * dx
					local c2, i2 = seat(id, pts(id).Lip, Vector3.new(lipW.X, 0, lipW.Z), flat(cf.LookVector), "entry")
					if c2 then
						m:PivotTo(c2)
						if not overlaps(m) then moved = true; info = i2; info.shift = dx; break end
					end
				end
				if not moved then info.overlap = true end
			end
			m:SetAttribute("Pitch", math.floor(info.pitch * 10 + 0.5) / 10)
			local bur, fl = 0, 0
			if tag ~= "Rail" then
				local b0, f0 = R.check(m)
				if b0 > 0.3 or f0 > 0.4 then R.pad(m); task.wait() end
				bur, fl = R.check(m)
			end
			table.insert(R.log.place, string.format("%s %s pitch%.0f roll%.0f bur%.2f fl%.2f%s%s", m.Name, id, info.pitch, info.roll, bur, fl,
				info.shift and (" shift" .. info.shift) or "", info.overlap and " OVERLAP" or ""))
		else
			table.insert(R.log.place, p.Name .. " FAIL " .. tostring(info))
		end
		if os.clock() - t0 > 0.05 then task.wait(); t0 = os.clock() end
	end
	return table.concat(R.log.place, "\n")
end

-- ---------------- north-shore ----------------
local STEP = 15.6 -- NS_Straight 16: перекрытие 0.4 закрывает щель на изломе
local LIFT, LIFT_LEN = 7, 42
local SUP = { { "NS_Support4", 4 }, { "NS_Support7", 7 }, { "NS_Support10", 10 } }

local function placeSupport(parent, pos, fwd, h, gy, name)
	-- h = высота верха настила над рельефом; опора с DeckTop ≥ h, излишек уходит в землю (≤3)
	if h < 1.6 then return "none" end
	local pick = SUP[3]
	for _, s in SUP do if s[2] >= h then pick = s; break end end
	local y = pos.Y - pick[2]
	local cf = CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), Vector3.new(pos.X, y, pos.Z) + fwd)
	spawnModel(pick[1], cf, parent, name)
	local under = y - gy -- >0 — висит
	if under > 0.3 and h > 10 then
		-- высокий настил: вторая опора снизу (стопка), верх нижней = низ верхней
		local h2 = under + 1
		local p2 = SUP[3]
		for _, s in SUP do if s[2] >= h2 then p2 = s; break end end
		local y2 = y + 1 - p2[2]
		spawnModel(p2[1], CFrame.lookAt(Vector3.new(pos.X, y2, pos.Z), Vector3.new(pos.X, y2, pos.Z) + fwd), parent, name .. "b")
		return (y2 - gy > 0.3) and "float" or "stack"
	end
	return "ok"
end

local function shoreLine(parent, poly, tag)
	-- poly: список {x,z}; высоты = рельеф + подъём (0 → 7 на первых 42)
	local cum = { 0 }
	for i = 2, #poly do cum[i] = cum[i - 1] + (poly[i] - poly[i - 1]).Magnitude end
	local total = cum[#cum]
	local function at(s)
		for i = 2, #poly do
			if s <= cum[i] or i == #poly then
				local a = math.clamp((s - cum[i - 1]) / math.max(cum[i] - cum[i - 1], 1e-3), 0, 1)
				return poly[i - 1]:Lerp(poly[i], a)
			end
		end
	end
	local Q = {}
	local n = math.floor(total / STEP)
	for k = 0, n do
		local s = k * STEP
		local p = at(s)
		local g = ground(p.X, p.Z)
		local lift = (k == 0) and 0.05 or LIFT * math.min(1, s / LIFT_LEN)
		Q[k] = Vector3.new(p.X, g + lift, p.Z)
	end
	-- сглаживание высот (кроме первой точки)
	local H = {}
	for k = 0, n do H[k] = Q[k].Y end
	for k = 2, n - 1 do H[k] = (Q[k - 1].Y + Q[k].Y * 2 + Q[k + 1].Y) / 4 end
	for k = 0, n do Q[k] = Vector3.new(Q[k].X, H[k], Q[k].Z) end
	local st = { decks = 0, sup = {}, low = 0, drop = nil }
	local lastCF
	for k = 0, n - 1 do
		local cf = CFrame.lookAt(Q[k], Q[k + 1])
		spawnModel("NS_Straight", cf, parent, string.format("%s_%03d", tag, k + 1))
		st.decks += 1
		lastCF = cf
		-- клиренс посередине
		local mid = cf * Vector3.new(0, -1, -8)
		local gm = ground(mid.X, mid.Z)
		if gm and mid.Y - gm < 0.3 and k > 1 then st.low += 1 end
		if k >= 1 then
			local g = ground(Q[k].X, Q[k].Z)
			local r = placeSupport(parent, Q[k], flat(cf.LookVector), Q[k].Y - g, g, string.format("%s_Sup%03d", tag, k))
			st.sup[r] = (st.sup[r] or 0) + 1
		end
		if k % 8 == 0 then task.wait() end
	end
	-- конец: опора под стыком и NS_Drop (тангаж — половина последнего, не круче −10°)
	local e = Q[n]
	local fwd = flat(lastCF.LookVector)
	local lp = math.asin(lastCF.LookVector.Y)
	local dp = math.max(lp * 0.5, math.rad(-10))
	local dcf = CFrame.new(e) * CFrame.lookAt(Vector3.zero, fwd) * CFrame.Angles(dp, 0, 0)
	spawnModel("NS_Drop", dcf, parent, tag .. "_Drop")
	local g = ground(e.X, e.Z)
	placeSupport(parent, e, fwd, e.Y - g, g, tag .. "_SupEnd")
	local de = dcf * Vector3.new(0, 0, -6.5)
	local g2 = ground(de.X, de.Z)
	placeSupport(parent, de, fwd, de.Y - g2, g2, tag .. "_SupDrop")
	local edge = dcf * (pts("NS_Drop").DropEdge or Vector3.new(0, 0, -8.3))
	st.drop = edge.Y - (ground(edge.X, edge.Z) or edge.Y)
	return st, Q, n
end

function R.shore()
	local rf = folder(workspace.Map_V2, "Ramps")
	local old = rf:FindFirstChild("Shore"); if old then old:Destroy() end
	local sf = Instance.new("Folder"); sf.Name = "Shore"; sf.Parent = rf
	local out = {}
	R.shoreStart = {}
	for si, seg in L.shore do
		local poly = { Vector3.new(seg[1][1], 0, seg[1][3]) }
		for _, s in seg do table.insert(poly, Vector3.new(s[4], 0, s[6])) end
		local lf = Instance.new("Folder"); lf.Name = "NS_" .. si; lf.Parent = sf
		local st = shoreLine(lf, poly, "NS" .. si)
		R.shoreStart[si] = { poly[1], poly[2] }
		local s = {}
		for k, v in st.sup do table.insert(s, k .. "=" .. v) end
		table.insert(out, string.format("NS%d: decks %d, supports {%s}, low-clearance %d, drop %.1f", si, st.decks, table.concat(s, " "), st.low, st.drop))
		task.wait()
	end
	-- step-down на north-shore (блокаут Step_M_02): настил от рельефа + дроп
	for _, p in blockout():GetChildren() do
		if p:GetAttribute("Note") == "step-down" then
			local fwd = flat(p.CFrame.LookVector)
			local base = p.Position - p.CFrame.UpVector * 2
			local a = base - fwd * 12
			local poly = { Vector3.new(a.X, 0, a.Z) }
			for i = 1, 2 do local b = a + fwd * (STEP * i); table.insert(poly, Vector3.new(b.X, 0, b.Z)) end
			local lf = Instance.new("Folder"); lf.Name = "StepDown_" .. p.Name; lf.Parent = sf
			lf:SetAttribute("Src", p.Name); lf:SetAttribute("Line", p:GetAttribute("Line"))
			local st = shoreLine(lf, poly, "SD")
			table.insert(out, string.format("StepDown(%s): decks %d, drop %.1f", p.Name, st.decks, st.drop))
		end
	end
	R.log.shore = out
	return table.concat(out, "\n")
end

-- ---------------- антураж ----------------
-- Только по бокам: у больших прыжков от въезда до кромки (впереди кромки — траектория полёта, там пусто),
-- у старта линий — по внешним флангам веера. Всё без коллизии/запросов.
local function prop(parent, id, pos, yawDir, scale, name)
	local g = ground(pos.X, pos.Z)
	if not g then return end
	local t = pts(id)
	local hw = (t._max.X - t._min.X) / 2
	local look = Vector3.new(yawDir.X, 0, yawDir.Z).Unit
	local right = look:Cross(Vector3.yAxis).Unit
	local g1 = ground(pos.X + right.X * hw, pos.Z + right.Z * hw) or g
	local g2 = ground(pos.X - right.X * hw, pos.Z - right.Z * hw) or g
	local y = math.min(g, g1, g2) - 0.15 -- на косогоре — по нижнему краю, без висения
	local p0 = Vector3.new(pos.X, y, pos.Z)
	local m = spawnModel(id, CFrame.lookAt(p0, p0 + look), parent, name)
	if scale and scale ~= 1 then m:ScaleTo(scale) end
	return m
end
R.prop = prop

local function local2world(cf, x, z)
	local p = cf * Vector3.new(x, 0, z)
	return Vector3.new(p.X, 0, p.Z)
end

function R.decor()
	local rf = workspace.Map_V2.Ramps
	local old = rf:FindFirstChild("Decor"); if old then old:Destroy() end
	local df = Instance.new("Folder"); df.Name = "Decor"; df.Parent = rf
	local rng = Random.new(1411)
	local n = 0
	local function jitter() return 0.9 + rng:NextNumber() * 0.2 end
	for _, m in rf:GetChildren() do
		if not m:IsA("Model") then continue end
		local kind = (m.Name:find("^Ramp_L") and "L") or (m.Name:find("^Step") and "Step") or (m.Name:find("^Ramp_M") and "M") or nil
		if not kind then continue end
		local cf = m:GetPivot()
		local tid = (kind == "L" and "RampL") or (kind == "Step" and "Step") or "RampM"
		local t = pts(tid)
		local hw = (t._max.X - t._min.X) / 2
		local zLip, zEnt = t.Lip.Z, t.Entry.Z
		local side = (rng:NextNumber() < 0.5) and 1 or -1
		local fwd = flat(cf.LookVector)
		local right = flat(cf.RightVector)
		local f = Instance.new("Folder"); f.Name = m.Name; f.Parent = df
		-- сторона A: баннер вдоль трассы + тюки у его подножия (кластер 2)
		local zb = zLip + (zEnt - zLip) * 0.45
		prop(f, "Banner", local2world(cf, side * (hw + 5.5), zb), -right * side, 1, "Banner")
		prop(f, "HayBales", local2world(cf, side * (hw + 3.2), zb + 1.5), -right * side, jitter(), "HayBales")
		n += 2
		-- сторона B: покрышки + камни, у L/Step — ещё флажки вдоль въезда (параллельно ходу)
		prop(f, "TireStack", local2world(cf, -side * (hw + 3.5), zLip + 3), fwd:Lerp(right, rng:NextNumber() - 0.5).Unit, jitter(), "TireStack")
		prop(f, "Rocks", local2world(cf, -side * (hw + 5.5), zLip + 6.5), right:Lerp(fwd, rng:NextNumber()).Unit, jitter() * (kind == "L" and 1.3 or 1), "Rocks")
		n += 2
		if kind ~= "M" then
			prop(f, "Bunting", local2world(cf, -side * (hw + 7.5), (zEnt + zLip) / 2 + 4), right * side, 1, "Bunting")
			n += 1
		end
		task.wait()
	end
	-- старт линий: веер узкий (5 линий из точки 0,−3020), антураж по внешним флангам
	local sf = Instance.new("Folder"); sf.Name = "LineStart"; sf.Parent = df
	for _, sgn in { -1, 1 } do
		local tag = sgn < 0 and "L" or "R"
		local x0 = sgn * 46
		prop(sf, "Banner", Vector3.new(x0, 0, -3008), Vector3.new(-sgn * 0.35, 0, -1), 1.4, "StartBanner" .. tag)
		prop(sf, "HayBales", Vector3.new(x0 - sgn * 4, 0, -3002), Vector3.new(0, 0, -1), 1, "StartHay" .. tag)
		prop(sf, "Rocks", Vector3.new(x0 + sgn * 8, 0, -3004), Vector3.new(sgn, 0, 0.3), 1.4, "StartRocks" .. tag)
		prop(sf, "TireStack", Vector3.new(x0 + sgn * 2, 0, -2990), Vector3.new(sgn, 0, 1), 1, "StartTires" .. tag)
		prop(sf, "Bunting", Vector3.new(x0 + sgn * 1, 0, -2970), Vector3.new(sgn, 0, 0), 1, "StartBunting" .. tag .. "1")
		prop(sf, "Bunting", Vector3.new(x0 + sgn * 4, 0, -2955), Vector3.new(sgn, 0, 0.12), 1, "StartBunting" .. tag .. "2")
		n += 6
	end
	-- старт north-shore настилов: баннер + камни сбоку от первого настила
	if R.shoreStart then
		for si, ab in R.shoreStart do
			local fwd = (ab[2] - ab[1]).Unit
			local right = fwd:Cross(Vector3.yAxis).Unit
			local s = (si % 2 == 0) and 1 or -1
			prop(df, "Banner", ab[1] + right * s * 10 + fwd * 4, -right * s, 1, "NSStartBanner" .. si)
			prop(df, "Rocks", ab[1] - right * s * 8 + fwd * 2, fwd, 1.2, "NSStartRocks" .. si)
			n += 2
		end
	end
	for _, d in df:GetDescendants() do
		if d:IsA("BasePart") then d.CanCollide = false; d.CanQuery = false; d.CanTouch = false end
	end
	return "decor props: " .. n
end

-- ---------------- builder-ramps-fix 14.11: проверка лучами + сглаживание Terrain у въезда ----------------
-- R.rayAll()  — по оси каждого кикера/квотера/Step от Entry к Lip (Step — до Landing) луч сверху каждые 1 stud:
--               step (скачок коллизии против визуала), drop, dev (|коллизия − визуал|, визуал через EditableMesh:RaycastLocal), bur (Terrain над полотном).
-- R.fix(m)    — подбор вырезки Terrain под полотном (depth) и перед въездом (approach), критерий: bur≤0.3, ступенька≤0.3, рельеф перед въездом −0.3…+0.5.
--               Снимок вокселей до правки: R.vsnap[name]; откат R.unvox(name) (только в той же сессии Studio).
local AS = game:GetService("AssetService")
R.EM, R.vsnap = {}, {}
local function emOf(id)
	if not R.EM[id] then R.EM[id] = AS:CreateEditableMeshAsync(Content.fromUri(A[id][id .. "_Mesh"].MeshContent.Uri)) end
	return R.EM[id]
end
local function visY(mp, id, wx, wz, top)
	local sc = mp.Size / mp.MeshSize
	local o = mp.CFrame:PointToObjectSpace(Vector3.new(wx, top, wz)) / sc
	local d = mp.CFrame:VectorToObjectSpace(Vector3.new(0, -200, 0)) / sc
	local face, pt = emOf(id):RaycastLocal(o, d)
	return face and (mp.CFrame * (pt * sc)).Y or nil
end
local function colRP(m)
	local cols = {}
	for _, p in m:GetChildren() do if p.Name:find("_Col") then table.insert(cols, p) end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = cols
	return rp
end
function R.rayAll()
	local out, t0 = {}, os.clock()
	for _, m in workspace.Map_V2.Ramps:GetChildren() do
		if not m:IsA("Model") or m.Name:find("^Rail") then continue end
		local id = idOf(m); local t = pts(id); local cf = m:GetPivot(); local rp = colRP(m)
		local mp = m:FindFirstChild(id .. "_Mesh")
		local z2 = (id == "Step") and t.Landing.Z or t.Lip.Z
		local step, drop, dev, bur, holes, pc, pv = 0, 0, 0, 0, 0, nil, nil
		for z = t.Entry.Z, z2, -1 do
			local p = cf * Vector3.new(0, 0, z)
			local r = workspace:Raycast(Vector3.new(p.X, p.Y + 40, p.Z), Vector3.new(0, -80, 0), rp)
			if not r then holes += 1; pc = nil; continue end
			local function ly(y) return y and cf:PointToObjectSpace(Vector3.new(p.X, y, p.Z)).Y end
			local c, v, g = ly(r.Position.Y), ly(visY(mp, id, p.X, p.Z, p.Y + 40)), ly(ground(p.X, p.Z))
			if v then dev = math.max(dev, math.abs(c - v)) end
			if pc then step = math.max(step, math.abs((c - pc) - ((v and pv) and (v - pv) or (c - pc)))); drop = math.max(drop, pc - c) end
			if g then bur = math.max(bur, g - c) end
			pc, pv = c, v
		end
		table.insert(out, string.format("%s step%.2f drop%.2f dev%.2f bur%.2f holes%d", m.Name, step, drop, dev, bur, holes))
		if os.clock() - t0 > 0.1 then task.wait(); t0 = os.clock() end
	end
	table.sort(out)
	return table.concat(out, "\n")
end
function R.prof(m)
	local id = idOf(m); local t = pts(id); local cf = m:GetPivot(); local rp = colRP(m)
	local res = {}
	for z = t.Entry.Z + 6, t.Lip.Z, -1 do
		local p = cf * Vector3.new(0, 0, z)
		local r = workspace:Raycast(Vector3.new(p.X, p.Y + 40, p.Z), Vector3.new(0, -80, 0), rp)
		local function ly(y) return y and cf:PointToObjectSpace(Vector3.new(p.X, y, p.Z)).Y end
		table.insert(res, { z = z, c = ly(r and r.Position.Y), g = ly(ground(p.X, p.Z)) })
	end
	return res
end
function R.score(m)
	local t = pts(idOf(m)); local rows = R.prof(m)
	local bur, a1, a2, step, ride = 0, 99, -99, 0, {}
	for k, r in rows do
		ride[k] = math.max(r.c or -99, r.g or -99)
		if r.z <= t.Entry.Z and r.c then bur = math.max(bur, (r.g or -99) - r.c) end
		if r.z > t.Entry.Z and r.z <= t.Entry.Z + 4 and r.g then a1 = math.min(a1, r.g); a2 = math.max(a2, r.g) end
	end
	for k = 3, #rows do
		local own, a, b, c = 0, rows[k].c, rows[k - 1].c, rows[k - 2].c
		if a and b and c and rows[k - 2].z <= t.Entry.Z then own = math.abs((a - b) - (b - c)) end
		step = math.max(step, math.abs((ride[k] - ride[k - 1]) - (ride[k - 1] - ride[k - 2])) - own)
	end
	return bur, a1, a2, step
end
local function cost(b, a1, a2, s) return math.max(b - 0.3, 0) * 2 + math.max(s - 0.3, 0) + math.max(-0.3 - a1, 0) + math.max(a2 - 0.5, 0) end
function R.carve(m, depth, zEnd)
	local t = pts(idOf(m)); local cf = m:GetPivot()
	local hw = (t._max.X - t._min.X) / 2 - 0.3
	local z1 = t.Entry.Z - 0.3
	if not R.vsnap[m.Name] then
		local c = cf * Vector3.new(0, 0, (z1 + zEnd) / 2)
		local rg = Region3.new(c - Vector3.new(40, 30, 40), c + Vector3.new(40, 30, 40)):ExpandToGrid(4)
		local mat, occ = Te:ReadVoxels(rg, 4)
		R.vsnap[m.Name] = { rg = rg, mat = mat, occ = occ }
	end
	Te:FillBlock(cf * CFrame.new(0, -depth + 15, (z1 + zEnd) / 2), Vector3.new(hw * 2, 30, z1 - zEnd), Enum.Material.Air)
end
function R.carveApp(m, depth, ahead)
	local t = pts(idOf(m)); local cf = m:GetPivot()
	local hw = (t._max.X - t._min.X) / 2 - 0.3
	local z1, z2 = t.Entry.Z + ahead, t.Entry.Z - 0.3
	Te:FillBlock(cf * CFrame.new(0, -depth + 15, (z1 + z2) / 2), Vector3.new(hw * 2, 30, z1 - z2), Enum.Material.Air)
end
function R.unvox(name) local s = R.vsnap[name]; if s then Te:WriteVoxels(s.rg, 4, s.mat, s.occ) end end
local CFG = {}
for _, d in { 0.5, 1, 1.5, 2, 3 } do for _, ap in { { 0, 0 }, { 0.3, 2 }, { 0.6, 3 }, { 1, 4 } } do table.insert(CFG, { d, ap[1], ap[2] }) end end
function R.fix(m)
	local zEnd = pts(idOf(m)).Lip.Z + 2
	R.unvox(m.Name); task.wait()
	local b0, a10, a20, s0 = R.score(m)
	local bc, best = cost(b0, a10, a20, s0), nil
	if bc == 0 then return m.Name .. " ok" end
	for _, c in CFG do
		R.unvox(m.Name); R.carve(m, c[1], zEnd); if c[3] > 0 then R.carveApp(m, c[2], c[3]) end
		task.wait()
		local cc = cost(R.score(m))
		if cc < bc then bc, best = cc, c end
		if cc == 0 then break end
	end
	R.unvox(m.Name)
	if best then R.carve(m, best[1], zEnd); if best[3] > 0 then R.carveApp(m, best[2], best[3]) end; task.wait() end
	local b, a1, a2, s = R.score(m)
	return string.format("%s %s bur%.2f->%.2f app[%.2f,%.2f] step%.2f->%.2f", m.Name, best and table.concat(best, "/") or "nofix", b0, b, a1, a2, s0, s)
end
-- ⚠ R.fix у соседних элементов (<80 studs): R.unvox одного откатывает и область соседа — чинить по одному, соседа проверять R.score после.

function R.report()
	return table.concat(R.log.place or {}, "\n") .. "\n" .. table.concat(R.log.shore or {}, "\n")
end

_G.BikeRamps = R
return "BikeRamps ready"
