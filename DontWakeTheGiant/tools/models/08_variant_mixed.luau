-- Map comparison variant D "Mixed": forest glade from B (plots on grassy hills, giant trees) plus the
-- sky touches from C: a rocky cliff with a waterfall feeding the stream, and the beanstalk rising out of
-- the forest into the clouds with small floating islands around its top (teaser for future giants).
-- Requires Workspace.MapVariant_B_Forest (06). Built as a preview at Z +1600 (Workspace.MapVariant_D_Mixed).
local SRC, NAME = "MapVariant_B_Forest", "MapVariant_D_Mixed"
local O = Vector3.new(0, 0, 1600)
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
	if opts.attrs then for k, v in opts.attrs do p:SetAttribute(k, v) end end
	p.Parent = parent
	return p
end
local function v(x, y, z) return Vector3.new(x, y, z) end
local function polar(r, deg, y) local a = math.rad(deg) return O + v(r * math.cos(a), y, r * math.sin(a)) end
local VERT = CFrame.Angles(0, 0, math.rad(90))
local function disc(parent, name, c, r, y0, y1, color)
	return part(parent, name, v(y1 - y0, r * 2, r * 2), CFrame.new(c.X, (y0 + y1) / 2, c.Z) * VERT, color, { shape = Enum.PartType.Cylinder })
end
local function folder(parent, name) local f = Instance.new("Folder") f.Name = name f.Parent = parent return f end

local old = workspace:FindFirstChild(NAME)
if old then old:Destroy() end
local root = workspace[SRC]:Clone()
root.Name = NAME
root:PivotTo(CFrame.new(O))

-- Free the creek corridor: drop the tree between plots 4 and 5 (157.5°)
local corridor = polar(200, 157.5, 0)
for _, t in root.Trees:GetChildren() do
	local p = t:GetPivot().Position
	if (Vector3.new(p.X, 0, p.Z) - Vector3.new(corridor.X, 0, corridor.Z)).Magnitude < 25 then t:Destroy() end
end

-- Rocky cliff + waterfall at 160°, behind the hills, creek down to the stream's west pool
local extra = folder(root, "MixedExtras")
local cliffs = { { 270, 160, 46, 90, "A3A2A5" }, { 262, 150, 30, 60, "8A898C" }, { 262, 170, 34, 70, "8A898C" }, { 280, 160, 70, 50, "636067" } }
for i, c in cliffs do
	local pos = polar(c[1], c[2], c[4] / 2 - 1)
	part(extra, "Cliff" .. i, v(c[3], c[4], c[3]), CFrame.new(pos) * CFrame.Angles(0, math.rad(c[2] * 1.3), 0), c[5])
end
local fallTop = polar(247, 160, 0)
part(extra, "Waterfall", v(12, 88, 1), CFrame.lookAt(fallTop + v(0, 44, 0), O + v(0, 44, 0)), "BFE3FF", {
	transparency = 0.25, collide = false, query = false, shadow = false,
})
disc(extra, "FallPool", polar(240, 160, 0), 12, -0.6, 0.3, "3D8FD6").Transparency = 0.3
-- creek: shallow strip from the pool to the stream's west end (r 115, 165°)
local pts = {}
for i = 0, 10 do
	local t = i / 10
	pts[i] = polar(240 - 125 * t, 160 + 5 * t + 6 * math.sin(math.pi * t), 0.15)
end
for i = 1, 10 do
	local a, b = pts[i - 1], pts[i]
	part(extra, "Creek", v(8, 0.3, (b - a).Magnitude + 1.5), CFrame.lookAt((a + b) / 2, b), "3D8FD6", {
		transparency = 0.3, collide = false, attrs = { Surface = "Water" },
	})
	if i % 2 == 0 then
		local side = (b - a).Unit:Cross(v(0, 1, 0))
		part(extra, "CreekStone", v(2.4, 1.2, 2.4), (a + b) / 2 + side * 5.5 + v(0, 0.6, 0), "A3A2A5", { collide = false })
	end
end
task.wait()

-- Beanstalk rising out of the north forest into the clouds + floating islands near the top
local bean = workspace.Level.Landmarks.Beanstalk:Clone()
bean.Parent = extra
bean:PivotTo(bean:GetPivot() + (polar(258, 270, -2) - v(0, -2, -305))) -- original base at (0, -2, -305)
local top = polar(258, 270, 330)
local isles = { { 0, 0, 22 }, { 70, -30, 12 }, { -60, 25, 10 }, { 30, 60, 8 } }
for i, s in isles do
	local c = top + v(s[1], s[2], 0) + v(0, 0, i * 10 - 25)
	local r = s[3]
	disc(extra, "SkyIsle" .. i, c, r, c.Y - 3, c.Y, "62B062")
	disc(extra, "SkyIsleUnder" .. i, c, r * 0.75, c.Y - 9, c.Y - 3, "7C5C46")
	disc(extra, "SkyIsleRoot" .. i, c, r * 0.4, c.Y - 16, c.Y - 9, "636067")
end
part(extra, "SkyTower", v(10, 22, 10), top + v(0, 11, 0), "A3A2A5")
part(extra, "SkyTowerRoof", v(14, 6, 14), top + v(0, 25, 0), "C4281C")
for i = 1, 14 do
	local a = i * 360 / 14
	local c = top + v(math.cos(math.rad(a)) * 60, -20 + (i % 3) * 8, math.sin(math.rad(a)) * 60)
	part(extra, "CloudPuff", v(30 + (i % 4) * 6, 8, 20 + (i % 3) * 5), c, "FFFFFF", { collide = false, query = false, shadow = false })
end

root.Parent = workspace
local n = 0
for _, d in root:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return NAME .. " parts: " .. n
