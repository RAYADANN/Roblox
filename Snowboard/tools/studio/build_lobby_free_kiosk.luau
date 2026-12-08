-- builder-free-kiosk (11.11): киоск FREE (доска Community «Snow Crew» за вступление в группу) у торца ряда лавок (за LOCKER, +X).
-- Запуск в Edit одним вызовом execute_luau. Повторный запуск пересобирает Lobby.FreeKiosk.
-- Снимок «до»: ServerStorage._Snapshots.lobby_free_before (Drift_B / Pine_M_Snow до сдвига). Откат: удалить Lobby.FreeKiosk, вернуть декор из снимка.
local CS = game:GetService("CollectionService")
local L = workspace.Lobby
local Y0 = 4880.9
local rgb = Color3.fromRGB
local M = Enum.Material
local SNOW = rgb(246, 250, 255)
local WOOD = { rgb(140, 90, 52), rgb(126, 80, 46), rgb(150, 98, 58) }
local RARE = rgb(56, 152, 255) -- Theme.Rarity.Rare
local LUCKY = "rbxasset://fonts/families/LuckiestGuy.json"

local P = Vector3.new(52, Y0, 12212)
local K = CFrame.lookAt(P, Vector3.new(30, Y0, 12170)) -- лицом к площади/спавну (~28° от ряда)
local function C(x, y, f) return K * CFrame.new(x, y, -f) end -- f>0 = к площади

local old = L:FindFirstChild("FreeKiosk")
if old then old:Destroy() end
local root = Instance.new("Model")
root.Name = "FreeKiosk"
local S = Instance.new("Model", root); S.Name = "Structure"
local D = Instance.new("Model", root); D.Name = "Dressing"
local rnd = Random.new(4242)

local function mk(parent, cls, props)
	local p = Instance.new(cls)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do p[k] = v end
	p.Parent = parent
	return p
end
local function nc(t) t.CanCollide = false; t.CastShadow = false; return t end
local function vcyl(h, d) return Vector3.new(h, d, d) end
local UP = CFrame.Angles(0, 0, math.pi / 2) -- цилиндр вертикально

-- ── настил, ступень ──
mk(S, "Part", { Name = "Deck", Size = Vector3.new(14, 0.7, 10), CFrame = C(0, 0.35, -0.5), Material = M.WoodPlanks, Color = rgb(112, 74, 46) })
mk(S, "Part", { Name = "Step", Size = Vector3.new(9, 0.4, 1.4), CFrame = C(0, 0.2, 5.1), Material = M.WoodPlanks, Color = rgb(128, 86, 52) })
mk(S, "Part", { Name = "DeckEdge", Shape = Enum.PartType.Cylinder, Size = Vector3.new(14.2, 0.75, 0.75), CFrame = C(0, 0.38, -5.45), Material = M.Wood, Color = WOOD[2], CanCollide = false })

-- ── пьедестал (основная Part стенда, тег FreeRewardKiosk) ──
local stand = mk(S, "Part", { Name = "KioskStand", Shape = Enum.PartType.Cylinder, Size = vcyl(2.8, 8.6), CFrame = C(0, 0.7 + 1.4, -1) * UP, Material = M.Wood, Color = rgb(126, 80, 46) })
CS:AddTag(stand, "FreeRewardKiosk")
for _, y in { 1.2, 3.0 } do mk(S, "Part", nc { Name = "StandBand", Shape = Enum.PartType.Cylinder, Size = vcyl(0.3, 8.8), CFrame = C(0, y, -1) * UP, Material = M.Wood, Color = rgb(88, 56, 34) }) end
mk(S, "Part", nc { Name = "StandSnow", Shape = Enum.PartType.Cylinder, Size = vcyl(0.45, 9.1), CFrame = C(0, 3.65, -1) * UP, Material = M.Snow, Color = SNOW })
for a = 0, 5 do
	local ang = a / 6 * math.pi * 2 + rnd:NextNumber(-0.3, 0.3)
	mk(D, "Part", nc { Name = "SnowLump", Shape = Enum.PartType.Ball, Size = Vector3.one * rnd:NextNumber(0.9, 1.4), CFrame = C(math.cos(ang) * 4.3, 3.7, -1 + math.sin(ang) * 4.3), Material = M.Snow, Color = SNOW })
