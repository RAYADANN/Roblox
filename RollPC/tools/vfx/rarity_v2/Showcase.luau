--!nocheck
-- _Showcase — rebuilds Workspace.VFXShowcase2 (Edit-mode review stand for RarityVfx2, floating at y=170, 100+ studs
-- above Workspace.VFXPreview, which is not touched). Studio command bar:
--   local S = require(game.ServerStorage.RobotRarityVFX_v2._Showcase) S.build()   -- build + start the driver
--   S.start() / S.stop()   -- driver only (effects with signatures animate only while it runs)
local M = {}
local SS = game.ServerStorage
local W1, W2 = SS.RobotModels_wave1, SS.RobotModels_wave2
local RV = require(script.Parent.RarityVfx2)
local Rar = require(game.ReplicatedStorage.Shared.Data.Rarities)

M.ORIGIN = Vector3.new(-194, 170, 110)
local CAT = { legs = "gpu", torso = "motherboard", head = "cpu", arms = "ram", shoulders = "storage", reactor = "psu", wings = "cooling", core = "case" }
local ORDER = { "head", "torso", "core", "arms", "shoulders", "reactor", "wings", "legs" }
local SLOTNAME = { legs = "Legs", torso = "Torso", head = "Head", arms = "Arms", shoulders = "Shoulders", reactor = "Reactor", wings = "Wings", core = "Core" }

M.ROBOTS = {
	{ title = "MIX A — owner example", parts = {
		legs = { "shark", "Zero-Day" }, torso = { "kraken", "Meltdown" }, head = { "bunny", "Hacked" }, arms = { "ronin", "Hacked" },
		shoulders = { "shroom", "Encrypted" }, reactor = { "sushi", "Rare" }, wings = { "kraken", "Blackout" }, core = { "shark", "Legendary" } } },
	{ title = "MIX B — early game", parts = {
		legs = { "berry", "Common" }, torso = { "boba", "Epic" }, head = { "carrot", "Legendary" }, arms = { "berry", "Supercharged" },
		shoulders = { "boba", "Cracked" }, reactor = { "carrot", "Uncommon" }, wings = { "berry", "Rare" }, core = { "boba", "Root" } } },
	{ title = "MIX C — mid ladder", parts = {
		legs = { "arcade", "Overflow" }, torso = { "arcade", "Kernel" }, head = { "checker", "Overmind" }, arms = { "arcade", "Exploit" },
		shoulders = { "checker", "Blackhat" }, reactor = { "arcade", "Firmware" }, wings = { "checker", "Kill Switch" }, core = { "arcade", "Zero-Day" } } },
	{ title = "MIX D — high ladder", parts = {
		legs = { "cogsworth", "Segfault" }, torso = { "cogsworth", "Bluescreen" }, head = { "beacon", "Fatal Error" }, arms = { "cogsworth", "Core Dump" },
		shoulders = { "beacon", "Bricked" }, reactor = { "cogsworth", "Meltdown" }, wings = { "beacon", "Corrupted" }, core = { "cogsworth", "Kill Switch" } } },
	{ title = "MIX E — god roll", parts = {
		legs = { "ronin", "Blackout" }, torso = { "ronin", "Blackout" }, head = { "ronin", "Meltdown" }, arms = { "ronin", "Core Dump" },
		shoulders = { "ronin", "Corrupted" }, reactor = { "ronin", "Bricked" }, wings = { "ronin", "Blackout" }, core = { "ronin", "Blackout" } } },
}

local function tintOf(label)
	local d = RV.defFor(label)
	if d then return d.tint end
	local key = ({ Common = "common", Uncommon = "uncommon", Rare = "rare", Epic = "epic", Legendary = "legendary" })[label]
	local t = key and Rar.TINTS[key]
	return typeof(t) == "Color3" and t or Color3.new(1, 1, 1)
