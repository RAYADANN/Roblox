-- Билдер SkinReveal v3: ReplicatedStorage.Assets.Vfx.SkinReveal (ModuleScript + Scene) и витрина Workspace.VFX_Showcase.SkinReveal.
local RS = game:GetService("ReplicatedStorage")
local SRC = SRC_REVEAL_PLACEHOLDER
local T = { RayV = 107872163801340, StreakV = 132291317178581, Twinkle = 138029307729314, SoftGlow = 125226045108208, Glow = 102671505536522, Ring = 130334475672655 }
local function id(n) return "rbxassetid://" .. tostring(n) end
local V = Vector3.new
local RGB = Color3.fromRGB
local function NS(...) local a = {...}; local kp = {}
	for i = 1, #a, 2 do table.insert(kp, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(kp) end
local function NSE(...) local a = {...}; local kp = {}
	for i = 1, #a, 3 do table.insert(kp, NumberSequenceKeypoint.new(a[i], a[i + 1], a[i + 2])) end
	return NumberSequence.new(kp) end

local vfx = RS.Assets:FindFirstChild("Vfx") or Instance.new("Folder")
vfx.Name = "Vfx"; vfx.Parent = RS.Assets
local old = vfx:FindFirstChild("SkinReveal")
if old then old.Name = "SkinReveal_prev"; old.Parent = RS.Assets.KnifeFx._old end
local mod = Instance.new("ModuleScript"); mod.Name = "SkinReveal"; mod.Source = SRC

-- сцена в локальных координатах: центр (0,0,0), камера на +Z смотрит на -Z
local scene = Instance.new("Model"); scene.Name = "Scene"
local function part(name, size, cf, props)
	local p = Instance.new("Part"); p.Name = name; p.Size = size; p.CFrame = cf; p.Anchored = true; p.CanCollide = false; p.CanQuery = false
	p.CanTouch = false; p.CastShadow = false; p.Transparency = 1; p.Material = Enum.Material.SmoothPlastic
	for k, v in (props or {}) do p[k] = v end
	p.Parent = scene; return p
end
local center = part("Center", V(0.2, 0.2, 0.2), CFrame.new())
scene.PrimaryPart = center
part("CameraPoint", V(0.2, 0.2, 0.2), CFrame.lookAt(V(0, 0.4, 14), V(0, -0.2, 0)))
-- тёмный фон: Neon тёмного цвета не зависит от освещения карты
part("Backdrop", V(90, 60, 0.2), CFrame.new(0, 0, -16), { Transparency = 0, Material = Enum.Material.Neon, Color = RGB(8, 6, 20) })
-- мягкое свечение за ножом (bloom-пятно цвета редкости)
local bgp = part("GlowHolder", V(0.2, 0.2, 0.2), CFrame.new(0, 0, -3))
local g0 = Instance.new("Attachment"); g0.Name = "G0"; g0.CFrame = CFrame.fromMatrix(V(0, 5.5, 0), V(0, -1, 0), V(1, 0, 0)); g0.Parent = bgp
local g1 = Instance.new("Attachment"); g1.Name = "G1"; g1.CFrame = CFrame.fromMatrix(V(0, -5.5, 0), V(0, -1, 0), V(1, 0, 0)); g1.Parent = bgp
local bg = Instance.new("Beam"); bg.Name = "BackGlow"; bg.Attachment0 = g0; bg.Attachment1 = g1; bg.Width0 = 11; bg.Width1 = 11
bg:SetAttribute("W", 11); bg.FaceCamera = false; bg.Segments = 1; bg.Texture = id(T.SoftGlow); bg.TextureMode = Enum.TextureMode.Stretch; bg.TextureLength = 1
bg.LightEmission = 1; bg.LightInfluence = 0; bg.Brightness = 2.2; bg.Transparency = NumberSequence.new(0.25); bg.ZOffset = -1; bg.Parent = scene
-- (beam должен лежать в сцене: родитель — модель, вложения — на GlowHolder)
-- кольца-ореолы (еле заметные концентрические круги, как у Hypershot)
for i, r in {7, 10.5} do
	local a0 = Instance.new("Attachment"); a0.Name = "R" .. i .. "0"; a0.CFrame = CFrame.fromMatrix(V(0, r, 0), V(0, -1, 0), V(1, 0, 0)); a0.Parent = bgp
	local a1 = Instance.new("Attachment"); a1.Name = "R" .. i .. "1"; a1.CFrame = CFrame.fromMatrix(V(0, -r, 0), V(0, -1, 0), V(1, 0, 0)); a1.Parent = bgp
	local b = Instance.new("Beam"); b.Name = "Ring" .. i; b.Attachment0 = a0; b.Attachment1 = a1; b.Width0 = r * 2; b.Width1 = r * 2; b.FaceCamera = false
	b.Texture = id(T.Ring); b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1; b.LightEmission = 1; b.LightInfluence = 0
	b.Transparency = NumberSequence.new(0.9); b.Color = ColorSequence.new(RGB(150, 140, 255)); b.Segments = 1; b.Parent = scene