end

-- ── светящийся диск (как витрины BOARDS, цвет Rare) ──
local dc = C(0, 0, -1)
mk(S, "Part", nc { Name = "DiscBase", Shape = Enum.PartType.Cylinder, Size = vcyl(0.9, 7.5), CFrame = dc * CFrame.new(0, 4.25, 0) * UP, Material = M.SmoothPlastic, Color = rgb(30, 26, 51) })
mk(S, "Part", nc { Name = "DiscRing", Shape = Enum.PartType.Cylinder, Size = vcyl(1.0, 6.0), CFrame = dc * CFrame.new(0, 4.3, 0) * UP, Material = M.Neon, Color = RARE })
local top = mk(S, "Part", nc { Name = "DiscTop", Shape = Enum.PartType.Cylinder, Size = vcyl(1.08, 4.25), CFrame = dc * CFrame.new(0, 4.34, 0) * UP, Material = M.Neon, Color = RARE:Lerp(Color3.new(1, 1, 1), 0.55), Transparency = 0.1 })
local pl = Instance.new("PointLight"); pl.Color = RARE; pl.Range = 14; pl.Brightness = 1.6; pl.Parent = top
mk(S, "Part", nc { Name = "Pool", Shape = Enum.PartType.Cylinder, Size = vcyl(0.08, 12), CFrame = C(0, 0.74, -1) * UP, Material = M.Neon, Color = RARE, Transparency = 0.86 })

-- ── доска-витрина Snow Crew ×2.0, вертикально, вращение ShowcaseSpin ──
local src = game.ReplicatedStorage.Assets.Boards.Community
local b = src:Clone()
b.Name = "Board_Community"
for _, d in b:GetDescendants() do
	if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end
end
b:ScaleTo(2.0)
local discTopY = (dc * CFrame.new(0, 4.34 + 0.54, 0)).Y
local half = 6.0437 -- половина длины ×2.0 (длина 6.04 × 2 / 2)
local center = Vector3.new(dc.X, discTopY + 1.8 + half, dc.Z)
-- нос (+Z) вверх, верх деки к площади
local rot = K.Rotation * CFrame.Angles(-math.pi / 2, 0, 0)
b:PivotTo(CFrame.new(center) * rot) -- pivot = центр низа ≈ центр (толщина мала)
local bcf = b:GetBoundingBox()
b:PivotTo(b:GetPivot() + (center - bcf.Position))
b:SetAttribute("BoardId", "Community")
b:SetAttribute("ShowcaseSpin", true)
b:SetAttribute("SpinCenter", center)
b:SetAttribute("SpinSpeed", 35)
b:SetAttribute("BobAmp", 0.4)
b.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
b.Parent = root

-- ── рама: столбы, балка, снег ──
local beamY = 24.4
for _, sx in { -1, 1 } do
	mk(S, "Part", { Name = "Post", Shape = Enum.PartType.Cylinder, Size = vcyl(beamY + 0.6 - 0.7, 1.25), CFrame = C(sx * 6.4, 0.7 + (beamY + 0.6 - 0.7) / 2, -1) * UP, Material = M.Wood, Color = rgb(110, 70, 40) })
	mk(D, "Part", nc { Name = "PostSnow", Shape = Enum.PartType.Ball, Size = Vector3.new(1.7, 1.2, 1.7), CFrame = C(sx * 6.4, beamY + 1.05, -1), Material = M.Snow, Color = SNOW })
	mk(D, "Part", nc { Name = "PostDrift", Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 1.3, 2.6), CFrame = C(sx * 6.4, 0.8, -1), Material = M.Snow, Color = SNOW })
