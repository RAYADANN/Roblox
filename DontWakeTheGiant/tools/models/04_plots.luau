-- Stage 1 greybox: Workspace.Level.Plots.Plot1..Plot8 (GDD 6.1, scene contract). Run via MCP execute_luau (Edit).
-- Plot local frame: -Z (front, entrance) faces the giant. Centers on radius 200 at 0,45..315 deg, floor top Y 18.4.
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
local function label(p, face, texts)
	local g = Instance.new("SurfaceGui")
	g.Name = "SignGui"
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = g
	for i, t in texts do
		local l = Instance.new("TextLabel")
		l.Name = t[1]
		l.LayoutOrder = i
		l.Size = UDim2.fromScale(1, t[3])
		l.BackgroundTransparency = 1
		l.Text = t[2]
		l.TextScaled = true
		l.Font = Enum.Font.FredokaOne
		l.TextColor3 = hex("FFFFFF")
		l.TextStrokeTransparency = 0.3
		l.Parent = g
	end
	g.Parent = p
	return g
end

local COLORS = { "C4281C", "0D69AC", "3BB54A", "F5CD30", "8E44C9", "F08A24", "F06AA8", "3FC6E0" } -- GDD 6.1 order
local Y = 18
local level = workspace.Level
local old = level:FindFirstChild("Plots")
if old then old:Destroy() end
local plots = Instance.new("Folder")
plots.Name = "Plots"
plots.Parent = level

for i = 1, 8 do
	local deg = (i - 1) * 45
	local c = polar(200, deg, Y)
	local cf = CFrame.lookAt(c, v(0, Y, 0))
	local col = COLORS[i]
	local m = Instance.new("Model")
	m.Name = "Plot" .. i
	m:SetAttribute("PlotIndex", i)
	m:SetAttribute("PlotColor", hex(col))
	m.Parent = plots
	local L = function(x, y, z) return cf * CFrame.new(x, y, z) end

	local floor = part(m, "Floor", v(40, 0.4, 40), L(0, 0.2, 0), "62B062")
	-- Fence 1.2 high in the plot color, 8-wide entrance at the front
	local fence = Instance.new("Folder")
	fence.Name = "Fence"
	fence.Parent = m
	part(fence, "Back", v(40, 1.2, 1), L(0, 1, 19.5), col)
	part(fence, "Left", v(1, 1.2, 40), L(-19.5, 1, 0), col)
	part(fence, "Right", v(1, 1.2, 40), L(19.5, 1, 0), col)
	part(fence, "FrontL", v(15, 1.2, 1), L(-12.5, 1, -19.5), col)
	part(fence, "FrontR", v(15, 1.2, 1), L(12.5, 1, -19.5), col)
	-- Entrance: two posts + sign (owner name and income, readable from the valley)
	part(m, "PostL", v(2, 8, 2), L(-5, 4.4, -19.5), "A0662E")
	part(m, "PostR", v(2, 8, 2), L(5, 4.4, -19.5), "A0662E")
	local sign = part(m, "Sign", v(12, 3.6, 0.6), L(0, 10.2, -19.5), "A0662E")
	label(sign, Enum.NormalId.Front, { { "OwnerName", "Empty plot", 0.55 }, { "Income", "0/s", 0.45 } })
	-- Lock: stand + big red button inside the entrance
	part(m, "LockStand", v(2, 3, 2), L(7.5, 1.9, -16), "636067")
	part(m, "LockButton", v(0.8, 1.6, 1.6), L(7.5, 3.8, -16) * CFrame.Angles(0, 0, math.rad(90)), "FF2B2B", {
		shape = Enum.PartType.Cylinder,
	})
	-- Barrier: ForceField walls around the perimeter, hidden until the lock is on
	local barrier = Instance.new("Folder")
	barrier.Name = "Barrier"
	barrier.Parent = m
	local bo = { material = Enum.Material.ForceField, transparency = 1, collide = false, query = false, shadow = false }
	part(barrier, "Front", v(41, 12, 0.4), L(0, 6.4, -20.5), col, bo)
	part(barrier, "Back", v(41, 12, 0.4), L(0, 6.4, 20.5), col, bo)
	part(barrier, "Left", v(0.4, 12, 41), L(-20.5, 6.4, 0), col, bo)
	part(barrier, "Right", v(0.4, 12, 41), L(20.5, 6.4, 0), col, bo)
	-- Spawn point (invisible), just inside the entrance, facing the giant
	part(m, "Spawn", v(4, 1, 4), L(0, 0.9, -12), "FFFFFF", { transparency = 1, collide = false, query = false, touch = false, shadow = false })
	-- Pedestals P1..P6 (stage 1): two 4x1.2x4 bricks, neon rim lights up in rarity color when occupied
	local peds = Instance.new("Folder")
	peds.Name = "Pedestals"
	peds.Parent = m
	for s = 1, 6 do
		local x = -15.75 + 4.5 * s
		local p = part(peds, "P" .. s, v(4, 2.4, 4), L(x, 1.6, 4), "A3A2A5", { attrs = { Slot = s } })
		part(p, "Seam", v(4.05, 0.1, 4.05), L(x, 1.6, 4), "8A898C", { collide = false, query = false })
		part(p, "Rim", v(4.2, 0.2, 4.2), L(x, 2.9, 4), "B4B4B4", {
			material = Enum.Material.Neon, transparency = 1, collide = false, query = false, touch = false,
		})
	end
	-- Stage 2 placeholders (no logic yet)
	local sell = part(m, "SellBox", v(4, 4, 4), L(-15, 2.4, -14), "A0662E")
	label(sell, Enum.NormalId.Front, { { "Title", "SELL", 1 } })
	label(sell, Enum.NormalId.Top, { { "Title", "SELL", 1 } })
	local board = part(m, "UpgradeBoard", v(8, 5, 0.6), L(-13, 4.4, 17), "A0662E")
	label(board, Enum.NormalId.Front, { { "Title", "UPGRADES", 1 } })
	part(m, "IndexLectern", v(2, 3, 2), L(13, 1.9, 15), "8A5526")
	part(m, "IndexBook", v(4, 0.8, 3), L(13, 3.8, 15) * CFrame.Angles(math.rad(-20), 0, 0), "8E44C9")

	m.PrimaryPart = floor
	m.WorldPivot = L(0, 0.4, 0)
end

-- The default SpawnLocation sat at (0,0.5,0) inside the giant: move it onto Plot1
local sl = workspace:FindFirstChildOfClass("SpawnLocation")
if sl then
	sl.CFrame = plots.Plot1.Spawn.CFrame * CFrame.new(0, -0.3, 0)
end

local n = 0
for _, d in plots:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return "Plot parts total: " .. n .. " (per plot " .. n / 8 .. ")"
