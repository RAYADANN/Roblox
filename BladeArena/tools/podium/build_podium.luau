-- BladeArena podium v2 (builder 27.11): сборка вариантов сцены подиума из меш-кита Blender (tools/podium/build_meshes.py).
-- Запуск в Edit (execute_luau): _G.PODIUM_BUILD("A") / ("B"). Кладёт ReplicatedStorage.Assets.VictoryStage_<tag>.
-- Координаты сцены: X вправо от камеры, Y вверх, +Z к камере; (0,0,0) = верх сцены под 1-м местом. WorldPivot = ORIGIN.
local RS = game:GetService("ReplicatedStorage")
local ORIGIN = CFrame.new(0, 2600, 2600)
local KIT = { A = 82954850214299, B = 128343345776800 }
local TEX = {
	confetti = "rbxassetid://106238368534394", -- T_KFX_Confetti2x2 (flipbook 2x2, белая)
	petal = "rbxassetid://105547995962576", -- T_KFX_Petal2x2
	star = "rbxassetid://74962855670752", -- T_KFX_StarHP
	spark = "rbxassetid://116547284796062", -- Tokens.Tex.spark
	glow = "rbxassetid://140482026363804", -- Tokens.Tex.glow
}
local hex = Color3.fromHex
local PLACE = {
	[1] = { metal = hex("#F2B437"), neon = hex("#FFC83A"), light = hex("#FFD27A") },
	[2] = { metal = hex("#C9D3E0"), neon = hex("#BFE4FF"), light = hex("#CFE8FF") },
	[3] = { metal = hex("#C7773A"), neon = hex("#FF8A3D"), light = hex("#FFB07A") },
}
local PODS = { [1] = { x = 0, h = 3.4 }, [2] = { x = -7.2, h = 2.5 }, [3] = { x = 7.2, h = 1.8 } }

local function L(x, y, z)
	return ORIGIN * CFrame.new(x, y, z)
end

