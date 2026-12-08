-- Stage 1 greybox: props, surfaces (Quiet/Crunchy/Milk), HoardSpawn points (GDD 2.5, 3.3).
-- Requires 02_level (Workspace.Level) and 01_giant. Run via MCP execute_luau (Edit).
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
local VERT = CFrame.Angles(0, 0, math.rad(90))
local Y90 = CFrame.Angles(0, math.rad(90), 0)
local function folder(parent, name) local f = Instance.new("Folder") f.Name = name f.Parent = parent return f end
local function model(parent, name) local m = Instance.new("Model") m.Name = name m.Parent = parent return m end
local function frameAt(r, deg, y) local c = polar(r, deg, y) return CFrame.lookAt(c, v(0, y, 0)) end -- -Z faces the giant
local DECOR = { collide = false, query = false, touch = false, shadow = false }
local COVER = { attrs = { Cover = true } }

local level = workspace.Level
for _, n in { "Props", "Surfaces", "HoardSpawns" } do
	local o = level:FindFirstChild(n)
	if o then o:Destroy() end
end
local props = folder(level, "Props")
local surf = folder(level, "Surfaces")
local spawns = folder(level, "HoardSpawns")

-- Giant's Boot: lying on its side, hollow tunnel (Cover) ----------------
do
	local m = model(props, "Prop_GiantBoot")
	local cf = frameAt(115, 300, 5)
	local L, S = "7C5C46", "3A2A20"
	part(m, "Floor", v(24, 1.2, 14), cf * CFrame.new(0, -4.4, 0), L, COVER)
	part(m, "Roof", v(24, 1.2, 14), cf * CFrame.new(0, 4.4, 0), L, COVER)
	part(m, "Sole", v(24, 10, 1.2), cf * CFrame.new(0, 0, 6.4), S, COVER)
	part(m, "Upper", v(24, 10, 1.2), cf * CFrame.new(0, 0, -6.4), L, COVER)
	part(m, "Heel", v(5, 10, 2), cf * CFrame.new(9.5, 0, 8), S, COVER)
	for i, x in { -6, -2, 2, 6 } do
		part(m, "Lace" .. i, v(8, 0.8, 0.8), cf * CFrame.new(x, 0, -7.2) * VERT, "F2F3F3", { shape = Enum.PartType.Cylinder, collide = false })
	end
	part(m, "Sock1", v(4, 1.2, 6), cf * CFrame.new(-9, 5.6, 4), "C4281C", COVER)
	part(m, "Sock2", v(4, 1.2, 4), cf * CFrame.new(-9, 5.6, 8), "F2F3F3", COVER)
	part(m, "Sock3", v(4, 8, 1.2), cf * CFrame.new(-9, 1.6, 10.6), "C4281C", COVER)
	m.WorldPivot = cf * CFrame.new(0, -5, 0)
end

-- Overturned mug: Cover, walk on top under the handle arch; milk puddle -----
do
	local m = model(props, "Prop_Mug")
	local cf = frameAt(118, 205, 8)
	part(m, "Body", v(18, 16, 16), cf * Y90, "F2F3F3", { shape = Enum.PartType.Cylinder, attrs = { Cover = true } })
	part(m, "Stripe", v(3, 16.4, 16.4), cf * CFrame.new(0, 0, 2) * Y90, "C4281C", { shape = Enum.PartType.Cylinder, attrs = { Cover = true } })
	part(m, "Coffee", v(0.2, 14, 14), cf * CFrame.new(0, 0, -9.05) * Y90, "6B4226", { shape = Enum.PartType.Cylinder })
	part(m, "HandlePostA", v(2.4, 6, 2), cf * CFrame.new(0, 11, -5), "F2F3F3", COVER)
	part(m, "HandlePostB", v(2.4, 6, 2), cf * CFrame.new(0, 11, 5), "F2F3F3", COVER)
	part(m, "HandleTop", v(2.4, 2, 12), cf * CFrame.new(0, 15, 0), "F2F3F3", COVER)
	local milk = { attrs = { Surface = "Milk" } }
	part(m, "MilkPuddle1", v(12, 0.4, 10), cf * CFrame.new(0, -7.8, -14), "FFFFFF", milk)
	part(m, "MilkPuddle2", v(8, 0.4, 8), cf * CFrame.new(3, -7.8, -21), "FFFFFF", milk)
	part(m, "MilkPuddle3", v(6, 0.4, 6), cf * CFrame.new(-4, -7.8, -19), "FFFFFF", milk)
	m.WorldPivot = cf * CFrame.new(0, -8, 0)
