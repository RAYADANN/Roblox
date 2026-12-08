--!nocheck
-- Kart cases v2 — Part-stub of the Blender model (meshes NOT uploaded; upload only with Daniil's permission).
-- Data: assets/cases/v2/studio/<Name>.json (written by Blender: src/job_manifest.py, primitives -> Parts/WedgeParts).
-- Run in Studio Edit: paste the JSON text into DATA, set NAME, execute. Rebuilds ServerStorage.CaseModels.<Name>;
-- the previous model goes to ServerStorage._to_delete (<Name>_v1, kept only once).
-- Structure = v1: Model <Name> { Base: Model{Root(PrimaryPart, pivot at floor), GlowSeam(Neon + PointLight), ...},
--                               Lid:  Model{Hinge(PrimaryPart, back-top edge), ...} }
-- Front = -Z of the model pivot (LookVector). Open: Lid:PivotTo(Lid.Hinge.CFrame * CFrame.Angles(math.rad(100), 0, 0)).
local NAME = "SkillCase"
local DATA = [==[ PASTE JSON HERE ]==]
local FRONT_ROT = math.pi -- Blender data has front +Z; rotate so front = -Z (v1)

local HS = game:GetService("HttpService")
local SS = game:GetService("ServerStorage")
local data = HS:JSONDecode(DATA)

local folder = SS:FindFirstChild("CaseModels")
if not folder then folder = Instance.new("Folder"); folder.Name = "CaseModels"; folder.Parent = SS end
local old = folder:FindFirstChild(NAME)
if old then
	local del = SS:FindFirstChild("_to_delete") or Instance.new("Folder")
	del.Name = "_to_delete"; del.Parent = SS
	if del:FindFirstChild(NAME .. "_v1") then old:Destroy() else old.Name = NAME .. "_v1"; old.Parent = del end
end

local function hex(h) return Color3.fromHex(h) end
local function setup(p, col, glow)
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = not glow
	p.Material = glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Color = hex(col)
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end
local function cf(t) return CFrame.new(t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8], t[9], t[10], t[11], t[12]) end
local function v3(t) return Vector3.new(t[1], t[2], t[3]) end

local function wedge(parent, col, glow, name)
	local w = Instance.new("WedgePart"); w.Name = name; setup(w, col, glow); w.Parent = parent; return w
end
-- triangle a,b,c with thickness th (two WedgeParts)
local function tri(parent, a, b, c, th, col, glow, name)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	if height < 1e-3 then return end
	local w1 = wedge(parent, col, glow, name)
	w1.Size = Vector3.new(th, height, math.max(math.abs(ab:Dot(back)), 0.01))
	w1.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
	local w2 = wedge(parent, col, glow, name)
	w2.Size = Vector3.new(th, height, math.max(math.abs(ac:Dot(back)), 0.01))
	w2.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
end

local case = Instance.new("Model"); case.Name = NAME
local base = Instance.new("Model"); base.Name = "Base"; base.Parent = case
local lid = Instance.new("Model"); lid.Name = "Lid"; lid.Parent = case
local hingePos = v3(data.hinge)

local root = Instance.new("Part"); root.Name = "Root"; root.Size = Vector3.new(0.2, 0.2, 0.2); root.Transparency = 1
setup(root, "#FFFFFF", false); root.CFrame = CFrame.new(0, 0.1, 0); root.PivotOffset = CFrame.new(0, -0.1, 0); root.Parent = base
local hinge = Instance.new("Part"); hinge.Name = "Hinge"; hinge.Size = Vector3.new(0.2, 0.2, 0.2); hinge.Transparency = 1
setup(hinge, "#FFFFFF", false); -- rotated 180 deg so that Lid:PivotTo(Hinge.CFrame * CFrame.Angles(+rad, 0, 0)) opens (v1 API)
hinge.CFrame = CFrame.new(hingePos) * CFrame.Angles(0, math.pi, 0); hinge.Parent = lid