local function mk(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local function part(parent, name, size, cf, color, mat, extra)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if extra then
		for k, v in extra do
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function holder(parent, name, cf, size)
	return part(parent, name, size or Vector3.new(0.4, 0.4, 0.4), cf, Color3.new(), nil, { Transparency = 1, CastShadow = false })
end

local function spot(parent, name, from, to, color, bright, range, angle, shadows)
	local h = holder(parent, name, CFrame.lookAt(from, to))
	mk("SpotLight", { Face = Enum.NormalId.Front, Color = color, Brightness = bright, Range = range, Angle = angle, Shadows = shadows or false }, h)
	return h
end

local function plight(parent, color, bright, range)
	return mk("PointLight", { Color = color, Brightness = bright, Range = range, Shadows = false }, parent)
end

local function ns(a, b)
	return NumberSequence.new(a, b)
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 0
	for k, v in props do
		if k == "EmitOnShow" or k == "EmitDelay" then
			e:SetAttribute(k, v)
		else
			e[k] = v
		end
	end
	e.Parent = parent
	return e
end

-- импорт кита: Open Cloud = поворот 180° вокруг вертикали + масштаб; маркеры *_MX/_MF/_MU (20 ед. Blender) дают базис
local function importKit(id)
	local m = game:GetObjects("rbxassetid://" .. id)[1]
	local mx, mf, mu
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name:match("_MX$") then
				mx = d.Position
			elseif d.Name:match("_MF$") then
				mf = d.Position
			elseif d.Name:match("_MU$") then
				mu = d.Position
			end
		end
	end
	local s = 20 / mx.Magnitude
	-- Blender +x → сцена +X, Blender -y (к камере) → сцена +Z, Blender z → сцена +Y
	local T = CFrame.fromMatrix(Vector3.zero, mx.Unit, mu.Unit, mf.Unit)
	local Ti = T:Inverse()
	local parts = {}
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") and not d.Name:match("_M[XFU]$") then
			local cf = Ti * d.CFrame
			local pos = cf.Position * s
			local rot = cf - cf.Position
			d.Size = d.Size * s
			d.CFrame = ORIGIN * (CFrame.new(pos) * rot)
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.DoubleSided = false
			parts[d.Name] = d
		end
	end
	return parts, m
end

local function style(p, color, mat, extra)
	p.Color = color
	p.Material = mat
	p.MaterialVariant = ""
	if extra then
		for k, v in extra do
			p[k] = v
		end
	end
end

-- общий: точки Spot1..3, Cam, конфетти/звёзды
local function common(model, cam)
	for i, pd in PODS do
		local s = part(model, "Spot" .. i, Vector3.new(2, 0.2, 2), L(pd.x, pd.h - 0.1, 0), Color3.new(), nil, { Transparency = 1, CastShadow = false })
		-- LookVector спота = +Z сцены (к камере)
		s.CFrame = CFrame.lookAt((L(pd.x, pd.h - 0.1, 0)).Position, (L(pd.x, pd.h - 0.1, 10)).Position)
	end
	part(model, "Cam", Vector3.new(1, 1, 1), CFrame.lookAt(L(cam.x, cam.y, cam.z).Position, L(0, cam.look, 0).Position), Color3.new(), nil, { Transparency = 1, CastShadow = false })
	model:SetAttribute("Fov", cam.fov)
end

local function lighting(model, cfg)
	local f = Instance.new("Folder")
	f.Name = "Lighting"
	for k, v in cfg.props do
		f:SetAttribute(k, v)
	end
	mk("Atmosphere", cfg.atmo, f).Name = "Atmosphere"
	local sky = mk("Sky", { StarCount = 3000, CelestialBodiesShown = true, SunAngularSize = 0, MoonAngularSize = 14 }, f)
	sky.Name = "Sky"
	mk("BloomEffect", cfg.bloom, f).Name = "Bloom"
	mk("ColorCorrectionEffect", cfg.cc, f).Name = "CC"
	f.Parent = model
end

-- нож из игры (Assets.Knives): Grip в pivot, остриё по −Z, толщина по X. center — середина ножа (мир), d — куда остриё,
-- плоской стороной к камере (+Z сцены)
local function knifeAt(name, length, center, d, parent)
	local src = RS.Assets.Knives:FindFirstChild(name)
	local k = src:Clone()
	local tip = k:FindFirstChild("Tip", true)
	local len = (tip and math.abs(tip.Position.Z) or 1) + 0.45
	k:ScaleTo(k:GetScale() * (length / len))
	local fwd = ORIGIN:VectorToWorldSpace(Vector3.new(0, 0, 1))
	local vZ = -d.Unit
	local vX = fwd
	local vY = vZ:Cross(vX)
	k:PivotTo(CFrame.fromMatrix(center - d.Unit * (length * 0.5 - 0.45 * length / len), vX, vY, vZ))
	for _, x in k:GetDescendants() do
		if x:IsA("BasePart") then
			x.Anchored = true
			x.CanCollide = false
			x.CanQuery = false
			x.CanTouch = false
		end
	end
	k.Parent = parent
	return k
end

-------------------------------------------------------------------------------------------------- A: НОЧНОЕ ДОДЗЁ
local function buildA()
	local model = Instance.new("Model")
	model.Name = "VictoryStage_A"
	local P, kit = importKit(KIT.A)
	local geo = Instance.new("Model")
	geo.Name = "Kit"
	for _, p in P do
		p.Parent = geo
	end
	kit:Destroy()
	geo.Parent = model

	local WOOD = hex("#3A261D")
	local WOOD_D = hex("#24170F")
	local STONE = hex("#4A4E57")
	local LACQ = hex("#1A1218")
	for i = 1, 3 do
		local c = PLACE[i]
		style(P["A_Pod" .. i .. "_Plinth"], STONE, Enum.Material.Slate)
		style(P["A_Pod" .. i .. "_Body"], LACQ, Enum.Material.SmoothPlastic, { Reflectance = 0.06 })
		style(P["A_Pod" .. i .. "_TrimLow"], c.metal, Enum.Material.Metal)
		style(P["A_Pod" .. i .. "_TrimTop"], c.metal, Enum.Material.Metal)
		style(P["A_Pod" .. i .. "_Studs"], c.metal, Enum.Material.Metal)
		style(P["A_Pod" .. i .. "_Cap"], hex("#2E3038"), Enum.Material.Slate)
		style(P["A_Pod" .. i .. "_Ring"], c.neon, Enum.Material.Neon, { CastShadow = false })
		style(P["A_Pod" .. i .. "_Plaque"], c.metal, Enum.Material.Metal)
		style(P["A_Pod" .. i .. "_PlaqueIn"], hex("#120E14"), Enum.Material.SmoothPlastic)
		style(P["A_Pod" .. i .. "_Num"], c.neon, Enum.Material.Neon, { CastShadow = false })
		plight(P["A_Pod" .. i .. "_Ring"], c.light, if i == 1 then 1.6 else 1.1, 9)
		plight(P["A_Pod" .. i .. "_Num"], c.light, 0.8, 4)
	end
	style(P.A_Posts, WOOD_D, Enum.Material.Wood)
	style(P.A_PostBases, STONE, Enum.Material.Slate)
	style(P.A_Beams, WOOD_D, Enum.Material.Wood)
	style(P.A_Shoji, hex("#2A1B14"), Enum.Material.Wood)
	style(P.A_Ranma, WOOD_D, Enum.Material.Wood)
	style(P.A_CenterWall, hex("#221C24"), Enum.Material.Plaster)
	style(P.A_MoonRing, hex("#5A1A18"), Enum.Material.Wood)
	style(P.A_MoonRingIn, hex("#D9A13A"), Enum.Material.Metal)
	style(P.A_FrontBeam, WOOD_D, Enum.Material.Wood)
	for k = 0, 3 do
		style(P["A_Chochin" .. k], hex("#B8321E"), Enum.Material.Neon, { CastShadow = false, Transparency = 0.05 })
		style(P["A_ChochinRibs" .. k], hex("#1A1210"), Enum.Material.SmoothPlastic)
		style(P["A_ChochinCaps" .. k], hex("#141012"), Enum.Material.Wood)
		plight(P["A_Chochin" .. k], hex("#FF7A3A"), 1.3, 13)
	end
	for k = 0, 1 do
		style(P["A_Toro" .. k], hex("#5B5F66"), Enum.Material.Rock)
		style(P["A_ToroGlow" .. k], hex("#FF9A3A"), Enum.Material.Neon, { CastShadow = false })
		plight(P["A_ToroGlow" .. k], hex("#FFA640"), 1.6, 11)
		style(P["A_Banner" .. k], hex("#8E1620"), Enum.Material.Fabric)
		style(P["A_BannerTrim" .. k], hex("#D9A13A"), Enum.Material.Metal)
		style(P["A_BannerDisc" .. k], hex("#141018"), Enum.Material.Fabric)
		style(P["A_BannerKnives" .. k], hex("#F2C25A"), Enum.Material.Metal)
		style(P["A_BannerRod" .. k], WOOD_D, Enum.Material.Wood)
		style(P["A_BannerFinials" .. k], hex("#D9A13A"), Enum.Material.Metal)
		style(P["A_Rack" .. k], hex("#2B1A14"), Enum.Material.Wood)
	end

	-- пол зала, сцена, ступени, дорожка
	local deco = Instance.new("Model")
	deco.Name = "Set"
	deco.Parent = model
	part(deco, "HallFloor", Vector3.new(120, 1, 80), L(0, -1.7, -10), hex("#1E1612"), Enum.Material.WoodPlanks)
	part(deco, "Stage", Vector3.new(50, 1.2, 22), L(0, -0.6, -3), hex("#3B2A22"), Enum.Material.WoodPlanks)
	part(deco, "StageEdge", Vector3.new(50.4, 0.25, 0.35), L(0, -0.12, 8.1), hex("#C9922E"), Enum.Material.Metal)
	part(deco, "Step1", Vector3.new(30, 0.6, 1.6), L(0, -0.9, 8.8), hex("#33241D"), Enum.Material.WoodPlanks)
	part(deco, "Step1Edge", Vector3.new(30.2, 0.12, 0.25), L(0, -0.63, 9.55), hex("#C9922E"), Enum.Material.Metal)
	part(deco, "Step2", Vector3.new(34, 0.6, 1.6), L(0, -1.5, 10.2), hex("#2C1F19"), Enum.Material.WoodPlanks)
	-- красная дорожка с золотой каймой под тремя пьедесталами
	part(deco, "Runner", Vector3.new(26, 0.06, 9.5), L(0, 0.03, 1.8), hex("#6E1219"), Enum.Material.Fabric)
	part(deco, "RunnerEdgeF", Vector3.new(26, 0.08, 0.22), L(0, 0.04, 6.45), hex("#C9922E"), Enum.Material.Fabric)
	part(deco, "RunnerEdgeB", Vector3.new(26, 0.08, 0.22), L(0, 0.04, -2.85), hex("#C9922E"), Enum.Material.Fabric)
	part(deco, "RunnerEdgeL", Vector3.new(0.22, 0.08, 9.5), L(-12.9, 0.04, 1.8), hex("#C9922E"), Enum.Material.Fabric)
	part(deco, "RunnerEdgeR", Vector3.new(0.22, 0.08, 9.5), L(12.9, 0.04, 1.8), hex("#C9922E"), Enum.Material.Fabric)
	-- бумага сёдзи (подсвечена изнутри тёплым) и лунное окно (холодный свет)
	for _, bx in { -26, -14, 14, 26 } do
		part(deco, "Paper", Vector3.new(11.6, 13.4, 0.1), L(bx, 7.45, -14.55), hex("#6A4A2E"), Enum.Material.Neon, { CastShadow = false })
	end
	for _, bx in { -26, -14, 14, 26 } do
		part(deco, "RanmaBack", Vector3.new(11.6, 4.2, 0.1), L(bx, 17.1, -14.4), hex("#2A1A12"), Enum.Material.Neon, { CastShadow = false })
	end
	local moon = part(deco, "MoonPaper", Vector3.new(0.1, 12.2, 12.2), L(0, 8.2, -14.35) * CFrame.Angles(0, math.rad(90), 0), hex("#6FA6D6"), Enum.Material.Neon, { Shape = Enum.PartType.Cylinder, CastShadow = false })
	mk("SurfaceLight", { Face = Enum.NormalId.Right, Color = hex("#8CC0FF"), Brightness = 1.4, Range = 16, Angle = 80 }, moon)
	part(deco, "MoonPaperL", Vector3.new(0.1, 12.2, 12.2), L(0, 8.2, -14.5) * CFrame.Angles(0, math.rad(90), 0), hex("#2A3D58"), Enum.Material.Neon, { Shape = Enum.PartType.Cylinder, CastShadow = false })
	part(deco, "UpperWall", Vector3.new(80, 6, 0.6), L(0, 22.5, -14.2), hex("#140E0C"), Enum.Material.Wood)
	part(deco, "Ceiling", Vector3.new(90, 0.6, 30), L(0, 22.8, -2), hex("#120C0A"), Enum.Material.WoodPlanks)

	-- трофеи: два больших ножа крест-накрест перед лунным окном + ножи на стойках
	local d45 = math.sqrt(0.5)
	knifeAt("Dragon", 11, L(0, 8.4, -12.9).Position, ORIGIN:VectorToWorldSpace(Vector3.new(-d45, d45, 0)), deco).Name = "TrophyKnifeL"
	knifeAt("Kunai", 11, L(0, 8.4, -12.7).Position, ORIGIN:VectorToWorldSpace(Vector3.new(d45, d45, 0)), deco).Name = "TrophyKnifeR"
	local rackKn = { { "Tanto", "Fang", "Hunter" }, { "TwinFang", "Tactical", "RoyalStiletto" } }
	for k, rx in { -22.5, 22.5 } do
		for j, zz in { 1.6, 2.8, 4.0 } do
			knifeAt(rackKn[k][j], 3.9, L(rx, zz + 0.42, -2.35).Position, ORIGIN:VectorToWorldSpace(Vector3.new(if k == 1 then 1 else -1, 0, 0)), deco).Name = "RackKnife"
		end
	end

	-- свет
	local fx = Instance.new("Model")
	fx.Name = "Lights"
	fx.Parent = model
	spot(fx, "Key", L(-9, 17, 15).Position, L(0, 5, 0).Position, hex("#FFE2B8"), 5, 45, 38, true)
	spot(fx, "Fill", L(10, 9, 18).Position, L(0, 4, 0).Position, hex("#8FA8FF"), 1.2, 40, 50, false)
	spot(fx, "RimL", L(-7, 13, -8).Position, L(0, 6, 0).Position, hex("#3FD8FF"), 7, 26, 40, false)
	spot(fx, "RimR", L(7, 13, -8).Position, L(0, 6, 0).Position, hex("#FF3B6B"), 7, 26, 40, false)
	spot(fx, "Pod2Key", L(-14, 15, 12).Position, L(-7.2, 4, 0).Position, hex("#FFE9D0"), 2.2, 40, 30, false)
	spot(fx, "Pod3Key", L(14, 15, 12).Position, L(7.2, 3.5, 0).Position, hex("#FFE9D0"), 2.2, 40, 30, false)

	-- частицы: угольки снизу, лепестки сверху, конфетти (залп + дождь), звёзды у победителя
	local emb = holder(fx, "Embers", L(0, 0.3, 0), Vector3.new(40, 0.2, 14))
	emitter(emb, { Texture = TEX.spark, Color = ColorSequence.new(hex("#FFB44A"), hex("#FF5A2A")), LightEmission = 1, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(0.5, 0.26), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(4, 6.5), Rate = 14, Speed = NumberRange.new(0.8, 2), SpreadAngle = Vector2.new(25, 25), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0.3, 0.4, 0), Drag = 0.4, RotSpeed = NumberRange.new(-60, 60) })
	local pet = holder(fx, "Petals", L(0, 19, -2), Vector3.new(44, 0.2, 16))
	emitter(pet, { Texture = TEX.petal, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(4, 8), Color = ColorSequence.new(hex("#FFD2E4"), hex("#FF9CC4")), Size = NumberSequence.new(0.38), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(7, 9), Rate = 7, Speed = NumberRange.new(1, 2), EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0.8, -0.6, 0.3), Drag = 0.6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-80, 80), LightInfluence = 0.4 })
	local conf = holder(fx, "Confetti", L(0, 16, 1), Vector3.new(22, 0.2, 6))
	local confCol = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("#FFD84A")), ColorSequenceKeypoint.new(0.33, hex("#FFFFFF")), ColorSequenceKeypoint.new(0.66, hex("#FF3B5C")), ColorSequenceKeypoint.new(1, hex("#FFB02E")) })
	emitter(conf, { Texture = TEX.confetti, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(8, 14), Color = confCol, Size = NumberSequence.new(0.32), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(4.5, 6), Rate = 16, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -3.2, 0), Drag = 0.9, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), LightInfluence = 0.25, LightEmission = 0.15 })
	local burst = holder(fx, "ConfettiBurst", L(0, 1.5, 6), Vector3.new(24, 0.2, 1))
	emitter(burst, { Texture = TEX.confetti, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(10, 16), Color = confCol, Size = NumberSequence.new(0.36), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(3.5, 5), Rate = 0, Speed = NumberRange.new(16, 26), SpreadAngle = Vector2.new(22, 22), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -9, 0), Drag = 1.6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260), LightInfluence = 0.25, LightEmission = 0.15, EmitOnShow = 90, EmitDelay = 0.35 })
	local stars = holder(fx, "WinnerStars", L(0, 7.5, 0.5), Vector3.new(5, 6, 2))
	emitter(stars, { Texture = TEX.star, Color = ColorSequence.new(hex("#FFE7A0")), LightEmission = 1, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new(0.05), Lifetime = NumberRange.new(0.6, 1), Rate = 5, Speed = NumberRange.new(0, 0.3), Rotation = NumberRange.new(0, 90), Shape = Enum.ParticleEmitterShape.Box })
	local haze = holder(fx, "FloorHaze", L(0, 0.6, -4), Vector3.new(46, 0.2, 14))
	emitter(haze, { Texture = TEX.glow, Color = ColorSequence.new(hex("#6C6AA8")), LightEmission = 0.2, LightInfluence = 0.3, Size = NumberSequence.new(9), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.88), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(6, 8), Rate = 3, Speed = NumberRange.new(0.2, 0.6), EmissionDirection = Enum.NormalId.Front, Rotation = NumberRange.new(0, 360) })

	common(model, { x = 0, y = 4.6, z = 34, look = 5.6, fov = 30 })
	lighting(model, {
		props = { ClockTime = 0.2, Brightness = 0.6, Ambient = hex("#2A2433"), OutdoorAmbient = hex("#2B3050"), ExposureCompensation = 0.1 },
		atmo = { Density = 0.33, Offset = 0, Color = hex("#3B3A5C"), Decay = hex("#1E1E33"), Glare = 0, Haze = 1.2 },
		bloom = { Intensity = 0.9, Size = 26, Threshold = 1.15 },
		cc = { Contrast = 0.12, Saturation = 0.1, Brightness = 0.02, TintColor = hex("#FFF2EA") },
	})
	model.WorldPivot = ORIGIN
	return model
