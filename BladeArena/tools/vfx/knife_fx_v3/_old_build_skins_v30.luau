-- BladeArena: билдер скинов куная v3 (vfx). Запуск через execute_luau (Edit). Повторяем: пересобирает шаблоны.
-- Старое (v2) уезжает в KnifeFx._old (*_v2), ничего не удаляется.
local RS = game:GetService("ReplicatedStorage")
local F = RS.Assets.KnifeFx
local OLD = F:FindFirstChild("_old")
local T = {
	SkinCosmic = 84049466759251, SkinBloom = 106513263316815, SkinWraith = 95205760007356,
	SkinMagma = 107135463088993, SkinQuartz = 108949465694962,
	Wing = 120477465920089, IceSpike = 83887483375627, CardQuartz = 104262018932725, Obsidian = 73939295821366,
	Butterfly = 102854011868395, Flame = 71447361515192, Petal = 97005051775777, Twinkle = 138029307729314,
	Swirl = 129106178192907, SoftGlow = 125226045108208, Spark = 70516842399811, Glow = 102671505536522,
}
local function id(n) return "rbxassetid://" .. tostring(n) end
local V = Vector3.new
local function NS(...) local a = {...}; local kp = {}
	for i = 1, #a, 2 do table.insert(kp, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(kp) end
local function NSE(...) local a = {...}; local kp = {}
	for i = 1, #a, 3 do table.insert(kp, NumberSequenceKeypoint.new(a[i], a[i + 1], a[i + 2])) end
	return NumberSequence.new(kp) end
local function CS(...) local a = {...}; local kp = {}
	for i = 1, #a, 2 do table.insert(kp, ColorSequenceKeypoint.new(a[i], a[i + 1])) end
	return ColorSequence.new(kp) end
local RGB = Color3.fromRGB

-- 1) архив v2 + новые модули
local SRC_RUNTIME, SRC_APPLY = ...  -- подставляются при запуске
if not OLD:FindFirstChild("Runtime_v2") then
	local r = F.Runtime:Clone(); r.Name = "Runtime_v2"; r.Parent = OLD
	local a = F.Apply:Clone(); a.Name = "Apply_v2"; a.Parent = OLD
end
for _, n in {"QuartzWhite", "CyanSurge", "GoldenGlint", "EmberBlaze", "VoidStorm"} do
	local t = F:FindFirstChild(n)
	if t and (t:GetAttribute("FxVersion") or 2) < 3 then
		if OLD:FindFirstChild(n .. "_v2") then OLD[n .. "_v2"]:Destroy() end -- (повторный запуск) — копия уже в архиве
		t.Name = n .. "_v2"; t.Parent = OLD
	end
end
F.Runtime.Source = SRC_RUNTIME
F.Apply.Source = SRC_APPLY
F:SetAttribute("FxVersion", 3)

-- 2) помощники
local function att(p, name, pos) local a = Instance.new("Attachment"); a.Name = name; a.Position = pos or Vector3.zero; a.Parent = p; return a end
-- плоская карточка-текстура: x картинки вдоль R, y картинки вдоль D (проверено: y = от Attachment0 к Attachment1, x=0 у +SecondaryAxis)
local function card(p, name, tex, center, R, D, w, h, o)
	o = o or {}
	R = R.Unit; D = (D - R * D:Dot(R)).Unit
	local a0 = Instance.new("Attachment"); a0.Name = name .. "_A0"; a0.CFrame = CFrame.fromMatrix(center - D * h / 2, D, -R); a0.Parent = p
	local a1 = Instance.new("Attachment"); a1.Name = name .. "_A1"; a1.CFrame = CFrame.fromMatrix(center + D * h / 2, D, -R); a1.Parent = p
	local b = Instance.new("Beam"); b.Name = name
	b.Attachment0 = a0; b.Attachment1 = a1; b.Width0 = w; b.Width1 = w; b.Segments = 1; b.FaceCamera = false
	b.Texture = id(tex); b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1; b.TextureSpeed = 0
	b.LightInfluence = 0; b.LightEmission = o.le or 0.25; b.Brightness = o.br or 1.4
	b.Transparency = NumberSequence.new(o.tr or 0); b.Color = ColorSequence.new(o.color or Color3.new(1, 1, 1))
	b.ZOffset = o.z or 0
	for k, v in (o.attr or {}) do b:SetAttribute(k, v) end
	b.Parent = p
	return b