end

-- Spoon bridge over the stream (south, the only dry crossing), 40 long, 4 wide
do
	local m = model(props, "Prop_SpoonBridge")
	local SIL = "A3A2A5"
	part(m, "Handle", v(4, 0.8, 28), v(0, 0.4, 109), SIL)
	part(m, "Neck", v(0.8, 8, 8), CFrame.new(0, 0.4, 123) * VERT, SIL, { shape = Enum.PartType.Cylinder })
	part(m, "Bowl", v(0.8, 12, 12), CFrame.new(0, 0.4, 129) * VERT, SIL, { shape = Enum.PartType.Cylinder })
	part(m, "BowlRim", v(1.2, 12.4, 12.4), CFrame.new(0, 0.2, 129) * VERT, "8A898C", { shape = Enum.PartType.Cylinder })
	m.WorldPivot = CFrame.new(0, 0, 115)
end

-- Stack of books: staircase lookout (Cover) ----------------------------
do
	local m = model(props, "Prop_BookStack")
	local cf = frameAt(112, 250, 0)
	part(m, "BookRed", v(20, 4, 14), cf * CFrame.new(0, 2, 0), "C4281C", COVER)
	part(m, "BookBlue", v(20, 4, 14), cf * CFrame.new(5, 6, -1), "0D69AC", COVER)
	part(m, "BookGreen", v(20, 4, 14), cf * CFrame.new(10, 10, 0), "4B974B", COVER)
	for i, o in { { 0, 2 }, { 5, 6 }, { 10, 10 } } do
		part(m, "Pages" .. i, v(19, 3.2, 0.4), cf * CFrame.new(o[1], o[2], 7.1 - (i == 2 and 1 or 0)), "F2F3F3")
	end
	m.WorldPivot = cf
end

-- 4 overturned chests in the middle ring (Cover) ------------------------
for k = 0, 3 do
	local m = model(props, "Prop_Chest" .. (k + 1))
	local cf = frameAt(70, 22.5 + k * 90, 0) * CFrame.Angles(0, math.rad(15 * (k % 3)), 0)
	part(m, "Body", v(10, 6, 8), cf * CFrame.new(0, 3, 0), "A0662E", COVER)
	part(m, "Lid", v(10, 1.2, 8.4), cf * CFrame.new(0, 2, -6) * CFrame.Angles(math.rad(-60), 0, 0), "8A5526", COVER)
	for i, c in { { -4.4, 3.6 }, { 4.4, 3.6 }, { -4.4, -3.6 }, { 4.4, -3.6 } } do
		part(m, "Corner" .. i, v(1.2, 1.2, 1.2), cf * CFrame.new(c[1], 5.6, c[2]), "F5CD30")
	end
	for i = 1, 4 do
		part(m, "Coin" .. i, v(0.4, 1.6, 1.6), cf * CFrame.new(-3 + i * 1.6, 0.2, -9 - (i % 2) * 1.5) * VERT, "F5CD30", {
			shape = Enum.PartType.Cylinder, collide = false, query = false, touch = false,
		})
	end
	m.WorldPivot = cf
end
task.wait()

-- Coin piles (Crunchy): shortest radial routes through the middle ring ------
local blockers = OverlapParams.new()
blockers.FilterType = Enum.RaycastFilterType.Include
blockers.FilterDescendantsInstances = { workspace.Giant, props }
local piles = folder(surf, "CoinPiles")
for k = 0, 7 do
	for _, r in { 60, 72, 84 } do
		local c = polar(r, k * 45, 0)
		if #workspace:GetPartBoundsInRadius(c + v(0, 2, 0), 7, blockers) == 0 then
			local m = model(piles, "CoinPile")
			for i, s in { { 7, 0.8, "C7A21D" }, { 5, 1.6, "F5CD30" }, { 3, 2.4, "C7A21D" } } do
				part(m, "Step" .. i, v(s[2] + 0.2, s[1] * 2, s[1] * 2), CFrame.new(c.X, (s[2] - 0.2) / 2, c.Z) * VERT, s[3], {
					shape = Enum.PartType.Cylinder, attrs = { Surface = "Crunchy" },
				})
			end
			for i = 1, 4 do
				local cc = c + polar(8, i * 90 + r, 0.2)
				part(m, "Coin", v(0.4, 1.6, 1.6), CFrame.new(cc) * VERT, "F5CD30", {
					shape = Enum.PartType.Cylinder, collide = false, query = false, touch = false,
				})
			end
		end
	end
