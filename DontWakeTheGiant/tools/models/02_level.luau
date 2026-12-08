-- Stage 1 greybox: Workspace.Level terrain blockout (GDD 3.2, 3.3, 3.4). Run via MCP execute_luau (Edit).
-- Center of the giant = (0,0,0), X+ east, Z+ south (north = Z-). theta measured from X+ toward Z+.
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
	if opts.touch == false then p.CanTouch = false end
	if opts.shadow == false then p.CastShadow = false end
	if opts.attrs then for k, v in opts.attrs do p:SetAttribute(k, v) end end
	p.Parent = parent
	return p
end
local function v(x, y, z) return Vector3.new(x, y, z) end
local function polar(r, deg, y) local a = math.rad(deg) return v(r * math.cos(a), y, r * math.sin(a)) end
local VERT = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis X -> Y
local function disc(parent, name, r, y0, y1, color, opts)
	opts = opts or {}
	opts.shape = Enum.PartType.Cylinder
	return part(parent, name, v(y1 - y0, r * 2, r * 2), CFrame.new(0, (y0 + y1) / 2, 0) * VERT, color, opts)
end
-- Box segment of a ring r1..r2 at angle deg, angular width step, from y0 to y1
local function seg(parent, name, r1, r2, deg, step, y0, y1, color, opts)
	local rm = (r1 + r2) / 2
	local w = 2 * r2 * math.tan(math.rad(step / 2)) + 0.6
	local c = polar(rm, deg, (y0 + y1) / 2)
	return part(parent, name, v(r2 - r1 + 1, y1 - y0, w), CFrame.new(c) * CFrame.Angles(0, -math.rad(deg), 0), color, opts)
end
local function folder(parent, name) local f = Instance.new("Folder") f.Name = name f.Parent = parent return f end

local C = {
	grass = "4B974B", dgrass = "27462D", dirt = "7C5C46", stone = "A3A2A5", dstone = "636067",
	gold = "F5CD30", dgold = "C7A21D", moss = "6B8E3A", water = "3D8FD6", wood = "A0662E", white = "F2F3F3",
}
local STREAM_A0, STREAM_A1, STREAM_R1, STREAM_R2 = 15, 165, 110, 120 -- south half of the outer ring

local old = workspace:FindFirstChild("Level")
if old then old:Destroy() end
local level = Instance.new("Model")
level.Name = "Level"
level.Parent = workspace

-- 1. Ground --------------------------------------------------------------
local ground = folder(level, "Ground")
disc(ground, "Bedrock", 340, -6, -2, C.dirt)
disc(ground, "ValleyFloor", STREAM_R1, -2, 0, C.grass)
for deg = STREAM_A1, 360 + STREAM_A0 - 5, 5 do
	seg(ground, "ValleyRing", STREAM_R1, STREAM_R2, deg + 2.5, 5, -2, 0, C.grass)
end
for deg = 0, 355, 5 do
	seg(ground, "ValleyRingOuter", STREAM_R2, 140, deg + 2.5, 5, -2, 0, C.grass)
end
task.wait()

-- 2. Treasure mound (Inner, Y 0..6 in 1.2 steps) + bed under the giant ---
local hoard = folder(level, "Hoard")
local tiers = { { 50, 1.2 }, { 45, 2.4 }, { 40, 3.6 }, { 35, 4.8 }, { 30, 6.0 } }
for i, t in tiers do
	disc(hoard, "MoundTier" .. i, t[1], -0.2, t[2], i % 2 == 1 and C.gold or C.dgold)
end
part(hoard, "GiantBed", v(118, 3.8, 40), v(3, 1.7, 0), C.dgold)
part(hoard, "GiantBedArm", v(18, 3.8, 50), v(-26, 1.7, 40), C.dgold)
-- Treasure boundary (radius 140): ring of small gold coins in the grass
for deg = 0, 355, 5 do
	part(hoard, "BoundaryCoin", v(0.4, 2, 2), CFrame.new(polar(140, deg, 0.2)) * VERT, C.gold, {
		shape = Enum.PartType.Cylinder, collide = false, query = false, touch = false, shadow = false,
	})
end
task.wait()

-- 3. Terraces 140..175 (3 steps of 6 to Y 18), plateau 175..230 (Y 18) ----
local terr = folder(level, "Terraces")
local steps = { { 140, 152, 6, C.stone }, { 152, 164, 12, C.dstone }, { 164, 175, 18, C.stone } }
for _, s in steps do
	for i = 0, 95 do
		if i % 12 ~= 0 then -- gaps for the 8 ramps at 0,45..315
			seg(terr, "Terrace", s[1], s[2], i * 3.75, 3.75, -2, s[3], s[4])
		end
	end
	task.wait()
end
local plateau = folder(level, "Plateau")
for i = 0, 47 do
	seg(plateau, "Plateau", 175, 231, i * 7.5, 7.5, -2, 18, C.grass)
end
task.wait()

