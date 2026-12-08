--!nocheck
-- tools/build_world_dress.luau — builder-world v1 (09.11). Ставит ModuleScript ServerStorage._BuilderTools.Dress.
-- Оформление трассы (арки, сугробы-борта, флажки, сетки, стрелки ускорителей, кромки трамплинов, оверлеи препятствий),
-- лобби по приёмам SKI, подъёмник-декор, свет. Служебные теги/триггеры/поверхность не меняются:
-- визуал элементов level-designer прячется (Transparency=1), их Parts с тегами и коллизиями остаются как есть.
local f = game.ServerStorage:FindFirstChild("_BuilderTools") or Instance.new("Folder"); f.Name = "_BuilderTools"; f.Parent = game.ServerStorage
local old = f:FindFirstChild("Dress"); if old then old:Destroy() end
local ms = Instance.new("ModuleScript"); ms.Name = "Dress"; ms.Source = [===[--!nocheck
local W = require(game.ServerStorage._BuilderTools.World)
local L, C = W.L, W.C
local part, deco, folder = W.part, W.deco, W.folder
local D = {}
local Z = workspace.Mountain.Zone1
local function hide(m)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then p.Transparency = 1 end
		if p:IsA("SurfaceGui") or p:IsA("BillboardGui") then p.Enabled = false end
	end
end
local function dressFolder() return folder(Z, "Dressing", "Model") end
local function neon(p, col) p.Material = Enum.Material.Neon; p.Color = col; p.CastShadow = false; return p end

-- ===== трасса =====
function D.arches()
	local F = dressFolder()
	for _, n in { "StartArch", "FinishArch" } do local o = Z.Decor:FindFirstChild(n); if o then o:Destroy() end end
	local function at(s, finish, text)
		local w = L.lw(s) + L.rw(s) + 2 * L.BW + 6
		local cf = L.upright(s, (L.rw(s) - L.lw(s)) / 2)
		local _, r, u = L.frame(s, 0)
		-- опускаем на поверхность (upright стоит в точке центра)
		local a = W.arch(F, cf, 2.4, finish, text, w)
		return a
	end
	at(L.START_S - 6, false, "BUNNY SLOPE")
	at(L.FINISH_S, true, "FINISH")
	return "arches"
end
-- сугробы-борта: Drift_A/B на гребне бортов, вразбивку
function D.drifts()
	local F = folder(dressFolder(), "Drifts")
	local rng = Random.new(404)
	local params = W.rp({ Z.Walls, Z.Shoulders })
	local s = 10; local n = 0
	for _ = 1, 400 do
		if s > 4470 then break end
		for side = -1, 1, 2 do
			if rng:NextNumber() < 0.55 then
				local edge = (side < 0) and L.lw(s) or L.rw(s)
				local x = side * (edge + L.BW + rng:NextNumber(1.5, 6))
				local p = L.at(s, x)
				local h = W.down(p, params)
				if h then
					local _, r, _, d = L.frame(s, 0)
					local dh = Vector3.new(d.X, 0, d.Z).Unit
					local cf = CFrame.lookAt(h.Position, h.Position + dh:Cross(Vector3.yAxis) * side) * CFrame.Angles(0, math.pi / 2 + rng:NextNumber(-0.25, 0.25), 0)
					local id = rng:NextNumber() < 0.5 and "Drift_A" or "Drift_B"
					W.drift(F, cf, id, rng:NextNumber(1.1, 1.6))
					n += 1
				end
			end
		end
		s += rng:NextNumber(28, 48)
		if n % 40 == 0 then task.wait() end
	end
	return "drifts " .. n
end
-- оверлей элемента: прячем stud-визуал, ставим заглушку кита тех же габаритов
local function bbox(m)
	local cf, sz = m:GetBoundingBox()
	return cf, sz
end
function D.elements()
	local F = folder(dressFolder(), "ElementSkins")
	local E = Z.Elements
	local rng = Random.new(808)
	local cnt = {}
	local function mark(m, id) m:SetAttribute("SkinOf", "Elements") cnt[id] = (cnt[id] or 0) + 1 end
	-- препятствия
	for _, m in E.Obstacles:GetChildren() do
		local cf, sz = bbox(m)
		local base = CFrame.new(cf.Position - Vector3.new(0, sz.Y / 2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		local sk
		if m.Name == "Tree" then
			sk = W.pine(F, base, "M", true, sz.Y / 14.3, false, C.Pine)
		elseif m.Name == "Rock" then
			sk = W.peak(F, cf.X, cf.Z, cf.Y + sz.Y / 2, sz.X * 0.75, sz.Y * 0.8, sz.Z * 0.75, rng:NextNumber(0, 6), C.Rock)
			local cap = part("Part", Vector3.new(sz.X * 0.55, 0.9, sz.Z * 0.55), CFrame.new(cf.X, cf.Y + sz.Y / 2 - 0.6, cf.Z), C.Snow, F, "RockCap")
			local mm = Instance.new("Model"); mm.Name = "Rock_A"; mm:SetAttribute("PropId", "Rock_A"); mm:SetAttribute("PropScale", sz.Y / 2.7)
			sk.Parent = mm; cap.Parent = mm; mm.PrimaryPart = sk; mm.Parent = F
			sk = mm
		elseif m.Name == "Snowman" then
			sk = W.snowman(F, CFrame.new(cf.Position - Vector3.new(0, sz.Y / 2, 0)) * (cf - cf.Position), sz.Y / 7)
		elseif m.Name == "Fence" then
			local n = math.max(1, math.floor(math.max(sz.X, sz.Z) / 8.4 + 0.5))
			local dirv = (sz.X >= sz.Z) and cf.RightVector or cf.LookVector
			for i = 0, n - 1 do
				local p = cf.Position - Vector3.new(0, sz.Y / 2, 0) + dirv * ((i - (n - 1) / 2) * 8.4 + 2)
				W.fence(F, CFrame.lookAt(p, p + dirv) * CFrame.Angles(0, math.pi / 2, 0), 1.2)
			end
			sk = nil; cnt.Fence = (cnt.Fence or 0) + n
		end
		if sk then W.decoAll(sk); mark(sk, sk.Name) end
		hide(m)
	end
	-- Soft: флажки слалома красный/синий по очереди, сугробы — Drift_B
	local i = 0
	for _, m in E.Soft:GetChildren() do
		local cf, sz = bbox(m)
		if m.Name == "Flag" then
			i += 1
			local base = CFrame.new(cf.Position - Vector3.new(0, sz.Y / 2, 0)) * (cf - cf.Position)
			mark(W.flag(F, base, i % 2 == 1, sz.Y / 6.6), "Flag")
		else
			local base = CFrame.new(cf.Position - Vector3.new(0, sz.Y / 2, 0)) * (cf - cf.Position)
			local k = Vector3.new(math.max(sz.X, sz.Z) / 21, sz.Y / 4.6, math.min(sz.X, sz.Z) / 7.2)
			if sz.Z > sz.X then base = base * CFrame.Angles(0, math.pi / 2, 0) end
			mark(W.drift(F, base, "Drift_B", k), "Drift_B")
		end
		hide(m)
	end
	return cnt
end
-- ускорители: большие неоновые шевроны поверх BoostPad (сам BoostPad с тегом остаётся, тонируется)
function D.boosters()
	local F = folder(dressFolder(), "BoostArrows")
	local n = 0
	for _, m in Z.Elements.Boosters:GetChildren() do
		local pad = m:FindFirstChild("BoostPad")
		for _, c in m:GetChildren() do if c.Name == "Chevron" then c.Transparency = 1 end end
		if pad then
			pad.Color = Color3.fromRGB(255, 196, 120)
			local cf = pad.CFrame * CFrame.new(0, pad.Size.Y / 2 + 0.06, 0)
			local W2, Lg = pad.Size.X, pad.Size.Z
			local g = Instance.new("Model"); g.Name = "BoostArrows"
			-- кайма
			for side = -1, 1, 2 do neon(deco(part("Part", Vector3.new(0.6, 0.12, Lg), cf * CFrame.new(side * (W2 / 2 - 0.3), 0, 0), C.Orange, g, "Edge")), C.Orange) end
			-- 3 шеврона «вниз по склону» (LookVector паза = вниз? определяем по уклону)
			local down = (pad.CFrame.LookVector.Y < 0) and -1 or 1 -- local -Z = LookVector
			for k = -1, 1 do
				local zc = k * Lg / 3.3
				for side = -1, 1, 2 do
					local arm = part("Part", Vector3.new(W2 * 0.42, 0.14, 1.6), cf * CFrame.new(side * W2 * 0.18, 0.01, zc) * CFrame.Angles(0, side * down * math.rad(35), 0), C.Orange, g, "Arrow")
					neon(deco(arm), Color3.fromRGB(255, 170, 40))
				end
			end
			g.Parent = F; n += 1
		end
	end
	return "boosters " .. n
end
-- трамплины: деревянная кромка + оранжевые вешки + неон-полоса
function D.ramps()
	local F = folder(dressFolder(), "RampDress")
	local n = 0
	for _, m in Z.Elements.Ramps:GetChildren() do
		local k = m:FindFirstChild("Kicker")
		if k then
			local g = Instance.new("Model"); g.Name = "RampDress_" .. m.Name
			g:SetAttribute("PropId", "Ramp_Kicker"); g:SetAttribute("Note", "кромка/вешки поверх Kicker; меш Ramp_Kicker можно поставить вместо Kicker только с проверкой геометрии")
			-- Wedge: высокая сторона = -Z локально (Front), верх кромки в (0, +Y/2, -Z/2)
			local top = k.CFrame * CFrame.new(0, k.Size.Y / 2, -k.Size.Z / 2)
			deco(part("Part", Vector3.new(k.Size.X + 0.4, 0.7, 1.4), top * CFrame.new(0, -0.3, 0.6), C.WoodL, g, "Lip"))
			neon(deco(part("Part", Vector3.new(k.Size.X, 0.15, 0.6), top * CFrame.new(0, -0.6, 2.6), C.Cyan, g, "Ramp_Kicker_Neon")), C.Cyan)
			for side = -1, 1, 2 do
				for j = 0, 1 do
					local p = k.CFrame * CFrame.new(side * (k.Size.X / 2 + 1.2), -k.Size.Y / 2, -k.Size.Z / 2 + j * k.Size.Z * 0.6)
					deco(part("Part", Vector3.new(0.4, 6, 0.4), CFrame.new(p.Position + Vector3.new(0, 3, 0)), C.Orange, g, "Pole"))
					deco(part("Part", Vector3.new(0.5, 1, 0.5), CFrame.new(p.Position + Vector3.new(0, 5.6, 0)), C.Snow, g, "PoleTip"))
				end
			end
			-- щёки трамплина в цвет дерева, лицо снег
			for _, c in m:GetChildren() do if c.Name == "Cheek" then c.Color = C.Wood end end
			k.Color = C.Snow
			local lip = m:FindFirstChild("Lip"); if lip then lip.Transparency = 1 end
			g.Parent = F; n += 1
		end
	end
	return "ramps " .. n
end
-- сетки-ограждения на опасных краях (внешняя сторона резких поворотов, за трамплинами)
function D.netting()
	local F = folder(dressFolder(), "Netting")
	local params = W.rp({ Z.Walls, Z.Shoulders })
	local spans = { { 3330, 3560, 1 }, { 3560, 3760, -1 }, { 3900, 4060, -1 }, { 4180, 4330, 1 }, { 4180, 4330, -1 }, { 2560, 2880, 1 } }
	local n = 0
	for _, sp in spans do
		local s = sp[1]
		for _ = 1, 60 do
			if s > sp[2] then break end
			local side = sp[3]
			local edge = (side < 0) and L.lw(s) or L.rw(s)
			local x = side * (edge + L.BW + 2)
			local h = W.down(L.at(s, x), params)
			local h2 = W.down(L.at(s + 13, side * (((side < 0) and L.lw(s + 13) or L.rw(s + 13)) + L.BW + 2)), params)
			if h and h2 then
				local mid = (h.Position + h2.Position) / 2
				local dirv = Vector3.new(h2.Position.X - h.Position.X, 0, h2.Position.Z - h.Position.Z).Unit
				W.netting(F, CFrame.lookAt(mid, mid + dirv) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(0, -0.3, 0), 1)
				n += 1
			end
			s += 13
		end
	end
	return "netting " .. n
end

-- ===== лобби =====
local SP = Vector3.new(0, 1, -55)
local function face(pos) return CFrame.lookAt(pos, Vector3.new(SP.X, pos.Y, SP.Z)) end
function D.lobby()
	local Lb = workspace.Lobby
	local F = folder(Lb, "Dressing", "Model")
	pcall(function() Lb.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
	local function clean(m, keep)
		for _, c in m:GetChildren() do if not keep[c.Name] then c:Destroy() end end
	end
	-- сервисы-хижины
	local huts = { { "BoardShop", "BOARDS", 1.5 }, { "RobuxShop", "SHOP", 1.35 }, { "DailyReward", "DAILY", 1.25 } }
	for _, hdef in huts do
		local m = Lb[hdef[1]]
		clean(m, { Base = true, Edge = true })
		local b = m.Base
		local pos = b.Position + Vector3.new(0, b.Size.Y / 2, 0)
		local back = (pos - SP); back = Vector3.new(back.X, 0, back.Z).Unit
		local hut = W.hut(m, face(pos + back * 3), hdef[3], hdef[2])
		W.billboard(m, pos + back * 3 + Vector3.new(0, 11 * hdef[3] + 6, 0), hdef[2], 16, 5)
	end
	-- витрина-акцент у BOARDS (единственный тёплый акцент): рамка розового неона и стойка с доской
	do
		local b = Lb.BoardShop.Base
		local pos = b.Position + Vector3.new(0, b.Size.Y / 2, 0)
		local back = Vector3.new(pos.X - SP.X, 0, pos.Z - SP.Z).Unit
		local side = back:Cross(Vector3.yAxis)
		local p = pos - back * 8 + side * 13
		local cf = face(p)
		local g = Instance.new("Model"); g.Name = "BoardShowcase"
		part("Part", Vector3.new(7, 1, 4), cf * CFrame.new(0, 0.5, 0), C.Stone, g, "Plinth")
		for sx = -1, 1, 2 do neon(part("Part", Vector3.new(0.6, 10, 0.6), cf * CFrame.new(sx * 3.2, 5.5, 0), C.Pink, g, "Frame"), C.Pink) end
		neon(part("Part", Vector3.new(7, 0.6, 0.6), cf * CFrame.new(0, 10.8, 0), C.Pink, g, "Frame"), C.Pink)
		local brd = part("Part", Vector3.new(1.6, 7.5, 0.35), cf * CFrame.new(0, 5.2, 0) * CFrame.Angles(0, 0, math.rad(-8)), C.Pink, g, "Board")
		brd.Material = Enum.Material.SmoothPlastic; brd.Color = Color3.fromRGB(255, 120, 150)
		local li = Instance.new("PointLight"); li.Color = C.Pink; li.Range = 14; li.Brightness = 1.2; li.Parent = brd
		g.Parent = F
	end
	-- старт участка 1: пад на месте LobbyStart (Trigger не трогаем)
	do
		local m = Lb.Lift1
		clean(m, { Trigger = true, Base = true, Edge = true })
		local t = m.Trigger
		local p = Vector3.new(t.Position.X, m.Base.Position.Y + m.Base.Size.Y / 2, t.Position.Z)
		W.startPad(m, face(p), 1.25)
		W.billboard(m, p + Vector3.new(0, 15, 0), "BUNNY SLOPE", 22, 5, C.Cyan)
		W.billboard(m, p + Vector3.new(0, 11.5, 0), "step on the pad to ride", 18, 2.2)
		m.Base.Color = C.Snow; m.Edge.Color = C.Shade
	end
	-- ворота 2/3: закрыты (арка + шлагбаум + замок)
	for zi, nm in { [2] = "Lift2", [3] = "Lift3" } do
		local m = Lb[nm]
		clean(m, { Trigger = true, Base = true, Edge = true })
		local t = m.Trigger
		local p = Vector3.new(t.Position.X, m.Base.Position.Y + m.Base.Size.Y / 2, t.Position.Z)
		local cf = CFrame.new(p) * (t.CFrame - t.Position)
		local a = W.arch(m, cf, 1.05, false, zi == 2 and "PINE RIDGE" or "ICE CANYON", 17)
		local bar = part("Part", Vector3.new(17, 0.8, 0.6), cf * CFrame.new(0, 3.2, -1), C.Red, a, "Barrier")
		for x = -6, 6, 4 do part("Part", Vector3.new(1.6, 0.85, 0.65), cf * CFrame.new(x, 3.2, -1), C.Snow, a, "Stripe") end
		local lock = part("Part", Vector3.new(3.4, 3.8, 0.5), cf * CFrame.new(0, 5.6, -1.3), C.Stone, a, "LockSign")
		local g = Instance.new("SurfaceGui"); g.Name = "Lock"; g.Face = Enum.NormalId.Front; g.LightInfluence = 0; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = 40; g.Parent = lock
		local tl = Instance.new("TextLabel"); tl.Name = "Text"; tl.Size = UDim2.fromScale(1, 1); tl.BackgroundTransparency = 1; tl.TextScaled = true; tl.Font = Enum.Font.FredokaOne
		tl.Text = "LOCKED"; tl.TextColor3 = C.Wood; tl.Parent = g
		local pr = Instance.new("TextLabel"); pr.Name = "Price"; pr.Size = UDim2.fromScale(1, 0.3); pr.Position = UDim2.fromScale(0, 0.7); pr.BackgroundTransparency = 1
		pr.TextScaled = true; pr.Font = Enum.Font.FredokaOne; pr.Text = ""; pr.TextColor3 = C.Wood; pr.Parent = g
		tl.Size = UDim2.fromScale(1, 0.6)
		m.Base.Color = C.Snow; m.Edge.Color = C.Shade
		m:SetAttribute("PriceLabel", "LockSign.Lock.Price")
	end
	-- табло рекордов + 3 пьедестала
	do
		local m = Lb.LeaderBoard
		clean(m, { Base = true, Edge = true })
		local b = m.Base
		local pos = b.Position + Vector3.new(0, b.Size.Y / 2, 0)
		local back = Vector3.new(pos.X - SP.X, 0, pos.Z - SP.Z).Unit
		local side = back:Cross(Vector3.yAxis)
		W.leaderBoard(m, face(pos + back * 6), 1.3)
		W.billboard(m, pos + back * 6 + Vector3.new(0, 25, 0), "TOP RIDERS", 18, 4.5)
		local P = folder(m, "Podiums", "Model")
		for rank, d in { { 1, 0, 4 }, { 2, -7, 2.8 }, { 3, 7, 1.8 } } do
			local pp = pos - back * 6 + side * d[2]
			local cf = face(pp)
			local blk = part("Part", Vector3.new(6, d[3], 6), cf * CFrame.new(0, d[3] / 2, 0), C.Stone, P, "Podium" .. d[1])
			part("Part", Vector3.new(6.2, 0.4, 6.2), cf * CFrame.new(0, d[3] + 0.2, 0), C.Snow, P, "PodiumTop" .. d[1])
			local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.LightInfluence = 0; g.Parent = blk
			local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.BackgroundTransparency = 1; tl.TextScaled = true; tl.Font = Enum.Font.FredokaOne
			tl.Text = tostring(d[1]); tl.TextColor3 = Color3.new(1, 1, 1); tl.Parent = g
			local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = Color3.fromRGB(70, 66, 96); s.Parent = tl
			local at = Instance.new("Attachment"); at.Name = "ChampionPoint"; at.Position = Vector3.new(0, d[3] / 2 + 0.4, 0); at.Parent = blk
		end
	end
	return "lobby"
end
function D.lobbyDecor()
	local Lb = workspace.Lobby
	local F = folder(Lb, "Dressing", "Model")
	local rng = Random.new(99)
	-- ёлки лобби: заменить stud-ёлки на заглушки Pine_*_Snow
	local n = 0
	for _, m in Lb:GetChildren() do
		if m.Name == "Tree" and m:IsA("Model") then
			local cf, sz = m:GetBoundingBox()
			local base = CFrame.new(cf.X, 1, cf.Z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			local size = sz.Y > 20 and "L" or (sz.Y > 13 and "M" or "S")
			local ref = ({ S = 8.3, M = 14.3, L = 22.3 })[size]
			W.pine(F, base, size, true, sz.Y / ref * 1.15, false, rng:NextNumber() < 0.5 and C.Pine or C.Pine2)
			m:Destroy(); n += 1
		end
	end
	-- забор по краю площадки (Rim верх y=4): запад, восток, юг
	local Ff = folder(F, "Fence", "Model")
	local nf = 0
	local runs = { { Vector3.new(-120, 4, -110), Vector3.new(-120, 4, 118) }, { Vector3.new(120, 4, -110), Vector3.new(120, 4, 118) }, { Vector3.new(-120, 4, -112), Vector3.new(120, 4, -112) } }
	for _, r in runs do
		local d = r[2] - r[1]; local len = d.Magnitude; local u = d.Unit
		local cnt = math.floor(len / 8)
		for i = 0, cnt - 1 do
			local p = r[1] + u * (i * 8 + 4)
			W.fence(Ff, CFrame.lookAt(p, p + u) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(2, 0, 0), 1)
			nf += 1
		end
	end
	-- антураж: снеговики, флажки, сугробы — кластерами
	local spots = {
		{ "snowman", Vector3.new(-24, 1, -82), 1.3 }, { "drift", Vector3.new(-34, 1, -88), "Drift_B", 1.2 }, { "drift", Vector3.new(-16, 1, -92), "Drift_A", 1 },
		{ "snowman", Vector3.new(34, 1, 20), 1.1 }, { "drift", Vector3.new(44, 1, 26), "Drift_A", 1.3 },
		{ "snowman", Vector3.new(-100, 1, 98), 1.5 }, { "drift", Vector3.new(-106, 1, 84), "Drift_B", 1.5 },
		{ "drift", Vector3.new(104, 1, -84), "Drift_B", 1.6 }, { "drift", Vector3.new(96, 1, -70), "Drift_A", 1.1 },
		{ "drift", Vector3.new(-104, 1, -40), "Drift_A", 1.4 }, { "drift", Vector3.new(106, 1, 108), "Drift_B", 1.4 },
	}
	for _, sdef in spots do
		local cf = CFrame.new(sdef[2]) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		if sdef[1] == "snowman" then W.snowman(F, face(sdef[2]), sdef[3]) else W.drift(F, cf, sdef[3], sdef[4]) end
	end
	-- флажки вдоль выката к площадке (въезд с трассы), красный/синий
	for i = 0, 5 do
		local z = 20 + i * 18
		W.flag(F, CFrame.new(-34, 1, z), i % 2 == 0, 1.2)
		W.flag(F, CFrame.new(34, 1, z) * CFrame.Angles(0, math.pi, 0), i % 2 == 1, 1.2)
	end
	return "lobby trees " .. n .. " fence " .. nf
end
-- подъёмник-декор вдоль склона (справа от трассы): нижняя станция у лобби → вверх по флангу
function D.lift()
	local M = W.massif()
	local F = folder(workspace.Mountain, "Lift", "Model")
	pcall(function() F.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
	local params = W.rp({ M.Flanks, workspace.Mountain.Valley, M.Summit })
	local A = Vector3.new(175, 0, 40)
	local B = Vector3.new(330, 0, 3300)
	local dir = Vector3.new(B.X - A.X, 0, B.Z - A.Z).Unit
	local towers = {}
	local N = 22
	for i = 0, N do
		local p = A:Lerp(B, i / N)
		local h = W.down(p, params)
		if h then
			local cf = CFrame.lookAt(h.Position, h.Position + dir) * CFrame.Angles(0, math.pi / 2, 0)
			local k = 1.6
			local t = W.liftTower(F, cf - Vector3.new(0, 1, 0), k)
			table.insert(towers, { cf = cf - Vector3.new(0, 1, 0), k = k })
		end
		if i % 6 == 0 then task.wait() end
	end
	-- тросы + кресла
	local Cb = folder(F, "Cables", "Model")
	local nc = 0
	for i = 1, #towers - 1 do
		for _, sx in { -5.6, 5.6 } do
			local a = (towers[i].cf * CFrame.new(sx * towers[i].k, 28.25 * towers[i].k, 0)).Position
			local b = (towers[i + 1].cf * CFrame.new(sx * towers[i + 1].k, 28.25 * towers[i + 1].k, 0)).Position
			local len = (b - a).Magnitude
			deco(part("Part", Vector3.new(0.35, 0.35, len), CFrame.lookAt((a + b) / 2, b), C.Dark, Cb, "Cable"))
			local nseg = math.floor(len / 55)
			for j = 1, nseg do
				local q = a:Lerp(b, (j - 0.5) / nseg)
				W.liftChair(Cb, CFrame.lookAt(q, q + Vector3.new(b.X - a.X, 0, b.Z - a.Z)) * CFrame.Angles(0, sx > 0 and math.pi or 0, 0), 1.5)
				nc += 1
			end
		end
	end
	-- нижняя станция (хижина-заглушка + колесо)
	local base = W.down(A - dir * 30, params)
	if base then
		local st = W.hut(F, CFrame.lookAt(base.Position, base.Position - dir), 2.2, "LIFT")
		W.billboard(F, base.Position + Vector3.new(0, 30, 0), "LIFT", 14, 4)
	end
	return "towers " .. #towers .. " chairs " .. nc
end

-- ===== свет =====
function D.lighting()
	local Lt = game.Lighting
	Lt.ClockTime = 14.8; Lt.GeographicLatitude = 38
	Lt.Brightness = 2.6
	Lt.Ambient = Color3.fromRGB(138, 156, 190)
	Lt.OutdoorAmbient = Color3.fromRGB(160, 186, 228)
	Lt.ColorShift_Top = Color3.fromRGB(255, 236, 214)
	Lt.ColorShift_Bottom = Color3.fromRGB(150, 180, 230)
	Lt.EnvironmentDiffuseScale = 0.55; Lt.EnvironmentSpecularScale = 0.3
	Lt.ShadowSoftness = 0.3
	Lt.ExposureCompensation = 0.1
	pcall(function() Lt.GlobalShadows = true end)
	local a = Lt:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lt)
	a.Density = 0.32; a.Offset = 0.32; a.Color = Color3.fromRGB(206, 226, 246); a.Decay = Color3.fromRGB(150, 186, 228); a.Glare = 0.25; a.Haze = 1.6
	local b = Lt:FindFirstChildOfClass("BloomEffect"); if b then b.Intensity = 0.35; b.Size = 24; b.Threshold = 1.4 end
	local cc = Lt:FindFirstChild("SnowCC"); if cc then cc.Saturation = 0.12; cc.Contrast = 0.06; cc.Brightness = 0.01; cc.TintColor = Color3.fromRGB(250, 252, 255) end
	local dof = Lt:FindFirstChildOfClass("DepthOfFieldEffect"); if dof then dof.Enabled = false end
	local sr = Lt:FindFirstChildOfClass("SunRaysEffect"); if sr then sr.Intensity = 0.04; sr.Spread = 0.6 end
	workspace.Baseplate.Color = C.Snow
	return "lighting"
end
return D
]===]; ms.Parent = f
return "Dress installed"