end

-------------------------------------------------------------------------------------------------- B: НЕОНОВАЯ АРЕНА
local function buildB()
	local model = Instance.new("Model")
	model.Name = "VictoryStage_B"
	local P, kit = importKit(KIT.B)
	local geo = Instance.new("Model")
	geo.Name = "Kit"
	for _, p in P do
		p.Parent = geo
	end
	kit:Destroy()
	geo.Parent = model
	local GUN = hex("#262B36")
	local GUN_D = hex("#151821")
	local CYAN = hex("#19D9FF")
	local MAG = hex("#FF2D8A")
	for i = 1, 3 do
		local c = PLACE[i]
		style(P["B_Pod" .. i .. "_Base"], GUN_D, Enum.Material.Metal)
		style(P["B_Pod" .. i .. "_Body"], GUN, Enum.Material.DiamondPlate)
		style(P["B_Pod" .. i .. "_Top"], c.metal, Enum.Material.Metal, { Reflectance = 0.1 })
		style(P["B_Pod" .. i .. "_LedTop"], c.neon, Enum.Material.Neon, { CastShadow = false })
		style(P["B_Pod" .. i .. "_LedBase"], c.neon, Enum.Material.Neon, { CastShadow = false })
		style(P["B_Pod" .. i .. "_LedBars"], c.neon, Enum.Material.Neon, { CastShadow = false })
		style(P["B_Pod" .. i .. "_Panel"], hex("#07080C"), Enum.Material.Glass, { Reflectance = 0.2 })
		style(P["B_Pod" .. i .. "_Num"], c.neon, Enum.Material.Neon, { CastShadow = false })
		style(P["B_Pod" .. i .. "_Brackets"], c.neon, Enum.Material.Neon, { CastShadow = false })
		plight(P["B_Pod" .. i .. "_LedTop"], c.light, if i == 1 then 1.8 else 1.2, 10)
	end
	style(P.B_Dais, hex("#1B1F2A"), Enum.Material.Metal, { Reflectance = 0.08 })
	style(P.B_DaisStep, hex("#12151E"), Enum.Material.Metal)
	style(P.B_DaisRing, CYAN, Enum.Material.Neon, { CastShadow = false })
	style(P.B_DaisRing2, MAG, Enum.Material.Neon, { CastShadow = false })
	style(P.B_DaisLines, hex("#0F7C99"), Enum.Material.Neon, { CastShadow = false })
	style(P.B_Arch, hex("#1A1D26"), Enum.Material.Metal)
	style(P.B_ArchLed, MAG, Enum.Material.Neon, { CastShadow = false })
	style(P.B_SignBack, hex("#0E1018"), Enum.Material.SmoothPlastic)
	style(P.B_SignRing, hex("#FF2D55"), Enum.Material.Neon, { CastShadow = false })
	style(P.B_SignRing2, hex("#FFC23A"), Enum.Material.Neon, { CastShadow = false })
	style(P.B_SignKnives, CYAN, Enum.Material.Neon, { CastShadow = false })
	plight(P.B_SignKnives, CYAN, 1.5, 14)
	plight(P.B_SignRing, hex("#FF2D55"), 1.2, 14)
	for k = 0, 1 do
		style(P["B_ScreenFrames" .. k], hex("#1A1D26"), Enum.Material.Metal)
		style(P["B_Pyro" .. k], hex("#15171D"), Enum.Material.DiamondPlate)
	end
	style(P.B_TrussL, hex("#5A606C"), Enum.Material.Metal)
	style(P.B_TrussR, hex("#5A606C"), Enum.Material.Metal)
	style(P.B_TrussTop, hex("#5A606C"), Enum.Material.Metal)
	for k = 0, 3 do
		style(P["B_Spot" .. k], hex("#15171D"), Enum.Material.Metal)
		style(P["B_SpotLens" .. k], hex("#EAF6FF"), Enum.Material.Neon, { CastShadow = false })
	end

	local deco = Instance.new("Model")
	deco.Name = "Set"
	deco.Parent = model
	part(deco, "Floor", Vector3.new(220, 1, 160), L(0, -1.8, -30), hex("#0B0D15"), Enum.Material.SmoothPlastic, { Reflectance = 0.12 })
	-- LED-экраны: градиент «закат-неон» + сканлинии (SurfaceGui без света сцены)
	local function screen(name, size, cf, c0, c1)
		local s = part(deco, name, size, cf, hex("#05060A"), Enum.Material.SmoothPlastic, { CastShadow = false })
		local g = mk("SurfaceGui", { Face = Enum.NormalId.Back, LightInfluence = 0, Brightness = 1.6, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 8 }, s)
		local fr = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, g)
		mk("UIGradient", { Rotation = 90, Color = ColorSequence.new(c0, c1) }, fr)
		for j = 0, 11 do
			mk("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, j / 12), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0 }, fr)
		end
		return s
	end
	for k, sx in { -1, 1 } do
		for j = 0, 2 do
			local cx = sx * (15 + j * 6.2)
			local cz = -(13.5 - 1.5 + j * 1.8)
			local cf = L(cx, 7.2, cz + 0.35) * CFrame.Angles(0, sx * math.rad(14), 0)
			local c0 = if (j + k) % 2 == 0 then hex("#3A1D7A") else hex("#123E7A")
			screen("Screen", Vector3.new(5.3, 12.2, 0.1), cf, c0, hex("#0A0820"))
		end
	end
	-- трибуны в глубине: ярусы + неоновые кромки
	for t = 0, 5 do
		local z = -26 - t * 5
		local y = -1 + t * 3.2
		part(deco, "Tier", Vector3.new(130, 3.2, 5), L(0, y, z), hex("#0E1019"), Enum.Material.Concrete)
		part(deco, "TierLed", Vector3.new(130, 0.12, 0.12), L(0, y + 1.62, z + 2.5), if t % 2 == 0 then hex("#2A1F6A") else hex("#3A1240"), Enum.Material.Neon, { CastShadow = false })
	end
	-- «вспышки телефонов» на трибунах
	local crowd = holder(deco, "CrowdFlashes", L(0, 8, -38), Vector3.new(110, 14, 14))
	emitter(crowd, { Texture = TEX.glow, Color = ColorSequence.new(hex("#CFE8FF")), LightEmission = 1, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.7), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new(0.2), Lifetime = NumberRange.new(0.25, 0.5), Rate = 30, Speed = NumberRange.new(0, 0), Shape = Enum.ParticleEmitterShape.Box })

	local fx = Instance.new("Model")
	fx.Name = "Lights"
	fx.Parent = model
	spot(fx, "Key", L(-8, 17, 15).Position, L(0, 5, 0).Position, hex("#FFF0DC"), 5, 45, 36, true)
	spot(fx, "Fill", L(10, 8, 18).Position, L(0, 4, 0).Position, hex("#8F7CFF"), 1.3, 40, 50, false)
	spot(fx, "RimL", L(-8, 12, -7).Position, L(0, 6, 0).Position, CYAN, 8, 26, 40, false)
	spot(fx, "RimR", L(8, 12, -7).Position, L(0, 6, 0).Position, MAG, 8, 26, 40, false)
	spot(fx, "Pod2Key", L(-14, 15, 12).Position, L(-7.2, 4, 0).Position, hex("#E8F2FF"), 2.2, 40, 30, false)
	spot(fx, "Pod3Key", L(14, 15, 12).Position, L(7.2, 3.5, 0).Position, hex("#FFE9D8"), 2.2, 40, 30, false)
	-- световые столбы от прожекторов фермы (Beam с мягкой текстурой)
	local beamCols = { hex("#BFE9FF"), MAG, CYAN, hex("#FFD27A") }
	local targets = { -7.2, 0, 0, 7.2 }
	for k, sx in { -11, -5, 5, 11 } do
		local a0h = holder(fx, "BeamFrom", L(sx, 20.2, -3.6))
		local a1h = holder(fx, "BeamTo", L(targets[k], 0, 0.5))
		local a0 = mk("Attachment", {}, a0h)
		local a1 = mk("Attachment", {}, a1h)
		mk("Beam", { Attachment0 = a0, Attachment1 = a1, Texture = TEX.glow, TextureMode = Enum.TextureMode.Stretch, Color = ColorSequence.new(beamCols[k]), LightEmission = 1, LightInfluence = 0, Width0 = 1.2, Width1 = 6.5, FaceCamera = true, Segments = 6, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.6, 0.82), NumberSequenceKeypoint.new(1, 0.95) }) }, a0h)
	end
	-- пиро-фонтаны на тумбах
	for _, px in { -12.5, 12.5 } do
		local h = holder(fx, "Pyro", L(px, 1.0, 5.6))
		emitter(h, { Texture = TEX.spark, Color = ColorSequence.new(hex("#FFF2C0"), hex("#FF9A2E")), LightEmission = 1, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new(0), Lifetime = NumberRange.new(0.8, 1.3), Rate = 60, Speed = NumberRange.new(12, 18), SpreadAngle = Vector2.new(9, 9), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -22, 0), Drag = 0.6, Rotation = NumberRange.new(0, 360) })
		plight(h, hex("#FFB04A"), 1.6, 10)
	end
	local confCol = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("#19D9FF")), ColorSequenceKeypoint.new(0.33, hex("#FF2D8A")), ColorSequenceKeypoint.new(0.66, hex("#FFD84A")), ColorSequenceKeypoint.new(1, hex("#FFFFFF")) })
	for _, cx in { -12.5, 12.5 } do
		local h = holder(fx, "ConfettiCannon", L(cx, 1.2, 5.6) * CFrame.Angles(0, 0, math.rad(cx > 0 and 18 or -18)))
		emitter(h, { Texture = TEX.confetti, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(10, 16), Color = confCol, Size = NumberSequence.new(0.36), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(4, 5.5), Rate = 0, Speed = NumberRange.new(26, 34), SpreadAngle = Vector2.new(14, 14), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -8, 0), Drag = 1.5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260), LightInfluence = 0.2, LightEmission = 0.2, EmitOnShow = 70, EmitDelay = 0.35 })
	end
	local conf = holder(fx, "Confetti", L(0, 18, 1), Vector3.new(24, 0.2, 6))
	emitter(conf, { Texture = TEX.confetti, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(8, 14), Color = confCol, Size = NumberSequence.new(0.32), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(5, 6.5), Rate = 18, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -3, 0), Drag = 0.9, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), LightInfluence = 0.2, LightEmission = 0.2 })
	local stars = holder(fx, "WinnerStars", L(0, 7.5, 0.5), Vector3.new(5, 6, 2))
	emitter(stars, { Texture = TEX.star, Color = ColorSequence.new(hex("#FFE7A0")), LightEmission = 1, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new(0.05), Lifetime = NumberRange.new(0.6, 1), Rate = 5, Speed = NumberRange.new(0, 0.3), Rotation = NumberRange.new(0, 90), Shape = Enum.ParticleEmitterShape.Box })
	local haze = holder(fx, "FloorHaze", L(0, 0.5, 0), Vector3.new(30, 0.2, 14))
	emitter(haze, { Texture = TEX.glow, Color = ColorSequence.new(hex("#5B4DB8")), LightEmission = 0.3, LightInfluence = 0.2, Size = NumberSequence.new(10), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.86), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(6, 8), Rate = 3, Speed = NumberRange.new(0.2, 0.6), EmissionDirection = Enum.NormalId.Front, Rotation = NumberRange.new(0, 360) })

	common(model, { x = 0, y = 4.6, z = 34, look = 5.6, fov = 30 })
	lighting(model, {
		props = { ClockTime = 0.2, Brightness = 0.5, Ambient = hex("#1E2034"), OutdoorAmbient = hex("#1C2040"), ExposureCompensation = 0.1 },
		atmo = { Density = 0.3, Offset = 0, Color = hex("#2A2350"), Decay = hex("#14112A"), Glare = 0, Haze = 1.6 },
		bloom = { Intensity = 1.1, Size = 28, Threshold = 1.1 },
		cc = { Contrast = 0.14, Saturation = 0.18, Brightness = 0.02, TintColor = hex("#F4F0FF") },
	})
	model.WorldPivot = ORIGIN
	return model
