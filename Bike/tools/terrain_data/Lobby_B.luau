--!nocheck
-- Lobby_B «Байк-парк хаб» (Bike Universe + MAVRIX event): круглая асфальтовая площадь, в центре — павильон-шоурум
-- с 4 поворотными подиумами Robux-велосипедов под круглым навесом с неоновым кольцом; по кругу — дилерский
-- салон BIKES со стеклянной витриной, киоск SHOP, гараж LOCKER; на краю — надувная арка START, справа табло-башня
-- на ферме, слева гоночный подиум 1-2-3. Фонари, клумбы с соснами, велопарковки.
return function(K, root)
	local P, C, M = K.P, K.C, K.M
	local Mt = Enum.Material
	local rgb = Color3.fromRGB
	local V = Vector3.new
	local W = function(x, y, z)
		return K.O * V(x, y, z)
	end

	K.core(root, { deckY = 0.4, centerZ = 51, step = 14, returnZ = 34, depth = 10 })

	-- ── площадь ──
	local plaza = K.model(root, "Plaza")
	K.cyl(plaza, "Curb", 0.5, 100, K.at(0, 0.0, 2), C.Concrete, Mt.Concrete)
	K.cyl(plaza, "Asphalt", 0.5, 96, K.at(0, 0.08, 2), C.Asphalt, M.Asphalt)
	K.cyl(plaza, "RingPaint", 0.52, 62, K.at(0, 0.09, 2), C.White, Mt.SmoothPlastic, { nocol = true })
	K.cyl(plaza, "RingInner", 0.54, 61, K.at(0, 0.1, 2), C.Asphalt, M.Asphalt, { nocol = true })
	-- стартовая площадка к краю
	P(plaza, "StartPad", V(76, 0.5, 22), K.at(0, 0.08, 46), rgb(84, 86, 92), M.Asphalt)
	for _, x in { -21, -7, 7, 21 } do
		P(plaza, "LaneLine", V(0.5, 0.06, 18), K.at(x, 0.36, 47), C.White, Mt.SmoothPlastic, { nocol = true })
	end
	for i = 0, 27 do
		P(plaza, "Check", V(1.25, 0.065, 1.25), K.at(-34.4 + i * 2.55, 0.37, 38.4 + (i % 2) * 1.25), C.White, Mt.SmoothPlastic, { nocol = true })
		P(plaza, "Check", V(1.25, 0.065, 1.25), K.at(-34.4 + i * 2.55, 0.37, 38.4 + ((i + 1) % 2) * 1.25), C.Black, Mt.SmoothPlastic, { nocol = true })
	end
	-- барьеры-покрышки вдоль стартовой
	for _, s in { -1, 1 } do
		K.tireRow(plaza, W(s * 39, 0.3, 36), W(s * 39, 0.3, 57), 1.3)
	end

	-- ── надувная арка START ──
	local arch = K.model(root, "StartArch")
	local R, N = 34, 20
	for i = 0, N - 1 do
		local a0, a1 = math.pi * i / N, math.pi * (i + 1) / N
		local p0 = W(math.cos(a0) * R, math.sin(a0) * R * 1.0, 46)
		local p1 = W(math.cos(a1) * R, math.sin(a1) * R * 1.0, 46)
		K.beam(arch, "Tube", p0, p1, 4.2, 4.2, if i % 2 == 0 then C.Orange else rgb(28, 30, 36), Mt.SmoothPlastic)
	end
	for _, s in { -1, 1 } do
		P(arch, "Foot", V(6, 1.2, 6), K.at(s * R, 0.6, 46), rgb(28, 30, 36), Mt.Rubber)
	end
	local ab = P(arch, "ArchBanner", V(30, 5, 0.3), K.at(0, R - 7, 46), rgb(20, 22, 28), Mt.Fabric, { nocol = true })
	K.text(ab, Enum.NormalId.Front, "START", { font = Enum.Font.GothamBlack, color = C.Orange, pad = 0.14 })
	K.text(ab, Enum.NormalId.Back, "RIDGELINE GRAVITY", { font = Enum.Font.GothamBlack, color = C.White, pad = 0.2 })
	for i, L in K.LINES do
		local x = (i - 3) * 14
		local post = P(arch, "LanePost" .. i, V(0.4, 7, 0.4), K.at(x, 3.5, 58.5), C.Steel, Mt.Metal)
		local _ = post
		local tb = P(arch, "LaneSign" .. i, V(9, 2.4, 0.3), K.at(x, 7.4, 58.5), rgb(24, 26, 32), Mt.SmoothPlastic, { nocol = true })
		K.text2(tb, L.Name, { font = Enum.Font.GothamBlack, color = K.DIFF[L.Diff], pad = 0.18, light = 0 })
		P(arch, "LaneNeon" .. i, V(9.3, 0.25, 0.35), K.at(x, 6.1, 58.5), K.DIFF[L.Diff], Mt.Neon, { nocol = true })
	end
	for _, f in { { -36, 30, C.Orange, "RIDGELINE" }, { 36, 30, C.Teal, "GRAVITY FEST" }, { -44, 52, C.Navy, "DIRTWORX" }, { 44, 52, C.Red, "TRAILHEAD" } } do
		K.feather(root, f[1], f[2], f[3], f[4], C.White, f[1])
	end

	-- ── павильон-шоурум PREMIUM в центре ──
	local prem = K.model(root, "PremiumBikes")
	prem.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local pc = K.at(0, 0, 4)
	K.cyl(prem, "Base", 1.2, 36, pc * CFrame.new(0, 0.6, 0), rgb(30, 32, 40), Mt.SmoothPlastic, { refl = 0.1 })
	K.cyl(prem, "BaseNeon", 0.3, 36.4, pc * CFrame.new(0, 1.0, 0), C.Orange, Mt.Neon, { nocol = true })
	K.cyl(prem, "Floor", 0.3, 34, pc * CFrame.new(0, 1.25, 0), rgb(230, 230, 232), Mt.Marble)
	for i, it in K.PREMIUM do
		local a = math.rad(-90 + (i - 1) * 90 + 45)
		local cf = CFrame.lookAt((pc * CFrame.new(math.cos(a) * 10, 1.4, math.sin(a) * 10)).Position, (pc * CFrame.new(math.cos(a) * 30, 1.4, math.sin(a) * 30)).Position)
		K.premiumItem(prem, it, cf, "neon", { radius = 5.6, baseH = 1.2, scale = 1.4, signY = 7.5 })
	end
	-- колонны + круглый навес с неоновым кольцом
	local CH = 15
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		K.cyl(prem, "Column", CH, 0.9, pc * CFrame.new(math.cos(a) * 16.5, 1.4 + CH / 2, math.sin(a) * 16.5), C.Steel, Mt.Metal)
	end
	K.cyl(prem, "Canopy", 1.2, 38, pc * CFrame.new(0, CH + 2, 0), rgb(236, 236, 238), Mt.SmoothPlastic)
	K.cyl(prem, "CanopyNeon", 0.5, 38.6, pc * CFrame.new(0, CH + 1.4, 0), C.Orange, Mt.Neon, { nocol = true })
	K.cyl(prem, "CanopyRim", 1.4, 39, pc * CFrame.new(0, CH + 2.3, 0), rgb(28, 30, 36), Mt.SmoothPlastic)
	local core = K.cyl(prem, "LightCore", 0.4, 30, pc * CFrame.new(0, CH + 1.3, 0), rgb(255, 244, 230), Mt.Neon, { nocol = true, t = 0.3 })
	K.light(core, "SpotLight", rgb(255, 240, 220), 2.5, 22, { face = Enum.NormalId.Left, angle = 110 })
	-- вывески PREMIUM BIKES на 4 стороны над навесом
	for i = 0, 3 do
		local a = math.rad(i * 90 - 90)
		local cf = CFrame.lookAt((pc * CFrame.new(math.cos(a) * 12, CH + 5.4, math.sin(a) * 12)).Position, (pc * CFrame.new(math.cos(a) * 40, CH + 5.4, math.sin(a) * 40)).Position)
		local sg = P(prem, "PremiumSign", V(18, 3.6, 0.6), cf, rgb(20, 22, 28), Mt.SmoothPlastic)
		K.text(sg, Enum.NormalId.Front, "PREMIUM BIKES", { font = Enum.Font.GothamBlack, color = C.Gold, pad = 0.14, light = 0 })
		P(prem, "PremiumSignNeon", V(18.4, 0.3, 0.7), cf * CFrame.new(0, -1.95, 0), C.Gold, Mt.Neon, { nocol = true })
	end

	-- ── здания по кругу ──
	-- BIKES: дилерский салон, стеклянная витрина, неоновая вывеска
	local bcf = K.face(76, 0, 6, 0, 2)
	local bikes = K.building(root, "Shop_Bikes", bcf, { w = 30, d = 18, h = 13, open = 24, glass = true, wall = rgb(52, 56, 66), wallMat = Mt.Concrete, trim = rgb(30, 32, 38), floor = rgb(220, 220, 222), floorMat = Mt.Marble, roof = rgb(40, 42, 48), roofMat = Mt.Metal, rise = 1.2, sign = "BIKES", signBg = rgb(20, 22, 28), signFg = C.Orange, signNeon = C.Orange, signMat = Mt.SmoothPlastic, signW = 18 })
	local floorTop = 0.8
	for i, id in { "Gravity", "NeonRush", "Mossback" } do
		local x = -9 + (i - 1) * 9
		K.cyl(bikes, "MiniTurntable", 0.5, 7.6, bcf * CFrame.new(x, floorTop + 0.25, 1), rgb(36, 38, 46), Mt.DiamondPlate)
		K.cyl(bikes, "MiniNeon", 0.2, 8, bcf * CFrame.new(x, floorTop + 0.1, 1), C.Orange, Mt.Neon, { nocol = true })
		local b = K.bike(bikes, id, (bcf * CFrame.new(x, floorTop + 0.5, 1)).Position, 0, 1.0)
		if b then
			local p = b:GetPivot()
			b:PivotTo(CFrame.new(p.Position) * (bcf - bcf.Position) * CFrame.Angles(0, math.rad(90 + (i - 2) * 25), 0))
		end
	end
	K.zone(root, "Zone_Bikes", bcf * CFrame.new(0, 6, -14), V(24, 12, 9), "Bikes", "BIKES")
	-- SHOP (Robux): киоск с зелёным неоном
	local scf = K.face(-56, 0, -40, 0, 2)
	local shop = K.building(root, "Shop_Robux", scf, { w = 18, d = 12, h = 10, open = 12, wall = rgb(52, 56, 66), wallMat = Mt.Concrete, trim = rgb(30, 32, 38), roof = rgb(40, 42, 48), roofMat = Mt.Metal, rise = 1, sign = "SHOP", signBg = rgb(20, 22, 28), signFg = C.Green, signNeon = C.Green, signMat = Mt.SmoothPlastic })
	P(shop, "Counter", V(12, 3.4, 2), scf * CFrame.new(0, 2.5, -4.6), rgb(30, 32, 38), Mt.SmoothPlastic)
	P(shop, "CounterNeon", V(12.2, 0.25, 0.3), scf * CFrame.new(0, 4.25, -5.65), C.Green, Mt.Neon, { nocol = true })
	for i = -1, 1 do
		P(shop, "Gem", V(1.6, 1.6, 1.6), scf * CFrame.new(i * 3.5, 5.6, -4.6) * CFrame.Angles(math.rad(45), math.rad(45), 0), C.Green, Mt.Neon, { nocol = true })
	end
	K.zone(root, "Zone_Shop", scf * CFrame.new(0, 6, -10), V(16, 12, 8), "Shop", "SHOP")
	-- LOCKER: гараж с рол-воротами
	local lcf = K.face(-76, 0, 6, 0, 2)
	local locker = K.building(root, "Locker", lcf, { w = 24, d = 16, h = 12, open = 16, shutter = true, wall = rgb(150, 54, 44), wallMat = Mt.Brick, trim = rgb(40, 40, 44), roof = rgb(46, 48, 54), roofMat = Mt.Metal, rise = 1.2, sign = "LOCKER", signBg = rgb(20, 22, 28), signFg = C.Teal, signNeon = C.Teal, signMat = Mt.SmoothPlastic })
	P(locker, "Bench", V(14, 3.2, 3), lcf * CFrame.new(0, 2.4, 5.4), C.MetalD, Mt.DiamondPlate)
	P(locker, "Pegboard", V(16, 6, 0.3), lcf * CFrame.new(0, 7.4, 7.4), rgb(200, 190, 170), Mt.Wood)
	for i = -2, 2 do
		P(locker, "Tool", V(0.4, 2.4, 0.3), lcf * CFrame.new(i * 2.6, 7.4, 7.1) * CFrame.Angles(0, 0, math.rad(i * 12)), C.Red, Mt.Metal, { nocol = true })
	end
	for i = -1, 1 do
		K.cyl(locker, "Helmet", 1.6, 1.8, lcf * CFrame.new(i * 3.2, 5.0, 5.4), if i == 0 then C.Orange else C.Teal, Mt.SmoothPlastic, { nocol = true })
	end
	K.bike(locker, "Dusty", (lcf * CFrame.new(-7, 0.8, 0)).Position, 0, 1.0)
	K.zone(root, "Zone_Locker", lcf * CFrame.new(0, 6, -13), V(20, 12, 9), "Locker", "LOCKER")

	-- ── табло-башня (справа от арки для зрителя: -X) ──
	local tower = K.model(root, "Records")
	local tcf = K.face(-52, 0, 34, 0, -30)
	K.board(root, "LeaderBoard", tcf, 24, "TOP RIDERS", C.Gold, "truss", { header = "TOP RIDERS", headerBg = rgb(20, 22, 28), headerFg = C.Gold, lift = 12 })
	K.board(root, "TopSpenders", tcf * CFrame.new(-17, 0, 3) * CFrame.Angles(0, math.rad(-25), 0), 14, "TOP SPENDERS", rgb(120, 255, 140), "truss", { header = "TOP SPENDERS", headerBg = rgb(20, 22, 28), headerFg = C.Green, lift = 4 })
	K.board(root, "MostPlayed", tcf * CFrame.new(17, 0, 3) * CFrame.Angles(0, math.rad(25), 0), 14, "MOST PLAYED", C.Yellow, "truss", { header = "MOST PLAYED", headerBg = rgb(20, 22, 28), headerFg = C.Yellow, lift = 4 })
	-- ── гоночный подиум (слева для зрителя: +X) ──
	local hof = K.model(root, "HallOfFame")
	local hcf = K.face(50, 0, 30, 0, -30)
	K.podium(hof, hcf, "race")
	local back = hcf * CFrame.new(0, 0, 5)
	P(hof, "Backdrop", V(24, 10, 0.4), back * CFrame.new(0, 6.5, 0), rgb(20, 22, 28), Mt.SmoothPlastic)
	local bt = P(hof, "BackdropText", V(22, 4, 0.1), back * CFrame.new(0, 8.6, -0.25), rgb(20, 22, 28), Mt.SmoothPlastic, { nocol = true })
	K.text(bt, Enum.NormalId.Front, "HALL OF FAME", { font = Enum.Font.GothamBlack, color = C.Gold, pad = 0.12, light = 0 })
	P(hof, "BackdropNeon", V(24.4, 0.3, 0.5), back * CFrame.new(0, 11.6, 0), C.Gold, Mt.Neon, { nocol = true })
	P(hof, "BackdropNeon", V(24.4, 0.3, 0.5), back * CFrame.new(0, 1.4, 0), C.Gold, Mt.Neon, { nocol = true })

	-- ── фонари, клумбы, парковки, скамейки ──
	local deco = K.model(root, "Decor")
	for i = 0, 11 do
		local a = math.rad(i * 30 + 15)
		local x, z = math.cos(a) * 49, 2 + math.sin(a) * 49
		if not (z > 30 and math.abs(x) < 36) then
			K.lamp(deco, x, z, rgb(255, 214, 160), 12)
		end
	end
	for _, pl in { { 44, -20 }, { -44, -20 } } do
		P(deco, "Planter", V(9, 2, 9), K.at(pl[1], 1, pl[2]), C.Concrete, Mt.Concrete)
		P(deco, "Soil", V(8, 0.3, 8), K.at(pl[1], 2.05, pl[2]), rgb(70, 52, 38), Mt.Ground, { nocol = true })
		K.pine(deco, pl[1], pl[2], 18, pl[1] * 7 + pl[2], 2)
	end
	-- велопарковка с велосипедами у салона
	local rack = K.face(60, 0, -22, 0, 2)
	for i = 0, 4 do
		K.cyl(deco, "RackHoop", 0.3, 3, rack * CFrame.new(-6 + i * 3, 1.5, 0) * CFrame.Angles(0, 0, 0), C.Steel, Mt.Metal, { nocol = true })
	end
	P(deco, "RackRail", V(14, 0.3, 0.3), rack * CFrame.new(0, 2.9, 0), C.Steel, Mt.Metal)
	for i, id in { "Rookie", "Parkline" } do
		local b = K.bike(deco, id, (rack * CFrame.new(-4 + (i - 1) * 6, 0, -0.4)).Position, 0, 1.0)
		if b then
			local p = b:GetPivot()
			b:PivotTo(CFrame.new(p.Position) * (rack - rack.Position))
		end
	end
	for _, b in { K.face(30, 0, -32, 0, 2), K.face(-30, 0, -32, 0, 2) } do
		K.bench(deco, b)
	end
	K.stringLights(deco, W(-28, R * 0.7, 46), W(-52, 24, 36), 2)
	K.stringLights(deco, W(28, R * 0.7, 46), W(50, 14, 34), 2)

	-- ── лес ──
	local nature = K.model(root, "Nature")
	K.forest(nature, 0, -60, 178, 150, 212, 7, 21, 28, 48)
	K.forest(nature, 0, -60, 178, -32, 30, 7, 22, 28, 48)
	K.pine(nature, -66, 46, 30, 601)
	K.pine(nature, 70, 44, 32, 602)
	K.pine(nature, 110, 26, 38, 603)
	K.pine(nature, -112, 24, 36, 604)
	K.rocks(nature, -62, 52, 5, 71)
	K.rocks(nature, 66, 52, 5, 72)
end
