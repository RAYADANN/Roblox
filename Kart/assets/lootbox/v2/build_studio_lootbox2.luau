--!nonstrict
-- 3d-loot2 07.11: Studio-версия лутбокса v2 «Радужный ?-куб» (вариант A, временная до загрузки меша).
-- Пересобирает ReplicatedStorage.Assets.LootBox; старый шаблон уходит в ServerStorage._to_delete.
-- Корень = невидимый Part 3.8³; визуал = дети (Anchored, без коллизий/теней). Ребёнок "Panel" обязателен (WorldFx).
-- Радуга: полосы с атрибутом Hue, клиент (WorldFx) сдвигает оттенок только у видимых ящиков.
-- «?» = SurfaceGui + TextLabel FredokaOne (белый, фиолетовая обводка и тень) — без загрузок.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local assets = RS:FindFirstChild("Assets") or Instance.new("Folder")
assets.Name = "Assets"
assets.Parent = RS
local old = assets:FindFirstChild("LootBox")
if old then
	local bin = SS:FindFirstChild("_to_delete") or Instance.new("Folder")
	bin.Name = "_to_delete"
	bin.Parent = SS
	if old:GetAttribute("LootV2") then
		old:Destroy()
	else
		old.Name = "LootBox_v1_dark"
		old.Parent = bin
	end
end

local S, F, C = 3.8, 0.5, 0.78
local H = S / 2
local WHITE = Color3.fromRGB(250, 252, 255)
local Q_SHADOW = Color3.fromRGB(92, 31, 194)

local root = Instance.new("Part")
root.Name = "LootBox"
root.Size = Vector3.one * S
root.Transparency = 1
root.CFrame = CFrame.new()
root:SetAttribute("LootV2", true)

local function part(name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = root
	return p
end

-- core (обязательное имя Panel)
part("Panel", Vector3.one * (S - 0.5), CFrame.new(), WHITE)

-- 12 белых рёбер
local n = 0
for ax = 1, 3 do
	local o = {}
	for i = 1, 3 do
		if i ~= ax then table.insert(o, i) end
	end
	for _, s1 in { -1, 1 } do
		for _, s2 in { -1, 1 } do
			n += 1
			local p, sz = { 0, 0, 0 }, { F, F, F }
			p[o[1]], p[o[2]] = s1 * (H - F / 2), s2 * (H - F / 2)
			sz[ax] = S - 2 * C + 0.1
			part("Bar" .. n, Vector3.new(sz[1], sz[2], sz[3]), CFrame.new(p[1], p[2], p[3]), WHITE)
		end
	end
end

-- 8 белых углов + 4 студа сверху
n = 0
local co = H - C / 2 + 0.04
for _, x in { -1, 1 } do
	for _, y in { -1, 1 } do
		for _, z in { -1, 1 } do
			n += 1
			part("Corner" .. n, Vector3.one * C, CFrame.new(x * co, y * co, z * co), WHITE)
			if y > 0 then
				local st = part("Stud" .. n, Vector3.new(0.14, 0.44, 0.44),
					CFrame.new(x * co, H + 0.11, z * co) * CFrame.Angles(0, 0, math.rad(90)), WHITE)
				st.Shape = Enum.PartType.Cylinder
			end
		end
	end
end

-- радужные панели: 6 полос на грань, оттенок по диагонали (как в Blender-рендере)
local BANDS = 6
local PL = S - 2 * F + 0.06
local PT = 0.3
local PD = H - 0.14
local faces = {
	{ n = Vector3.xAxis, u = -Vector3.zAxis, name = "R" },
	{ n = -Vector3.xAxis, u = Vector3.zAxis, name = "L" },
	{ n = Vector3.zAxis, u = Vector3.xAxis, name = "F" },
	{ n = -Vector3.zAxis, u = -Vector3.xAxis, name = "B" },
	{ n = Vector3.yAxis, u = Vector3.xAxis, name = "T" },
	{ n = -Vector3.yAxis, u = Vector3.xAxis, name = "D" },
}
local bw = PL / BANDS
for fi, f in faces do
	local up = (math.abs(f.n.Y) > 0.5) and Vector3.zAxis or Vector3.yAxis
	for k = 1, BANDS do
		local off = (k - 0.5 - BANDS / 2) * bw
		local pos = f.n * (PD - PT / 2) + f.u * off
		local hue = ((k - 1) / BANDS * 0.85 + fi * 0.13) % 1
		local p = part("Rain" .. f.name .. k, Vector3.new(bw + 0.005, PL, PT), CFrame.fromMatrix(pos, f.u, up), Color3.fromHSV(hue, 0.7, 1))
		p:SetAttribute("Hue", hue)
	end
	-- «?» на всех гранях, кроме дна
	if f.name ~= "D" then
		local q = part("Q" .. f.name, Vector3.new(PL, PL, 0.05), CFrame.lookAt(f.n * (PD + 0.03), f.n * 10, up) , WHITE)
		q.Transparency = 1
		local gui = Instance.new("SurfaceGui")
		gui.Name = "QGui"
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 34 -- TextScaled max 100px: canvas must stay <100px
		gui.LightInfluence = 0.35
		gui.MaxDistance = 220
		gui.ClipsDescendants = false
		gui.Parent = q
		local function label(name, color, offset, stroke)
			local t = Instance.new("TextLabel")
			t.Name = name
			t.BackgroundTransparency = 1
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = UDim2.new(0.5, offset.X, 0.5, offset.Y)
			t.Size = UDim2.fromScale(1.15, 1.15)
			t.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
			t.Text = "?"
			t.TextScaled = true
			t.TextColor3 = color
			local s = Instance.new("UIStroke")
			s.Color = Q_SHADOW
			s.Thickness = stroke
			s.LineJoinMode = Enum.LineJoinMode.Round
			s.Parent = t
			t.Parent = gui
			return t
		end
		label("Shadow", Q_SHADOW, Vector2.new(4, 5), 5)
		label("Mark", WHITE, Vector2.new(0, 0), 3.5)
	end
end

local light = Instance.new("PointLight")
light.Color = Color3.fromRGB(255, 220, 255)
light.Brightness = 0.6
light.Range = 9
light.Shadows = false
light.Parent = root

for _, d in root:GetDescendants() do
	if d:IsA("BasePart") then
		d.Anchored = true
		d.CanCollide, d.CanTouch, d.CanQuery, d.CastShadow = false, false, false, false
	end
end
root.Anchored = true
root.CanCollide, root.CanTouch, root.CanQuery, root.CastShadow = false, false, false, false
root.Parent = assets
return #root:GetChildren()