local count = 0
for _, e in data.parts do
	local parent = (e.g == "Lid" or e.g == "LidGlow") and lid or base
	local glow = e.glow
	local nm = (glow and "Glow_" or "") .. e.n
	if e.n == "seam" then nm = "GlowSeam" end
	if e.t == "box" then
		local p = Instance.new("Part"); p.Name = nm; setup(p, e.col, glow)
		p.Size = Vector3.new(math.max(e.size[1], 0.05), math.max(e.size[2], 0.05), math.max(e.size[3], 0.05))
		p.CFrame = cf(e.cf); p.Parent = parent; count += 1
	elseif e.t == "cyl" then
		local p = Instance.new("Part"); p.Name = nm; setup(p, e.col, glow); p.Shape = Enum.PartType.Cylinder
		local r = e.cone and e.r * 0.9 or e.r
		p.Size = Vector3.new(e.h, r * 2, r * 2)
		-- Blender cylinder axis = local Z -> Roblox local Y; Part cylinder axis = local X
		p.CFrame = cf(e.cf) * CFrame.Angles(0, 0, math.pi / 2); p.Parent = parent; count += 1
		if e.cone then -- spike: short base + rotated cube tip
			p.Size = Vector3.new(e.h * 0.5, r * 2, r * 2); p.CFrame = cf(e.cf) * CFrame.new(0, -e.h * 0.25, 0) * CFrame.Angles(0, 0, math.pi / 2)
			local t = Instance.new("Part"); t.Name = nm .. "Tip"; setup(t, e.col, glow)
			t.Size = Vector3.new(r * 1.15, r * 1.15, r * 1.15); t.CFrame = cf(e.cf) * CFrame.new(0, e.h * 0.1, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35))
			t.Parent = parent; count += 1
		end
	elseif e.t == "prism" then
		local pts = {}
		for i, q in e.pts do pts[i] = v3(q) end
		local th = e.depth
		for _, t in e.tris do
			tri(parent, pts[t[1] + 1], pts[t[2] + 1], pts[t[3] + 1], th, e.col, glow, nm); count += 2
		end
	elseif e.t == "horn" then
		for i = 1, #e.pts - 1 do
			local a, b = v3(e.pts[i]), v3(e.pts[i + 1])
			local r = math.max((e.radii[i] + e.radii[i + 1]) / 2, 0.04)
			local p = Instance.new("Part"); p.Name = nm; setup(p, e.col, glow); p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new((b - a).Magnitude + r * 0.6, r * 2, r * 2)
			p.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0); p.Parent = parent; count += 1
		end
	end
end

-- light & flavour (same idea as v1)
local seam = base:FindFirstChild("GlowSeam")
if seam then
	local l = Instance.new("PointLight"); l.Color = seam.Color; l.Range = 10; l.Brightness = 1.5; l.Parent = seam
end

base.PrimaryPart = root; lid.PrimaryPart = hinge; case.PrimaryPart = root
case:PivotTo(CFrame.Angles(0, FRONT_ROT, 0))
root.CFrame = CFrame.new(0, 0.1, 0) -- pivot back to identity: front = -Z like v1
-- flavour as v1
if NAME == "DemonicCase" then
	for _, p in lid:GetChildren() do if p.Name == "Glow_flame" then
		local f = Instance.new("Fire"); f.Size = 3; f.Heat = 6; f.Color = Color3.fromHex("#FF8A1E"); f.SecondaryColor = Color3.fromHex("#FFE24A"); f.Parent = p; break
	end end
elseif NAME == "EffectCase" and lid:FindFirstChild("crBase") then
	local s = Instance.new("Sparkles"); s.SparkleColor = Color3.fromHex("#FF8CF0"); s.Parent = lid.crBase
end
case.Parent = folder
return NAME .. ": parts=" .. count .. " hinge=" .. tostring(hinge.Position)