end
mk(S, "Part", { Name = "Beam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(15.2, 1.15, 1.15), CFrame = C(0, beamY, -1), Material = M.Wood, Color = rgb(120, 76, 44) })
mk(D, "Part", nc { Name = "BeamSnow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(14.4, 0.75, 0.9), CFrame = C(0, beamY + 0.55, -1.05), Material = M.Snow, Color = SNOW })
local x = -6.9
while x <= 6.9 do
	local len = rnd:NextNumber(0.4, 1.3)
	mk(D, "CornerWedgePart", nc { Name = "Icicle", Size = Vector3.new(0.28, len, 0.28), CFrame = C(x, beamY - 0.5 - len / 2, -0.75) * CFrame.Angles(0, rnd:NextNumber(0, 6.28), math.pi), Material = M.Glass, Color = rgb(205, 238, 255), Transparency = 0.12, Reflectance = 0.1 })
	x += rnd:NextNumber(0.6, 1.2)
end

-- ── гирлянды: провис по балке + спирали по столбам ──
local bulbs = { rgb(90, 235, 110), rgb(255, 210, 60), rgb(255, 80, 90), rgb(80, 170, 255), rgb(255, 250, 235) }
local prev
for i = 0, 16 do
	local t = i / 16
	local p = C(-6.4 + 12.8 * t, beamY - 0.6 - 1.0 * (1 - (2 * t - 1) ^ 2), -0.35).Position
	if prev then mk(D, "Part", nc { Name = "Wire", Size = Vector3.new(0.08, 0.08, (p - prev).Magnitude), CFrame = CFrame.lookAt((prev + p) / 2, p), Material = M.SmoothPlastic, Color = rgb(30, 30, 30) }) end
	if i > 0 and i < 16 then mk(D, "Part", nc { Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.42, CFrame = CFrame.new(p - Vector3.new(0, 0.22, 0)), Material = M.Neon, Color = bulbs[i % 5 + 1] }) end
	prev = p
end
for _, sx in { -1, 1 } do
	local n = 0
	for y = 1.6, beamY - 1.2, 0.95 do
		n += 1
		local a = n * 1.15 + (sx > 0 and 0 or math.pi)
		mk(D, "Part", nc { Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.38, CFrame = C(sx * 6.4 + math.cos(a) * 0.72, y, -1 + math.sin(a) * 0.72), Material = M.Neon, Color = bulbs[n % 5 + 1] })
	end
end

-- ── табличка «JOIN GROUP = FREE BOARD» на цепях под балкой ──
local plankY = beamY - 2.6
local plank = mk(S, "Part", { Name = "SubSign", Size = Vector3.new(12.4, 3.2, 0.4), CFrame = C(0, plankY, -1), Material = M.WoodPlanks, Color = rgb(150, 98, 58), CanCollide = false })
for _, fr in { { 0, 1.7, 12.8, 0.25 }, { 0, -1.7, 12.8, 0.25 }, { -6.3, 0, 0.25, 3.6 }, { 6.3, 0, 0.25, 3.6 } } do
	mk(D, "Part", nc { Name = "SubFrame", Size = Vector3.new(fr[3], fr[4], 0.5), CFrame = C(fr[1], plankY + fr[2], -1), Material = M.SmoothPlastic, Color = rgb(60, 190, 90) })
end
mk(D, "Part", nc { Name = "SubSnow", Size = Vector3.new(12.6, 0.35, 0.6), CFrame = C(0, plankY + 1.95, -1), Material = M.Snow, Color = SNOW })
for _, sx in { -1, 1 } do mk(D, "Part", nc { Name = "Chain", Size = Vector3.new(0.12, 0.85, 0.12), CFrame = C(sx * 5, plankY + 2.0, -1), Material = M.Metal, Color = rgb(60, 56, 52) }) end
do
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.15
	g.Brightness = 1.3
	g.MaxDistance = 260
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.52)
	l.Size = UDim2.fromScale(0.9, 0.84)
	l.Text = "JOIN GROUP =\nFREE BOARD"
	l.TextScaled = true
	l.FontFace = Font.new(LUCKY)
	l.TextColor3 = Color3.new(1, 1, 1)
	l.LineHeight = 0.9
	l.Parent = g
	local gr = Instance.new("UIGradient"); gr.Rotation = 90; gr.Color = ColorSequence.new(rgb(255, 255, 240), rgb(255, 214, 90)); gr.Parent = l
	local st = Instance.new("UIStroke"); st.Color = rgb(52, 30, 14); st.Thickness = 5; st.Parent = l
	g.Parent = plank
end

-- ── объёмная надпись FREE (слои: лицо с градиентом + 3 слоя «экструзии» + тень), качание/пульс — скрипт KioskFx ──
local sign = Instance.new("Model", root); sign.Name = "FreeSign"
local signY = beamY + 0.6 + 3.3
local function layer(name, depth, dy, col, stroke, grad, bright)
	local p = mk(sign, "Part", nc { Name = name, Size = Vector3.new(15, 6.8, 0.1), CFrame = C(0, signY + dy, -0.35 - depth), Transparency = 1, CanQuery = false, CanTouch = false })
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.1
	g.Brightness = bright
	g.MaxDistance = 320
	g.ClipsDescendants = false
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	l.Size = UDim2.fromScale(0.86, 0.86)
	l.Text = "FREE"
	l.TextScaled = true
	l.FontFace = Font.new(LUCKY)
	l.TextColor3 = col
	l.Parent = g
	local u = Instance.new("UIScale"); u.Parent = l
	local st = Instance.new("UIStroke"); st.Color = stroke; st.Thickness = 9; st.LineJoinMode = Enum.LineJoinMode.Round; st.Parent = l
	if grad then
		local gr = Instance.new("UIGradient"); gr.Rotation = 90
		gr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(170, 255, 140)), ColorSequenceKeypoint.new(0.45, rgb(70, 225, 95)), ColorSequenceKeypoint.new(0.55, rgb(255, 222, 80)), ColorSequenceKeypoint.new(1, rgb(255, 176, 30)) })
		gr.Parent = l
		l.TextColor3 = Color3.new(1, 1, 1)
	end
	g.Parent = p
	return p