end
-- шип/кристалл из двух скрещённых карточек: корень root, направление out, длина h, ширина w
local function spike(p, name, tex, root, out, h, w, o)
	out = out.Unit
	local up = math.abs(out.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis
	local r1 = up:Cross(out).Unit
	local r2 = out:Cross(r1).Unit
	local c = root + out * h / 2
	card(p, name .. "a", tex, c, r1, -out, w, h, o)
	card(p, name .. "b", tex, c, r2, -out, w, h, o)
end
local function spawner(p, name, kind, perSec, props, burst)
	local a = att(p, "FX_EA_" .. name, V(0, 0, 0.4))
	a:SetAttribute("Spawn", kind); a:SetAttribute("PerSec", perSec); if burst then a:SetAttribute("Burst", burst) end
	local e = Instance.new("ParticleEmitter"); e.Name = "FX_E_" .. name; e.Rate = 0; e.Enabled = true
	e.LightInfluence = 0; e.Speed = NumberRange.new(0); e.SpreadAngle = Vector2.new(180, 180)
	for k, v in props do e[k] = v end
	e.Parent = a
	return e
end
local function twinkle(p, name, kind, per, col, size)
	return spawner(p, name, kind, per, {
		Texture = id(T.Twinkle), Size = NS(0, 0, 0.35, size, 1, 0), Lifetime = NumberRange.new(0.35, 0.6),
		LightEmission = 1, Brightness = 2.5, Color = ColorSequence.new(col), Rotation = NumberRange.new(-20, 20),
		LockedToPart = true, ZOffset = 0.06, Transparency = NS(0, 0, 1, 0.1),
	})
end
local function anim(p)
	local s = Instance.new("Script"); s.Name = "FX_Anim"; s.RunContext = Enum.RunContext.Client; s.Enabled = false
	s.Source = 'local body = script.Parent\nlocal ok, Runtime = pcall(require, game:GetService("ReplicatedStorage").Assets.KnifeFx.Runtime)\nif ok then Runtime.run(body, script:GetAttribute("KnifeFx") or body:GetAttribute("KnifeFxName")) end\n'
	s.Parent = p
end
local function tpl(name, disp, rarity, tex, glow, gem, pulse)
	local old = F:FindFirstChild(name); if old then old:Destroy() end
	local f = Instance.new("Folder"); f.Name = name
	f:SetAttribute("FxVersion", 3); f:SetAttribute("DisplayName", disp); f:SetAttribute("Rarity", rarity)
	f:SetAttribute("SkinTexture", id(tex)); f:SetAttribute("GlowColor", glow); f:SetAttribute("GemColor", gem); f:SetAttribute("GlowPulse", pulse)
	return f
end

-- 3) СКИНЫ ------------------------------------------------------------------------------------
-- 3.1 Quartz White (Rare): белый кварц-мрамор с золотыми прожилками; парящие кристаллы; блик-проход
do
	local f = tpl("QuartzWhite", "Quartz White", "Rare", T.SkinQuartz, RGB(130, 230, 255), RGB(255, 120, 180), 2.6)
	local o = { le = 0.35, br = 1.3 }
	for i, z in {0.30, 0.43, 0.56} do
		local a = (i - 1) * 2.1
		local root = V(math.cos(a) * 0.2, math.sin(a) * 0.2, z - 0.05)
		local oo = table.clone(o); oo.attr = { Spin = 0.9, HingeP = V(0, 0, 0), HingeAxis = V(0, 0, 1), Bob = 0.012, Phase = i * 1.3 }
		spike(f, "FX_Crystal" .. i, T.CardQuartz, root, V(0, 0, 1), 0.1, 0.034, oo)
	end
	for sx = -1, 1, 2 do
		spike(f, "FX_GuardQ" .. sx .. "_1", T.CardQuartz, V(0.07 * sx, 0.01, 0.15), V(0.9 * sx, 0.25, -0.5), 0.12, 0.04, o)
		spike(f, "FX_GuardQ" .. sx .. "_2", T.CardQuartz, V(0.06 * sx, -0.01, 0.13), V(0.7 * sx, -0.3, -0.75), 0.08, 0.03, o)
	end
	twinkle(f, "TwW", "all", 3, RGB(255, 255, 255), 0.07)
	twinkle(f, "TwG", "edge", 2, RGB(255, 215, 120), 0.06)
	local s0, s1 = att(f, "FX_Sweep_A0"), att(f, "FX_Sweep_A1")
	local b = Instance.new("Beam"); b.Name = "FX_Sweep"; b.Attachment0 = s0; b.Attachment1 = s1; b.FaceCamera = true
	b.Width0 = 0.07; b.Width1 = 0.07; b.Texture = id(T.SoftGlow); b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1
	b.LightEmission = 1; b.LightInfluence = 0; b.Brightness = 3; b.Transparency = NumberSequence.new(0.15); b.ZOffset = 0.05
	b.Color = ColorSequence.new(RGB(255, 245, 225)); b:SetAttribute("Sweep", 3.4); b.Parent = f
	anim(f); f.Parent = F
