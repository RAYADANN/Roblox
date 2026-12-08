NEW = r'''
---------------------------------------------------------------- ВАРИАНТЫ 4b/4c/4d (направление «4: сахарная вата», выбор Daniil)
-- Общее: полупрозрачные нежные ForceField-меши розовый + голубой; частицы РОЖДАЮТСЯ НА ПОВЕРХНОСТИ меша (точка берётся из
-- той же формулы, что и меш) и идут от него: текут по ленте, «дышат» туда-обратно, отрываются волной.
local PINKF, BLUEF = rgb(255, 120, 205), rgb(140, 225, 255)
local function ffPart(st, key, name, col, tex, tr)
	local p = st.tpls:FindFirstChild(key .. "Template"):Clone()
	p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.ForceField; p.Color = col; p.TextureID = tex or ""; p.Transparency = tr; p.Archivable = false
	p.Parent = st.f
	return { p = p, key = key, mp = true }
end
local SPARK = { tex = M.TX.Sparkle, le = 1, size = NS({ { 0, 0 }, { 0.15, 0.075 }, { 1, 0 } }), tr = NS({ { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } }) }
local function spark(o) for k, v in SPARK do if o[k] == nil then o[k] = v end end return o end
local SPRK = function(o) o.tex = M.TX.Sprinkles; o.atlas = true; o.size = o.size or POP(0.055); o.rs = o.rs or { -400, 400 }; return o end
-- точка на «вате» (профиль оболочки Cloud): tau 0..1 вдоль ножа, th — угол, k — масштаб оболочки
local function floss(st, tau, th, k)
	local R = (prof(tau) * 1.25 + 0.04) * k * (math.sin(math.pi * tau) ^ 0.25)
	return V3(R * math.cos(th), R * 0.62 * math.sin(th), st.zP - 0.05 + tau * st.Lz), V3(math.cos(th), 0.62 * math.sin(th), 0).Unit
end

-- 4b «Ватная лента»: две пары лент-спиралей из той же «ваты» (розовая и голубая, ForceField) переплетены по всему ножу
-- и крутятся с разной скоростью — косички сходятся и расходятся. Посыпка рождается на розовой ленте и ТЕЧЁТ вдоль неё
-- к острию (скорость = касательная спирали), сахарные искры отрываются от голубой ленты наружу.
local F4b = {}
function F4b.build(st)
	st.Kr = 0.95
	st.rp = ffPart(st, "RibbonW", "RibbonPink", PINKF, M.TEX.CottonFF, -0.2)
	if not st.lite then st.rb = ffPart(st, "RibbonW", "RibbonBlue", BLUEF, nil, 0.1) end
	local function P(k, tau, spin, kr)
		local a = k * math.pi + tau * 2.6 * TAU + spin
		local R = (prof(tau) + 0.05) * st.Kr * kr
		return V3(R * math.cos(a), R * 0.8 * math.sin(a), st.zP - 0.04 + tau * st.Lz), V3(math.cos(a), 0.8 * math.sin(a), 0)
	end
	st.P = P
	src(st, "Flow", SPRK({ rate = 18, life = { 0.8, 1.1 }, speed = { 0.9, 1.2 }, spread = 6, drag = 1.4, acc = V3(0, -0.25, 0) }), function(s)
		local k, tau = rng:NextInteger(0, 1), rnd(0.03, 0.9)
		local p = P(k, tau, st.s1, 1); local p2 = P(k, tau + 0.01, st.s1, 1)
		return p, (p2 - p).Unit end)
	src(st, "FlowSpark", spark({ rate = 10, life = { 0.5, 0.7 }, col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, PINKF } }), speed = { 0.7, 0.9 }, spread = 8, drag = 1.5 }), function(s)
		local k, tau = rng:NextInteger(0, 1), rnd(0.05, 0.9)
		local p = P(k, tau, st.s1, 1); local p2 = P(k, tau + 0.01, st.s1, 1)
		return p, (p2 - p).Unit end)
	src(st, "TearOff", spark({ rate = 12, life = { 0.6, 0.9 }, col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, BLUEF } }), speed = { 0.35, 0.6 }, spread = 25, drag = 2, acc = V3(0, 0.2, 0) }), function(s)
		local k, tau = rng:NextInteger(0, 1), rnd(0.05, 0.95)
		local p, d = P(k + 0.5, tau, st.s2, 1.08); return p, d end)
	src(st, "Hearts", { tex = M.TX.Heart, rate = 0.9, life = { 1.2, 1.5 }, size = NS({ { 0, 0 }, { 0.2, 0.11 }, { 1, 0.07 } }),
		tr = NS({ { 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(255, 170, 220) } }), speed = { 0.25, 0.4 },
		spread = 20, drag = 1.5, acc = V3(0, 0.4, 0), rot = { -20, 20 }, le = 0.4, z = -0.1 }, function(s)
		local p, d = P(rng:NextInteger(0, 1), rnd(0.3, 0.7), st.s1, 1); return p, d end)
end
function F4b.step(st, t, dt)
	st.s1 = -t * TAU * 0.38
	st.s2 = math.pi / 2 - t * TAU * 0.22
	local b = math.sin(t * TAU / 2.6)
	place(st, st.rp, CFrame.new(0, 0, st.zP - 0.04) * CFrame.Angles(0, 0, st.s1), st.Kr * (1 + 0.03 * b), st.Kr * (1 + 0.03 * b), st.Lz)
	if st.rb then
		place(st, st.rb, CFrame.new(0, 0, st.zP - 0.04) * CFrame.Angles(0, 0, st.s2), st.Kr * 1.08 * (1 - 0.03 * b), st.Kr * 1.08 * (1 - 0.03 * b), st.Lz)
		st.rb.p.Transparency = 0.1 + 0.12 * b
	end
end

-- 4c «Дыхание ваты»: розовая и голубая оболочки (как в 4) глубоко «дышат» в противофазе, период 2.6 с.
-- Выдох: из поверхности голубой оболочки вылетает посыпка и искры. Вдох: искорки слетаются снаружи обратно в вату.
local F4c = {}
function F4c.build(st)
	st.Kc = 0.8
	st.cin = ffPart(st, "Cloud", "CloudIn", PINKF, M.TEX.CottonFF, -0.15)
	if not st.lite then st.cout = ffPart(st, "Cloud", "CloudOut", BLUEF, nil, 0.35) end
	st.exh = src(st, "Exhale", SPRK({ rate = 34, life = { 0.7, 0.9 }, speed = { 0.7, 1.0 }, spread = 15, drag = 2.6, acc = V3(0, -0.6, 0) }), function(s)
		local p, d = floss(st, rnd(0.08, 0.95), rnd(0, TAU), st.ko); return p, d end)
	st.exs = src(st, "ExhaleSpark", spark({ rate = 16, life = { 0.5, 0.7 }, col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, PINKF } }), speed = { 0.5, 0.8 }, spread = 20, drag = 2.4 }), function(s)
		local p, d = floss(st, rnd(0.08, 0.95), rnd(0, TAU), st.ko); return p, d end)
	st.inh = src(st, "Inhale", spark({ rate = 22, life = { 0.55, 0.65 }, col = CS({ { 0, BLUEF }, { 1, Color3.new(1, 1, 1) } }),
		tr = NS({ { 0, 1 }, { 0.35, 0.1 }, { 0.85, 0.1 }, { 1, 1 } }), speed = { 0.75, 0.85 }, spread = 4, drag = 0 }), function(s)
		local tau, th = rnd(0.08, 0.95), rnd(0, TAU)
		local p, d = floss(st, tau, th, st.ko * 1.6); return p, -d end)
end
function F4c.step(st, t, dt)
	local ph = t * TAU / 2.6
	local b = math.sin(ph)
	local db = math.cos(ph) -- > 0 — выдох (вата раздувается)
	local k1 = st.Kc * (1 + 0.09 * b)
	place(st, st.cin, CFrame.new(0, 0, st.zP - 0.05) * CFrame.Angles(0, 0, t * TAU * 0.08), k1, k1, st.Lz)
	st.ko = st.Kc * 1.13 * (1 + 0.11 * b)
	if st.cout then
		place(st, st.cout, CFrame.new(0, 0, st.zP - 0.08) * CFrame.Angles(0, 0, math.pi / 2 - t * TAU * 0.06), st.ko, st.ko, st.Lz + 0.06)
		st.cout.p.Transparency = 0.25 + 0.2 * (1 - b) * 0.5
	end
	st.exh.on = math.max(0, db) ^ 1.5; st.exs.on = st.exh.on
	st.inh.on = math.max(0, -db) ^ 1.5
end

-- 4d «Сахарный прилив»: вата (розовая + голубая) + по ней от навершия к острию бежит волна — два полупрозрачных
-- серпа-вихря (ForceField, розовый и голубой) крутятся на фронте волны, и из поверхности ваты на фронте выплёскивается
-- посыпка и искры. Каждые 1.8 с новая волна.
local F4d = {}
function F4d.build(st)
	st.Kc = 0.8
	st.cin = ffPart(st, "Cloud", "CloudIn", PINKF, M.TEX.CottonFF, -0.05)
	if not st.lite then st.cout = ffPart(st, "Cloud", "CloudOut", BLUEF, nil, 0.4) end
	st.vx = { ffPart(st, "Vortex", "SwirlPink", PINKF, M.TEX.CottonFF, -0.3) }
	if not st.lite then table.insert(st.vx, ffPart(st, "Vortex", "SwirlBlue", BLUEF, nil, -0.1)) end
	st.wave = src(st, "Wave", SPRK({ rate = 30, life = { 0.6, 0.85 }, speed = { 0.8, 1.2 }, spread = 12, drag = 2.8, acc = V3(0, -0.8, 0) }), function(s)
		local p, d = floss(st, math.clamp(st.wt + rnd(-0.03, 0.03), 0.02, 0.98), rnd(0, TAU), st.Kc * 1.1); return p, d + V3(0, 0, 0.7) end)
	st.waveS = src(st, "WaveSpark", spark({ rate = 16, life = { 0.45, 0.6 }, col = CS({ { 0, Color3.new(1, 1, 1) }, { 1, BLUEF } }), speed = { 0.6, 0.9 }, spread = 15, drag = 2.4 }), function(s)
		local p, d = floss(st, math.clamp(st.wt + rnd(-0.03, 0.03), 0.02, 0.98), rnd(0, TAU), st.Kc * 1.1); return p, d + V3(0, 0, 0.5) end)
	src(st, "Hearts", { tex = M.TX.Heart, rate = 0.8, life = { 1.2, 1.5 }, size = NS({ { 0, 0 }, { 0.2, 0.11 }, { 1, 0.07 } }),
		tr = NS({ { 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 } }), col = CS({ { 0, rgb(255, 110, 185) }, { 1, rgb(255, 170, 220) } }), speed = { 0.25, 0.4 },
		spread = 20, drag = 1.5, acc = V3(0, 0.4, 0), rot = { -20, 20 }, le = 0.4, z = -0.1 }, function(s)
		local p, d = floss(st, rnd(0.35, 0.6), rnd(0, TAU), st.Kc); return p, d end)
end
function F4d.step(st, t, dt)
	local b = math.sin(t * TAU / 2.6)
	local k1 = st.Kc * (1 + 0.04 * b)
	place(st, st.cin, CFrame.new(0, 0, st.zP - 0.05) * CFrame.Angles(0, 0, t * TAU * 0.08), k1, k1, st.Lz)
	if st.cout then
		local k2 = st.Kc * 1.13 * (1 - 0.035 * b)
		place(st, st.cout, CFrame.new(0, 0, st.zP - 0.08) * CFrame.Angles(0, 0, math.pi / 2 - t * TAU * 0.06), k2, k2, st.Lz + 0.06)
	end
	local u = (t / 1.8) % 1
	local wt = 0.04 + 0.92 * u
	st.wt = wt
	local vis = sm(u / 0.1) * (1 - sm((u - 0.85) / 0.15))
	local zc = st.zP - 0.05 + wt * st.Lz
	local R = (prof(wt) * 1.25 + 0.04) * st.Kc * 1.35 + 0.08
	for i, h in st.vx do
		local spin = (i == 1 and 1 or -1) * t * TAU * 1.3 + i * 2
		local tilt = CFrame.Angles(0, 0, i * 1.7 + t * 0.9) * CFrame.Angles(0.45, 0, 0)
		local Lz = 1.4 * R
		place(st, h, CFrame.new(0, 0, zc - 0.15 * Lz) * tilt * CFrame.Angles(0, 0, spin), R, R * 0.8, Lz)
		h.p.Transparency = (i == 1 and -0.3 or -0.1) + (1.3 - (i == 1 and -0.3 or -0.1)) * (1 - vis)
	end
	st.wave.on = vis; st.waveS.on = vis
end
'''
REPS = [
 # restore variant 4 (C) exactly as Daniil saw it (pass 1)
 ('st.cin = meshPart(st, "Floss", "Cloud", M.TEX.Floss, V3(1.05, 1.05, 1.05)); st.cin.p.Transparency = 0.3\n\tif not st.lite then st.cout = cloudPart(st, tpl, "Glow", rgb(255, 140, 215), M.TEX.CottonFF, 0) end',
  'st.cin = cloudPart(st, tpl, "CloudIn", rgb(255, 120, 205), M.TEX.CottonFF, -0.15)\n\tif not st.lite then st.cout = cloudPart(st, tpl, "CloudOut", rgb(140, 225, 255), nil, 0.35) end'),
 ('st.cout.p.Transparency = 0.1 + 0.15 * b', 'st.cout.p.Transparency = 0.3 + 0.12 * b'),
 ('local k2 = st.Kc * 1.2 * (1 - 0.035 * b)', 'local k2 = st.Kc * 1.13 * (1 - 0.035 * b)'),
 # templates & boxes
 ("M.BOX = { Cloud = Vector3.new(1.4582, 0.9441, 1.0) }", "M.BOX = { Cloud = Vector3.new(1.4582, 0.9441, 1.0), RibbonW = Vector3.new(0.8324, 0.9482, 1.0064), Vortex = Vector3.new(1.9655, 1.7935, 0.3728) }\n-- MeshPart-шаблоны (дети модуля): CloudTemplate (96035509841830), RibbonWTemplate (70452348955817), VortexTemplate (134868847396834)"),
 ("Cloud = Vector3.new(0.0083, 0.0342, 0.5) }", "Cloud = Vector3.new(0.0083, 0.0342, 0.5), RibbonW = Vector3.new(0, 0, 0.4988) }"),
 ("local VARS = { A = A, B = B, C = C }", NEW + "\nlocal VARS = { A = A, B = B, C = C, ['4b'] = F4b, ['4c'] = F4c, ['4d'] = F4d }"),
 ("Lz = zT - zP + 0.08, zL = -0.065, spin = 0, br = 1 }", "Lz = zT - zP + 0.08, zL = -0.065, spin = 0, br = 1, s1 = 0, s2 = 0, wt = 0, ko = 0.9, tpls = opts.tpls }"),
]
TAIL = r'''
local IS = game:GetService("InsertService")
for key, idm in pairs({ RibbonW = 70452348955817, Vortex = 134868847396834 }) do
	if not ms:FindFirstChild(key .. "Template") then
		local m = IS:LoadAsset(idm); local p = m:FindFirstChildWhichIsA("MeshPart", true)
		p.Name = key .. "Template"; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Transparency = 1
		p.CFrame = CFrame.new(0, 380, -140); p.Parent = ms; m:Destroy()
	end
end
local pd = workspace.VFX_Showcase.SugarRush_Mesh.PreviewDriver
pd.Source = pd.Source:gsub('cloudTemplate = tpl }', 'cloudTemplate = tpl, tpls = show.SugarRushMesh }')
-- новые слоты 4b/4c/4d справа от варианта 4 + продолжение фона
local show = workspace.VFX_Showcase.SugarRush_Mesh
local C0 = Vector3.new(0, 420, -140)
local function part(name, size, cf, col, parent)
	local p = Instance.new("Part"); p.Name = name; p.Size = size; p.CFrame = cf; p.Color = col; p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false; p.Parent = parent; return p
end
local function label(p, text)
	local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.CanvasSize = Vector2.new(p.Size.X * 50, p.Size.Y * 50); g.LightInfluence = 0; g.Parent = p
	local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1, 1); l.BackgroundTransparency = 1; l.TextColor3 = Color3.fromRGB(255, 236, 250)
	l.Font = Enum.Font.GothamBold; l.TextScaled = true; l.Text = text; l.TextStrokeTransparency = 0.4; l.Parent = g
end
if not show.Stage:FindFirstChild("Backdrop2") then
	part("Backdrop2", Vector3.new(22, 14, 1), CFrame.new(C0 + Vector3.new(28, 0, -4)), Color3.fromRGB(18, 16, 34), show.Stage)
end
local srcK = show.SlotC.Knife
local ang = math.rad(42); local d = Vector3.new(math.cos(ang), math.sin(ang), 0)
for _, s in { { "Slot4b", "4b", 19, "4b · Ватная лента" }, { "Slot4c", "4c", 26, "4c · Дыхание ваты" }, { "Slot4d", "4d", 33, "4d · Сахарный прилив" } } do
	local old = show:FindFirstChild(s[1]); if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = s[1]; m:SetAttribute("SRMVariant", s[2])
	local knife = srcK:Clone(); knife.Name = "Knife"
	local bf = knife.Body:FindFirstChild("SugarRushMesh"); if bf then bf:Destroy() end
	for _, a in knife.Body:GetChildren() do if a:IsA("Attachment") and a.Name:sub(1, 4) == "SRM_" then a:Destroy() end end
	local body = knife.Body
	local Y = Vector3.new(0, 0, 1); local X = Y:Cross(d)
	knife:PivotTo(CFrame.fromMatrix(C0 + Vector3.new(s[3], 0.6, 0), X, Y, d) * body.CFrame:ToObjectSpace(knife:GetPivot()))
	knife.Parent = m
	label(part("Label", Vector3.new(6.4, 0.9, 0.2), CFrame.new(C0 + Vector3.new(s[3], -2.7, -3.4)) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(18, 16, 34), m), s[4])
	m.Parent = show
end
local lc = show.SlotC:FindFirstChild("Label"); if lc then lc:FindFirstChildWhichIsA("SurfaceGui", true):FindFirstChildOfClass("TextLabel").Text = "4 · Сахарная вата + радуга ★" end
'''
