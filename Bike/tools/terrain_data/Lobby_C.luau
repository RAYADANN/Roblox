--!nocheck
-- Lobby_C «Каньон-лагерь» (наше): стоянка райдеров на стыке леса и красного каньона. Старт — «каменные ворота»
-- из двух песчаниковых скал с бревном-перемычкой и табличкой DROP IN на цепях, трейл-указатели линий. Костёр с
-- бревенчатыми скамьями в центре; бревенчатая хижина BIKES с крыльцом, торговый навес SHOP, большая палатка LOCKER;
-- водонапорная башня-ориентир с табло; пьедесталы-скалы; витрина PREMIUM на песчаниковой «месе» с каменными
-- поворотными дисками. Гирлянды-лампочки, фонари, ящики, бочки, сосны и красные валуны.
return function(K, root)
	local P, C, M = K.P, K.C, K.M
	local Mt = Enum.Material
	local rgb = Color3.fromRGB
	local V = Vector3.new
	local W = function(x, y, z)
		return K.O * V(x, y, z)
	end

	K.core(root, { deckY = 0.6, centerZ = 51, step = 14, returnZ = 30, depth = 10 })

	-- ── площадка лагеря: утоптанный грунт + пятна песка ──
	local ground = K.model(root, "Ground")
	local R0 = K.rnd(5)
	for i = 1, 9 do
		local x, z = R0:NextNumber(-80, 80), R0:NextNumber(-40, 30)
		P(ground, "SandPatch", V(0.2, R0:NextNumber(18, 34), R0:NextNumber(18, 34)), K.at(x, 0.02, z, R0:NextNumber(0, 180)) * CFrame.Angles(0, 0, math.pi / 2), C.SandL:Lerp(C.Sand, R0:NextNumber()), Mt.Sand, { shape = Enum.PartType.Cylinder, noshadow = true, nocol = true })
	end
	P(ground, "Trail", V(16, 0.25, 70), K.at(0, 0.05, -10), rgb(150, 110, 78), Mt.Ground, { noshadow = true })

	-- ── каменные ворота DROP IN ──
	local gate = K.model(root, "RockGate")
	for _, s in { -1, 1 } do
		local R = K.rnd(s > 0 and 7 or 8)
		local cx = s * 42
		local y = 0
		for i = 1, 5 do
			local w = 14 - i * 1.6 + R:NextNumber(-1, 1)
			local h = 5 + R:NextNumber(0, 1.5)
			local col = (if i % 2 == 0 then C.Sand else C.SandL):Lerp(C.SandD, R:NextNumber(0, 0.4))
			P(gate, "RockLayer", V(w, h, w * 0.9), K.at(cx + R:NextNumber(-1, 1), y + h / 2, 50 + R:NextNumber(-1, 1), R:NextNumber(-12, 12)), col, Mt.Sandstone)
			y += h - 0.3
		end
		K.rocks(gate, cx + s * 9, 44, 6, 80 + s)
	end
	-- бревно-перемычка
	K.cyl(gate, "Lintel", 3, 90, K.at(0, 25.5, 50) * CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(0, 0, 0), C.Trunk, Mt.Wood)
	local lintel = gate:FindFirstChild("Lintel")
	lintel.CFrame = K.at(0, 25.5, 50) -- ось цилиндра X = вдоль ворот
	lintel.Size = V(92, 3, 3)
	for _, x in { -12, 12 } do
		P(gate, "Chain", V(0.2, 5, 0.2), K.at(x, 21.6, 50), C.MetalD, Mt.Metal, { nocol = true })
	end
	local ds = P(gate, "DropInSign", V(34, 8, 0.8), K.at(0, 15, 50), C.WoodD, M.Wood, { nocol = true })
	K.text(ds, Enum.NormalId.Front, "DROP IN", { font = Enum.Font.PermanentMarker, color = C.Cream, pad = 0.12 })
	K.text(ds, Enum.NormalId.Back, "RIDE ON", { font = Enum.Font.PermanentMarker, color = C.Cream, pad = 0.2 })
	-- дощатый стартовый помост
	P(gate, "StartBoards", V(76, 1, 22), K.at(0, 0.1, 46), C.Wood, M.Wood)
	P(gate, "StartEdge", V(76, 1.2, 1), K.at(0, -0.05, 57.2), C.WoodD, Mt.Wood)
	for _, x in { -21, -7, 7, 21 } do
		P(gate, "LaneLine", V(0.4, 0.06, 18), K.at(x, 0.62, 47), C.Cream, Mt.SmoothPlastic, { nocol = true })
	end
	-- трейл-указатели линий (стрелки на столбах)
	for i, L in K.LINES do
		local x = (i - 3) * 14
		P(gate, "TrailPost" .. i, V(0.9, 8, 0.9), K.at(x, 4, 37), C.WoodD, Mt.Wood)
		local yaw = math.deg(math.atan2(L.tx - x, 300)) -- стрелка смотрит вдоль своей линии
		local ar = P(gate, "TrailSign" .. i, V(9.5, 2.2, 0.4), K.at(x, 7.2, 37, -yaw), C.WoodL, M.Wood, { nocol = true })
		K.text2(ar, L.Name, { font = Enum.Font.GothamBlack, color = rgb(40, 28, 18), pad = 0.18 })
		P(gate, "TrailDot" .. i, V(1.8, 1.8, 0.5), K.at(x, 4.8, 36.6) * CFrame.Angles(0, 0, math.rad(45)), K.DIFF[L.Diff], Mt.SmoothPlastic, { nocol = true })
	end
	K.stringLights(gate, W(-36, 22, 50), W(36, 22, 50), 4)

	-- ── костёр ──
	local camp = K.model(root, "Campfire")
	local fc = K.at(-26, 0, -8)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		P(camp, "Stone", V(1.6, 1.1, 1.4), fc * CFrame.new(math.cos(a) * 3.2, 0.5, math.sin(a) * 3.2) * CFrame.Angles(0, a, 0.2), C.Rock:Lerp(C.RockD, (i % 3) / 3), Mt.Rock)
	end
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		P(camp, "Firewood", V(0.8, 0.8, 4), fc * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, a, math.rad(25)), C.Trunk, Mt.Wood, { nocol = true })
	end
	local ember = P(camp, "Embers", V(2.4, 0.5, 2.4), fc * CFrame.new(0, 0.4, 0), rgb(255, 110, 30), Mt.Neon, { nocol = true })
	local fire = Instance.new("Fire")
	fire.Size = 5
	fire.Heat = 6
	fire.Color = rgb(255, 140, 40)
	fire.SecondaryColor = rgb(255, 60, 20)
	fire.Parent = ember
	K.light(ember, "PointLight", rgb(255, 150, 70), 2, 22)
	for i = 0, 2 do
		local a = math.rad(200 + i * 70)
		local bc = fc * CFrame.new(math.cos(a) * 9, 0, math.sin(a) * 9)
		local log = K.cyl(camp, "LogBench", 7, 1.8, CFrame.new(bc.Position + V(0, 0.9, 0)) * CFrame.Angles(0, -a, 0), C.Trunk, Mt.Wood)
		log.CFrame = CFrame.new(bc.Position + V(0, 0.9, 0)) * CFrame.Angles(0, -a + math.pi / 2, 0)
		log.Size = V(7, 1.8, 1.8)
	end
	K.crate(camp, fc * CFrame.new(7, 0, 6), 2.4)
	K.barrel(camp, fc * CFrame.new(-7, 0, 6), C.Wood)

	-- ── бревенчатая хижина BIKES ──
	local function logCabin(name, cf, w, d, h, sign, signBg, signFg)
		local m = K.model(root, name)
		P(m, "Foundation", V(w + 2, 1, d + 2), cf * CFrame.new(0, 0.3, 0), C.Rock, Mt.Cobblestone)
		local logD = 1.6
		local rows = math.floor(h / logD)
		for r = 0, rows - 1 do
			local y = 0.8 + logD / 2 + r * logD
			local back = P(m, "Log", V(w + 2.4, logD, logD), cf * CFrame.new(0, y, d / 2), C.Trunk:Lerp(C.Wood, (r % 2) * 0.35), Mt.Wood, { shape = Enum.PartType.Cylinder })
			local _ = back
			for _, s in { -1, 1 } do
				local side = P(m, "Log", V(d + 2.4, logD, logD), cf * CFrame.new(s * w / 2, y + logD * 0.0, 0) * CFrame.Angles(0, math.pi / 2, 0), C.Trunk:Lerp(C.Wood, ((r + 1) % 2) * 0.35), Mt.Wood, { shape = Enum.PartType.Cylinder })
				local _ = side
				if r < rows then
					P(m, "LogFront", V((w - 12) / 2 + 1.2, logD, logD), cf * CFrame.new(s * (w / 2 - (w - 12) / 4 + 0.6), y, -d / 2), C.Trunk:Lerp(C.Wood, (r % 2) * 0.35), Mt.Wood, { shape = Enum.PartType.Cylinder })
				end
			end
			if r >= rows - 2 then
				P(m, "LogLintel", V(13, logD, logD), cf * CFrame.new(0, y, -d / 2), C.Trunk, Mt.Wood, { shape = Enum.PartType.Cylinder })
			end
		end
		local top = 0.8 + rows * logD
		local rise, over = 5, 2.2
		local halfD = d / 2 + over
		local slope = math.sqrt(halfD * halfD + rise * rise)
		local ang = math.atan2(rise, halfD)
		for _, s in { -1, 1 } do
			P(m, "Roof", V(w + 5, 0.7, slope), cf * CFrame.new(0, top + rise / 2, s * halfD / 2) * CFrame.Angles(s * ang, 0, 0), rgb(84, 70, 60), K.M.Shingle)
		end
		for _, s in { -1, 1 } do
			for _, zf in { -1, 1 } do
				P(m, "Gable", V(0.8, rise, d / 2), cf * CFrame.new(s * w / 2, top + rise / 2, zf * d / 4) * CFrame.Angles(0, if zf == 1 then math.pi else 0, 0), C.Wood, M.Wood, { cls = "WedgePart" })
			end
		end
		-- крыльцо с навесом
		P(m, "Porch", V(w + 2, 0.8, 7), cf * CFrame.new(0, 0.6, -d / 2 - 4), C.WoodL, M.Wood)
		for _, s in { -1, 1 } do
			P(m, "PorchPost", V(0.9, 9, 0.9), cf * CFrame.new(s * (w / 2), 5, -d / 2 - 7), C.Trunk, Mt.Wood)
		end
		P(m, "PorchRoof", V(w + 4, 0.5, 8), cf * CFrame.new(0, 9.8, -d / 2 - 4) * CFrame.Angles(math.rad(-12), 0, 0), rgb(84, 70, 60), K.M.Shingle)
		local sb = P(m, "Sign", V(math.min(w - 2, 18), 3.4, 0.6), cf * CFrame.new(0, 11.8, -d / 2 - 7.6), signBg, M.Wood)
		K.text(sb, Enum.NormalId.Front, sign, { font = Enum.Font.PermanentMarker, color = signFg, pad = 0.12 })
		local l = P(m, "PorchLight", V(0.8, 0.8, 0.8), cf * CFrame.new(0, 9.0, -d / 2 - 5), rgb(255, 210, 140), Mt.Neon, { nocol = true })
		K.light(l, "PointLight", rgb(255, 190, 120), 1.5, 16)
		local il = P(m, "InnerLight", V(1, 0.3, 1), cf * CFrame.new(0, top - 0.5, 0), rgb(255, 214, 160), Mt.Neon, { nocol = true })
		K.light(il, "PointLight", rgb(255, 200, 140), 1.2, w)
		return m
	end
	local bcf = K.face(84, 0, 12, 0, -10)
	local bikes = logCabin("Shop_Bikes", bcf, 26, 16, 11, "BIKES", C.WoodD, C.Orange)
	-- велосипеды на крыльце и внутри
	for i, id in { "Mossback", "Gravity", "Dusty" } do
		local b = K.bike(bikes, id, (bcf * CFrame.new(-8 + (i - 1) * 8, 0.8, 3)).Position, 0, 1.1)
		if b then
			local p = b:GetPivot()
			b:PivotTo(CFrame.new(p.Position) * (bcf - bcf.Position) * CFrame.Angles(0, math.rad(90), 0))
		end
	end
	for i, id in { "Rookie", "Sandstorm" } do
		local b = K.bike(bikes, id, (bcf * CFrame.new(-9 + (i - 1) * 18, 1.0, -11.5)).Position, 0, 1.1)
		if b then
			local p = b:GetPivot()
			b:PivotTo(CFrame.new(p.Position) * (bcf - bcf.Position) * CFrame.Angles(0, math.rad(90 + (i - 1.5) * 30), 0))
		end
	end
	K.zone(root, "Zone_Bikes", bcf * CFrame.new(0, 6, -14), V(22, 12, 9), "Bikes", "BIKES")

	-- ── торговый навес SHOP (Robux) ──
	local scf = K.face(62, 0, -36, 0, -10)
	local shop = K.model(root, "Shop_Robux")
	P(shop, "Deck", V(18, 0.8, 12), scf * CFrame.new(0, 0.4, 0), C.WoodL, M.Wood)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			K.cyl(shop, "Pole", 10, 0.9, scf * CFrame.new(sx * 8.4, 5, sz * 5.4), C.Trunk, Mt.Wood)
		end
	end
	for i = 0, 7 do
		P(shop, "Canvas", V(18 / 8, 0.3, 14), scf * CFrame.new(-9 + 18 / 16 + i * 18 / 8, 10.6, 0) * CFrame.Angles(math.rad(-8), 0, 0), if i % 2 == 0 then C.Red else C.Cream, Mt.Fabric)
	end
	P(shop, "Counter", V(13, 3.4, 2.2), scf * CFrame.new(0, 2.5, -3), C.WoodD, M.Wood)
	P(shop, "CounterTop", V(13.6, 0.4, 2.8), scf * CFrame.new(0, 4.4, -3), C.Wood, M.Wood)
	for i = -1, 1 do
		P(shop, "Gem", V(1.6, 1.6, 1.6), scf * CFrame.new(i * 3.6, 5.6, -3) * CFrame.Angles(math.rad(45), math.rad(45), 0), C.Green, Mt.Neon, { nocol = true })
	end
	local ssign = P(shop, "Sign", V(12, 3.4, 0.6), scf * CFrame.new(0, 13, -6.4), C.Gold, M.Wood)
	K.text(ssign, Enum.NormalId.Front, "SHOP", { font = Enum.Font.PermanentMarker, color = rgb(50, 30, 10), pad = 0.12 })
	for _, sx in { -1, 1 } do
		P(shop, "SignPost", V(0.5, 3, 0.5), scf * CFrame.new(sx * 5, 11.2, -6.4), C.Trunk, Mt.Wood)
	end
	K.crate(shop, scf * CFrame.new(-11, 0, -2), 2.6)
	K.barrel(shop, scf * CFrame.new(11, 0, -2), C.Red)
	K.zone(root, "Zone_Shop", scf * CFrame.new(0, 6, -9), V(16, 12, 7), "Shop", "SHOP")

	-- ── большая палатка LOCKER ──
	local lcf = K.face(-84, 0, 12, 0, -10)
	local tent = K.model(root, "Locker")
	local tw, td, th = 20, 16, 13
	P(tent, "Floor", V(tw + 2, 0.6, td + 2), lcf * CFrame.new(0, 0.3, 0), C.WoodL, M.Wood)
	local half = tw / 2
	local slope = math.sqrt(half * half + th * th)
	local ang = math.atan2(th, half)
	for _, s in { -1, 1 } do
		P(tent, "Canvas", V(slope, 0.4, td), lcf * CFrame.new(s * half / 2, th / 2 + 0.6, 0) * CFrame.Angles(0, 0, -s * ang), C.Canvas, Mt.Fabric)
	end
	P(tent, "BackWall", V(tw, th, 0.3), lcf * CFrame.new(0, th / 2 + 0.6, td / 2), C.Canvas:Lerp(C.StrawD, 0.25), Mt.Fabric, { cls = "Part" })
	-- задняя стенка-треугольник клиньями
	tent.BackWall:Destroy()
	for _, s in { -1, 1 } do
		P(tent, "BackGable", V(0.3, th, half), lcf * CFrame.new(s * half / 2, th / 2 + 0.6, td / 2) * CFrame.Angles(0, if s == 1 then -math.pi / 2 else math.pi / 2, 0), C.Canvas:Lerp(C.StrawD, 0.25), Mt.Fabric, { cls = "WedgePart" })
	end
	P(tent, "Ridge", V(td + 3, 0.7, 0.7), lcf * CFrame.new(0, th + 0.7, 0) * CFrame.Angles(0, math.pi / 2, 0), C.Trunk, Mt.Wood, { shape = Enum.PartType.Cylinder })
	for _, z in { -td / 2 - 1, td / 2 + 1 } do
		K.cyl(tent, "Pole", th + 1, 0.6, lcf * CFrame.new(0, (th + 1) / 2, z), C.Trunk, Mt.Wood)
	end
	-- откинутые полотна входа
	for _, s in { -1, 1 } do
		P(tent, "Flap", V(4, th * 0.8, 0.25), lcf * CFrame.new(s * 5.5, th * 0.4 + 0.6, -td / 2 - 0.4) * CFrame.Angles(0, s * math.rad(25), 0), C.Canvas:Lerp(C.Orange, 0.15), Mt.Fabric, { nocol = true })
	end
	P(tent, "Rack", V(12, 0.4, 2), lcf * CFrame.new(0, 7, 6), C.WoodD, Mt.Wood)
	for i = -2, 2 do
		K.cyl(tent, "Helmet", 1.4, 1.7, lcf * CFrame.new(i * 2.4, 8, 6), ({ C.Orange, C.Teal, C.Red, C.Yellow, C.Navy })[i + 3], Mt.SmoothPlastic, { nocol = true })
	end
	K.crate(tent, lcf * CFrame.new(-6, 0.6, 3), 2.6)
	K.crate(tent, lcf * CFrame.new(6, 0.6, 3), 2.6, C.Teal)
	local lsign = P(tent, "Sign", V(13, 3.2, 0.5), lcf * CFrame.new(0, 3.2, -td / 2 - 4.5) * CFrame.Angles(math.rad(-10), 0, 0), C.Teal, M.Wood)
	K.text(lsign, Enum.NormalId.Front, "LOCKER", { font = Enum.Font.PermanentMarker, color = C.White, pad = 0.12 })
	for _, sx in { -1, 1 } do
		P(tent, "SignLeg", V(0.5, 3.2, 0.5), lcf * CFrame.new(sx * 5, 1.2, -td / 2 - 4.3), C.Trunk, Mt.Wood)
	end
	local tl = P(tent, "Lantern", V(0.9, 1.2, 0.9), lcf * CFrame.new(0, th - 2, 0), rgb(255, 210, 140), Mt.Neon, { nocol = true })
	K.light(tl, "PointLight", rgb(255, 190, 120), 1.5, 18)
	K.zone(root, "Zone_Locker", lcf * CFrame.new(0, 6, -13), V(18, 12, 9), "Locker", "LOCKER")

	-- ── водонапорная башня-ориентир + табло ──
	local rec = K.model(root, "Records")
	local wcf = K.face(-58, 0, 36, 0, -40)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			P(rec, "Leg", V(1.2, 30, 1.2), wcf * CFrame.new(sx * 7, 15, sz * 7 + 4) * CFrame.Angles(sz * math.rad(4), 0, -sx * math.rad(4)), C.WoodD, Mt.Wood)
		end
	end
	for _, y in { 10, 20 } do
		P(rec, "Ring", V(15, 0.5, 0.5), wcf * CFrame.new(0, y, -3), C.Wood, Mt.Wood)
		P(rec, "Ring", V(15, 0.5, 0.5), wcf * CFrame.new(0, y, 11), C.Wood, Mt.Wood)
	end
	P(rec, "TankDeck", V(18, 0.8, 18), wcf * CFrame.new(0, 30, 4), C.WoodL, M.Wood)
	K.cyl(rec, "Tank", 12, 15, wcf * CFrame.new(0, 36.4, 4), C.Wood, M.Wood)
	for _, y in { 32, 36.4, 40.8 } do
		K.cyl(rec, "Hoop", 0.4, 15.3, wcf * CFrame.new(0, y, 4), C.MetalD, Mt.Metal, { nocol = true })
	end
	local cone = P(rec, "Cap", V(17, 0.6, 17), wcf * CFrame.new(0, 42.8, 4), rgb(84, 70, 60), K.M.Shingle)
	local _ = cone
	for i = 0, 5 do
		P(rec, "CapSeg", V(9.2, 5, 0.6), wcf * CFrame.new(0, 44.6, 4) * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(0, 0, -3.6) * CFrame.Angles(math.rad(-55), 0, 0), rgb(84, 70, 60), K.M.Shingle)
	end
	local tankSign = P(rec, "TankSign", V(11, 3, 0.4), wcf * CFrame.new(0, 37, -3.6), C.Cream, M.Wood, { nocol = true })
	K.text(tankSign, Enum.NormalId.Front, "RED RIDGE CAMP", { font = Enum.Font.PermanentMarker, color = C.SandD, pad = 0.12 })
	K.board(root, "LeaderBoard", wcf * CFrame.new(0, 0, -4), 22, "TOP RIDERS", C.Gold, "timber", { header = "TOP RIDERS", headerBg = C.Gold, lift = 9 })
	K.board(root, "TopSpenders", K.face(-88, 0, 26, 0, -40), 16, "TOP SPENDERS", rgb(120, 255, 140), "timber", { header = "TOP SPENDERS", headerBg = C.Green, lift = 4 })
	K.board(root, "MostPlayed", K.face(-108, 0, 10, 0, -40), 16, "MOST PLAYED", C.Yellow, "timber", { header = "MOST PLAYED", headerBg = C.Yellow, lift = 4 })
	K.rocks(rec, -96, 32, 7, 91, C.Sand, Mt.Sandstone)

	-- ── пьедесталы-скалы ──
	local hof = K.model(root, "HallOfFame")
	local hcf = K.face(-30, 0, 22, 0, -40)
	K.podium(hof, hcf, "stone")
	local hs = P(hof, "HofSign", V(14, 2.6, 0.5), hcf * CFrame.new(0, 9.6, 3.5), C.WoodD, M.Wood)
	K.text(hs, Enum.NormalId.Front, "HALL OF FAME", { font = Enum.Font.PermanentMarker, color = C.Gold, pad = 0.12 })
	for _, sx in { -1, 1 } do
		P(hof, "HofPost", V(0.7, 10.5, 0.7), hcf * CFrame.new(sx * 6.5, 5.2, 3.7), C.Trunk, Mt.Wood)
	end

	-- ── месa PREMIUM ──
	local prem = K.model(root, "PremiumBikes")
	prem.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local mcf = K.face(44, 0, 22, 44, -60)
	local RM = K.rnd(33)
	for i, l in { { 62, 1.4, 20 }, { 60, 1.2, 18.5 }, { 58.5, 1.0, 17.5 } } do
		P(prem, "MesaLayer", V(l[1], l[2], l[3]), mcf * CFrame.new(RM:NextNumber(-0.6, 0.6), (i - 0.5) * 1.15, 0), (if i % 2 == 0 then C.Sand else C.SandL):Lerp(C.SandD, 0.2 * i), Mt.Sandstone)
	end
	P(prem, "Steps", V(30, 1.2, 4), mcf * CFrame.new(0, 0.6, -10.5), C.SandL, Mt.Sandstone)
	for i, it in K.PREMIUM do
		local x = -21 + (i - 1) * 14
		K.premiumItem(prem, it, mcf * CFrame.new(x, 3.4, 1), "stone", { radius = 6, baseH = 1.4, scale = 1.5 })
	end
	for _, s in { -1, 1 } do
		K.cyl(prem, "BannerPole", 26, 1.2, mcf * CFrame.new(s * 30, 13, 8), C.Trunk, Mt.Wood)
	end
	local pbn = P(prem, "PremiumBanner", V(34, 5, 0.25), mcf * CFrame.new(0, 22, 8), C.Navy, Mt.Fabric, { nocol = true })
	K.text(pbn, Enum.NormalId.Front, "PREMIUM BIKES", { font = Enum.Font.GothamBlack, color = C.Gold, pad = 0.14 })
	K.cyl(prem, "BannerRope", 60, 0.2, mcf * CFrame.new(0, 24.8, 8) * CFrame.Angles(0, 0, math.pi / 2), rgb(60, 50, 40), Mt.Fabric, { nocol = true })
	prem.BannerRope.CFrame = mcf * CFrame.new(0, 24.8, 8)
	prem.BannerRope.Size = V(60, 0.2, 0.2)
	K.stringLights(prem, (mcf * CFrame.new(-30, 24.5, 7)).Position, (mcf * CFrame.new(30, 24.5, 7)).Position, 3)
	K.rocks(prem, 78, 32, 6, 95, C.Sand, Mt.Sandstone)

	-- ── фонари и гирлянды лагеря ──
	local deco = K.model(root, "Decor")
	for _, l in { { -11, -28 }, { 11, -28 }, { -11, 6 }, { 11, 6 }, { -44, -24 }, { 44, -2 } } do
		K.lamp(deco, l[1], l[2], rgb(255, 196, 120), 10)
	end
	K.stringLights(deco, W(-11, 9.6, 6), W(11, 9.6, 6), 2)
	K.stringLights(deco, W(-11, 9.6, -28), W(-44, 9.6, -24), 2)
	K.hayStack(deco, K.at(-50, 0, -40, 20))
	K.tires(deco, K.at(34, 0, -14), 3, 1.5)
	K.crate(deco, K.at(28, 0, 44), 2.6)
	K.barrel(deco, K.at(-30, 0, 44), C.Wood)
	K.bench(deco, K.face(14, 0, -40, 0, 0))

	-- ── природа: сосны леса + красные валуны каньона ──
	local nature = K.model(root, "Nature")
	K.forest(nature, 0, -60, 178, 150, 212, 7, 31, 28, 48)
	K.forest(nature, 0, -60, 178, -32, 30, 7, 32, 28, 48)
	K.pine(nature, -70, 46, 30, 701)
	K.pine(nature, 100, 34, 34, 702)
	K.pine(nature, -120, 0, 36, 703)
	K.pine(nature, 122, -8, 32, 704)
	for i, r in { { -60, 52, 7 }, { 64, 50, 8 }, { 112, -30, 9 }, { -112, -40, 8 }, { 20, -50, 5 } } do
		K.rocks(nature, r[1], r[2], r[3], 120 + i, C.Sand, Mt.Sandstone)
	end
end
