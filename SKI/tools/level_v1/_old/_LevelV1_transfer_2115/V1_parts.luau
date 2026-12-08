--!nocheck
-- level-V1-build (SKI): Parts карты V1 (копия Snowboard level_v5/V5_parts.luau). Данные — ServerStorage._LevelV1.V1_layout.
-- Всё кладётся в workspace.Mountain_V1 (Model, атрибут Zone = meta.ZONE); служебные Parts несут атрибут Zone сами.
local CS = game:GetService("CollectionService")
local P = {}
local COL = { Wood = Color3.fromRGB(120, 82, 55), WoodL = Color3.fromRGB(196, 146, 96), Orange = Color3.fromRGB(255, 140, 26),
	Pink = Color3.fromRGB(255, 79, 123), Steel = Color3.fromRGB(150, 158, 180), Cyan = Color3.fromRGB(92, 242, 255),
	BoxTop = Color3.fromRGB(47, 140, 255), White = Color3.new(1, 1, 1), Red = Color3.fromRGB(230, 50, 50),
	Snow = Color3.fromRGB(236, 243, 252), Pickup = Color3.fromRGB(120, 230, 255) }
P.COL = COL
local PREFIX = "V1"
local LAYC = nil
local function LAY()
	if not LAYC then LAYC = require(game.ServerStorage._LevelV1:WaitForChild(PREFIX .. "_layout"):Clone()) end
	return LAYC
end
function P.setup(prefix) PREFIX = prefix; LAYC = nil; return LAY() end
local function V3(t) return Vector3.new(t[1], t[2], t[3]) end
local function part(cls, size, cf, color, parent, name, tags)
	local p = Instance.new(cls)
	p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color; p.Name = name or cls
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	for _, t in tags or {} do CS:AddTag(p, t) end
	p.Parent = parent
	return p
end
local function deco(p) p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; return p end
local function neon(p, c) p.Material = Enum.Material.Neon; p.Color = c; p.CastShadow = false; return p end
local function marker(size, cf, parent, name, tags)
	local p = part("Part", size, cf, COL.Orange, parent, name, tags)
	p.Transparency = 1; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false
	return p
end
P.part, P.deco, P.marker = part, deco, marker
local function folder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then f = Instance.new("Folder"); f.Name = name; f.Parent = parent end
	return f
end
function P.zone()
	local zn = LAY().meta.ZONE
	local name = "Mountain_" .. PREFIX
	local M = workspace:FindFirstChild(name)
	if not M then M = Instance.new("Model"); M.Name = name; M:SetAttribute("Zone", zn); M.Parent = workspace end
	return M, M, zn
end
local RP = RaycastParams.new()
RP.FilterType = Enum.RaycastFilterType.Include
RP.FilterDescendantsInstances = { workspace.Terrain }
function P.ground(x, z, yTop)
	local r = workspace:Raycast(Vector3.new(x, (yTop or 7000), z), Vector3.new(0, -(yTop or 7000) - 100, 0), RP)
	if r then return r.Position, r.Normal, r.Material end
	return nil
end
local function ground(x, z, yHint) return P.ground(x, z, yHint and yHint + 60 or nil) end
-- рамка склона: t вниз по склону, r вправо, n нормаль
local function frame(dir, sl)
	local d = Vector3.new(dir[1], 0, dir[2]).Unit
	local a = math.rad(sl)
	local t = (d * math.cos(a) - Vector3.yAxis * math.sin(a)).Unit
	local r = d:Cross(Vector3.yAxis).Unit
	local n = r:Cross(t).Unit
	return d, t, r, n
end
local function zebra(parent, pos, d, w, len)
	local i = 0
	for s = 6, len, 6 do
		local q = pos - d * s
		local g, nrm = ground(q.X, q.Z, q.Y)
		if g then
			local r = d:Cross(Vector3.yAxis).Unit
			local f = r:Cross(nrm).Unit -- вдоль склона
			local st = part("Part", Vector3.new(w, 0.2, 2.6), CFrame.fromMatrix(g + nrm * 0.12, r, nrm, -f), (i % 2 == 0) and COL.Red or COL.Orange, parent, "Zebra")
			deco(st); st.CastShadow = false; st.Material = Enum.Material.SmoothPlastic
		end
		i += 1
	end
end
local function pole(parent, pos, col)
	deco(part("Part", Vector3.new(0.6, 10, 0.6), CFrame.new(pos + Vector3.new(0, 4, 0)), col or COL.Orange, parent, "Pole"))
	neon(deco(part("Part", Vector3.new(0.9, 1.4, 0.9), CFrame.new(pos + Vector3.new(0, 9.4, 0)), COL.White, parent, "PoleTip")), col or COL.Orange)