end
local function hex(c) return string.format("#%02X%02X%02X", c.R * 255, c.G * 255, c.B * 255) end
local function part(parent, name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = true; p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end
local function label(parent, at, text, px, py, textSize)
	local a = part(parent, "Label", Vector3.new(0.2, 0.2, 0.2), CFrame.new(at), Color3.new(), nil)
	a.Transparency = 1; a.CanCollide = false; a.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(px, py); bb.LightInfluence = 0; bb.MaxDistance = 260; bb.SizeOffset = Vector2.new(0, 0.5)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.RichText = true; t.TextSize = textSize
	t.Font = Enum.Font.GothamBold; t.TextColor3 = Color3.new(1, 1, 1); t.Text = text; t.TextWrapped = true
	t.TextYAlignment = Enum.TextYAlignment.Bottom
	local s = Instance.new("UIStroke"); s.Thickness = 1.5; s.Color = Color3.fromRGB(10, 10, 18); s.Parent = t
	t.Parent = bb; bb.Parent = a
	return a
end
local function pedestal(parent, pos, w, rim)
	local rot = CFrame.Angles(0, 0, math.rad(90))
	part(parent, "Pedestal", Vector3.new(0.8, w, w), CFrame.new(pos + Vector3.new(0, 0.4, 0)) * rot, Color3.fromRGB(34, 34, 44), nil, Enum.PartType.Cylinder)
	part(parent, "Rim", Vector3.new(0.12, w + 0.1, w + 0.1), CFrame.new(pos + Vector3.new(0, 0.72, 0)) * rot, rim, Enum.Material.Neon, Enum.PartType.Cylinder)
	part(parent, "PedestalTop", Vector3.new(0.4, w - 0.8, w - 0.8), CFrame.new(pos + Vector3.new(0, 0.95, 0)) * rot, Color3.fromRGB(58, 60, 74), nil, Enum.PartType.Cylinder)
	return pos + Vector3.new(0, 1.15, 0)
end
local function placeItem(cat, theme, baseCF, parent)
	local src = W1[cat]:FindFirstChild(cat .. "_" .. theme) or W2[cat]:FindFirstChild(cat .. "_" .. theme)
	if not src then warn("missing", cat, theme) return nil end
	local c = src:Clone()
	c:PivotTo(baseCF * c:GetPivot())
	c.Parent = parent
	return c
end

function M.build(opts)
	opts = opts or {}
	RV.stopDriver()
	RV.ARCHIVABLE = true
	local old = workspace:FindFirstChild("VFXShowcase2")
	if old then RV.clear(old); old:Destroy() end
	local O = M.ORIGIN
	local root = Instance.new("Model"); root.Name = "VFXShowcase2"
	root:SetAttribute("Note", "VFX v2 review stand (Edit mode only). NOT for the live game. Rebuild: require(ServerStorage.RobotRarityVFX_v2._Showcase).build()")
	root.Parent = workspace
	local env = Instance.new("Folder"); env.Name = "Stage"; env.Parent = root
	part(env, "Floor", Vector3.new(170, 2, 74), CFrame.new(O + Vector3.new(0, -1, 4)), Color3.fromRGB(64, 68, 84))
	part(env, "FloorTrim", Vector3.new(170.4, 0.3, 74.4), CFrame.new(O + Vector3.new(0, -1.9, 4)), Color3.fromRGB(170, 150, 255), Enum.Material.Neon)
	part(env, "Backdrop", Vector3.new(170, 40, 2), CFrame.new(O + Vector3.new(0, 20, 40)), Color3.fromRGB(28, 30, 42))
	local face = CFrame.Angles(0, math.pi, 0)
	local scale = opts.scale or 1.6
	-- ladder of single parts (same part: kraken right arm), ranks 5..25
	local lad = Instance.new("Folder"); lad.Name = "Ladder"; lad.Parent = root
	local ranks = {}
	for r = opts.from or 5, opts.to or 25 do if RV.DEFS[r] then table.insert(ranks, r) end end
	local step = 7
	for i, r in ranks do
		local d = RV.DEFS[r]
		local x = O.X + ((#ranks + 1) / 2 - i) * step
		local pos = Vector3.new(x, O.Y, O.Z - 14)
		local stand = Instance.new("Model"); stand.Name = string.format("%02d_%s", r, d.label); stand.Parent = lad
		local top = pedestal(stand, pos, 3.6, d.tint)
		local arm = W1.ram.ram_kraken:Clone()
		for _, x2 in arm:GetDescendants() do if x2:IsA("BasePart") and x2.Name:find("_ArmL_") then x2:Destroy() end end
		arm:PivotTo(face * arm:GetPivot())
		local cf0, sz0 = arm:GetBoundingBox()
		arm:PivotTo(CFrame.new(top - Vector3.new(cf0.Position.X, cf0.Position.Y - sz0.Y / 2, cf0.Position.Z)) * arm:GetPivot())
		arm:ScaleTo(scale)
		cf0, sz0 = arm:GetBoundingBox()
		arm:PivotTo(CFrame.new(top + Vector3.new(0, 0.6, 0) - Vector3.new(cf0.Position.X, cf0.Position.Y - sz0.Y / 2, cf0.Position.Z)) * arm:GetPivot())
		arm.Parent = stand
		arm:SetAttribute("Rarity", d.label)
		RV.applyPart(arm, r, { light = (r == 17 or r == 20 or r == 23), hero = true })
		label(stand, top + Vector3.new(0, sz0.Y + ((i % 2 == 0) and 3.2 or 2.2), 0),
			string.format('<font color="%s">%s</font> <font color="#9AA0B4">%d</font>\n<font size="10" color="#C8CCDA">%s</font>', hex(d.tint), d.label, r, d.title), 120, 30, 12)
	end
	-- combined robots
	local robotsF = Instance.new("Folder"); robotsF.Name = "Robots"; robotsF.Parent = root
	local n = #M.ROBOTS
	for i, def in M.ROBOTS do
		local x = O.X + ((n + 1) / 2 - i) * 26
		local pos = Vector3.new(x, O.Y, O.Z + 18)
		local stand = Instance.new("Model"); stand.Name = string.format("R%d", i); stand.Parent = robotsF
		local top = pedestal(stand, pos, 10, Color3.fromRGB(170, 150, 255))
		local robot = Instance.new("Model"); robot.Name = "Robot"
		local baseCF = CFrame.new(top) * face
		local map = {}
		local lines = { string.format('<font size="14">%s</font>', def.title) }
		for _, slot in ORDER do
			local p = def.parts[slot]
			local item = placeItem(CAT[slot], p[1], baseCF, robot)
			if item then item:SetAttribute("Rarity", p[2]); map[item] = p[2] end
			table.insert(lines, string.format('%s: <font color="%s">%s</font>', SLOTNAME[slot], hex(tintOf(p[2])), p[2]))
		end
		robot.WorldPivot = baseCF
		robot.Parent = stand
		robot:ScaleTo(scale)
		local live = RV.applyRobot(robot, map, { budget = opts.budget or 220 })
		stand:SetAttribute("LiveEstimate", math.floor(live))
		table.insert(lines, string.format('<font size="11" color="#9AA0B4">~%d live particles (budget %d)</font>', live, opts.budget or 220))
		label(stand, top + Vector3.new(0, 9 * scale + 1.5, 0), table.concat(lines, "\n"), 180, 200, 12)
	end
	RV.startDriver()
	return root
end
function M.start() RV.startDriver() end
function M.stop() RV.stopDriver() end
return M
