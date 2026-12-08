-- BladeArena: билдер скинов куная v3.1 (handpaint). Запуск через execute_luau (Edit). Повторяем.
local RS = game:GetService("ReplicatedStorage")
local F = RS.Assets.KnifeFx
local OLD = F._old
local T = {
	SkinNebula = 91067628911561, SkinQuartz = 120105624201988, SkinWraith = 129801905650075, SkinStorm = 75744653882587, SkinJade = 85554787890573,
	IceSpike = 100259027779287, CardQuartz = 120240824319419, Fin = 101807703046677, Bolt = 126213659836741,
	Flame = 71447361515192, Twinkle = 138029307729314, Swirl = 129106178192907, SoftGlow = 125226045108208, Spark = 70516842399811, Glow = 102671505536522,
}
local function id(n) return "rbxassetid://" .. tostring(n) end
local V = Vector3.new
local RGB = Color3.fromRGB
local function NS(...) local a = {...}; local kp = {}
	for i = 1, #a, 2 do table.insert(kp, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(kp) end
local function CS(...) local a = {...}; local kp = {}
	for i = 1, #a, 2 do table.insert(kp, ColorSequenceKeypoint.new(a[i], a[i + 1])) end
	return ColorSequence.new(kp) end
-- архив v3.0
for _, n in {"NeonBloom", "MagmaCore", "QuartzWhite", "NebulaNight", "WraithFlame"} do
	local t = F:FindFirstChild(n)
	if t and t:GetAttribute("FxVersion") == 3 and not t:GetAttribute("Handpaint") then
		local dst = n .. "_v30"; if OLD:FindFirstChild(dst) then dst = dst .. "b" end
		t.Name = dst; t.Parent = OLD
	end
end
local function att(p, name, pos) local a = Instance.new("Attachment"); a.Name = name; a.Position = pos or Vector3.zero; a.Parent = p; return a end
local function card(p, name, tex, center, R, D, w, h, o)
	o = o or {}
	R = R.Unit; D = (D - R * D:Dot(R)).Unit
	local a0 = Instance.new("Attachment"); a0.Name = name .. "_A0"; a0.CFrame = CFrame.fromMatrix(center - D * h / 2, D, -R); a0.Parent = p
	local a1 = Instance.new("Attachment"); a1.Name = name .. "_A1"; a1.CFrame = CFrame.fromMatrix(center + D * h / 2, D, -R); a1.Parent = p
	local b = Instance.new("Beam"); b.Name = name
	b.Attachment0 = a0; b.Attachment1 = a1; b.Width0 = w; b.Width1 = w; b.Segments = 1; b.FaceCamera = false
	b.Texture = id(tex); b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1; b.TextureSpeed = 0
	b.LightInfluence = o.li or 0.35; b.LightEmission = o.le or 0; b.Brightness = o.br or 1
	b.Transparency = NumberSequence.new(0); b.Color = ColorSequence.new(Color3.new(1, 1, 1))
	for k, v in (o.attr or {}) do b:SetAttribute(k, v) end
	b.Parent = p
	return b