end
-- 3.2 Nebula Night (Epic): галактика на корпусе, красное ядро, розовые энерголенты кружат вокруг клинка, мигающие звёзды
do
	local f = tpl("NebulaNight", "Nebula Night", "Epic", T.SkinCosmic, RGB(255, 70, 200), RGB(255, 30, 50), 2.2)
	for i = 0, 1 do
		local ph = i * math.pi
		local a0 = att(f, "FX_Swirl" .. i .. "_A0"); a0.CFrame = CFrame.fromMatrix(V(0, 0, 0.12), V(math.cos(ph), math.sin(ph), 0), V(0, 0, 1))
		local a1 = att(f, "FX_Swirl" .. i .. "_A1"); a1.CFrame = CFrame.fromMatrix(V(0, 0, 0.66), V(math.cos(ph), math.sin(ph), 0), V(0, 0, 1))
		local b = Instance.new("Beam"); b.Name = "FX_Swirl" .. i; b.Attachment0 = a0; b.Attachment1 = a1
		b.CurveSize0 = 0.32; b.CurveSize1 = 0.22; b.Segments = 24; b.FaceCamera = true
		b.Width0 = 0.03; b.Width1 = 0.012; b.Texture = id(T.Swirl); b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1
		b.TextureSpeed = 0.9; b.LightEmission = 1; b.LightInfluence = 0; b.Brightness = 2.2
		b.Color = CS(0, RGB(255, 120, 230), 0.5, RGB(255, 60, 170), 1, RGB(200, 70, 255))
		b.Transparency = NS(0, 0.9, 0.15, 0.15, 0.85, 0.2, 1, 1)
		b:SetAttribute("Spin", 2.2); b:SetAttribute("HingeP", V(0, 0, 0)); b:SetAttribute("HingeAxis", V(0, 0, 1)); b:SetAttribute("Phase", 0)
		b.Parent = f
	end
	twinkle(f, "TwY", "all", 3.5, RGB(255, 236, 150), 0.08)
	twinkle(f, "TwP", "all", 3.5, RGB(255, 110, 220), 0.065)
	spawner(f, "Dust", "edge", 4, {
		Texture = id(T.Glow), Size = NS(0, 0.018, 1, 0), Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(0.1, 0.25),
		LightEmission = 1, Brightness = 2, Color = CS(0, RGB(255, 140, 230), 1, RGB(140, 80, 255)), Drag = 2, LockedToPart = false,
		Transparency = NS(0, 0, 1, 1),
	})
	anim(f); f.Parent = F