end
layer("Shadow", 0.62, -0.32, rgb(8, 34, 16), rgb(8, 34, 16), false, 0.6)
layer("Extrude3", 0.45, -0.22, rgb(18, 70, 32), rgb(18, 70, 32), false, 0.8)
layer("Extrude2", 0.30, -0.15, rgb(26, 92, 40), rgb(26, 92, 40), false, 0.9)
layer("Extrude1", 0.15, -0.075, rgb(36, 116, 50), rgb(36, 116, 50), false, 1.0)
local face = layer("Face", 0, 0, Color3.new(1, 1, 1), rgb(14, 66, 30), true, 1.5)
local gl = Instance.new("PointLight"); gl.Name = "Glow"; gl.Color = rgb(170, 255, 140); gl.Range = 16; gl.Brightness = 1.2; gl.Parent = face
sign.WorldPivot = C(0, beamY + 0.6, -0.6) -- шарнир на балке: качание вокруг низа надписи

-- ── антураж: подарки (кластер 3), мини-снеговик «Snow Crew», сугробы у стыков ──
local function gift(cf, s, col, rib)
	mk(D, "Part", { Name = "Gift", Size = s, CFrame = cf * CFrame.new(0, s.Y / 2, 0), Material = M.SmoothPlastic, Color = col })
	mk(D, "Part", nc { Name = "Ribbon", Size = Vector3.new(s.X + 0.06, s.Y + 0.06, 0.28), CFrame = cf * CFrame.new(0, s.Y / 2, 0), Material = M.Fabric, Color = rib })
	mk(D, "Part", nc { Name = "Ribbon", Size = Vector3.new(0.28, s.Y + 0.06, s.Z + 0.06), CFrame = cf * CFrame.new(0, s.Y / 2, 0), Material = M.Fabric, Color = rib })
	for _, sx in { -1, 1 } do mk(D, "Part", nc { Name = "Bow", Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.36, 0.36) * (s.Y / 1.4 + 0.4), CFrame = cf * CFrame.new(sx * 0.22 * s.X / 1.4, s.Y + 0.12, 0) * CFrame.Angles(0, 0, sx * 0.5), Material = M.Fabric, Color = rib }) end
