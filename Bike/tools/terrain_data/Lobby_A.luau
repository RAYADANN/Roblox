--!nocheck
-- Lobby_A «Стартовая вышка» (MAVRIX): деревянный стартовый настил на краю обрыва, две вышки с фермой-гантри,
-- 5 стартовых дорожек под табличками линий, стена рекордов из бруса, подиум 1-2-3 с пресс-стеной брендов,
-- сцена PREMIUM с поворотными постаментами, сараи BIKES / SHOP / LOCKER. Лес, сено, покрышки, флаги.
return function(K, root)
	local P, C, M = K.P, K.C, K.M
	local Mt = Enum.Material
	local rgb = Color3.fromRGB
	local V = Vector3.new
	local W = function(x, y, z)
		return K.O * V(x, y, z)
	end

	K.core(root, { deckY = 0.6, centerZ = 51, step = 14, returnZ = 28, depth = 10 })

	-- ── стартовый настил ──
	local deck = K.model(root, "StartDeck")
	P(deck, "Deck", V(80, 1, 40), K.at(0, 0.1, 37), C.WoodL, M.Wood)
	P(deck, "EdgeFront", V(80, 1.3, 1.2), K.at(0, -0.05, 57.4), C.WoodD, Mt.Wood)
	P(deck, "EdgeBack", V(80, 1.3, 1), K.at(0, -0.05, 17.2), C.WoodD, Mt.Wood)
	P(deck, "Ramp", V(22, 1, 6), K.at(0, -0.1, 14.5) * CFrame.Angles(math.rad(5), 0, 0), C.WoodL, M.Wood)
	for _, x in { -21, -7, 7, 21 } do
		P(deck, "LaneLine", V(0.4, 0.06, 20), K.at(x, 0.63, 47), C.White, Mt.SmoothPlastic, { nocol = true })
	end
	P(deck, "StartLine", V(70, 0.06, 1.2), K.at(0, 0.63, 36.5), C.White, Mt.SmoothPlastic, { nocol = true })
	for i = 0, 13 do -- шахматка у линии старта
		P(deck, "Check", V(0.6, 0.065, 0.6), K.at(-34.5 + i * 5.3, 0.64, 36.5), C.Black, Mt.SmoothPlastic, { nocol = true })
	end
	-- перила по бокам настила
	for _, s in { -1, 1 } do
		for z = 19, 55, 4 do
			P(deck, "RailPost", V(0.6, 3.6, 0.6), K.at(s * 39.4, 2.3, z), C.WoodD, Mt.Wood)
		end
		P(deck, "Rail", V(0.5, 0.5, 37), K.at(s * 39.4, 3.9, 37), C.Wood, Mt.Wood)
		P(deck, "RailLow", V(0.4, 0.4, 37), K.at(s * 39.4, 2.2, 37), C.Wood, Mt.Wood)
		-- баннеры брендов на перилах (лицом внутрь и наружу)
		local b = P(deck, "RailBanner", V(0.12, 2.2, 14), K.at(s * 39.75, 2.9, 30), if s < 0 then C.Orange else C.Navy, Mt.Fabric, { nocol = true })
		K.text(b, if s < 0 then Enum.NormalId.Left else Enum.NormalId.Right, if s < 0 then "DIRTWORX" else "PINECONE BIKES", { font = Enum.Font.GothamBlack, color = if s < 0 then C.Navy else C.Orange, pad = 0.2 })
		K.text(b, if s < 0 then Enum.NormalId.Right else Enum.NormalId.Left, if s < 0 then "DIRTWORX" else "PINECONE BIKES", { font = Enum.Font.GothamBlack, color = if s < 0 then C.Navy else C.Orange, pad = 0.2 })
	end

	-- ── две вышки + гантри ──
	local gantry = K.model(root, "StartTower")
	local TOP = 26
	for _, s in { -1, 1 } do
		local cx, cz = s * 44, 50
		for _, dx in { -2.4, 2.4 } do
			for _, dz in { -2.4, 2.4 } do
				P(gantry, "Post", V(1.2, TOP, 1.2), K.at(cx + dx, TOP / 2, cz + dz), C.WoodD, Mt.Wood)
			end
		end
		-- раскосы X на боковых гранях
		for _, dz in { -2.4, 2.4 } do
			for y0 = 0, TOP - 8, 8 do
				K.beam(gantry, "Brace", W(cx - 2.4, y0 + 0.5, cz + dz), W(cx + 2.4, y0 + 7.5, cz + dz), 0.5, 0.5, C.Wood, Mt.Wood)
				K.beam(gantry, "Brace", W(cx + 2.4, y0 + 0.5, cz + dz), W(cx - 2.4, y0 + 7.5, cz + dz), 0.5, 0.5, C.Wood, Mt.Wood)
			end
		end
		for _, dx in { -2.4, 2.4 } do
			for y0 = 0, TOP - 8, 8 do
				K.beam(gantry, "Brace", W(cx + dx, y0 + 0.5, cz - 2.4), W(cx + dx, y0 + 7.5, cz + 2.4), 0.5, 0.5, C.Wood, Mt.Wood)
			end
		end
		P(gantry, "TopDeck", V(8, 0.8, 8), K.at(cx, TOP, cz), C.WoodL, M.Wood)
		for _, d in { -3.8, 3.8 } do
			P(gantry, "TopRail", V(8, 0.4, 0.4), K.at(cx, TOP + 2.5, cz + d), C.WoodD, Mt.Wood)
			P(gantry, "TopRail", V(0.4, 0.4, 8), K.at(cx + d, TOP + 2.5, cz), C.WoodD, Mt.Wood)
		end
		-- угловой бренд-щит на вышке (лицом к спавну)
		local sh = P(gantry, "TowerSign", V(5.6, 9, 0.4), K.at(cx, 13, cz - 2.9), if s < 0 then C.Navy else C.Red, M.Wood)
		K.text(sh, Enum.NormalId.Front, if s < 0 then "KNOBBY\nTIRES" else "TRAIL\nHEAD", { font = Enum.Font.GothamBlack, color = if s < 0 then C.Yellow else C.White, pad = 0.12 })
	end
	-- комментаторская будка (левая вышка) и колонки (правая)
	local booth = K.building(gantry, "Booth", K.at(-44, TOP + 0.4, 50, 180 + 180), { w = 7.6, d = 7.6, h = 6, open = 5, rise = 2, roof = C.MetalD, roofMat = Mt.CorrodedMetal })
	local _ = booth
	for _, dx in { -1.6, 1.6 } do
		local sp = P(gantry, "Speaker", V(2.4, 3.6, 2), K.at(44 + dx, TOP + 2.2, 47.5), C.Black, Mt.SmoothPlastic)
		K.cyl(gantry, "Cone", 0.2, 1.8, sp.CFrame * CFrame.new(0, 0, -1.05) * CFrame.Angles(math.pi / 2, 0, 0), rgb(60, 60, 64), Mt.Metal, { nocol = true })
	end
	-- ферма гантри
	local GY = 21
	for _, dy in { 0, 3.2 } do
		for _, dz in { -0.9, 0.9 } do
			P(gantry, "Chord", V(84, 0.5, 0.5), K.at(0, GY + dy, 50 + dz), C.Steel, Mt.Metal)
		end
	end
	for x = -40, 40, 4 do
		P(gantry, "Web", V(0.3, 3.2, 0.3), K.at(x, GY + 1.6, 49.1), C.Steel, Mt.Metal, { nocol = true })
		P(gantry, "Web", V(0.3, 3.2, 0.3), K.at(x, GY + 1.6, 50.9), C.Steel, Mt.Metal, { nocol = true })
		K.beam(gantry, "Diag", W(x, GY, 49.1), W(x + 4, GY + 3.2, 49.1), 0.22, 0.22, C.Steel, Mt.Metal, { nocol = true })
	end
	-- главный баннер DROP IN (лицом к спавну и к спуску)
	local main = P(gantry, "MainBanner", V(46, 6.4, 0.25), K.at(0, GY + 6.6, 49), C.Black, Mt.Fabric, { nocol = true })
	K.text(main, Enum.NormalId.Front, "DROP IN", { font = Enum.Font.GothamBlack, color = C.Orange, pad = 0.12 })
	K.text(main, Enum.NormalId.Back, "RIDGELINE GRAVITY", { font = Enum.Font.GothamBlack, color = C.White, pad = 0.2 })
	for _, s in { -1, 1 } do
		local sb = P(gantry, "SideBanner", V(16, 3.2, 0.25), K.at(s * 31, GY + 5.0, 49), if s < 0 then C.Orange else C.Teal, Mt.Fabric, { nocol = true })
		K.text2(sb, if s < 0 then "RIDGELINE" else "GRAVITY FEST", { font = Enum.Font.GothamBlack, color = C.White, pad = 0.2 })
	end
	-- таблички дорожек под фермой
	for i, L in K.LINES do
		local x = (i - 3) * 14
		for _, dx in { -4, 4 } do
			P(gantry, "Chain", V(0.15, 3, 0.15), K.at(x + dx, GY - 1.5, 50), C.MetalD, Mt.Metal, { nocol = true })
		end
		local tb = P(gantry, "LaneSign" .. i, V(11, 3, 0.4), K.at(x, GY - 4.5, 50), C.Cream, M.Wood, { nocol = true })
		K.text2(tb, L.Name, { font = Enum.Font.GothamBlack, color = K.DIFF[L.Diff], pad = 0.18, stroke = rgb(30, 24, 20), strokeW = 1.5 })
		local dot = P(gantry, "LaneDot" .. i, V(2.2, 2.2, 0.5), K.at(x, GY - 7.4, 50) * CFrame.Angles(0, 0, math.rad(45)), K.DIFF[L.Diff], Mt.SmoothPlastic, { nocol = true })
		local _ = dot
	end
	-- сено и покрышки у основания вышек
	for _, s in { -1, 1 } do
		K.hayStack(root, K.at(s * 50, 0, 44, s * 80))
		K.tires(root, K.at(s * 48.5, 0, 56), 4, 1.5)
		K.tires(root, K.at(s * 51.5, 0, 56.5), 3, 1.5)
		K.hay(root, K.at(s * 42.5, 0, 22, 90 + s * 6))
	end
	K.bunting(root, W(-44, TOP + 3, 50), W(44, TOP + 3, 50), { C.Orange, C.White, C.Navy, C.Yellow, C.Teal }, 5)
	K.bunting(root, W(-44, TOP + 2, 47), W(-60, 16, 33), { C.Orange, C.White, C.Navy }, 2)
	K.bunting(root, W(44, TOP + 2, 47), W(46, 18, 16), { C.Teal, C.White, C.Red }, 2)
	for _, f in { { -36, 16, C.Orange, "RIDGELINE" }, { 36, 16, C.Teal, "GRAVITY" }, { -14, -10, C.Navy, "DIRTWORX" }, { 14, -10, C.Red, "TRAILHEAD" } } do
		K.feather(root, f[1], f[2], f[3], f[4], C.White, f[1])
	end

	-- ── дорожка от спавна ──
	local path = K.model(root, "Path")
	P(path, "Gravel", V(18, 0.3, 60), K.at(0, 0.05, -16), rgb(132, 118, 100), Mt.Pebble, { noshadow = true })
	for _, s in { -1, 1 } do
		for z = -44, 10, 3.2 do
			P(path, "Edge", V(0.6, 0.5, 2.8), K.at(s * 9.3, 0.2, z) * CFrame.Angles(0, math.rad((z * 7) % 6 - 3), 0), C.WoodD, Mt.Wood, { noshadow = true })
		end
	end
	P(path, "SpawnPad", V(16, 0.4, 16), K.at(0, 0.1, -40), C.WoodL, M.Wood)
	P(path, "SpawnRim", V(17, 0.3, 17), K.at(0, 0.02, -40), C.WoodD, Mt.Wood)
	for _, s in { -1, 1 } do
		K.lamp(root, s * 11, -26, rgb(255, 205, 140), 11)
		K.lamp(root, s * 11, 4, rgb(255, 205, 140), 11)
	end

	-- ── стена рекордов (слева) ──
	local rec = K.model(root, "Records")
	K.board(root, "LeaderBoard", K.face(-58, 0, 36, 0, -40), 24, "TOP RIDERS", C.Gold, "timber", { header = "TOP RIDERS", headerBg = C.Gold, lift = 6 })
	K.board(root, "TopSpenders", K.face(-86, 0, 28, 0, -40), 18, "TOP SPENDERS", rgb(120, 255, 140), "timber", { header = "TOP SPENDERS", headerBg = C.Green, lift = 5 })
	K.board(root, "MostPlayed", K.face(-109, 0, 14, 0, -40), 18, "MOST PLAYED", C.Yellow, "timber", { header = "MOST PLAYED", headerBg = C.Yellow, lift = 5 })
	K.hayStack(rec, K.face(-72, 0, 26, 0, -40))
	K.tires(rec, K.at(-98, 0, 18), 3, 1.4)
	K.barrel(rec, K.at(-47, 0, 30), C.Red)
	K.barrel(rec, K.at(-45, 0, 27.5), C.Navy)

	-- ── подиум 1-2-3 + пресс-стена ──
	local hof = K.model(root, "HallOfFame")
	local hcf = K.face(-36, 0, 6, 0, -40)
	K.podium(hof, hcf, "timber")
	local wallCf = hcf * CFrame.new(0, 0, 6)
	for _, s in { -1, 1 } do
		P(hof, "WallPost", V(0.8, 12, 0.8), wallCf * CFrame.new(s * 11.5, 6, 0.3), C.Steel, Mt.Metal)
	end
	local press = P(hof, "PressWall", V(23, 9, 0.2), wallCf * CFrame.new(0, 6.6, 0), C.White, Mt.Fabric)
	K.text(press, Enum.NormalId.Front, "RIDGELINE · DIRTWORX · TRAILHEAD\nPINECONE · KNOBBY · RIDGELINE\nDIRTWORX · TRAILHEAD · PINECONE", { font = Enum.Font.GothamBlack, color = C.Navy, pad = 0.1 })
	local hdr = P(hof, "HofSign", V(15, 2.6, 0.5), wallCf * CFrame.new(0, 12.4, -0.1), C.Navy, M.Wood)
	K.text(hdr, Enum.NormalId.Front, "HALL OF FAME", { font = Enum.Font.GothamBlack, color = C.Gold, pad = 0.15 })

	-- ── сцена PREMIUM BIKES (справа) ──
	local prem = K.model(root, "PremiumBikes")
	prem.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local sc = K.face(46, 0, 10, 46, -60)
	P(prem, "Stage", V(58, 1.6, 18), sc * CFrame.new(0, 0.8, 0), C.WoodL, M.Wood)
	P(prem, "StageSkirt", V(58.4, 1.4, 18.4), sc * CFrame.new(0, 0.5, 0), C.WoodD, Mt.Wood)
	P(prem, "Step", V(40, 0.8, 3), sc * CFrame.new(0, 0.4, -10.4), C.WoodL, M.Wood)
	P(prem, "EdgeNeon", V(58, 0.25, 0.25), sc * CFrame.new(0, 1.65, -9.1), C.Gold, Mt.Neon, { nocol = true })
	for i, it in K.PREMIUM do
		local x = -21 + (i - 1) * 14
		K.premiumItem(prem, it, sc * CFrame.new(x, 1.6, 1.5), "timber", { radius = 6, baseH = 1.6, scale = 1.5 })
	end
	-- арка-ферма с баннером
	for _, s in { -1, 1 } do
		for _, dz in { -0.8, 0.8 } do
			P(prem, "ArchPost", V(0.6, 23, 0.6), sc * CFrame.new(s * 28, 11.5, 8 + dz), C.Steel, Mt.Metal)
		end
	end
	P(prem, "ArchBeam", V(57, 1.2, 1.6), sc * CFrame.new(0, 23, 8), C.Steel, Mt.Metal)
	local pb = P(prem, "PremiumBanner", V(34, 5, 0.3), sc * CFrame.new(0, 19.8, 8), C.Black, Mt.Fabric, { nocol = true })
	K.text(pb, Enum.NormalId.Front, "PREMIUM BIKES", { font = Enum.Font.GothamBlack, color = C.Gold, pad = 0.14 })
	P(prem, "Backdrop", V(56, 9, 0.3), sc * CFrame.new(0, 7.6, 8.9), C.Navy, Mt.Fabric)
	K.stringLights(prem, (sc * CFrame.new(-28, 22.4, 7.5)).Position, (sc * CFrame.new(28, 22.4, 7.5)).Position, 2.5)

	-- ── здания ──
	-- BIKES (сарай-прокат, открытый фасад, стойки с велосипедами)
	local bcf = K.face(98, 0, 26, 30, -40)
	local bikes = K.building(root, "Shop_Bikes", bcf, { w = 26, d = 16, h = 11, open = 20, sign = "BIKES", signBg = C.Navy, signFg = C.Orange, roof = rgb(70, 74, 80), roofMat = Mt.CorrodedMetal, awning = C.Orange, rise = 3.5 })
	for i, id in { "Dusty", "Parkline", "Mossback" } do
		P(bikes, "Stand", V(9, 0.6, 2.4), bcf * CFrame.new(-8.5 + (i - 1) * 8.5, 1.1, 4.5), C.MetalD, Mt.Metal)
		K.bike(bikes, id, (bcf * CFrame.new(-8.5 + (i - 1) * 8.5, 1.4, 4.5)).Position, 0, 1.15)
	end
	-- повернуть велосипеды боком к фасаду
	for _, d in bikes:GetChildren() do
		if d:IsA("Model") and d.Name:sub(1, 5) == "Bike_" then
			local p = d:GetPivot()
			d:PivotTo(CFrame.new(p.Position) * (bcf - bcf.Position) * CFrame.Angles(0, math.rad(90), 0))
		end
	end
	K.bike(root, "Rookie", (bcf * CFrame.new(-11, 0.8, -11)).Position, 20, 1.2)
	K.bike(root, "Sandstorm", (bcf * CFrame.new(11, 0.8, -11)).Position, -30, 1.2)
	K.zone(root, "Zone_Bikes", bcf * CFrame.new(0, 6, -13), V(22, 12, 8), "Bikes", "BIKES")
	K.tires(root, bcf * CFrame.new(15.5, 0, -4), 4, 1.5)
	K.crate(root, bcf * CFrame.new(-15, 0, -5), 2.6)
	K.crate(root, bcf * CFrame.new(-15.4, 2.6, -5.2), 2)

	-- SHOP (Robux): бревенчатая будка с вывеской и маркизой
	local scf = K.face(92, 0, -24, 0, -40)
	local shop = K.building(root, "Shop_Robux", scf, { w = 18, d = 12, h = 10, open = 12, sign = "SHOP", signBg = C.Gold, signFg = rgb(40, 28, 10), roof = C.Red, roofMat = Mt.CorrodedMetal, awning = C.Red, rise = 3 })
	P(shop, "Counter", V(12, 3.4, 2), scf * CFrame.new(0, 2.5, -4.5), C.WoodD, M.Wood)
	P(shop, "CounterTop", V(12.6, 0.4, 2.6), scf * CFrame.new(0, 4.4, -4.5), C.Wood, M.Wood)
	for i = -1, 1 do
		local g = P(shop, "Gem", V(1.6, 1.6, 1.6), scf * CFrame.new(i * 3.5, 5.6, -4.5) * CFrame.Angles(math.rad(45), math.rad(45), 0), C.Green, Mt.Neon, { nocol = true })
		local _ = g
	end
	K.zone(root, "Zone_Shop", scf * CFrame.new(0, 6, -10), V(16, 12, 8), "Shop", "SHOP")
	K.barrel(root, scf * CFrame.new(-11, 0, -5), C.Wood)

	-- LOCKER: гараж-мастерская с рол-воротами и верстаком
	local lcf = K.face(-92, 0, -24, 0, -40)
	local locker = K.building(root, "Locker", lcf, { w = 20, d = 14, h = 11, open = 14, sign = "LOCKER", signBg = C.Teal, signFg = C.White, roof = rgb(60, 64, 70), roofMat = Mt.CorrodedMetal, shutter = true, wall = C.WoodG, rise = 3 })
	P(locker, "Bench", V(12, 3.2, 3), lcf * CFrame.new(0, 2.4, 4.6), C.Wood, M.Wood)
	P(locker, "Pegboard", V(14, 6, 0.3), lcf * CFrame.new(0, 7, 6.4), C.WoodL, Mt.Wood)
	for i = -2, 2 do
		P(locker, "Tool", V(0.4, 2.4, 0.3), lcf * CFrame.new(i * 2.4, 7, 6.1) * CFrame.Angles(0, 0, math.rad(i * 12)), C.Red, Mt.Metal, { nocol = true })
	end
	for i = -1, 1 do
		K.cyl(locker, "Helmet", 1.6, 1.8, lcf * CFrame.new(i * 3, 5.2, 4.6), if i == 0 then C.Orange else C.Teal, Mt.SmoothPlastic, { nocol = true })
	end
	K.zone(root, "Zone_Locker", lcf * CFrame.new(0, 6, -11), V(16, 12, 8), "Locker", "LOCKER")
	K.tires(root, lcf * CFrame.new(12, 0, -4), 3, 1.5)

	-- ── лес и камни ──
	local nature = K.model(root, "Nature")
	K.forest(nature, 0, -60, 175, 150, 212, 7, 11, 28, 48)
	K.forest(nature, 0, -60, 175, -32, 30, 7, 12, 28, 48)
	K.pine(nature, -56, 52, 30, 501)
	K.pine(nature, -64, 46, 16, 502)
	K.pine(nature, 60, 46, 34, 503)
	K.pine(nature, 120, 6, 36, 504)
	K.pine(nature, -122, -6, 32, 505)
	K.rocks(nature, -50, 52, 5, 61)
	K.rocks(nature, 70, 44, 6, 62)
	K.rocks(nature, -118, 30, 7, 63)
	K.rocks(nature, 118, -40, 6, 64)
end
