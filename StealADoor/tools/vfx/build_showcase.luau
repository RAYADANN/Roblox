--!nocheck
-- tools/vfx/build_showcase.luau (vfx v1) — ВРЕМЕННАЯ выставка эффектов workspace._VfxShowcase у конвейера.
-- Запуск: целиком в execute_luau (Edit). В Play клиент (src/client/Vfx/Showcase) вешает действия на плитки Pads.
-- Удалить после просмотра Daniil: workspace._VfxShowcase:Destroy().
local RS = game:GetService("ReplicatedStorage")
local A = RS.Assets
local O = Vector3.new(-62, 0, 128) -- центр выставки (лужайка слева от конвейера, у портала-конца)
local ray = workspace:Raycast(O + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0))
local gy = ray and ray.Position.Y or 1
O = Vector3.new(O.X, gy, O.Z)

local old = workspace:FindFirstChild("_VfxShowcase")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "_VfxShowcase"
root:SetAttribute("Temporary", true)

local function part(name, size, cf, color, parent, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function label(p, text, size)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = text
	t.Rotation = 90
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Parent = t
	t.Parent = g
	g.Parent = p
end

-- 1) двери: ряд лицом к конвейеру (+X), створки распахнуты на 100° (как DoorAnim coder-core)
local doors = Instance.new("Folder")
doors.Name = "Doors"
doors.Parent = root
local R = { "Common", "Rare", "Epic", "Legendary", "Mythic" }
for i, r in R do
	local src = A.Doors:FindFirstChild(r)
	if src then
		local m = src:Clone()
		m.Name = r
		m:SetAttribute("Rarity", r)
		local pos = O + Vector3.new(-14, 0, (i - 3) * 14)
		m:PivotTo(CFrame.lookAt(pos, pos + Vector3.xAxis))
		local rot = m:GetPivot().Rotation
		for _, pair in { { "Leaf_L", "Hinge_L" }, { "Leaf_R", "Hinge_R" } } do
			local leaf = m:FindFirstChild(pair[1], true)
			local att = leaf and leaf:FindFirstChild(pair[2])
			if leaf and att then
				local hinge = CFrame.new(att.WorldPosition) * rot
				local x = hinge:PointToObjectSpace(leaf.Position).X
				local sign = if x >= 0 then 1 else -1
				leaf.CFrame = hinge * CFrame.Angles(0, math.rad(100 * sign), 0) * hinge:ToObjectSpace(leaf.CFrame)
			end
		end
		m.Parent = doors
	end
end

-- 2) лутбоксы по редкостям на подставках
local boxes = Instance.new("Folder")
boxes.Name = "Lootboxes"
boxes.Parent = root
for i, r in R do
	local src = A.LootboxVariants.Forest:FindFirstChild(r)
	local z = (i - 3) * 8
	local stand = part("Stand_" .. r, Vector3.new(4, 1.2, 4), CFrame.new(O + Vector3.new(4, 0.6, z)), Color3.fromRGB(240, 240, 235), root)
	if src then
		local m = src:Clone()
		m.Name = r
		m:SetAttribute("Door", r)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		m:PivotTo(CFrame.new(O + Vector3.new(4, 1.2, z)) * CFrame.Angles(0, math.rad(-90), 0))
		m.Parent = boxes
	end
end

-- 3) стенд распаковки
local us = part("UnpackStand", Vector3.new(5, 1.4, 5), CFrame.new(O + Vector3.new(4, 0.7, 26)), Color3.fromRGB(70, 70, 80), root)
label(us, "UNPACK", 1)

-- 4) хранитель-заглушка (если модели нет) для GuardianWake
local g
local gsrc = A:FindFirstChild("Guardians") and A.Guardians:FindFirstChild("Forest")
if gsrc then
	g = gsrc:Clone()
	for _, d in g:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local cf, size = g:GetBoundingBox()
	g:PivotTo(CFrame.new(O + Vector3.new(4, size.Y / 2, -30)) * CFrame.Angles(0, math.rad(-90), 0) * (cf:Inverse() * g:GetPivot()))
else
	g = Instance.new("Model")
	local brown = Color3.fromRGB(120, 82, 52)
	local body = part("HumanoidRootPart", Vector3.new(6, 6, 8), CFrame.new(O + Vector3.new(4, 4, -30)), brown, g)
	part("Head", Vector3.new(4, 4, 4), CFrame.new(O + Vector3.new(8, 7, -30)), brown, g)
	g.PrimaryPart = body
end
g.Name = "Guardian"
g.Parent = root

-- 5) плитки эффектов (ProximityPrompt «E»), 2 ряда
local pads = Instance.new("Folder")
pads.Name = "Pads"
pads.Parent = root
local LIST = {
	{ "AUTO", Color3.fromRGB(255, 255, 255) },
	{ "DoorOpen", Color3.fromRGB(150, 95, 255) },
	{ "PortalEnter", Color3.fromRGB(80, 165, 255) },
	{ "PortalExit", Color3.fromRGB(80, 165, 255) },
	{ "LootboxGrab", Color3.fromRGB(255, 188, 56) },
	{ "GuardianWake", Color3.fromRGB(196, 150, 100) },
	{ "Caught", Color3.fromRGB(255, 120, 90) },
	{ "Safe", Color3.fromRGB(110, 226, 120) },
	{ "Protect", Color3.fromRGB(255, 60, 70) },
	{ "BatHit", Color3.fromRGB(255, 220, 90) },
	{ "ItemDrop", Color3.fromRGB(200, 200, 210) },
	{ "UnpackCommon", Color3.fromRGB(214, 226, 240) },
	{ "UnpackRare", Color3.fromRGB(80, 165, 255) },
	{ "UnpackEpic", Color3.fromRGB(150, 95, 255) },
	{ "UnpackLegendary", Color3.fromRGB(255, 188, 56) },
	{ "UnpackMythic", Color3.fromRGB(255, 78, 200) },
	{ "UnpackGold", Color3.fromRGB(255, 205, 70) },
	{ "UnpackRainbow", Color3.fromRGB(255, 120, 200) },
	{ "UnpackCrystal", Color3.fromRGB(150, 235, 255) },
	{ "Coins", Color3.fromRGB(255, 205, 70) },
	{ "Rebirth", Color3.fromRGB(255, 214, 90) },
	{ "Ambient", Color3.fromRGB(150, 205, 90) },
}
for i, e in LIST do
	local row = if i <= 11 then 0 else 1
	local col = (i - 1) % 11
	local p = part(e[1], Vector3.new(3.6, 0.4, 3.6), CFrame.new(O + Vector3.new(12 + row * 5, 0.2, -25 + col * 5)), e[2], pads, Enum.Material.SmoothPlastic)
	label(p, e[1])
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = e[1]
	pr.ObjectText = "VFX"
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 5
	pr.RequiresLineOfSight = false
	pr.Parent = p
end

root.Parent = workspace
return ("_VfxShowcase at %s: doors %d, boxes %d, pads %d"):format(tostring(O), #doors:GetChildren(), #boxes:GetChildren(), #pads:GetChildren())
