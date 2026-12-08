--!nocheck
-- _Preview — rebuilds Workspace.VFXPreview (Edit-mode review stand on a floating platform above spawn).
-- Studio command bar: local P = require(game.ServerStorage.RobotRarityVFX._Preview) P.build()
-- (orbit rigs spin only while the driver runs: P.start(); stop with P.stop())
local M = {}
local W = game.ServerStorage.RobotModels_wave1
local RV = require(script.Parent.RarityVfx)
local Rar = require(game.ReplicatedStorage.Shared.Data.Rarities)

M.ORIGIN = Vector3.new(-194, 60, 100) -- platform top centre
local CAT = { legs = "gpu", torso = "motherboard", head = "cpu", arms = "ram", shoulders = "storage", reactor = "psu", wings = "cooling", core = "case" }
local ORDER = { "head", "torso", "core", "arms", "shoulders", "reactor", "wings", "legs" }
local SLOTNAME = { legs = "Legs", torso = "Torso", head = "Head", arms = "Arms", shoulders = "Shoulders", reactor = "Reactor", wings = "Wings", core = "Core" }

M.ROBOTS = {
	{ title = "MIX A — owner example", parts = {
		legs = { "shark", "Zero-Day" }, torso = { "kraken", "Meltdown" }, head = { "bunny", "Hacked" }, arms = { "ronin", "Hacked" },
		shoulders = { "shroom", "Encrypted" }, reactor = { "sushi", "Rare" }, wings = { "kraken", "Blackout" }, core = { "shark", "Legendary" } } },
	{ title = "MIX B — early game", parts = {
		legs = { "bunny", "Common" }, torso = { "shroom", "Epic" }, head = { "shark", "Legendary" }, arms = { "sushi", "Supercharged" },
		shoulders = { "bunny", "Cracked" }, reactor = { "ronin", "Uncommon" }, wings = { "shroom", "Rare" }, core = { "kraken", "Root" } } },
	{ title = "MIX C — mid ladder", parts = {
		legs = { "ronin", "Overflow" }, torso = { "sushi", "Root" }, head = { "kraken", "Kernel" }, arms = { "shark", "Exploit" },
		shoulders = { "ronin", "Blackhat" }, reactor = { "kraken", "Firmware" }, wings = { "bunny", "Overmind" }, core = { "sushi", "Zero-Day" } } },
	{ title = "MIX D — high ladder", parts = {
		legs = { "kraken", "Segfault" }, torso = { "bunny", "Bluescreen" }, head = { "ronin", "Fatal Error" }, arms = { "kraken", "Kill Switch" },
		shoulders = { "sushi", "Bricked" }, reactor = { "shark", "Core Dump" }, wings = { "sushi", "Corrupted" }, core = { "ronin", "Meltdown" } } },
	{ title = "MIX E — god roll (budget test)", parts = {
		legs = { "ronin", "Blackout" }, torso = { "ronin", "Blackout" }, head = { "sushi", "Meltdown" }, arms = { "bunny", "Core Dump" },
		shoulders = { "kraken", "Corrupted" }, reactor = { "bunny", "Bricked" }, wings = { "ronin", "Blackout" }, core = { "bunny", "Blackout" } } },
}

local function tintOf(label)
	local f = RV.folderFor(label)
	local key = f and f:GetAttribute("Key")
	local t = key and Rar.TINTS[key]
	return typeof(t) == "Color3" and t or Color3.new(1, 1, 1)
end
local function hex(c) return string.format("#%02X%02X%02X", c.R * 255, c.G * 255, c.B * 255) end

