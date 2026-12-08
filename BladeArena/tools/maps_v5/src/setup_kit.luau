-- maps v5: kit (Blender meshes), texture ids, MaterialVariants. Idempotent; deletes nothing.
local IS = game:GetService("InsertService")
local SS = game:GetService("ServerStorage")
local MS = game:GetService("MaterialService")
local out = {}
local KIT = SS:FindFirstChild("MapKit_v5")
if not KIT then KIT = Instance.new("Folder"); KIT.Name = "MapKit_v5"; KIT.Parent = SS end
KIT:SetAttribute("KitAssetId", 127027070711202)
-- 1. meshes
if not KIT:FindFirstChild("Meshes") then
	local m = IS:LoadAsset(127027070711202)
	local meshes = Instance.new("Folder"); meshes.Name = "Meshes"
	local all = {}
	for _, d in m:GetDescendants() do if d:IsA("MeshPart") then table.insert(all, d) end end
	local crate
	for _, p in all do if p.Name == "Crate" then crate = p end end
	assert(crate, "no Crate in kit")
	local O = crate.Position - Vector3.new(0, crate.Size.Y / 2, 0)
	for _, p in all do
		p:SetAttribute("OriginOffset", p.Position - O)
		p.Anchored = true
		p.CFrame = CFrame.new(p.Position) -- keep rotation-free
		p.Parent = meshes
		table.insert(out, string.format("%s size=%s off=%s", p.Name, tostring(p.Size), tostring(p:GetAttribute("OriginOffset"))))
	end
	meshes.Parent = KIT
	m:Destroy()
end
-- 2. images
local DEC = { ProtoPanel = 82716356867055, ProtoFloor = 92830581772136, ProtoGrid = 75107652246191, Hazard = 140579786716532,
	Arrow = 139798073615372, ZoneA = 88096588380733, ZoneB = 82887890125765, ZoneC = 125090743593914, ZoneD = 131866026701019,
	LblDepot = 140074826196032, LblProto = 119174038237897, LblHarbor = 73549917542267 }
for k, id in DEC do
	if not KIT:GetAttribute("img_" .. k) then
		local ok, m = pcall(function() return IS:LoadAsset(id) end)
		local dc = ok and m:FindFirstChildWhichIsA("Decal", true)
		if dc then KIT:SetAttribute("img_" .. k, dc.Texture); m:Destroy() else table.insert(out, "IMG FAIL " .. k) end
	end
end
-- 3. material variants
local function MV(name, base, img, spt)
	local v = MS:FindFirstChild(name)
	if not v then v = Instance.new("MaterialVariant"); v.Name = name end
	v.BaseMaterial = base; v.ColorMap = KIT:GetAttribute("img_" .. img); v.StudsPerTile = spt
	v.Parent = MS
end
MV("BA_ProtoPanel", Enum.Material.SmoothPlastic, "ProtoPanel", 16)
MV("BA_ProtoFloor", Enum.Material.Concrete, "ProtoFloor", 16)
MV("BA_ProtoGrid", Enum.Material.SmoothPlastic, "ProtoGrid", 8)
MV("BA_Hazard", Enum.Material.SmoothPlastic, "Hazard", 8)
table.insert(out, "panel=" .. tostring(KIT:GetAttribute("img_ProtoPanel")))
return table.concat(out, "\n")