-- 4. Ramps: 8 wedges, 8 wide, r 140 (Y0) -> r 175 (Y18), side rails + "Shh!" flags
local ramps = folder(level, "Ramps")
for k = 0, 7 do
	local deg = k * 45
	local inward = -polar(1, deg, 0)
	local side = v(-inward.Z, 0, inward.X)
	local c = polar(157.5, deg, 9)
	local m = Instance.new("Model")
	m.Name = "Ramp" .. (k + 1)
	m.Parent = ramps
	part(m, "Ramp", v(8, 18, 35), CFrame.lookAt(c, c + inward), C.dirt, { class = "WedgePart" })
	for _, s in { -1, 1 } do
		local rc = c + side * (4.6 * s) + v(0, 0.6, 0)
		part(m, "Rail", v(1.2, 19.2, 35), CFrame.lookAt(rc, rc + inward), C.dstone, { class = "WedgePart" })
		local fp = polar(143, deg, 0) + side * (6.5 * s)
		part(m, "FlagPole", v(0.4, 6, 0.4), fp + v(0, 3, 0), C.white, { collide = false, query = false })
		local fc = fp + side * (1.7 * s) + v(0, 5, 0)
		local flag = part(m, "Flag", v(3, 2, 0.2), CFrame.lookAt(fc, fc - inward), "F5CD30", { collide = false, query = false })
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui")
			g.Face = face
			g.CanvasSize = Vector2.new(150, 100)
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Text = "Shh!"
			t.TextScaled = true
			t.Font = Enum.Font.FredokaOne
			t.TextColor3 = hex("3A2A20")
			t.Parent = g
			g.Parent = flag
		end
	end
end
task.wait()

-- 5. Mountain wall 230+ (stepped cliffs to Y 80) + invisible wall --------
local mtn = folder(level, "Mountains")
local cliffs = { { 230, 246, 40, C.stone }, { 246, 262, 60, C.dstone }, { 262, 282, 80, C.stone } }
for _, s in cliffs do
	for i = 0, 47 do
		seg(mtn, "Cliff", s[1], s[2], i * 7.5, 7.5, -2, s[3], s[4])
	end
	task.wait()
end
for i = 0, 47 do
	seg(mtn, "InvisibleWall", 229, 231, i * 7.5, 7.5, 18, 220, C.white, { transparency = 1, query = false, shadow = false })
end
task.wait()

-- 6. Stream: south half of outer ring, width 10, depth 2 -----------------
local stream = folder(level, "Stream")
for deg = STREAM_A0, STREAM_A1 - 5, 5 do
	seg(stream, "Water", STREAM_R1, STREAM_R2, deg + 2.5, 5, -2, -0.4, C.water, {
		transparency = 0.35, collide = false, attrs = { Surface = "Water" },
	})
end
for _, deg in { STREAM_A0, STREAM_A1 } do
	part(stream, "Pool", v(1.6, 14, 14), CFrame.new(polar(115, deg, -1.2)) * VERT, C.water, {
		shape = Enum.PartType.Cylinder, transparency = 0.35, collide = false, attrs = { Surface = "Water" },
	})
end
-- Waterfall on the north-west cliff (decor) + pool on the plateau
local wf = polar(229.5, 202.5, 49)
part(stream, "Waterfall", v(1, 62, 10), CFrame.lookAt(wf, v(0, 49, 0)), C.white, {
	transparency = 0.25, collide = false, query = false, shadow = false,
})
part(stream, "WaterfallPool", v(1, 16, 16), CFrame.new(polar(222, 202.5, 18.3)) * VERT, C.water, {
	shape = Enum.PartType.Cylinder, transparency = 0.3, collide = false, attrs = { Surface = "Water" },
})
task.wait()

-- 7. Landmarks: beanstalk behind the north cliff (400 high), block clouds -
local lm = folder(level, "Landmarks")
local bean = Instance.new("Model")
bean.Name = "Beanstalk"
bean.Parent = lm
local base = v(0, -2, -305)
for chain = 0, 1 do
	local prev
	for i = 0, 50 do
		local a = math.rad(i * 30 + chain * 180)
		local p = base + v(math.cos(a) * 5, i * 8, math.sin(a) * 5)
		if prev then
			local len = (p - prev).Magnitude
			part(bean, "Stalk", v(len + 2, 5, 5), CFrame.lookAt((p + prev) / 2, p) * CFrame.Angles(0, math.rad(90), 0), chain == 0 and "4B974B" or "3E8E3E", {
				shape = Enum.PartType.Cylinder, collide = false, query = false,
			})
		end
		if i % 4 == 2 then
			part(bean, "Leaf", v(1, 4, 10), CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -6), "6FBF4A", {
				class = "WedgePart", collide = false, query = false,
			})
		end
		prev = p
	end
end
task.wait()
local clouds = folder(lm, "Clouds")
local rng = Random.new(7)
for i = 1, 12 do
	local cm = Instance.new("Model")
	cm.Name = "Cloud" .. i
	cm.Parent = clouds
	local c = polar(rng:NextNumber(60, 380), i * 30 + rng:NextNumber(-10, 10), rng:NextNumber(150, 220))
	for j = 1, rng:NextInteger(3, 5) do
		local s = v(rng:NextInteger(10, 24), rng:NextInteger(5, 9), rng:NextInteger(10, 20))
		part(cm, "Puff", s, c + v(rng:NextInteger(-14, 14), rng:NextInteger(-2, 3), rng:NextInteger(-10, 10)), C.white, {
			collide = false, query = false, touch = false, shadow = false,
		})
	end
end

local n = 0
for _, d in level:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return "Level parts: " .. n