end
-- лучи: два слоя, вращаются навстречу; ширина и длина разные (крупные + тонкие)
local rng = Random.new(42)
for li, name in {"RaysA", "RaysB"} do
	local rp = part(name, V(0.2, 0.2, 0.2), CFrame.new(0, 0, -2 - li))
	local n = (li == 1) and 9 or 7
	for i = 1, n do
		local ang = (i / n) * math.pi * 2 + rng:NextNumber(-0.25, 0.25) + li * 0.3
		local dir = V(math.cos(ang), math.sin(ang), 0)
		local len = rng:NextNumber(16, 26)
		local w = (i % 3 == 0) and rng:NextNumber(0.4, 0.8) or rng:NextNumber(1.4, 3.2)
		local side = V(0, 0, 1):Cross(dir)
		local a0 = Instance.new("Attachment"); a0.Name = "A" .. i .. "0"; a0.CFrame = CFrame.fromMatrix(dir * 0.3, dir, side); a0.Parent = rp
		local a1 = Instance.new("Attachment"); a1.Name = "A" .. i .. "1"; a1.CFrame = CFrame.fromMatrix(dir * len, dir, side); a1.Parent = rp
		local b = Instance.new("Beam"); b.Name = "Ray" .. i; b.Attachment0 = a0; b.Attachment1 = a1
		b.Width0 = w * 0.25; b.Width1 = w; b.FaceCamera = false; b.Segments = 1
		b.Texture = id(T.RayV); b.TextureMode = Enum.TextureMode.Stretch; b.TextureLength = 1
		b.LightEmission = 1; b.LightInfluence = 0; b.Brightness = (li == 1) and 2 or 1.4
		b.Transparency = NumberSequence.new((li == 1) and 0.25 or 0.5); b.ZOffset = -0.5; b.Parent = rp
	end
end
-- поворотный стол (место ножа)
local turn = part("Turntable", V(0.2, 0.2, 0.2), CFrame.new(0, 0.3, 0)); turn:SetAttribute("KnifeScale", 0.16)
-- звёзды-вспышки, пыль, разлетающиеся штрихи
local stars = part("Stars", V(16, 9, 2), CFrame.new(0, 0.3, -1.5))
for i, sz in {1.1, 0.8, 0.55} do
	local e = Instance.new("ParticleEmitter"); e.Name = "Star" .. i; e.Texture = id(T.Twinkle)
	e.Rate = ({1.6, 2.6, 4})[i]; e.Lifetime = NumberRange.new(0.6, 1.2); e.Speed = NumberRange.new(0)
	e.Size = NSE(0, 0, 0, 0.35, sz, sz * 0.4, 1, 0, 0); e.Rotation = NumberRange.new(-15, 15)
	e.LightEmission = 1; e.LightInfluence = 0; e.Brightness = 3; e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume; e.Parent = stars
