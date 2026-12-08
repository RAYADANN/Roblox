-- Map comparison variant B "Forest Glade": the same hoard (r 140) and giant, but instead of a stone arena
-- the plots stand on stepped grassy hills between giant blocky trees and mushrooms.
-- Built as a preview at X +1600 (Workspace.MapVariant_B_Forest). No HoardSpawn tags, code ignores it.
local OFFSET = Vector3.new(1600, 0, 0)
local NAME = "MapVariant_B_Forest"
local function hex(h) return Color3.fromHex(h) end
local function part(parent, name, size, cf, color, opts)
	opts = opts or {}
	local p = Instance.new(opts.class or "Part")
	p.Name = name
	p.Anchored = true
	p.Material = opts.material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if opts.shape then p.Shape = opts.shape end
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = typeof(color) == "string" and hex(color) or color
	if opts.transparency then p.Transparency = opts.transparency end
	if opts.collide == false then p.CanCollide = false end
	if opts.query == false then p.CanQuery = false end
	if opts.shadow == false then p.CastShadow = false end
	p.Parent = parent
	return p
end
local function v(x, y, z) return Vector3.new(x, y, z) end
local function polar(r, deg, y) local a = math.rad(deg) return v(r * math.cos(a), y, r * math.sin(a)) end
local VERT = CFrame.Angles(0, 0, math.rad(90))
local function seg(parent, name, r1, r2, deg, step, y0, y1, color)
	local w = 2 * r2 * math.tan(math.rad(step / 2)) + 0.6
	local c = polar((r1 + r2) / 2, deg, (y0 + y1) / 2)
	return part(parent, name, v(r2 - r1 + 1, y1 - y0, w), CFrame.new(c) * CFrame.Angles(0, -math.rad(deg), 0), color)
end
local function folder(parent, name) local f = Instance.new("Folder") f.Name = name f.Parent = parent return f end
local function cloneInto(src, parent, name)
	local c = src:Clone()
	if name then c.Name = name end
	for _, d in c:GetDescendants() do
		if d:HasTag("HoardSpawn") then d:Destroy() end
	end
	c.Parent = parent
	return c
end

local old = workspace:FindFirstChild(NAME)
if old then old:Destroy() end
local root = Instance.new("Model")
root.Name = NAME
root:SetAttribute("Preview", true)

-- Reused core: same giant, hoard, props, surfaces, stream and plots as the main Level
local L = workspace.Level
cloneInto(workspace.Giant, root, "GiantPreview")
for _, n in { "Ground", "Hoard", "Props", "Surfaces", "Stream", "Ramps", "Plots" } do
	cloneInto(L[n], root)
end
root.Stream.Waterfall:Destroy()
root.Stream.WaterfallPool:Destroy()
root.Ground.Bedrock.Size = Vector3.new(4, 700, 700)

-- Lowland grass outside the hoard
local ground = root.Ground
for i = 0, 47 do
	seg(ground, "Lowland", 140, 340, i * 7.5, 7.5, -2, 0, "4B974B")
end

-- 8 stepped hills under the plots (tops at Y 18), slightly jittered for an organic look
local hills = folder(root, "Hills")
local rng = Random.new(11)
local HILL = { { 74, 6, "4E8F3A" }, { 62, 12, "58A045" }, { 50, 18, "62B062" } }
for k = 0, 7 do
	local deg = k * 45
	for i, h in HILL do
		local j = i < 3 and rng:NextInteger(-3, 3) or 0
		local c = polar(200 + (i < 3 and 6 or 0), deg + j * 0.5, h[2] / 2 - 1)
		part(hills, "Hill", v(h[1], h[2] + 2, h[1]), CFrame.new(c) * CFrame.Angles(0, -math.rad(deg + j), 0), h[3])
	end
	-- side mounds so hills read as part of a ridge
	for _, s in { -1, 1 } do
		local c = polar(215, deg + s * 13, 4)
		part(hills, "Mound", v(30, 10, 26), CFrame.new(c) * CFrame.Angles(0, -math.rad(deg + s * 13), 0), "4E8F3A")
	end
end
task.wait()

-- Giant trees between the hills + an outer forest wall
local trees = folder(root, "Trees")
local function tree(pos, s)
	local m = Instance.new("Model")
	m.Name = "Tree"
	m.Parent = trees
	part(m, "Trunk", v(7, 44, 7) * s, pos + v(0, 22 * s, 0), "6B4226")
	for i = 0, 3 do
		local a = i * 90
		part(m, "Root", v(3, 5, 6) * s, CFrame.new(pos + polar(5 * s, a, 2.5 * s)) * CFrame.Angles(0, -math.rad(a) + math.pi / 2, 0), "5A371F", { class = "WedgePart" })
	end
	part(m, "Leaves1", v(34, 12, 34) * s, pos + v(0, 50 * s, 0), "2F7D32")
	part(m, "Leaves2", v(26, 10, 26) * s, pos + v(0, 61 * s, 0), "3E9142")
	part(m, "Leaves3", v(16, 8, 16) * s, pos + v(0, 70 * s, 0), "55A84A")
end
for k = 0, 7 do
	tree(polar(200, k * 45 + 22.5, 0), 1)
end
for i = 0, 23 do
	tree(polar(rng:NextNumber(262, 300), i * 15 + rng:NextNumber(-4, 4), 0), rng:NextNumber(1.1, 1.6))
end
task.wait()

-- Bushes, boulders and giant mushrooms along the slopes (decor, no collisions on small stuff)
local decor = folder(root, "Decor")
for k = 0, 7 do
	local base = k * 45 + 22.5
	for i = 1, 3 do
		local c = polar(rng:NextNumber(145, 172), base + rng:NextNumber(-12, 12), 0)
		local s = rng:NextNumber(4, 8)
		part(decor, "Bush", v(s, s, s), c + v(0, s * 0.35, 0), "3E9142", { shape = Enum.PartType.Ball })
	end
	local b = polar(rng:NextNumber(150, 168), base + rng:NextNumber(-15, 15), 0)
	part(decor, "Boulder", v(8, 6, 7), CFrame.new(b + v(0, 3, 0)) * CFrame.Angles(0, math.rad(15 * k), 0), "A3A2A5")
	part(decor, "Boulder", v(4, 3.6, 4), CFrame.new(b + v(5, 1.8, 3)) * CFrame.Angles(0, math.rad(30 * k), 0), "636067")
	if k % 2 == 0 then
		local mpos = polar(158, base + 8, 0)
		part(decor, "MushroomStem", v(10, 4, 4), CFrame.new(mpos + v(0, 5, 0)) * VERT, "F2F3F3", { shape = Enum.PartType.Cylinder })
		part(decor, "MushroomCap", v(4, 14, 14), CFrame.new(mpos + v(0, 11, 0)) * VERT, "C4281C", { shape = Enum.PartType.Cylinder })
		for d = 0, 2 do
			part(decor, "CapDot", v(1.6, 0.4, 1.6), mpos + polar(3.5, d * 120, 13.2), "F2F3F3", { collide = false, query = false })
		end
	end
end
-- Invisible wall around the forest
for i = 0, 47 do
	local p = seg(root, "InvisibleWall", 248, 250, i * 7.5, 7.5, 0, 200, "FFFFFF")
	p.Transparency, p.CanQuery, p.CastShadow = 1, false, false
end

root.WorldPivot = CFrame.new()
root:PivotTo(CFrame.new(OFFSET))
root.Parent = workspace
local n = 0
for _, d in root:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return NAME .. " parts: " .. n
