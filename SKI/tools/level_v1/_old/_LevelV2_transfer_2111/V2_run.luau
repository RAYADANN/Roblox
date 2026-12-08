--!nocheck
-- level-V2-build (SKI): стройка Parts карты V2 «Big Air Cliffs» (основа — Snowboard level_v5/V5_run.luau).
-- Запуск (Edit), по частям: require(game.ServerStorage._LevelV2.V2_run:Clone())("markers" | "kit" | "lobby" | "testslope" | "light").
-- Terrain — до этого: require(_LevelV2.V2_build:Clone()).new("V2").run(i0, i1, 20) частями. Terrain:Clear() НЕ вызывать.
return function(PART)
	local CS = game:GetService("CollectionService")
	local TD = game.ServerStorage:WaitForChild("_LevelV2")
	local P = require(TD.V2_parts:Clone())
	local Lay = P.setup("V2")
	local M, Z, ZN = P.zone()
	local function V3(t) return Vector3.new(t[1], t[2], t[3]) end
	local function fold(par, n) local f = par:FindFirstChild(n); if f then f:Destroy() end; f = Instance.new("Folder"); f.Name = n; f.Parent = par; return f end
	local function sign(parent, cf, size, text, color)
		local b = P.part("Part", size, cf, Color3.fromRGB(28, 32, 48), parent, "Sign")
		b.Material = Enum.Material.SmoothPlastic; b.CanCollide = false; b.CanQuery = false
		local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Back; g.PixelsPerStud = 12; g.LightInfluence = 0; g.Parent = b
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne
		t.TextScaled = true; t.Text = text; t.TextColor3 = color or Color3.new(1, 1, 1); t.Parent = g
		return b
	end
	if PART == "markers" then
		local nf = fold(Z, "TrackNodes")
		for i, p in Lay.nodes do
			local nx = Lay.nodes[math.min(i + 1, #Lay.nodes)]
			local a, b = V3(p), V3(nx)
			local cf = (i < #Lay.nodes) and CFrame.lookAt(a, Vector3.new(b.X, a.Y, b.Z)) or CFrame.new(a)
			local n = P.marker(Vector3.new(4, 4, 4), cf, nf, "Node" .. i, { "TrackNode" })
			n:SetAttribute("Zone", ZN); n:SetAttribute("Index", i)
		end
		local df = fold(Z, "DropIns")
		local centers = {}
		for j, d in Lay.dropins do
			local p = V3(d.pos)
			local dir = Vector3.new(d.dir[1], 0, d.dir[2])
			local g = P.ground(p.X, p.Z)
			local cf = CFrame.lookAt(g + Vector3.yAxis * 8, g + Vector3.yAxis * 8 + dir)
			local m = P.marker(Vector3.new(70, 16, 24), cf, df, "DropIn" .. j, { "DropIn" })
			m.CanTouch = true
			m:SetAttribute("Zone", ZN); m:SetAttribute("Line", d.line); m:SetAttribute("Difficulty", d.diff)
			local col = (d.diff == "red") and P.COL.Red or (d.diff == "blue") and P.COL.BoxTop or Color3.fromRGB(60, 200, 90)
			for side = -1, 1, 2 do -- флажки-столбы по краям старта (блокаут)
				local q = g + cf.RightVector * side * 36
				local pole = P.deco(P.part("Part", Vector3.new(1, 14, 1), CFrame.new(q + Vector3.yAxis * 7), col, df, "Flag"))
				pole.Material = Enum.Material.Neon; pole.CastShadow = false
			end
			if d.line == "Center" then table.insert(centers, g) end
		end
		local g = (#centers == 2) and (centers[1] + centers[2]) / 2 or centers[1]
		local gg = P.ground(g.X, g.Z) or g
		local sg = P.marker(Vector3.new(12, 6, 4), CFrame.lookAt(gg + Vector3.yAxis * 3.5, gg + Vector3.yAxis * 3.5 + Vector3.new(0, 0, -1)), Z, "StartGate", { "StartGate" })
		sg:SetAttribute("Zone", ZN)
		local f = Lay.finish
		local fp = V3(f.pos)
		local fg = P.ground(fp.X, fp.Z) or fp
		local fdir = Vector3.new(f.dir[1], 0, f.dir[2])
		local old = Z:FindFirstChild("Finish"); if old then old:Destroy() end
		local fin = P.marker(Vector3.new(f.width, 60, 10), CFrame.lookAt(fg + Vector3.yAxis * 28, fg + Vector3.yAxis * 28 + fdir), Z, "Finish", { "Finish" })
		fin.CanTouch = true; fin:SetAttribute("Zone", ZN)
		local fa = fold(Z, "FinishArea") -- блокаут-ворота финиша: 2 столба + перекладина (видно издалека)
		for side = -1, 1, 2 do
			local q = P.ground(fg.X + side * 60, fg.Z) or fg
			P.part("Part", Vector3.new(4, 40, 4), CFrame.new(q + Vector3.yAxis * 18), P.COL.Red, fa, "Post")
		end
		local bar = P.part("Part", Vector3.new(124, 6, 3), CFrame.new(fg + Vector3.yAxis * 38), P.COL.Red, fa, "Banner")
		P.deco(bar); bar.Material = Enum.Material.Neon
		-- таблички столов (что за прыжок) — на кромке, сбоку от полосы
		local tf = fold(Z, "TableSigns")
		for _, t in Lay.tables do
			local q = V3(t.lip)
			for side = -1, 1, 2 do
				local s = P.ground(q.X + side * (t.hw + 20), q.Z) or q
				local pole = P.deco(P.part("Part", Vector3.new(1.5, 18, 1.5), CFrame.new(s + Vector3.yAxis * 9), P.COL.Orange, tf, "TablePole_" .. t.id))
				pole.Material = Enum.Material.Neon; pole.CastShadow = false
			end
		end
		return string.format("nodes %d dropins %d startgate %s finish %s", #Lay.nodes, #Lay.dropins, tostring(gg), tostring(fg))
	elseif PART == "kit" then
		local E = fold(Z, "Elements")
		local R, RL, W = fold(E, "Ramps"), fold(E, "Rails"), fold(E, "WoodDrops")
		-- Terrain из WriteVoxels лежит ≈ +1.9 st выше карты генератора → Parts ставим от реальной земли (луч), а не от z генератора
		local function snap(t, add) local g = P.ground(t[1], t[3]); if g then t[2] = g.Y + (add or 0) end end
		for _, k in Lay.kickers do snap(k.pos) end
		for _, w in Lay.woods do snap(w.pos) end
		for _, r in Lay.rails do snap(r.a, r.h); snap(r.b, r.h) end
		for i, k in Lay.kickers do P.kicker(k, R); if i % 4 == 0 then task.wait() end end
		for _, r in Lay.rails do P.rail(r, RL) end
		for _, w in Lay.woods do P.wood(w, W) end
		for _, d in E:GetDescendants() do if d:IsA("BasePart") then d:SetAttribute("Zone", ZN) end end
		return string.format("kickers %d rails %d woods %d", #Lay.kickers, #Lay.rails, #Lay.woods)
	elseif PART == "lobby" then
		-- блокаут-лобби V2: плоская площадка 240×180 на плато, бортик 4 st с трёх сторон (перед открыт к склону), SpawnLocation, LobbyReturn
		local Lb = fold(Z, "Lobby")
		local lp = V3(Lay.lobby.pos)
		local g = P.ground(lp.X, lp.Z) or lp
		local top = g.Y + 1
		local cf = CFrame.lookAt(Vector3.new(g.X, top - 2, g.Z), Vector3.new(g.X, top - 2, g.Z - 1)) -- LookVector = вниз по склону (−Z)
		local W_, D_ = 240, 180
		local slab = P.part("Part", Vector3.new(W_, 4, D_), cf, Color3.fromRGB(70, 76, 96), Lb, "Floor")
		slab.Material = Enum.Material.Concrete
		local wc = Color3.fromRGB(150, 110, 80)
		P.part("Part", Vector3.new(W_, 4, 2), cf * CFrame.new(0, 4, D_ / 2 - 1), wc, Lb, "WallBack").Material = Enum.Material.Wood
		for side = -1, 1, 2 do
			P.part("Part", Vector3.new(2, 4, D_), cf * CFrame.new(side * (W_ / 2 - 1), 4, 0), wc, Lb, "WallSide").Material = Enum.Material.Wood
		end
		local sp = Instance.new("SpawnLocation")
		sp.Name = "SpawnLocation"; sp.Anchored = true; sp.Size = Vector3.new(12, 1, 12); sp.Neutral = true; sp.Enabled = false -- level-V2-build: основной спавн остаётся на V1
		sp.CFrame = cf * CFrame.new(0, 2.5, 50); sp.Color = Color3.fromRGB(255, 176, 92); sp.Material = Enum.Material.SmoothPlastic
		sp.Duration = 0
		sp.Parent = Lb
		local lr = P.marker(Vector3.new(6, 1, 6), cf * CFrame.new(0, 2.5, 20), Lb, "LobbyReturn", { "LobbyReturn" })
		lr:SetAttribute("Zone", ZN)
		sign(Lb, cf * CFrame.new(0, 26, D_ / 2 + 1), Vector3.new(90, 16, 1), "V2 · BIG AIR CLIFFS", Color3.fromRGB(255, 176, 92))
		for side = -1, 1, 2 do
			P.part("Part", Vector3.new(2, 34, 2), cf * CFrame.new(side * 44, 17, D_ / 2 + 1), wc, Lb, "SignPost").Material = Enum.Material.Wood
		end
		return string.format("lobby floor top %.1f at %s", top + 0, tostring(g))
	elseif PART == "testslope" then
		-- TestSlope остаётся, но выходит из игры: Zone → 0 у служебных Parts, тег LobbyReturn снят (атрибут _OldTag), его SpawnLocation выключен
		local ts = workspace:FindFirstChild("TestSlope")
		if not ts then return "no TestSlope" end
		local n = 0
		for _, d in ts:GetDescendants() do
			if d:GetAttribute("Zone") ~= nil then d:SetAttribute("_OldZone", d:GetAttribute("Zone")); d:SetAttribute("Zone", 0); n += 1 end
			if CS:HasTag(d, "LobbyReturn") then CS:RemoveTag(d, "LobbyReturn"); d:SetAttribute("_OldTag", "LobbyReturn") end
			if d:IsA("SpawnLocation") then d.Enabled = false end
		end
		return "TestSlope parked: zone attrs " .. n
	elseif PART == "light" then
		-- временный золотой час (финальный свет — builder)
		local L = game:GetService("Lighting")
		L.ClockTime = 17.3; L.GeographicLatitude = 30
		L.Ambient = Color3.fromRGB(70, 60, 80); L.OutdoorAmbient = Color3.fromRGB(150, 120, 120)
		L.ColorShift_Top = Color3.fromRGB(255, 200, 150)
		local A = L:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", L)
		A.Density = 0.32; A.Offset = 0.2; A.Color = Color3.fromRGB(255, 196, 150); A.Decay = Color3.fromRGB(190, 120, 110); A.Glare = 0.4; A.Haze = 1.6
		return "light ok"
	end
end