local function part(parent, name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = true; p.CanQuery = true; p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end

-- billboard with constant on-screen size (pixels)
local function label(parent, at, text, px, py, textSize)
	local a = part(parent, "Label", Vector3.new(0.2, 0.2, 0.2), CFrame.new(at), Color3.new(), nil)
	a.Transparency = 1; a.CanCollide = false; a.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(px, py); bb.LightInfluence = 0; bb.MaxDistance = 200
	bb.SizeOffset = Vector2.new(0, 0.5)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.RichText = true; t.TextScaled = false; t.TextSize = textSize
	t.Font = Enum.Font.GothamBold; t.TextColor3 = Color3.new(1, 1, 1); t.Text = text; t.LineHeight = 1.0; t.TextWrapped = true
	t.TextYAlignment = Enum.TextYAlignment.Bottom
	local s = Instance.new("UIStroke"); s.Thickness = 1.5; s.Color = Color3.fromRGB(10, 10, 18); s.Parent = t
	t.Parent = bb; bb.Parent = a
	return a
end

local function pedestal(parent, pos, w, rim)
	local rot = CFrame.Angles(0, 0, math.rad(90))
	part(parent, "Pedestal", Vector3.new(0.8, w, w), CFrame.new(pos + Vector3.new(0, 0.4, 0)) * rot, Color3.fromRGB(38, 38, 48), nil, Enum.PartType.Cylinder)
	part(parent, "Rim", Vector3.new(0.14, w + 0.1, w + 0.1), CFrame.new(pos + Vector3.new(0, 0.72, 0)) * rot, rim, Enum.Material.Neon, Enum.PartType.Cylinder)
	part(parent, "PedestalTop", Vector3.new(0.4, w - 0.8, w - 0.8), CFrame.new(pos + Vector3.new(0, 0.95, 0)) * rot, Color3.fromRGB(70, 72, 88), nil, Enum.PartType.Cylinder)
	return pos + Vector3.new(0, 1.15, 0)
end

local function placeItem(cat, theme, baseCF, parent)
	local src = W[cat]:FindFirstChild(cat .. "_" .. theme)
	if not src then return nil end
	local c = src:Clone()
	c:PivotTo(baseCF * c:GetPivot())
	c.Parent = parent
	return c
end

function M.build(opts)
	opts = opts or {}
	RV.ARCHIVABLE = true
	local old = workspace:FindFirstChild("VFXPreview")
	if old then old:Destroy() end
	local O = M.ORIGIN
	local root = Instance.new("Model"); root.Name = "VFXPreview"
	root:SetAttribute("Note", "VFX review stand (Edit mode only). NOT for the live game: delete before publishing. Rebuild: require(ServerStorage.RobotRarityVFX._Preview).build()")
	root.Parent = workspace
	-- platform + backdrop (dark wall behind robots, floor mid-grey: effects are judged on both)
	local env = Instance.new("Folder"); env.Name = "Stage"; env.Parent = root
	part(env, "Floor", Vector3.new(132, 2, 62), CFrame.new(O + Vector3.new(0, -1, 0)), Color3.fromRGB(78, 82, 96))
	part(env, "FloorTrim", Vector3.new(132.4, 0.3, 62.4), CFrame.new(O + Vector3.new(0, -1.9, 0)), Color3.fromRGB(127, 211, 255), Enum.Material.Neon)
	part(env, "Backdrop", Vector3.new(132, 34, 2), CFrame.new(O + Vector3.new(0, 17, 30)), Color3.fromRGB(22, 24, 34))
	part(env, "SpawnPad", Vector3.new(8, 1, 8), CFrame.new(O + Vector3.new(0, 0.5, -26)), Color3.fromRGB(127, 211, 255), Enum.Material.Neon)
	local face = CFrame.Angles(0, math.pi, 0) -- templates face +Z; stand faces -Z (camera side)
	local scale = opts.scale or 1.6
	-- ROW 1: combined robots (left -> right on screen = A..E)
	local robotsF = Instance.new("Folder"); robotsF.Name = "Robots"; robotsF.Parent = root
	local n = #M.ROBOTS
	for i, def in M.ROBOTS do
		local x = O.X - (i - (n + 1) / 2) * 16
		local pos = Vector3.new(x, O.Y, O.Z + 16)
		local stand = Instance.new("Model"); stand.Name = string.format("R%d", i); stand.Parent = robotsF
		local top = pedestal(stand, pos, 9.6, Color3.fromRGB(127, 211, 255))
		local robot = Instance.new("Model"); robot.Name = "Robot"
		local baseCF = CFrame.new(top) * face
		local map = {}
		local lines = { string.format('<font size="14">%s</font>', def.title) }
		for _, slot in ORDER do
			local p = def.parts[slot]
			local item = placeItem(CAT[slot], p[1], baseCF, robot)
			if item then
				item:SetAttribute("Rarity", p[2])
				map[item] = p[2]
			end
			table.insert(lines, string.format('%s: <font color="%s">%s</font>', SLOTNAME[slot], hex(tintOf(p[2])), p[2]))
		end
		robot.WorldPivot = baseCF
		robot.Parent = stand
		robot:ScaleTo(scale)
		local live = RV.applyRobot(robot, map, { budget = opts.budget or 140 })
		stand:SetAttribute("LiveParticles", math.floor(live))
		table.insert(lines, string.format('<font size="11" color="#9AA0B4">~%d live particles (budget %d)</font>', live, opts.budget or 140))
		label(stand, top + Vector3.new(0, 8.8 * scale + 0.8, 0), table.concat(lines, "\n"), 168, 200, 12)
	end
	-- ROW 2: every rarity alone on one arm (ram_kraken, right arm), ranks left -> right
	local armsF = Instance.new("Folder"); armsF.Name = "ArmLadder"; armsF.Parent = root
	local list = {}
	for _, f in script.Parent:GetChildren() do
		if f:IsA("Folder") and f:GetAttribute("Rank") and not f:GetAttribute("VariantOf") then table.insert(list, f) end
	end
	table.sort(list, function(a, b) return a:GetAttribute("Rank") < b:GetAttribute("Rank") end)
	local aStep = 4.8
	for i, f in list do
		local x = O.X - (i - (#list + 1) / 2) * aStep
		local pos = Vector3.new(x, O.Y, O.Z - 8)
		local stand = Instance.new("Model"); stand.Name = string.format("%02d_%s", f:GetAttribute("Rank"), f.Name); stand.Parent = armsF
		local top = pedestal(stand, pos, 3.2, tintOf(f.Name))
		local arm = W.ram.ram_kraken:Clone()
		for _, d in arm:GetDescendants() do
			if d:IsA("BasePart") and d.Name:find("_ArmL_") then d:Destroy() end
		end
		arm:PivotTo(face * arm:GetPivot())
		local cf0, sz0 = arm:GetBoundingBox()
		arm:PivotTo(CFrame.new(top - Vector3.new(cf0.Position.X, cf0.Position.Y - sz0.Y / 2, cf0.Position.Z)) * arm:GetPivot())
		arm:ScaleTo(scale) -- in-game part size (robot x1.6)
		cf0, sz0 = arm:GetBoundingBox()
		arm:PivotTo(CFrame.new(top - Vector3.new(cf0.Position.X, cf0.Position.Y - sz0.Y / 2, cf0.Position.Z)) * arm:GetPivot())
		arm.Parent = stand
		arm:SetAttribute("Rarity", f.Name)
		RV.applyPart(arm, f.Name, { aura = true, orbit = true, light = f:FindFirstChild("Light") ~= nil })
		local up = (i % 2 == 0) and 1.2 or 0.3
		label(stand, top + Vector3.new(0, sz0.Y + up, 0),
			string.format('<font color="%s">%s</font> <font color="#9AA0B4">%d</font>', hex(tintOf(f.Name)), f.Name, f:GetAttribute("Rank")), 110, 16, 11)
	end
	RV.startDriver()
	return root
end

function M.start() RV.startDriver() end
function M.stop() RV.stopDriver() end
return M