end
gift(C(-4.6, 0.7, 2.6) * CFrame.Angles(0, math.rad(14), 0), Vector3.new(2.2, 1.9, 2.2), rgb(60, 190, 90), rgb(255, 214, 70))
gift(C(-2.9, 0.7, 3.4) * CFrame.Angles(0, math.rad(-22), 0), Vector3.new(1.5, 1.3, 1.5), rgb(220, 50, 60), rgb(255, 250, 240))
gift(C(-4.4, 2.6, 2.6) * CFrame.Angles(0, math.rad(40), 0), Vector3.new(1.1, 1.0, 1.1), RARE, rgb(255, 214, 70))
local sm = L.Decor:FindFirstChild("Snowman")
if sm then
	local c = sm:Clone()
	for _, d in c:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false end end
	c:ScaleTo(c:GetScale() * 0.55)
	c.Parent = D
	local cf, s = c:GetBoundingBox()
	local tgt = C(4.6, 0.7, 2.7) * CFrame.Angles(0, math.rad(-25), 0)
	c:PivotTo(tgt * CFrame.new(0, s.Y / 2, 0) * cf:ToObjectSpace(c:GetPivot()))
	c.Name = "MiniSnowman"
end
for _, sp in { { -7, -5.3, 2.2 }, { 7, -5.3, 2.4 }, { -7.2, 3.6, 1.6 }, { 7.3, 3.4, 1.7 }, { 0, -5.6, 2.0 }, { -3.6, -5.6, 1.6 }, { 3.8, -5.5, 1.7 } } do
	mk(D, "Part", nc { Name = "DeckDrift", Shape = Enum.PartType.Ball, Size = Vector3.new(sp[3] * 1.6, sp[3] * 0.7, sp[3] * 1.3), CFrame = C(sp[1], 0.3, sp[2]), Material = M.Snow, Color = SNOW })
end

-- ── скрипты: вращение доски (клон ShowcaseSpin) + качание/пульс FREE ──
local spin = L.Huts.ShowcaseSpin:Clone()
spin.Parent = root
local fx = Instance.new("Script")
fx.Name = "KioskFx"
fx.RunContext = Enum.RunContext.Client
fx.Source = [[
-- builder-free-kiosk: клиентская анимация надписи FREE (качание на балке + пульс масштаба/свечения). Ничего не реплицирует.
local RunService = game:GetService("RunService")
local root = script.Parent
local sign = root:WaitForChild("FreeSign")
local base = sign:GetPivot()
local scales, glow = {}, sign:FindFirstChild("Glow", true)
for _, d in sign:GetDescendants() do if d:IsA("UIScale") then table.insert(scales, d) end end
local t = 0
RunService.RenderStepped:Connect(function(dt)
	t += dt
	local cam = workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - base.Position).Magnitude > 260 then return end
	sign:PivotTo(base * CFrame.Angles(0, 0, math.sin(t * 1.3) * math.rad(2.5)) * CFrame.new(0, 0.12 * math.sin(t * 2.6), 0))
	local k = 0.5 + 0.5 * math.sin(t * 3.4)
	for _, u in scales do u.Scale = 1 + 0.06 * k end
	if glow then glow.Brightness = 0.9 + 0.8 * k end
end)
]]
fx.Parent = root
root.Parent = L
return root
