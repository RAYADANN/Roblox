-- Map comparison variant C "Cloud Island": the giant climbed the beanstalk and fell asleep on a floating
-- island above the clouds. Plots are small islands linked by plank bridges (natural choke points).
-- Built as a preview at X -1600 (Workspace.MapVariant_C_Sky). No HoardSpawn tags, code ignores it.
local OFFSET = Vector3.new(-1600, 0, 0)
local NAME = "MapVariant_C_Sky"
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
local function disc(parent, name, c, r, y0, y1, color)
	return part(parent, name, v(y1 - y0, r * 2, r * 2), CFrame.new(c.X, (y0 + y1) / 2, c.Z) * VERT, color, { shape = Enum.PartType.Cylinder })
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

local L = workspace.Level
cloneInto(workspace.Giant, root, "GiantPreview")
for _, n in { "Ground", "Hoard", "Props", "Surfaces", "Stream" } do
	cloneInto(L[n], root)
end
root.Ground.Bedrock:Destroy()
root.Stream.Waterfall:Destroy()
root.Stream.WaterfallPool:Destroy()

-- Central floating island: stepped underside
local island = folder(root, "Island")
local O = v(0, 0, 0)
local UNDER = {
	{ 141, -6, -2, "7C5C46" }, { 128, -14, -6, "6B4F3C" }, { 105, -24, -14, "A3A2A5" },
	{ 75, -36, -24, "8A898C" }, { 42, -50, -36, "636067" }, { 15, -62, -50, "636067" },
}
for i, u in UNDER do
	disc(island, "Underside" .. i, O, u[1], u[2], u[3], u[4])
end
-- Rim rocks (gaps at the 8 bridges)
for deg = 0, 355, 7.5 do
	local d = deg % 45
	if d > 7 and d < 38 then
		local s = 2.4 + (deg % 15 == 0 and 1.2 or 0)
		part(island, "RimRock", v(3, s, 3), CFrame.new(polar(138.5, deg, s / 2)) * CFrame.Angles(0, math.rad(deg), 0), "A3A2A5")
	end
end
-- Waterfall pouring off the island edge from the west end of the stream
part(island, "EdgeWaterfall", v(10, 90, 1), CFrame.lookAt(polar(141.5, 168, -45), v(0, -45, 0)), "BFE3FF", {
	transparency = 0.3, collide = false, query = false, shadow = false,
})
task.wait()

-- 8 plot islands at r 215 (top Y 18) + plank bridges from the hoard edge
local isles = folder(root, "PlotIslands")
local bridges = folder(root, "Bridges")
local plots = cloneInto(L.Plots, root)
for k = 0, 7 do
	local deg = k * 45
	local c = polar(215, deg, 0)
	disc(isles, "IsleTop", c, 30, 14, 18, "62B062")
	disc(isles, "IsleUnder1", c, 24, 6, 14, "7C5C46")
	disc(isles, "IsleUnder2", c, 16, -4, 6, "A3A2A5")
	disc(isles, "IsleUnder3", c, 8, -14, -4, "636067")
	local plot = plots["Plot" .. (k + 1)]
	local pc = polar(215, deg, 18.4)
	plot:PivotTo(CFrame.lookAt(pc, v(0, 18.4, 0)))

	local A, B = polar(139, deg, 0), polar(187, deg, 18)
	local mid, len = (A + B) / 2, (B - A).Magnitude
	local cf = CFrame.lookAt(mid, B)
	local m = Instance.new("Model")
	m.Name = "Bridge" .. (k + 1)
	m.Parent = bridges
	part(m, "Deck", v(8, 0.8, len), cf * CFrame.new(0, -0.4, 0), "A0662E")
	for i = 0, math.floor(len / 4) - 1 do
		part(m, "Plank", v(8.2, 0.2, 0.5), cf * CFrame.new(0, 0.05, -len / 2 + 2 + i * 4), "7A4A22", { collide = false, query = false })
	end
	for _, s in { -1, 1 } do
		for _, z in { -len / 2 + 0.5, 0, len / 2 - 0.5 } do
			part(m, "Post", v(0.8, 4, 0.8), cf * CFrame.new(4.4 * s, 2, z), "6B4226")
		end
		part(m, "Rope", v(0.3, 0.3, len), cf * CFrame.new(4.4 * s, 3.6, 0), "E3C79A", { collide = false })
	end
end
task.wait()

-- Beanstalk arriving from below the clouds on the north, with a tiny landing island
local lm = folder(root, "Landmarks")
local bean = cloneInto(L.Landmarks.Beanstalk, lm)
bean:PivotTo(bean:GetPivot() + v(0, -385, 0))
disc(lm, "BeanLanding", v(0, 0, -305), 14, 10, 14, "62B062")
disc(lm, "BeanLandingUnder", v(0, 0, -305), 9, 2, 10, "7C5C46")
cloneInto(L.Landmarks.Clouds, lm)

-- Sea of clouds below + puffs around the edge
local sea = folder(root, "CloudSea")
local rng = Random.new(5)
for i = 1, 46 do
	local c = polar(rng:NextNumber(0, 520), rng:NextNumber(0, 360), rng:NextNumber(-100, -80))
	part(sea, "Cloud", v(rng:NextInteger(40, 95), rng:NextInteger(6, 14), rng:NextInteger(36, 80)), c, "FFFFFF", {
		collide = false, query = false, shadow = false,
	})
end
for i = 1, 16 do
	local c = polar(rng:NextNumber(270, 360), i * 22.5 + rng:NextNumber(-8, 8), rng:NextNumber(-40, 30))
	for j = 1, 3 do
		part(sea, "Puff", v(rng:NextInteger(12, 26), rng:NextInteger(6, 10), rng:NextInteger(12, 22)), c + v(rng:NextInteger(-12, 12), rng:NextInteger(-3, 3), rng:NextInteger(-10, 10)), "F7F9FF", {
			collide = false, query = false, shadow = false,
		})
	end
end

root.WorldPivot = CFrame.new()
root:PivotTo(CFrame.new(OFFSET))
root.Parent = workspace
local n = 0
for _, d in root:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return NAME .. " parts: " .. n