end
function P.kicker(k, parent)
	local m = Instance.new("Model"); m.Name = (k.giant and ("Jump_" .. k.id)) or ("Kicker_" .. k.size)
	m:SetAttribute("Size", k.size); m:SetAttribute("FlightTime", k.t); m:SetAttribute("LandingDeg", k.land)
	if k.name then m:SetAttribute("Title", k.name) end
	local pos = V3(k.pos)
	local d, t, r, n = frame(k.dir, k.sl)
	local rho = math.rad(k.rho)
	local hn = k.h * math.cos(math.rad(k.sl))
	local Lk = hn / (math.log(1 / math.cos(rho)) / rho)
	local function rh(u) u = math.clamp(u, 0, Lk); return Lk / rho * math.log(1 / math.cos(rho * u / Lk)) end
	local function P_(u) return pos - t * (Lk - u) + n * rh(u) end
	local step = (k.size == "S") and 2.5 or 3
	local u = 0
	for _ = 1, 200 do
		if u >= Lk - 1e-3 then break end
		local u2 = math.min(u + step, Lk)
		local A, B = P_(u), P_(u2)
		local e = (B - A).Unit
		local up = r:Cross(e).Unit
		local th = rh(u2) + 6
		local p = part("Part", Vector3.new(k.w, th, (B - A).Magnitude + 0.25), CFrame.fromMatrix((A + B) / 2 - up * (th / 2), r, up), COL.Snow, m, "Face", { "Ramp" })
		p.Material = Enum.Material.Snow; p:SetAttribute("Size", k.size)
		u = u2
	end
	-- кромка: доска + неон + опоры
	local L = P_(Lk)
	local e = (P_(Lk) - P_(Lk - 1)).Unit
	local up = r:Cross(e).Unit
	deco(part("Part", Vector3.new(k.w + 0.8, 0.8, 1.6), CFrame.fromMatrix(L - up * 0.35 - e * 0.7, r, up), COL.WoodL, m, "Lip"))
	neon(deco(part("Part", Vector3.new(k.w, 0.25, 0.6), CFrame.fromMatrix(L - up * 1.0 + e * 0.15, r, up), COL.Cyan, m, "LipNeon")), COL.Cyan)
	local hb = rh(Lk) + 8
	deco(part("Part", Vector3.new(k.w, hb, 0.8), CFrame.fromMatrix(L - Vector3.yAxis * (hb / 2 - 0.2) + d * 0.45, r, Vector3.yAxis), COL.Wood, m, "BackBoards"))
	for side = -1, 1, 2 do
		pole(m, L + r * side * (k.w / 2 + 2) - Vector3.yAxis * 1.5, k.giant and COL.Red or COL.Orange)
		pole(m, P_(2) + r * side * (k.w / 2 + 2) - Vector3.yAxis * 1, COL.Orange)
	end
	if k.size ~= "S" then zebra(m, pos - t * Lk, d, k.w, k.giant and 48 or 36) end
	if k.giant then
		local rr = 0
		for side = -1, 1, 2 do
			neon(deco(part("Part", Vector3.new(0.5, 0.5, Lk), CFrame.fromMatrix((pos + P_(Lk)) / 2 + r * side * (k.w / 2 + 0.3), r, n), COL.Red, m, "SideNeon")), COL.Red)
			rr += 1
		end
	end
	m.Parent = parent
	return m
end
function P.wood(k, parent)
	local m = Instance.new("Model"); m.Name = "WoodDrop_" .. k.id
	m:SetAttribute("Size", "WOOD"); m:SetAttribute("FlightTime", k.t); m:SetAttribute("Title", k.name)
	local pos = V3(k.pos)
	local d, t, r, n = frame(k.dir, k.sl)
	local h, w = k.h, k.w
	local deck = 26
	local hDeck = deck * math.tan(math.rad(k.rho))
	local h1 = h - hDeck
	local ent = h1 / math.tan(math.rad(15))
	local L0 = pos - t * (deck + ent) -- начало въезда (на склоне)
	local A = pos - t * deck + n * h1  -- начало дека
	local B = pos + n * h                -- губа
	local function slab(P0, P1, name)
		local e = (P1 - P0).Unit
		local up = r:Cross(e).Unit
		local th = 2
		local p = part("Part", Vector3.new(w, th, (P1 - P0).Magnitude + 0.2), CFrame.fromMatrix((P0 + P1) / 2 - up * (th / 2), r, up), COL.WoodL, m, name, { "Ramp" })
		p.Material = Enum.Material.WoodPlanks; p:SetAttribute("Size", "WOOD")
		return p, up
	end
	slab(L0, A, "Entry")
	local _, up = slab(A, B, "Deck")
	-- опоры под деком и въездом (декор, без коллизий)
	for q = 0.15, 1, 0.2 do
		local top = L0:Lerp(B, q) - up * 2
		local g = P.ground(top.X, top.Z, top.Y + 30)
		local gy = g and g.Y or top.Y - h
		for side = -1, 1, 2 do
			local x = top + r * side * (w / 2 - 1.5)
			local hh = math.max(1, x.Y - gy + 2)
			deco(part("Part", Vector3.new(1.6, hh, 1.6), CFrame.new(Vector3.new(x.X, x.Y - hh / 2, x.Z)), COL.Wood, m, "Post")).Material = Enum.Material.Wood
		end
	end
	neon(deco(part("Part", Vector3.new(w, 0.3, 0.6), CFrame.fromMatrix(B - up * 0.2, r, up), COL.Orange, m, "LipNeon")), COL.Orange)
	m.Parent = parent
	return m