end
local dust = Instance.new("ParticleEmitter"); dust.Name = "Dust"; dust.Texture = id(T.Glow)
dust.Rate = 14; dust.Lifetime = NumberRange.new(1.5, 3); dust.Speed = NumberRange.new(0.1, 0.4); dust.Size = NSE(0, 0.1, 0.06, 1, 0, 0)
dust.Transparency = NS(0, 1, 0.2, 0.2, 1, 1); dust.LightEmission = 1; dust.LightInfluence = 0; dust.Brightness = 2
dust.Shape = Enum.ParticleEmitterShape.Box; dust.Parent = stars
local burst = Instance.new("ParticleEmitter"); burst.Name = "Burst"; burst.Texture = id(T.Twinkle); burst.Rate = 0
burst.Lifetime = NumberRange.new(0.5, 0.9); burst.Speed = NumberRange.new(0); burst.Size = NSE(0, 0, 0, 0.3, 0.7, 0.3, 1, 0, 0)
burst.LightEmission = 1; burst.LightInfluence = 0; burst.Brightness = 3; burst.Shape = Enum.ParticleEmitterShape.Box; burst.Parent = stars
-- штрихи: вылетают из центра в плоскости экрана
local sa = Instance.new("Attachment"); sa.Name = "StreakAt"; sa.CFrame = CFrame.fromMatrix(V(0, 0.3, -1), V(0, 0, 1), V(0, 1, 0)); sa.Parent = center
local st = Instance.new("ParticleEmitter"); st.Name = "Streaks"; st.Texture = id(T.StreakV)
st.Rate = 9; st.Lifetime = NumberRange.new(0.35, 0.6); st.Speed = NumberRange.new(16, 26); st.SpreadAngle = Vector2.new(0, 180)
st.EmissionDirection = Enum.NormalId.Top; st.Orientation = Enum.ParticleOrientation.VelocityParallel
st.Size = NSE(0, 0.06, 0.02, 1, 0.02, 0); st.Squash = NS(0, -3, 1, -3)
st.Transparency = NS(0, 1, 0.15, 0.1, 1, 1); st.LightEmission = 1; st.LightInfluence = 0; st.Brightness = 2.5; st.Parent = sa
-- подпись: имя + редкость
local la = part("LabelAnchor", V(0.2, 0.2, 0.2), CFrame.new(0, -3.4, 0))
local bb = Instance.new("BillboardGui"); bb.Name = "Label"; bb.Size = UDim2.fromScale(12, 2.2); bb.LightInfluence = 0; bb.AlwaysOnTop = true; bb.Parent = la
local function lbl(name, y, h, size, col, weight)
	local l = Instance.new("TextLabel"); l.Name = name; l.BackgroundTransparency = 1; l.Size = UDim2.fromScale(1, h); l.Position = UDim2.fromScale(0, y)
	l.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", weight); l.TextScaled = true; l.TextColor3 = col; l.Text = name
	local s = Instance.new("UIStroke"); s.Thickness = 2; s.Color = RGB(10, 6, 24); s.Parent = l
	l.Parent = bb; return l
end
lbl("Name", 0, 0.62, 1, RGB(255, 255, 255), Enum.FontWeight.ExtraBold)
lbl("Rarity", 0.62, 0.38, 1, RGB(200, 90, 255), Enum.FontWeight.Bold)
scene.Parent = mod
mod.Parent = vfx

-- витрина в Workspace: сцена + клиентский скрипт перебирает 5 скинов
local SC = workspace.VFX_Showcase
local wold = SC:FindFirstChild("SkinReveal"); if wold then wold:Destroy() end
local wf = Instance.new("Model"); wf.Name = "SkinReveal"
local POS = CFrame.new(0, 330, 0)
local cam = Instance.new("Part"); cam.Name = "CameraHere"; cam.Anchored = true; cam.CanCollide = false; cam.Transparency = 1; cam.Size = V(0.4, 0.4, 0.4)
cam.CFrame = POS * CFrame.lookAt(V(0, 0.4, 14), V(0, -0.2, 0)); cam.Parent = wf
local sc2 = Instance.new("Script"); sc2.Name = "ShowcaseLoop"; sc2.RunContext = Enum.RunContext.Client
sc2.Source = [[
-- Витрина: сцена SkinReveal по кругу показывает 5 скинов v3 (по 6 c). Камера: Workspace.VFX_Showcase.SkinReveal.CameraHere.
-- Атрибут Model.Lock = "<имя скина>" — остановиться на одном скине. Атрибут Model.TakeCamera = true — забрать камеру.
local RS = game:GetService("ReplicatedStorage")
local model = script.Parent
local ep = model:FindFirstChild("EditPreview"); if ep then ep:Destroy() end
local SkinReveal = require(RS:WaitForChild("Assets"):WaitForChild("Vfx"):WaitForChild("SkinReveal"))
local h = SkinReveal.show({ skin = "NebulaNight", cframe = CFrame.new(0, 330, 0), parent = model, camera = model:GetAttribute("TakeCamera") == true, bloom = model:GetAttribute("TakeCamera") == true })
local list = { "QuartzWhite", "NebulaNight", "NeonBloom", "MagmaCore", "WraithFlame" }
local i = 2
while model.Parent do
	task.wait(6)
	local lock = model:GetAttribute("Lock")
	if typeof(lock) == "string" and lock ~= "" then
		if model:GetAttribute("_shown") ~= lock then h:SetSkin(lock); model:SetAttribute("_shown", lock) end
	else
		i = i % #list + 1; h:SetSkin(list[i]); model:SetAttribute("_shown", list[i])
	end
end
]]
sc2.Parent = wf
wf:SetAttribute("Lock", ""); wf:SetAttribute("TakeCamera", false)
-- статичный предпросмотр для Edit: сцена + нож Nebula Night (в Play заменяется клиентским скриптом)
local prev = scene:Clone(); prev.Name = "EditPreview"; prev:PivotTo(POS); prev.Parent = wf
do
	local k = RS.Assets.Knives.Kunai:Clone(); k:ScaleTo(0.16)
	local tt = prev.Turntable.CFrame
	k:PivotTo(tt * CFrame.Angles(0, 0.6, 0) * CFrame.Angles(math.rad(-20), 0, math.rad(-35)))
	for _, p in k:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false end end
	k.Parent = prev
	local ac = RS.Assets.KnifeFx.Apply:Clone(); ac.Name = "_ApplyTmp2"; ac.Parent = RS.Assets.KnifeFx
	require(ac).apply(k, "NebulaNight", {}); ac:Destroy()
	prev.LabelAnchor.Label:FindFirstChild("Name").Text = "NEBULA NIGHT"; prev.LabelAnchor.Label.Rarity.Text = "Epic"
	for i, bm in prev.RaysA:GetChildren() do if bm:IsA("Beam") then bm.Color = ColorSequence.new(RGB(140, 60, 255)) end end
	for i, bm in prev.RaysB:GetChildren() do if bm:IsA("Beam") then bm.Color = ColorSequence.new(RGB(170, 90, 255)) end end
	prev.BackGlow.Color = ColorSequence.new(RGB(230, 40, 255))
