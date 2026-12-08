--!nocheck
-- level-v5: стройка Parts карт v5 (ModuleScript terrain_data/V5_run.luau → ServerStorage._TerrainData.V5_run).
-- Запуск (Edit), по частям: require(TD.V5_run:Clone())("V5A", "markers" | "kit" | "decor" | "start" | "pad").
-- Terrain — до этого: require(TD.V5_build:Clone()).new("V5A").run(i0, i1, 20) частями. Terrain:Clear() НЕ вызывать.
local NAMES = { V5A = "FREERIDE", V5C = "PLATEAUS", V6A = "SUNSET PINES" }
return function(PREFIX, PART)
	local CS = game:GetService("CollectionService")
	local TD = game.ServerStorage:WaitForChild("_TerrainData")
	local P = require(TD.V5_parts:Clone())
	local Lay = P.setup(PREFIX)
	local M, Z, ZN = P.zone()
	local NAME = NAMES[PREFIX] or PREFIX
	local function V3(t) return Vector3.new(t[1], t[2], t[3]) end
	local function fold(par, n) local f = par:FindFirstChild(n); if f then f:Destroy() end; f = Instance.new("Folder"); f.Name = n; f.Parent = par; return f end
	local function sign(parent, cf, size, text, color)
		local b = P.part("Part", size, cf, Color3.fromRGB(28, 32, 48), parent, "Sign")
		b.Material = Enum.Material.SmoothPlastic; b.CanCollide = false; b.CanQuery = false
		local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.PixelsPerStud = 24; g.LightInfluence = 0; g.Parent = b
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne
		t.TextScaled = true; t.Text = text; t.TextColor3 = color or Color3.new(1, 1, 1); t.Parent = g
		local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = Color3.fromRGB(10, 12, 20); s.Parent = t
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
		for j, d in Lay.dropins do
			local p = V3(d.pos)
			local dir = Vector3.new(d.dir[1], 0, d.dir[2])
			local g = P.ground(p.X, p.Z)
			local cf = CFrame.lookAt(g + Vector3.yAxis * 8, g + Vector3.yAxis * 8 + dir)
			local m = P.marker(Vector3.new(70, 16, 24), cf, df, "DropIn" .. j, { "DropIn" })
			m.CanTouch = true
			m:SetAttribute("Zone", ZN); m:SetAttribute("Line", d.line); m:SetAttribute("Difficulty", d.diff)
			for side = -1, 1, 2 do
				P.prop(d.diff == "red" and "Flag_Red" or "Flag_Blue", CFrame.lookAt(g + cf.RightVector * side * 32, g + cf.RightVector * side * 32 + dir) * CFrame.new(0, -0.6, 0), 1.6, df, nil, false)
			end
			if d.line == "Center" then
				local sg = P.marker(Vector3.new(12, 6, 4), cf * CFrame.new(0, -4.5, 0), Z, "StartGate", { "StartGate" })
				sg:SetAttribute("Zone", ZN)
				P.prop("StartArch", CFrame.lookAt(g, g + dir) * CFrame.new(0, -0.4, 0), 3.2, df, nil, false)
			end
		end
		local old = Z:FindFirstChild("Finish"); if old then old:Destroy() end
		local f = Lay.finish
		local fp = V3(f.pos)
		local g = P.ground(fp.X, fp.Z) or fp
		local fdir = Vector3.new(f.dir[1], 0, f.dir[2])
		local fin = P.marker(Vector3.new(f.width, 60, 10), CFrame.lookAt(g + Vector3.yAxis * 28, g + Vector3.yAxis * 28 + fdir), Z, "Finish", { "Finish" })
		fin.CanTouch = true; fin:SetAttribute("Zone", ZN)
		local fa = fold(Z, "FinishArea")
		P.prop("FinishArch", CFrame.lookAt(g, g + fdir) * CFrame.new(0, -0.5, 0), 3.4, fa, nil, false)
		-- точка прибытия из лобби (ворота LobbyStart Zone=2 → сюда), смотрит вниз к DropIn
		local st = V3(Lay.start.pos)
		local sg = P.ground(st.X, st.Z)
		local ar = P.marker(Vector3.new(6, 6, 6), CFrame.lookAt(sg + Vector3.yAxis * 4, sg + Vector3.yAxis * 4 + Vector3.new(0, 0, -1)), Z, "Arrival", { "ZoneArrival" })
		ar:SetAttribute("Zone", ZN)
		return string.format("nodes %d dropins %d finish, arrival %s", #Lay.nodes, #Lay.dropins, tostring(sg))
	elseif PART == "kit" then
		local E = fold(Z, "Elements")
		local R, RL, PK = fold(E, "Ramps"), fold(E, "Rails"), fold(E, "Pickups")
		for i, k in Lay.kickers do P.kicker(k, R); if i % 4 == 0 then task.wait() end end
		for _, r in Lay.rails do P.rail(r, RL) end
		for _, q in Lay.pickups do P.pickup(PK, V3(q)) end
		return string.format("kickers %d rails %d pickups %d", #Lay.kickers, #Lay.rails, #Lay.pickups)
	elseif PART == "decor" then
		local D = fold(Z, "Decor")
		local TR, RK, LI = fold(D, "Trees"), fold(D, "Rocks"), fold(D, "EdgeBeacons")
		local names = { "Pine_S", "Pine_M", "Pine_L" }
		for i, t in Lay.trees do
			local id = names[t[5]] .. ((t[6] == 1) and "_Snow" or "")
			P.prop(id, CFrame.new(Vector3.new(t[1], t[2] - 1.2, t[3])) * CFrame.Angles(0, t[7], 0), t[4] * 2.4, TR, { "Obstacle" })
			if i % 300 == 0 then task.wait() end
		end
		local rn = { "Rock_A", "Rock_B", "Rock_C" }
		for i, r in Lay.rocks do
			P.prop(rn[r[5] + 1], CFrame.new(r[1], r[2] - 0.8 * r[4], r[3]) * CFrame.Angles(0.15, r[6], 0.1), r[4] * 3, RK, { "Obstacle" })
			if i % 300 == 0 then task.wait() end
		end
		-- маяки на кромке Большого хафпайпа: столб + неон + свет (видно издалека, «хлебные крошки» по каньону)
		for _, l in Lay.lights do
			local p = V3(l)
			local g = P.ground(p.X, p.Z) or p
			local pole = P.part("Part", Vector3.new(1.2, 14, 1.2), CFrame.new(g + Vector3.yAxis * 6), Color3.fromRGB(60, 64, 80), LI, "BeaconPole")
			P.deco(pole)
			local tip = P.part("Part", Vector3.new(2.4, 2.4, 2.4), CFrame.new(g + Vector3.yAxis * 13.5), (ZN == 3) and Color3.fromRGB(90, 200, 255) or Color3.fromRGB(255, 140, 60), LI, "BeaconTip")
			P.deco(tip); tip.Material = Enum.Material.Neon; tip.Shape = Enum.PartType.Ball; tip.CastShadow = false
			local pl = Instance.new("PointLight"); pl.Color = Color3.fromRGB(255, 160, 90); pl.Range = 40; pl.Brightness = 1.6; pl.Shadows = false; pl.Parent = tip
		end
		return string.format("trees %d rocks %d beacons %d", #TR:GetChildren(), #RK:GetChildren(), #LI:GetChildren())
	elseif PART == "start" then
		-- стартовая площадка: хижина, костёр-сценка, вывеска CANYONS, огни
		local S = fold(Z, "StartArea")
		local st = V3(Lay.start.pos)
		local g = P.ground(st.X, st.Z)
		local sgn = sign(S, CFrame.lookAt(g + Vector3.new(0, 30, 60), g + Vector3.new(0, 30, 200)), Vector3.new(60, 14, 1), NAME, Color3.fromRGB(255, 176, 92))
		for side = -1, 1, 2 do
			local post = P.part("Part", Vector3.new(2, 32, 2), CFrame.new(g + Vector3.new(side * 29, 14, 60)), Color3.fromRGB(110, 78, 52), S, "SignPost")
			P.deco(post); post.Material = Enum.Material.Wood
		end
		local h1 = P.ground(st.X - 90, st.Z + 40)
		if h1 then P.prop("Hut", CFrame.lookAt(h1, h1 + Vector3.new(1, 0, -1)) * CFrame.new(0, -0.6, 0), 1.6, S, nil, nil) end
		local h2 = P.ground(st.X + 95, st.Z + 70)
		if h2 then P.prop("Hut", CFrame.lookAt(h2, h2 + Vector3.new(-1, 0, -1)) * CFrame.new(0, -0.6, 0), 1.4, S, nil, nil) end
		local c = P.ground(st.X + 50, st.Z + 10)
		if c then
			local fire = P.part("Part", Vector3.new(3, 1, 3), CFrame.new(c + Vector3.yAxis * 0.5), Color3.fromRGB(80, 50, 30), S, "Campfire")
			P.deco(fire)
			local f = Instance.new("Fire"); f.Size = 6; f.Heat = 8; f.Parent = fire
			local pl = Instance.new("PointLight"); pl.Color = Color3.fromRGB(255, 150, 70); pl.Range = 26; pl.Brightness = 2; pl.Parent = fire
			P.prop("Snowman", CFrame.new(c + Vector3.new(10, 0, 6)), 1.2, S, nil, nil)
		end
		for i = -3, 3 do
			local q = P.ground(st.X + i * 22, st.Z - 120)
			if q then P.prop("Drift_A", CFrame.new(q) * CFrame.Angles(0, i, 0), 1.3 + 0.1 * (i % 2), S, nil, false) end
		end
		return "start area ok " .. tostring(g)
	elseif PART == "theme" then
		-- level-v5b (V6A «SUNSET PINES»): деревни-сценки у края леса — 2–3 хижины, костёр, снеговик, тёплые фонари.
		-- Глобальный Lighting не трогаем (закатный свет зоны — задача coder, см. docs/reports/level_v5.md).
		local S = fold(Z, "Theme")
		local st = V3(Lay.start.pos)
		local XO = Lay.meta.XOFF
		local n = 0
		local function lantern(g, par)
			local post = P.part("Part", Vector3.new(0.8, 9, 0.8), CFrame.new(g + Vector3.yAxis * 4), Color3.fromRGB(92, 64, 42), par, "LanternPost")
			post.Material = Enum.Material.Wood; P.deco(post)
			local lamp = P.part("Part", Vector3.new(1.6, 2, 1.6), CFrame.new(g + Vector3.yAxis * 9), Color3.fromRGB(255, 170, 80), par, "Lantern")
			P.deco(lamp); lamp.Material = Enum.Material.Neon; lamp.CastShadow = false
			local pl = Instance.new("PointLight"); pl.Color = Color3.fromRGB(255, 150, 70); pl.Range = 34; pl.Brightness = 2.2; pl.Shadows = false; pl.Parent = lamp
		end
		for zz = st.Z - 900, st.Z - 10500, -1500 do
			for side = -1, 1, 2 do
				local cx = XO + side * (1060 + 40 * math.sin(zz / 700))
				local c = P.ground(cx, zz)
				if c then
					local v = Instance.new("Folder"); v.Name = "Village"; v.Parent = S
					for k = 0, 2 do
						local hp = P.ground(cx + side * (k == 1 and 40 or 0), zz + (k - 1) * 46)
						if hp and (k < 2 or (zz // 1500) % 2 == 0) then
							P.prop("Hut", CFrame.lookAt(hp, Vector3.new(XO, hp.Y, hp.Z)) * CFrame.new(0, -0.8, 0), 1.3 + 0.15 * k, v, nil, nil)
						end
					end
					local f = P.ground(cx - side * 34, zz + 10)
					if f then
						local fire = P.part("Part", Vector3.new(3, 1, 3), CFrame.new(f + Vector3.yAxis * 0.5), Color3.fromRGB(80, 50, 30), v, "Campfire")
						P.deco(fire)
						local fi = Instance.new("Fire"); fi.Size = 7; fi.Heat = 9; fi.Color = Color3.fromRGB(255, 120, 40); fi.Parent = fire
						local pl = Instance.new("PointLight"); pl.Color = Color3.fromRGB(255, 140, 60); pl.Range = 40; pl.Brightness = 2.5; pl.Parent = fire
						P.prop("Snowman", CFrame.new(f + Vector3.new(-side * 12, 0, 8)), 1.2, v, nil, nil)
					end
					for k = -1, 1, 2 do
						local lg = P.ground(cx - side * 70, zz + k * 60)
						if lg then lantern(lg, v) end
					end
					-- расчистить ёлки вокруг деревни
					local TR = Z:FindFirstChild("Decor") and Z.Decor:FindFirstChild("Trees")
					if TR then for _, t in TR:GetChildren() do if (t:GetPivot().Position - c).Magnitude < 80 then t:Destroy() end end end
					n += 1
				end
			end
			task.wait()
		end
		return "villages " .. n
	elseif PART == "pad" then
		-- ворота в лобби C: «ZONE N — NAME» (тег LobbyStart, Zone=N, без замка). Zone 2 — на месте, Zone 3 — рядом (Z −28)
		local lob = workspace.Lobby
		local pn = "Zone" .. ZN .. "Pad"
		local old = lob:FindFirstChild(pn); if old then old:Destroy() end
		-- старые ворота подъёмников Lift2/Lift3 (Locked) — снимаем LobbyStart, чтобы ворот зоны было одни
		local lift = lob:FindFirstChild("Lift" .. ZN) and lob["Lift" .. ZN]:FindFirstChild("Trigger")
		if lift and CS:HasTag(lift, "LobbyStart") then CS:RemoveTag(lift, "LobbyStart"); lift:SetAttribute("_OldLobbyStart", true) end
		local m = Instance.new("Model"); m.Name = pn
		local RPl = RaycastParams.new(); RPl.FilterType = Enum.RaycastFilterType.Include; RPl.FilterDescendantsInstances = { workspace.Terrain, lob }
		local X0, Z0 = 140, (ZN == 2) and 12140 or 12112
		local hit = workspace:Raycast(Vector3.new(X0, 5000, Z0), Vector3.new(0, -300, 0), RPl)
		local gy = hit and hit.Position.Y or 4880.9
		local base = CFrame.lookAt(Vector3.new(X0, gy, Z0), Vector3.new(0, gy, 12188)) -- лицом к спавну
		local col = (ZN == 2) and Color3.fromRGB(255, 150, 60) or Color3.fromRGB(90, 200, 255)
		local slab = P.part("Part", Vector3.new(18, 0.8, 18), base * CFrame.new(0, 0.3, 0), Color3.fromRGB(34, 38, 56), m, "Slab")
		slab.Material = Enum.Material.SmoothPlastic
		local ring = P.part("Part", Vector3.new(19, 0.3, 19), base * CFrame.new(0, 0.05, 0), col, m, "Glow")
		P.deco(ring); ring.Material = Enum.Material.Neon; ring.CastShadow = false
		for side = -1, 1, 2 do
			local post = P.part("Part", Vector3.new(1.6, 16, 1.6), base * CFrame.new(side * 9, 8, 0), Color3.fromRGB(110, 78, 52), m, "Post")
			post.Material = Enum.Material.Wood
			local n = P.part("Part", Vector3.new(0.4, 15, 0.4), base * CFrame.new(side * 9, 8, -0.95), col, m, "PostNeon")
			P.deco(n); n.Material = Enum.Material.Neon
		end
		sign(m, base * CFrame.new(0, 14.5, 0), Vector3.new(19, 4.2, 0.6), "ZONE " .. ZN .. " — " .. NAME, col)
		local trig = P.part("Part", Vector3.new(14, 10, 14), base * CFrame.new(0, 5.4, 0), col, m, "Trigger", { "LobbyStart" })
		trig.Transparency = 1; trig.CanCollide = false; trig.CanQuery = false; trig.CanTouch = true; trig.CastShadow = false
		trig:SetAttribute("Zone", ZN); trig:SetAttribute("Locked", false); trig:SetAttribute("Target", "Mountain.Zone" .. ZN .. ".Arrival")
		local pl = Instance.new("PointLight"); pl.Color = col; pl.Range = 18; pl.Brightness = 1.5; pl.Parent = ring
		m.Parent = lob
		return string.format("pad at %.0f %.1f %.0f", X0, gy, Z0)
	end
end