end
function P.pickup(par, pos)
	local m = Instance.new("Model"); m.Name = "Pickup"
	local cf = CFrame.new(pos)
	for k = 0, 2 do
		local b = part("Part", Vector3.new(4, 0.8, 0.8), cf * CFrame.Angles(0, 0, math.rad(60 * k)), COL.Pickup, m, "Flake", { "Pickup" })
		b.CanCollide = false; b.Material = Enum.Material.Neon
	end
	local c = part("Part", Vector3.new(1.4, 1.4, 1.4), cf, COL.White, m, "Core", { "Pickup" }); c.CanCollide = false
	m.Parent = par
end
function P.rail(rl, parent)
	local m = Instance.new("Model"); m.Name = rl.kind
	local A, B = V3(rl.a), V3(rl.b)
	local isRail = rl.kind == "Rail"
	local wid, th = isRail and 1.2 or 4, isRail and 1 or 2
	local len = (B - A).Magnitude
	local cf = CFrame.lookAt((A + B) / 2, B)
	local bar = part("Part", Vector3.new(wid, th, len), cf * CFrame.new(0, -th / 2, 0), isRail and COL.Pink or COL.BoxTop, m, rl.kind, { rl.kind })
	bar.Material = Enum.Material.SmoothPlastic
	m:SetAttribute("Length", len)
	if isRail then
		neon(deco(part("Part", Vector3.new(1.3, 0.2, len), cf * CFrame.new(0, -th - 0.1, 0), COL.Pink, m, "RailGlow")), COL.Pink)
	else
		for side = -1, 1, 2 do neon(deco(part("Part", Vector3.new(0.3, 0.4, len - 1), cf * CFrame.new(side * (wid / 2 + 0.1), -0.2, 0), COL.White, m, "Stripe")), COL.White) end
	end
	local nLeg = math.max(2, math.floor(len / 16) + 1)
	for i = 0, nLeg - 1 do
		local q = A:Lerp(B, (i + 0.5) / nLeg) - Vector3.yAxis * th
		local g = ground(q.X, q.Z, q.Y)
		local gy = g and g.Y or (q.Y - 6)
		local hh = math.max(1, q.Y - gy + 3)
		deco(part("Part", Vector3.new(rl.gap and 2.5 or 0.7, hh, rl.gap and 2.5 or 0.7), CFrame.new(Vector3.new(q.X, q.Y - hh / 2, q.Z)), COL.Steel, m, "Leg"))
	end
	if rl.entry then
		-- снежная горка-въезд до верха
		local dir = (B - A) * Vector3.new(1, 0, 1)
		dir = dir.Unit
		local ein = isRail and 18 or 14
		local s0 = A - dir * ein
		local g0 = ground(s0.X, s0.Z, A.Y) or (A - Vector3.yAxis * rl.h)
		local top = A - Vector3.yAxis * th
		local ln = (Vector3.new(top.X, 0, top.Z) - Vector3.new(g0.X, 0, g0.Z)).Magnitude
		local hgt = top.Y - g0.Y
		if hgt > 0.5 then
			local w = part("WedgePart", Vector3.new(isRail and 6 or 8, hgt + 2, ln), CFrame.lookAt(Vector3.new((top.X + g0.X) / 2, (top.Y + g0.Y) / 2 - 1, (top.Z + g0.Z) / 2), Vector3.new(g0.X, (top.Y + g0.Y) / 2 - 1, g0.Z)), COL.Snow, m, "Entry", { "Snow" })
			w.Material = Enum.Material.Snow; w.CastShadow = false
		end
	end
	m.Parent = parent
	return m
end
-- props из ReplicatedStorage.Assets.Props
local PROPS = game.ReplicatedStorage:FindFirstChild("Assets") and game.ReplicatedStorage.Assets:FindFirstChild("Props")
function P.prop(id, cf, scale, parent, tags, collide)
	local src = PROPS and PROPS:FindFirstChild(id)
	if not src then return nil end
	local m = src:Clone()
	if scale and math.abs(scale - 1) > 1e-3 then m:ScaleTo(scale) end
	m:PivotTo(cf)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			if collide == false then d.CanCollide = false; d.CanQuery = false; d.CanTouch = false end
			for _, t in tags or {} do CS:AddTag(d, t) end
		end
	end
	m.Parent = parent
	return m
end
P.LAY = LAY
return P