end

_G.PODIUM_BUILD = function(tag)
	local m = if tag == "A" then buildA() else buildB()
	local assets = RS:FindFirstChild("Assets")
	local old = assets:FindFirstChild(m.Name)
	if old then
		old.Name = m.Name .. "_prev"
		old.Parent = nil -- не удаляем файлы; прежняя сборка уходит из места (place не сохраняется)
	end
	m.Parent = assets
	return m
end

--[[ Правки после первого просмотра (применены в Studio к ReplicatedStorage.Assets.VictoryStage_A/_B; перенести сюда при пересборке):
A: Lighting Ambient #6E5C7C, OutdoorAmbient #4E5480, Brightness 1 (сцена читается и до прогрузки локального света);
   Paper чередуются #4A3020/#3C2617, RanmaBack #1E120C, MoonPaper #3F6F9C, Runner #4E0D14, кайма #A87A26, баннеры #7A1420;
   ножи-трофеи 9 studs, перекрестье на высоте 11.2 (над головой победителя).
B: Lighting Ambient #4E4A74, OutdoorAmbient #40467A, Brightness 1; Beam Transparency 0.35→0.7→0.92; B_Pod1_Top #E0A530;
   знак (SignRing/Ring2/Knives/Back) ×0.72 и ниже на 1; ArchLed #B0206A.
VictoryStage (тест) = копия A. ]]
