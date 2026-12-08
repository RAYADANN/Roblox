--!nonstrict
-- Studio-версия лутбокса арены (вариант A) из Part, без загрузки ассетов.
-- Пересобирает ReplicatedStorage.Assets.LootBox. Boxes.luau клонирует его над каждым ItemBoxSpawn.
-- Корень = невидимый Part "ItemBox" (хитбокс/атрибуты как раньше), визуал = дети, всё Anchored,
-- CanCollide/CanTouch/CanQuery/CastShadow = false. Клиент (WorldFx) двигает детей BulkMoveTo.
local RS = game:GetService("ReplicatedStorage")
local assets = RS:FindFirstChild("Assets") or Instance.new("Folder")
assets.Name = "Assets"
assets.Parent = RS
local old = assets:FindFirstChild("LootBox")
if old then old:Destroy() end

local K = 3.8 / 3.6 -- Blender 3.6 m -> 3.8 studs
local S, H, T = 3.6 * K, 1.8 * K, 0.44 * K
local C = {
	Frame = Color3.fromHex("23264A"), Rim = Color3.fromHex("E8EEFF"), Panel = Color3.fromHex("5B3CFF"),
	Disc = Color3.fromHex("1C1450"), Neon = Color3.fromHex("3FF3FF"), Q = Color3.fromHex("FFE04A"),
}
local root = Instance.new("Part")
root.Name = "ItemBox"
root.Size = Vector3.one * S
root.Transparency = 1
root.CFrame = CFrame.new()

local function part(name, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	if shape then p.Shape = shape end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = root
	return p
end

part("Panel", Vector3.one * (S - 0.2 * K), CFrame.new(), C.Panel)
local L = S - 2 * T + 0.02
local axes = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }
local n = 0
for ax = 1, 3 do
	local o = {}
	for i = 1, 3 do if i ~= ax then table.insert(o, i) end end
	for _, s1 in { -1, 1 } do
		for _, s2 in { -1, 1 } do
			n += 1
			local p, q, sz, ssz = { 0, 0, 0 }, { 0, 0, 0 }, { T, T, T }, { 0.2, 0.2, 0.2 }
			p[o[1]], p[o[2]] = s1 * (H - T / 2), s2 * (H - T / 2)
			q[o[1]], q[o[2]] = s1 * (H - 0.02), s2 * (H - 0.02)
			sz[ax] = L
			ssz[ax] = L - 0.1
			part("Frame" .. n, Vector3.new(sz[1], sz[2], sz[3]), CFrame.new(p[1], p[2], p[3]), C.Frame)
			local rot = CFrame.fromAxisAngle(axes[ax], math.rad(45))
			part("Edge" .. n, Vector3.new(ssz[1], ssz[2], ssz[3]), CFrame.new(q[1], q[2], q[3]) * rot, C.Neon, Enum.Material.Neon)
		end
	end
end
n = 0
for _, x in { -1, 1 } do
	for _, y in { -1, 1 } do
		for _, z in { -1, 1 } do
			n += 1
			local c = H - T / 2
			part("Corner" .. n, Vector3.one * (T + 0.08), CFrame.new(x * c, y * c, z * c), C.Rim)
		end
	end
end
-- discs + "?" (SurfaceGui text, no upload) on 4 sides + top
local faces = {
	{ "Front", CFrame.lookAt(Vector3.zero, -Vector3.zAxis) }, { "Back", CFrame.lookAt(Vector3.zero, Vector3.zAxis) },
	{ "Right", CFrame.lookAt(Vector3.zero, Vector3.xAxis) }, { "Left", CFrame.lookAt(Vector3.zero, -Vector3.xAxis) },
	{ "Top", CFrame.lookAt(Vector3.zero, Vector3.yAxis, -Vector3.zAxis) },
}
for _, f in faces do
	local name, rot = f[1], f[2]
	-- cylinder axis = X; local -Z of rot = face normal
	part("Disc" .. name, Vector3.new(0.1, 2.2 * K, 2.2 * K), rot * CFrame.new(0, 0, -(H - 0.05)) * CFrame.Angles(0, math.rad(90), 0), C.Disc, nil, Enum.PartType.Cylinder)
	-- "?" from Neon parts (reliable glow, no SurfaceGui/upload). 2D shape in face plane, units = Blender poly * QS
	local QS = 1.9 * K
	local face = rot * CFrame.new(0, 0, -(H + 0.02))
	local function q2d(pn, x, z, w, h, ang)
		local cf = face * CFrame.new(-x * QS, z * QS, -0.06) * CFrame.Angles(0, 0, -(ang or 0)) -- mirror: seen from outside
		part(pn, Vector3.new(w * QS, h * QS, 0.12), cf, C.Q, Enum.Material.Neon)
	end
	local cz, rm, th = 0.17, 0.225, 0.15
	local segs = 6
	for i = 0, segs - 1 do
		local a = math.rad(180 - (i + 0.5) * 270 / segs)
		local chord = 2 * rm * math.sin(math.rad(270 / segs / 2)) + 0.05
		q2d("Q" .. name .. "Arc" .. i, rm * math.cos(a), cz + rm * math.sin(a), chord, th, a + math.pi / 2)
	end
	q2d("Q" .. name .. "Stem", 0, -0.08, th, 0.26)
	q2d("Q" .. name .. "Dot", 0, -0.36, 0.17, 0.16)
end
local light = Instance.new("PointLight")
light.Color = C.Neon
light.Range = 11
light.Brightness = 1.6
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
root.Name = "LootBox"
root.Parent = assets
return #root:GetChildren()