end
wf.Parent = SC

-- ===== Доработки после первого просмотра (применены в Studio отдельными вызовами; для пересборки выполнить после блока выше) =====
-- 1) кольца-ореолы выключены (рамка текстуры читалась); BackGlow-луч выключен (жёсткие края) -> заменён частицей CoreGlow;
-- 2) нож крупнее (KnifeScale 0.2), камера ближе (z = 9); лучи: 35 % тонких ярких (0.5–1.0), остальные широкие мягкие (2.5–5.5);
-- 3) свет сцены: KeyLight (2.5,3,6) белый 3/16, RimLight (-1,-1,-3) маджента 4/9.
local function fix(scene)
	for _, n in {"Ring1", "Ring2"} do local r = scene:FindFirstChild(n); if r then r.Enabled = false end end
	scene.Turntable:SetAttribute("KnifeScale", 0.2)
	scene.BackGlow.Enabled = false
	local rng2 = Random.new(7)
	for li, n in {"RaysA", "RaysB"} do
		for _, bm in scene[n]:GetChildren() do if bm:IsA("Beam") then
			local thin = rng2:NextNumber() < 0.35
			local w = thin and rng2:NextNumber(0.5, 1.0) or rng2:NextNumber(2.5, 5.5)
			bm.Width0 = w * 0.2; bm.Width1 = w
			bm.Transparency = NumberSequence.new(thin and 0.15 or (li == 1 and 0.45 or 0.6))
		end end
	end
	local a = Instance.new("Attachment"); a.Name = "CoreAt"; a.Position = Vector3.new(0, 0.2, -2.5); a.Parent = scene.Center
	local e = Instance.new("ParticleEmitter"); e.Name = "CoreGlow"; e.Texture = "rbxassetid://125226045108208"
	e.Rate = 4; e.Lifetime = NumberRange.new(1.4, 1.8); e.Speed = NumberRange.new(0); e.Size = NumberSequence.new(9, 12)
	e.Transparency = NS(0, 1, 0.3, 0.5, 0.7, 0.5, 1, 1); e.LightEmission = 1; e.LightInfluence = 0; e.Brightness = 2; e.LockedToPart = true
	e.Rotation = NumberRange.new(0, 360); e.Color = ColorSequence.new(RGB(230, 40, 255)); e.ZOffset = -2; e.Parent = a
	scene.CameraPoint.CFrame = scene.Center.CFrame * CFrame.lookAt(Vector3.new(0, 0.3, 9), Vector3.new(0, -0.1, 0))
	local c = scene.Center.CFrame
	local function L(name, pos, col, br, range)
		local p = Instance.new("Part"); p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Transparency = 1; p.Size = Vector3.new(0.2, 0.2, 0.2)
		p.CFrame = c * CFrame.new(pos); local l = Instance.new("PointLight"); l.Color = col; l.Brightness = br; l.Range = range; l.Shadows = false; l.Parent = p; p.Parent = scene
	end
	L("KeyLight", Vector3.new(2.5, 3, 6), RGB(235, 230, 255), 3, 16)
	L("RimLight", Vector3.new(-1, -1, -3), RGB(230, 60, 255), 4, 9)
end
fix(mod.Scene); fix(wf.EditPreview)
wf.CameraHere.CFrame = CFrame.new(0, 330, 0) * CFrame.lookAt(Vector3.new(0, 0.3, 9), Vector3.new(0, -0.1, 0))

return "reveal ok"