end
-- 3.3 Neon Bloom (Legendary): тёмная основа + золотые рельефные цветы; неоновые крылья бабочки; бабочки, лепестки
do
	local f = tpl("NeonBloom", "Neon Bloom", "Legendary", T.SkinBloom, RGB(60, 255, 190), RGB(230, 60, 255), 1.8)
	local function wing(name, root, R, D, size, flapAxis, amp)
		local c = root + R.Unit * size * 0.44
		card(f, name, T.Wing, c, R, D, size, size, { le = 0.45, br = 1.6, attr = { Flap = amp, FlapFreq = 0.55, HingeP = root, HingeAxis = flapAxis, Phase = 0 } })
	end
	for sx = -1, 1, 2 do
		wing("FX_Wing" .. sx, V(0.07 * sx, 0, 0.13), V(sx, 0.22, -0.12), V(0, 0, -1), 0.3, V(0, 0, -sx), 0.32)
		wing("FX_WingS" .. sx, V(0.045 * sx, 0, -0.5), V(sx, 0.15, 0.1), V(0, 0, 1), 0.15, V(0, 0, -sx), 0.22)
	end
	spawner(f, "Butterflies", "all", 0.7, {
		Texture = id(T.Butterfly), Size = NSE(0, 0.05, 0.015, 1, 0.05, 0.015), Lifetime = NumberRange.new(1.6, 2.4),
		Speed = NumberRange.new(0.2, 0.35), Acceleration = V(0, 0.12, 0), Drag = 0.6, LightEmission = 0.8, Brightness = 2,
		Color = CS(0, RGB(80, 240, 255), 0.5, RGB(120, 255, 170), 1, RGB(240, 90, 255)), LockedToPart = false,
		Squash = NS(0, 0, 0.1, 0.8, 0.2, 0, 0.3, 0.8, 0.4, 0, 0.5, 0.8, 0.6, 0, 0.7, 0.8, 0.8, 0, 0.9, 0.8, 1, 0),
		Transparency = NS(0, 1, 0.1, 0, 0.8, 0, 1, 1), Rotation = NumberRange.new(-30, 30),
	})
	spawner(f, "Petals", "all", 1.6, {
		Texture = id(T.Petal), Size = NSE(0, 0.03, 0.01, 1, 0.025, 0.01), Lifetime = NumberRange.new(1, 1.6),
		Speed = NumberRange.new(0.08, 0.2), Acceleration = V(0, -0.1, 0), Drag = 1, LightEmission = 0.4, Brightness = 1.5,
		Color = CS(0, RGB(255, 225, 140), 1, RGB(255, 170, 230)), RotSpeed = NumberRange.new(-120, 120), Rotation = NumberRange.new(0, 360),
		LockedToPart = false, Transparency = NS(0, 1, 0.1, 0, 0.75, 0, 1, 1),
	})
	twinkle(f, "TwC", "all", 3, RGB(140, 255, 240), 0.06)
	anim(f); f.Parent = F
end
-- 3.4 Magma Core (Legendary): обсидиан с лавовыми трещинами; угли, языки жара по кромкам; обсидиановые шипы
do
	local f = tpl("MagmaCore", "Magma Core", "Legendary", T.SkinMagma, RGB(255, 130, 30), RGB(255, 220, 80), 0.9)
	for sx = -1, 1, 2 do
		spike(f, "FX_Obs" .. sx .. "_1", T.Obsidian, V(0.075 * sx, 0, 0.14), V(1 * sx, 0.12, -0.45), 0.17, 0.06, { le = 0.15, br = 1.2 })
		spike(f, "FX_Obs" .. sx .. "_2", T.Obsidian, V(0.05 * sx, 0.01, -0.52), V(0.5 * sx, 0.1, -1), 0.1, 0.04, { le = 0.15, br = 1.2 })
	end
	spawner(f, "Embers", "all", 6, {
		Texture = id(T.Spark), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = NS(0, 0.016, 1, 0.006),
		Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(0.3, 0.55), SpreadAngle = Vector2.new(70, 70),
		Acceleration = V(0, 0.9, 0), Drag = 1.2, LightEmission = 1, Brightness = 3,
		Color = CS(0, RGB(255, 240, 150), 0.4, RGB(255, 140, 30), 1, RGB(200, 40, 10)), LockedToPart = false,
		Transparency = NS(0, 0, 0.7, 0.1, 1, 1),
	})
	spawner(f, "Heat", "edge", 14, {
		Texture = id(T.Flame), Size = NS(0, 0.03, 0.4, 0.05, 1, 0.015), Lifetime = NumberRange.new(0.18, 0.3),
		Speed = NumberRange.new(0.03), Acceleration = V(0, 0.7, 0), LightEmission = 1, Brightness = 2.2,
		Color = CS(0, RGB(255, 230, 140), 0.5, RGB(255, 110, 20), 1, RGB(160, 20, 5)), LockedToPart = false,
		Transparency = NS(0, 0.2, 0.6, 0.35, 1, 1), Rotation = NumberRange.new(-12, 12), ZOffset = 0.02,
	})
	local l = Instance.new("PointLight"); l.Name = "FX_Light"; l.Color = RGB(255, 120, 40); l.Range = 3; l.Brightness = 1.2; l.Shadows = false
	l:SetAttribute("Flicker", 0.6)
	local la = att(f, "FX_LightAt", V(0, 0, 0.4)); l.Parent = la; la:SetAttribute("NoSpawn", true)
	anim(f); f.Parent = F