end
local function spike(p, name, tex, root, out, h, w, o)
	out = out.Unit
	local up = math.abs(out.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis
	local r1 = up:Cross(out).Unit
	local r2 = out:Cross(r1).Unit
	local c = root + out * h / 2
	card(p, name .. "a", tex, c, r1, -out, w, h, o)
	card(p, name .. "b", tex, c, r2, -out, w, h, o)
end
local function spawner(p, name, kind, perSec, props)
	local a = att(p, "FX_EA_" .. name, V(0, 0, 0.4))
	a:SetAttribute("Spawn", kind); a:SetAttribute("PerSec", perSec)
	local e = Instance.new("ParticleEmitter"); e.Name = "FX_E_" .. name; e.Rate = 0
	e.LightInfluence = 0; e.Speed = NumberRange.new(0); e.SpreadAngle = Vector2.new(180, 180)
	for k, v in props do e[k] = v end
	e.Parent = a
	return e
end
local function twinkle(p, name, kind, per, col, size)
	return spawner(p, name, kind, per, {
		Texture = id(T.Twinkle), Size = NS(0, 0, 0.3, size, 1, 0), Lifetime = NumberRange.new(0.4, 0.7),
		LightEmission = 1, Brightness = 4, Color = ColorSequence.new(col), Rotation = NumberRange.new(-20, 20),
		LockedToPart = true, ZOffset = 0.08, Transparency = NS(0, 0, 1, 0.1),
	})
end
-- аура по силуэту: короткие языки пламени рождаются по всей поверхности и уходят вверх (эталон Hypershot «Violet Flame»)
local function aura(p, per, c0, c1, c2, size, perEdge)
	local base = {
		Texture = id(T.Flame), Size = NS(0, size * 0.45, 0.35, size, 1, size * 0.25), Lifetime = NumberRange.new(0.25, 0.45),
		Speed = NumberRange.new(0.05), Acceleration = V(0, 1.1, 0), LightEmission = 1, Brightness = 3,
		Color = CS(0, c0, 0.35, c1, 1, c2), LockedToPart = false,
		Transparency = NS(0, 0.1, 0.6, 0.25, 1, 1), Rotation = NumberRange.new(-12, 12), ZOffset = 0.03,
	}
	spawner(p, "Aura", "all", per, base)
	local e = table.clone(base); e.Size = NS(0, size * 0.55, 0.35, size * 1.25, 1, size * 0.3)
	spawner(p, "AuraEdge", "edge", perEdge or per * 0.5, e)
end
local function glowLight(p, col, br)
	local la = att(p, "FX_LightAt", V(0, 0, 0.35))
	local l = Instance.new("PointLight"); l.Name = "FX_Light"; l.Color = col; l.Range = 2.6; l.Brightness = br or 1.2; l.Shadows = false
	l:SetAttribute("Flicker", 0.25); l.Parent = la
end
local function anim(p)
	local s = Instance.new("Script"); s.Name = "FX_Anim"; s.RunContext = Enum.RunContext.Client; s.Enabled = false
	s.Source = 'local body = script.Parent\nlocal ok, Runtime = pcall(require, game:GetService("ReplicatedStorage").Assets.KnifeFx.Runtime)\nif ok then Runtime.run(body, script:GetAttribute("KnifeFx") or body:GetAttribute("KnifeFxName")) end\n'
	s.Parent = p
end
local function tpl(name, disp, rarity, tex, glow, gem, pulse)
	local old = F:FindFirstChild(name); if old then old:Destroy() end
	local f = Instance.new("Folder"); f.Name = name
	f:SetAttribute("FxVersion", 3); f:SetAttribute("Handpaint", true); f:SetAttribute("DisplayName", disp); f:SetAttribute("Rarity", rarity)
	f:SetAttribute("SkinTexture", id(tex)); f:SetAttribute("GlowColor", glow); f:SetAttribute("GemColor", gem); f:SetAttribute("GlowPulse", pulse)
	return f
end

do -- 1. Quartz White (Rare): перламутр + золото, грани кристалла; кристаллы кружат, белые искры, светлая аура
	local f = tpl("QuartzWhite", "Quartz White", "Rare", T.SkinQuartz, RGB(150, 235, 255), RGB(255, 120, 180), 2.4)
	for i, z in {0.30, 0.43, 0.56} do
		local a = (i - 1) * 2.1
		spike(f, "FX_Crystal" .. i, T.CardQuartz, V(math.cos(a) * 0.21, math.sin(a) * 0.21, z - 0.06), V(0, 0, 1), 0.13, 0.045,
			{ attr = { Spin = 0.9, HingeP = V(0, 0, 0), HingeAxis = V(0, 0, 1), Bob = 0.012, Phase = i * 1.3 } })
	end
	for sx = -1, 1, 2 do
		spike(f, "FX_GuardQ" .. sx .. "_1", T.CardQuartz, V(0.07 * sx, 0.01, 0.15), V(0.9 * sx, 0.25, -0.5), 0.15, 0.05)
		spike(f, "FX_GuardQ" .. sx .. "_2", T.CardQuartz, V(0.06 * sx, -0.01, 0.13), V(0.7 * sx, -0.3, -0.75), 0.1, 0.04)
	end
	aura(f, 16, RGB(255, 255, 255), RGB(170, 230, 255), RGB(120, 140, 255), 0.07, 10)
	twinkle(f, "TwW", "all", 5, RGB(255, 255, 255), 0.11)
	twinkle(f, "TwG", "edge", 3, RGB(255, 215, 120), 0.09)
	local s0, s1 = att(f, "FX_Sweep_A0"), att(f, "FX_Sweep_A1")
	local b = Instance.new("Beam"); b.Name = "FX_Sweep"; b.Attachment0 = s0; b.Attachment1 = s1; b.FaceCamera = true
	b.Width0 = 0.09; b.Width1 = 0.09; b.Texture = id(T.SoftGlow); b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1
	b.LightEmission = 1; b.LightInfluence = 0; b.Brightness = 4; b.Transparency = NumberSequence.new(0.1); b.ZOffset = 0.05
	b.Color = ColorSequence.new(RGB(255, 250, 235)); b:SetAttribute("Sweep", 3.0); b.Parent = f
	glowLight(f, RGB(170, 230, 255), 1)
	anim(f); f.Parent = F
end
do -- 2. Nebula Night (Epic): космос; розовые ленты кружат вокруг клинка; звёзды; розово-фиолетовая аура
	local f = tpl("NebulaNight", "Nebula Night", "Epic", T.SkinNebula, RGB(255, 70, 200), RGB(255, 30, 50), 2.0)
	for i = 0, 1 do
		local ph = i * math.pi
		local a0 = att(f, "FX_Swirl" .. i .. "_A0"); a0.CFrame = CFrame.fromMatrix(V(0, 0, 0.1), V(math.cos(ph), math.sin(ph), 0), V(0, 0, 1))
		local a1 = att(f, "FX_Swirl" .. i .. "_A1"); a1.CFrame = CFrame.fromMatrix(V(0, 0, 0.68), V(math.cos(ph), math.sin(ph), 0), V(0, 0, 1))
		local b = Instance.new("Beam"); b.Name = "FX_Swirl" .. i; b.Attachment0 = a0; b.Attachment1 = a1
		b.CurveSize0 = 0.38; b.CurveSize1 = 0.26; b.Segments = 24; b.FaceCamera = true
		b.Width0 = 0.055; b.Width1 = 0.022; b.Texture = id(T.Swirl); b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1
		b.TextureSpeed = 0.9; b.LightEmission = 1; b.LightInfluence = 0; b.Brightness = 3.5
		b.Color = CS(0, RGB(255, 140, 235), 0.5, RGB(255, 60, 180), 1, RGB(190, 80, 255))
		b.Transparency = NS(0, 0.9, 0.12, 0.05, 0.85, 0.1, 1, 1)
		b:SetAttribute("Spin", 2.2); b:SetAttribute("HingeP", V(0, 0, 0)); b:SetAttribute("HingeAxis", V(0, 0, 1)); b:SetAttribute("Phase", 0)
		b.Parent = f
	end
	aura(f, 18, RGB(255, 190, 245), RGB(230, 70, 220), RGB(90, 40, 200), 0.075, 10)
	twinkle(f, "TwY", "all", 5, RGB(255, 236, 150), 0.12)
	twinkle(f, "TwP", "all", 4, RGB(255, 110, 220), 0.1)
	glowLight(f, RGB(255, 80, 210), 1.2)
	anim(f); f.Parent = F
end
do -- 3. Wraith Flame (Mythic): лаванда + бинты + розовые руны; фиолетовое пламя по силуэту; ледяные шипы
	local f = tpl("WraithFlame", "Wraith Flame", "Mythic", T.SkinWraith, RGB(255, 110, 235), RGB(190, 140, 255), 1.3)
	for sx = -1, 1, 2 do
		spike(f, "FX_Ice" .. sx .. "_1", T.IceSpike, V(0.08 * sx, 0, 0.14), V(1 * sx, 0.18, -0.7), 0.22, 0.07)
		spike(f, "FX_Ice" .. sx .. "_2", T.IceSpike, V(0.07 * sx, 0.02, 0.10), V(0.6 * sx, 0.35, -1), 0.15, 0.05)
		spike(f, "FX_Ice" .. sx .. "_3", T.IceSpike, V(0.05 * sx, 0, -0.56), V(0.8 * sx, 0, -0.6), 0.11, 0.04)
	end
	spike(f, "FX_Ice0", T.IceSpike, V(0, 0, -0.66), V(0, 0, -1), 0.12, 0.045)
	aura(f, 40, RGB(255, 210, 255), RGB(200, 80, 255), RGB(90, 20, 200), 0.1, 24)
	twinkle(f, "TwP", "blade", 3, RGB(255, 150, 240), 0.09)
	glowLight(f, RGB(200, 90, 255), 1.4)
	anim(f); f.Parent = F
end
do -- 4. Storm Gold (Legendary): тёмная эмаль + золото + нарисованные молнии; электрические дуги, искры, золотая аура
	local f = tpl("StormGold", "Storm Gold", "Legendary", T.SkinStorm, RGB(255, 220, 60), RGB(90, 210, 255), 0.8)
	for i = 1, 3 do
		local a0, a1 = att(f, "FX_Arc" .. i .. "_A0"), att(f, "FX_Arc" .. i .. "_A1")
		local b = Instance.new("Beam"); b.Name = "FX_Arc" .. i; b.Attachment0 = a0; b.Attachment1 = a1; b.FaceCamera = true; b.Segments = 10
		b.Width0 = 0.05; b.Width1 = 0.03; b.Texture = id(T.Bolt); b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1; b.TextureSpeed = 4
		b.LightEmission = 1; b.LightInfluence = 0; b.Brightness = 4; b.Color = CS(0, RGB(255, 255, 230), 1, RGB(255, 210, 60))
		b.Transparency = NS(0, 0.1, 1, 0.3); b:SetAttribute("Arc", 0.09); b.Enabled = false; b.Parent = f
	end
	spawner(f, "Sparks", "edge", 10, {
		Texture = id(T.Spark), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = NS(0, 0.02, 1, 0.008),
		Lifetime = NumberRange.new(0.15, 0.3), Speed = NumberRange.new(0.6, 1.2), Drag = 3, LightEmission = 1, Brightness = 4,
		Color = CS(0, RGB(255, 255, 230), 1, RGB(255, 190, 40)), LockedToPart = false, Transparency = NS(0, 0, 1, 1),
	})
	aura(f, 14, RGB(255, 250, 210), RGB(255, 200, 50), RGB(200, 90, 10), 0.07, 8)
	twinkle(f, "TwY", "all", 3, RGB(255, 236, 150), 0.1)
	glowLight(f, RGB(255, 210, 80), 1.3)
	anim(f); f.Parent = F
end
do -- 5. Jade Dragon (Legendary): нефрит + золотая чешуя; плавники дракона машут; зелёное пламя по силуэту
	local f = tpl("JadeDragon", "Jade Dragon", "Legendary", T.SkinJade, RGB(90, 255, 150), RGB(255, 200, 60), 1.6)
	local function fin(name, root, R, D, size, axis, amp)
		card(f, name, T.Fin, root + R.Unit * size * 0.44, R, D, size, size, { attr = { Flap = amp, FlapFreq = 0.45, HingeP = root, HingeAxis = axis, Phase = 0 } })
	end
	for sx = -1, 1, 2 do
		fin("FX_Fin" .. sx, V(0.07 * sx, 0, 0.13), V(sx, 0.25, -0.2), V(0, 0, -1), 0.26, V(0, 0, -sx), 0.2)
		fin("FX_FinS" .. sx, V(0.045 * sx, 0, -0.5), V(sx, 0.15, 0.1), V(0, 0, 1), 0.14, V(0, 0, -sx), 0.15)
	end
	aura(f, 26, RGB(220, 255, 220), RGB(70, 230, 130), RGB(10, 110, 70), 0.085, 14)
	twinkle(f, "TwG", "all", 3, RGB(255, 225, 120), 0.09)
	glowLight(f, RGB(90, 255, 150), 1.2)
	anim(f); f.Parent = F
end

-- витрина KunaiSkins
local applyClone = F.Apply:Clone(); applyClone.Name = "_ApplyTmp"; applyClone.Parent = F
local Apply = require(applyClone)
local order = {"QuartzWhite", "NebulaNight", "WraithFlame", "StormGold", "JadeDragon"}
local sc = workspace.VFX_Showcase.KunaiSkins
local res = {}
for i, n in order do
	local slot = sc:FindFirstChild("Slot" .. i)
	local k = slot and slot:FindFirstChild("Kunai")
	if k then
		table.insert(res, n .. "=" .. tostring(Apply.apply(k, n, {})))
		slot:SetAttribute("Skin", n)
		local l = slot.LabelAnchor.BillboardGui.TextLabel
		l.Text = i .. " " .. F[n]:GetAttribute("DisplayName") .. " · " .. F[n]:GetAttribute("Rarity")
	end
end
applyClone:Destroy()
return table.concat(res, ", ")