end
task.wait()

-- Moss paths (Quiet): winding 5-wide strips from each ramp foot to the middle ring
local moss = folder(surf, "MossPaths")
local function inStream(r, deg)
	deg = deg % 360
	return r > 108 and r < 122 and deg > 13 and deg < 167
end
for k = 0, 7 do
	local m = model(moss, "MossPath" .. (k + 1))
	local pts = {}
	for i = 0, 24 do
		local t = i / 24
		local r = 140 - 50 * t
		local deg = k * 45 + math.deg((14 * math.sin(2.5 * math.pi * t)) / r)
		pts[i] = polar(r, deg, 0.2)
	end
	for i = 1, 24 do
		local a, b = pts[i - 1], pts[i]
		local mid = (a + b) / 2
		local r = math.sqrt(mid.X ^ 2 + mid.Z ^ 2)
		local deg = math.deg(math.atan2(mid.Z, mid.X))
		if not inStream(r, deg) then
			part(m, "Moss", v(5, 0.4, (b - a).Magnitude + 1), CFrame.lookAt(mid, b), "6B8E3A", { attrs = { Surface = "Quiet" } })
			if i % 3 == 0 then
				local side = (b - a).Unit:Cross(v(0, 1, 0))
				local s = (i % 6 == 0) and 1 or -1
				part(m, "Tuft", v(2, 2, 2), mid + side * 3.2 * s + v(0, 0.6, 0), "7FA34A", {
					shape = Enum.PartType.Ball, collide = false, query = false, touch = false,
				})
			end
		end
	end
end
task.wait()

-- HoardSpawn points: Outer 24, Middle 16, Inner 4 on the ground (+4 on the giant), Hand/Teddy on the giant
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.FilterDescendantsInstances = { spawns }
local RING_COLOR = { Outer = "B4B4B4", Middle = "4CD964", Inner = "3B9CFF" }
local function addSpawn(ring, x, z)
	local hit = workspace:Raycast(v(x, 80, z), v(0, -120, 0), rp)
	local y = hit and hit.Position.Y or 0
	local p = part(spawns, "HoardSpawn_" .. ring, v(2, 0.4, 2), v(x, y + 0.2, z), RING_COLOR[ring], {
		material = Enum.Material.Neon, transparency = 0.5, collide = false, query = false, touch = false, shadow = false,
		attrs = { Ring = ring },
	})
	p:AddTag("HoardSpawn")
end
for i = 0, 23 do
	local c = polar(i % 2 == 0 and 100 or 130, i * 15 + 7.5, 0)
	addSpawn("Outer", c.X, c.Z)
end
for i = 0, 15 do
	local c = polar(i % 2 == 0 and 62 or 80, i * 22.5 + 11.25, 0)
	addSpawn("Middle", c.X, c.Z)
end
for _, p in { { -41, -20 }, { -41, 18 }, { -5, -32 }, { 5, 26 } } do
	addSpawn("Inner", p[1], p[2])
end

local counts = {}
for _, s in game:GetService("CollectionService"):GetTagged("HoardSpawn") do
	local r = s:GetAttribute("Ring")
	counts[r] = (counts[r] or 0) + 1
end
local n = 0
for _, f in { props, surf, spawns } do
	for _, d in f:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
end
return ("props/surfaces/spawns parts: %d; spawns Outer=%d Middle=%d Inner=%d Hand=%d Teddy=%d"):format(
	n, counts.Outer or 0, counts.Middle or 0, counts.Inner or 0, counts.Hand or 0, counts.Teddy or 0)