end
-- 3.5 Wraith Flame (Mythic): бело-лавандовый в бинтах, розовые руны; фиолетовое пламя облизывает силуэт; ледяные шипы
do
	local f = tpl("WraithFlame", "Wraith Flame", "Mythic", T.SkinWraith, RGB(255, 110, 235), RGB(190, 140, 255), 1.4)
	local o = { le = 0.4, br = 1.4 }
	for sx = -1, 1, 2 do
		spike(f, "FX_Ice" .. sx .. "_1", T.IceSpike, V(0.08 * sx, 0, 0.14), V(1 * sx, 0.18, -0.7), 0.2, 0.06, o)
		spike(f, "FX_Ice" .. sx .. "_2", T.IceSpike, V(0.07 * sx, 0.02, 0.10), V(0.6 * sx, 0.35, -1), 0.13, 0.045, o)
		spike(f, "FX_Ice" .. sx .. "_3", T.IceSpike, V(0.05 * sx, 0, -0.56), V(0.8 * sx, 0, -0.6), 0.09, 0.035, o)
	end
	spike(f, "FX_Ice0", T.IceSpike, V(0, 0, -0.66), V(0, 0, -1), 0.1, 0.04, o)
	local flame = {
		Texture = id(T.Flame), Size = NS(0, 0.035, 0.35, 0.075, 1, 0.02), Lifetime = NumberRange.new(0.22, 0.4),
		Speed = NumberRange.new(0.04), Acceleration = V(0, 0.9, 0), LightEmission = 1, Brightness = 2.4,
		Color = CS(0, RGB(255, 200, 255), 0.35, RGB(200, 80, 255), 1, RGB(90, 20, 200)), LockedToPart = false,
		Transparency = NS(0, 0.15, 0.6, 0.3, 1, 1), Rotation = NumberRange.new(-12, 12), ZOffset = 0.02,
	}
	spawner(f, "Flame", "all", 34, flame)
	local fe = table.clone(flame); fe.Size = NS(0, 0.04, 0.35, 0.09, 1, 0.025)
	spawner(f, "FlameEdge", "edge", 18, fe)
	twinkle(f, "TwP", "blade", 2, RGB(255, 150, 240), 0.06)
	anim(f); f.Parent = F
end

-- 4) витрина KunaiSkins: v3 на 5 слотов
local applyClone = F.Apply:Clone(); applyClone.Name = "_ApplyTmp"; applyClone.Parent = F
local Apply = require(applyClone)
local order = {"QuartzWhite", "NebulaNight", "NeonBloom", "MagmaCore", "WraithFlame"}
local res = {}
local sc = workspace:FindFirstChild("VFX_Showcase") and workspace.VFX_Showcase:FindFirstChild("KunaiSkins")
if sc then
	for i, n in order do
		local slot = sc:FindFirstChild("Slot" .. i)
		local k = slot and slot:FindFirstChild("Kunai")
		if k then
			local ok = Apply.apply(k, n, {})
			slot:SetAttribute("Skin", n)
			for _, d in slot:GetDescendants() do
				if d:IsA("TextLabel") then
					local tl = F[n]
					if d.Name:lower():find("rar") then d.Text = tl:GetAttribute("Rarity") elseif d.Name:lower():find("name") or d.Name:lower():find("title") then d.Text = tl:GetAttribute("DisplayName") end
				end
			end
			table.insert(res, n .. "=" .. tostring(ok))
		end
	end
end
applyClone:Destroy()
return "built: " .. table.concat(res, ", ")
