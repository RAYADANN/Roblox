--!nocheck
-- _PreviewBlackout — Edit-mode review stand for the three Blackout variants: Workspace.VFXPreview_Blackout
-- (behind the VFXPreview backdrop; VFXPreview itself is not touched).
-- Row 1: the same arm (ram_kraken right arm) with Blackout A/B/C, once on a LIGHT panel and once on a DARK panel.
-- Row 2: one full robot per variant (wave-1 + wave-2 parts) mixed with other rarities.
-- Studio command bar: local P = require(game.ServerStorage.RobotRarityVFX._PreviewBlackout) P.build()
--   P.backdrop("light"/"dark") recolours the robots' back wall; P.start()/P.stop() run the driver.
local M = {}
local SS = game.ServerStorage
local W1, W2 = SS.RobotModels_wave1, SS.RobotModels_wave2
local RV = require(script.Parent.RarityVfx)
local Rar = require(game.ReplicatedStorage.Shared.Data.Rarities)

M.ORIGIN = Vector3.new(-194, 60, 160) -- platform top centre (behind the VFXPreview backdrop, which is at z = 130)
M.VARS = { { "Blackout", "Blackout A", "Eclipse Crown" }, { "Blackout_VarB", "Blackout B", "Void Rift" }, { "Blackout_VarC", "Blackout C", "Grid Failure" } }
local CAT = { legs = "gpu", torso = "motherboard", head = "cpu", arms = "ram", shoulders = "storage", reactor = "psu", wings = "cooling", core = "case" }
local ORDER = { "head", "torso", "core", "arms", "shoulders", "reactor", "wings", "legs" }
local SLOTNAME = { legs = "Legs", torso = "Torso", head = "Head", arms = "Arms", shoulders = "Shoulders", reactor = "Reactor", wings = "Wings", core = "Core" }
-- { theme, wave, rarity }  ("BO" = the variant being shown)
M.ROBOTS = {
	{ legs = { "drake", 2, "Kernel" }, torso = { "kraken", 1, "BO" }, head = { "hexa", 2, "Meltdown" }, arms = { "ronin", 1, "Encrypted" },
		shoulders = { "geode", 2, "Legendary" }, reactor = { "isotope", 2, "Core Dump" }, wings = { "drake", 2, "BO" }, core = { "shark", 1, "Rare" } },
	{ legs = { "glacier", 2, "Root" }, torso = { "invader", 2, "BO" }, head = { "kraken", 1, "BO" }, arms = { "glacier", 2, "Hacked" },
		shoulders = { "imp", 2, "Corrupted" }, reactor = { "bunny", 1, "Epic" }, wings = { "hydra", 2, "Overmind" }, core = { "invader", 2, "Firmware" } },
	{ legs = { "ronin", 1, "BO" }, torso = { "gridlock", 2, "Kill Switch" }, head = { "beacon", 2, "Zero-Day" }, arms = { "gridlock", 2, "BO" },
		shoulders = { "ronin", 1, "Bluescreen" }, reactor = { "hardhat", 2, "BO" }, wings = { "drone", 2, "Segfault" }, core = { "beacon", 2, "Legendary" } },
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
local function label(parent, at, text, px, py, textSize)
	local a = part(parent, "Label", Vector3.new(0.2, 0.2, 0.2), CFrame.new(at), Color3.new(), nil)
	a.Transparency = 1; a.CanCollide = false; a.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(px, py); bb.LightInfluence = 0; bb.MaxDistance = 200; bb.SizeOffset = Vector2.new(0, 0.5)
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
	part(parent, "Pedestal", Vector3.new(0.8, w, w), CFrame.new(pos + Vector3.new(0, 0.4, 0)) * rot, Color3.fromRGB(38, 38, 48), nil, Enum.PartType.Cylinder)
	part(parent, "Rim", Vector3.new(0.14, w + 0.1, w + 0.1), CFrame.new(pos + Vector3.new(0, 0.72, 0)) * rot, rim, Enum.Material.Neon, Enum.PartType.Cylinder)
	part(parent, "PedestalTop", Vector3.new(0.4, w - 0.8, w - 0.8), CFrame.new(pos + Vector3.new(0, 0.95, 0)) * rot, Color3.fromRGB(70, 72, 88), nil, Enum.PartType.Cylinder)
	return pos + Vector3.new(0, 1.15, 0)
end
local function placeItem(cat, theme, wave, baseCF, parent)
	local W = wave == 2 and W2 or W1
	local src = W[cat]:FindFirstChild(cat .. "_" .. theme)
	if not src then warn("missing", cat, theme) return nil end
	local c = src:Clone()
	c:PivotTo(baseCF * c:GetPivot())
	c.Parent = parent
	return c
end

local LIGHT, DARK = Color3.fromRGB(226, 228, 236), Color3.fromRGB(16, 16, 24)
function M.backdrop(mode)
	local root = workspace:FindFirstChild("VFXPreview_Blackout")
	local b = root and root:FindFirstChild("Stage") and root.Stage:FindFirstChild("RobotWall")
	if b then b.Color = mode == "light" and LIGHT or DARK end
end

function M.build(opts)
	opts = opts or {}
	RV.ARCHIVABLE = true
	local old = workspace:FindFirstChild("VFXPreview_Blackout")
	if old then RV.clear(old); old:Destroy() end
	local O = M.ORIGIN
	local root = Instance.new("Model"); root.Name = "VFXPreview_Blackout"
	root:SetAttribute("Note", "Blackout variants A/B/C review stand (Edit mode only). Delete before publishing. Rebuild: require(ServerStorage.RobotRarityVFX._PreviewBlackout).build()")
	root.Parent = workspace
	local env = Instance.new("Folder"); env.Name = "Stage"; env.Parent = root
	part(env, "Floor", Vector3.new(60, 2, 38), CFrame.new(O + Vector3.new(0, -1, 0)), Color3.fromRGB(78, 82, 96))
	part(env, "FloorTrim", Vector3.new(60.4, 0.3, 38.4), CFrame.new(O + Vector3.new(0, -1.9, 0)), Color3.fromRGB(232, 232, 255), Enum.Material.Neon)
	part(env, "RobotWall", Vector3.new(60, 32, 1), CFrame.new(O + Vector3.new(0, 16, 19)), DARK)
	-- arm row panels: light (left on screen = +X) and dark (right = -X)
	part(env, "PanelLight", Vector3.new(26, 7.5, 0.6), CFrame.new(O + Vector3.new(14, 3.75, -2)), LIGHT)
	part(env, "PanelDark", Vector3.new(26, 7.5, 0.6), CFrame.new(O + Vector3.new(-14, 3.75, -2)), DARK)
	part(env, "Riser", Vector3.new(60, 6, 16), CFrame.new(O + Vector3.new(0, 3, 10)), Color3.fromRGB(60, 63, 76))
	label(env, O + Vector3.new(0, 9.5, -2), '<font size="20">Blackout variants</font>', 300, 30, 20)
	local face = CFrame.Angles(0, math.pi, 0)
	local scale = 1.6
	-- ROW 1: arms
	local armsF = Instance.new("Folder"); armsF.Name = "Arms"; armsF.Parent = root
	for side = 1, 2 do
		for i, v in M.VARS do
			local x = side == 1 and (O.X + 22 - (i - 1) * 8) or (O.X - 6 - (i - 1) * 8)
			local pos = Vector3.new(x, O.Y, O.Z - 8)
			local stand = Instance.new("Model"); stand.Name = string.format("%s_%s", v[1], side == 1 and "light" or "dark"); stand.Parent = armsF
			local top = pedestal(stand, pos, 3.2, Color3.fromRGB(232, 232, 255))
			local arm = W1.ram.ram_kraken:Clone()
			for _, d in arm:GetDescendants() do
				if d:IsA("BasePart") and d.Name:find("_ArmL_") then d:Destroy() end
			end
			arm:PivotTo(face * arm:GetPivot())
			arm:ScaleTo(scale)
			local cf0, sz0 = arm:GetBoundingBox()
			arm:PivotTo(CFrame.new(top - Vector3.new(cf0.Position.X, cf0.Position.Y - sz0.Y / 2, cf0.Position.Z)) * arm:GetPivot())
			arm.Parent = stand
			arm:SetAttribute("Rarity", v[1])
			RV.applyPart(arm, v[1], { aura = true, orbit = true, light = true })
			label(stand, top + Vector3.new(0, sz0.Y + 0.6, 0), string.format('<font color="#E8E8FF">%s</font>\n<font size="10" color="#9AA0B4">%s</font>', v[2], v[3]), 120, 30, 13)
		end
	end
	-- ROW 2: robots
	local robotsF = Instance.new("Folder"); robotsF.Name = "Robots"; robotsF.Parent = root
	for i, v in M.VARS do
		local def = M.ROBOTS[i]
		local x = O.X + (2 - i) * 17
		local pos = Vector3.new(x, O.Y + 6, O.Z + 10)
		local stand = Instance.new("Model"); stand.Name = "Robot_" .. v[2]:gsub(" ", ""); stand.Parent = robotsF
		local top = pedestal(stand, pos, 9.6, Color3.fromRGB(232, 232, 255))
		local robot = Instance.new("Model"); robot.Name = "Robot"
		local baseCF = CFrame.new(top) * face
		local map = {}
		local lines = { string.format('<font size="15">%s — %s</font>', v[2], v[3]) }
		for _, slot in ORDER do
			local p = def[slot]
			local rar = p[3] == "BO" and v[1] or p[3]
			local item = placeItem(CAT[slot], p[1], p[2], baseCF, robot)
			if item then item:SetAttribute("Rarity", rar); map[item] = rar end
			local shown = p[3] == "BO" and v[2] or p[3]
			table.insert(lines, string.format('%s: <font color="%s">%s</font>', SLOTNAME[slot], hex(tintOf(rar)), shown))
		end
		robot.WorldPivot = baseCF
		robot.Parent = stand
		robot:ScaleTo(scale)
		local live = RV.applyRobot(robot, map, { budget = opts.budget or 140 })
		stand:SetAttribute("LiveParticles", math.floor(live))
		table.insert(lines, string.format('<font size="11" color="#9AA0B4">~%d live particles (budget %d)</font>', live, opts.budget or 140))
		label(stand, top + Vector3.new(0, 8.8 * scale + 1.2, 0), table.concat(lines, "\n"), 180, 200, 12)
	end
	-- one driver for all stands (VFXPreview included): stop an older RarityVfx driver so orbits are not driven twice
	if _G.RVFX_RV and _G.RVFX_RV ~= RV and _G.RVFX_RV.stopDriver then pcall(_G.RVFX_RV.stopDriver) end
	_G.RVFX_RV = RV
	RV.startDriver()
	return root
end

function M.start() RV.startDriver() end
function M.stop() RV.stopDriver() end
return M
