--!nonstrict
-- build_vfx_showcase: builds workspace.VfxShowcase (DevOnly) from ReplicatedStorage.Assets.Vfx. Safe to rerun (replaces the folder).
-- Scripts inside (Driver, Sync) get their Source from tools/vfx_showcase_driver.luau and tools/vfx_sync.luau (installed separately).
local vfx = game:GetService("ReplicatedStorage").Assets.Vfx
local prev = workspace:FindFirstChild("VfxShowcase")
local keep = {}
if prev then
	for _, n in { "Driver", "Sync" } do
		if prev:FindFirstChild(n) then
			keep[n] = prev[n]
			keep[n].Parent = nil
		end
	end
	prev:Destroy()
end
local CENTER, STEP = Vector3.new(-320, 0, -170), 14
local root = Instance.new("Folder")
root.Name = "VfxShowcase"
root:SetAttribute("DevOnly", true)
root:SetAttribute("Readme", "Edit emitters here, then require(workspace.VfxShowcase.Sync)(). Not part of the game until synced. Delete before publishing.")

local UNITS = {
	{ "Rider", "Spray", "Attachment", "Шлейф порошка из-под хвоста. Fx.SnowSpray (здесь на максимуме скорости)" },
	{ "Rider", "Carve", "Attachment", "Веер снега и комья на кантовке. Fx.SnowSpray при |Lean| > 0.25" },
	{ "Rider", "Wobble", "Attachment", "Жёлтая зона баланса: брызги и блики. Fx.Wobble" },
	{ "Rider", "BoostStream", "Attachment", "Искры и штрихи ускорителя, 1 с. Fx.Boost" },
	{ "Rider", "Groove", "Trail", "След-бороздка на снегу (Trail, едет туда-сюда). Fx.SnowSpray" },
	{ "Rider", "BoostTrail", "Trail", "Тёплая лента позади райдера (Trail). Fx.Boost" },
	{ "OneShot", "Boost", "Folder", "Вспышка и кольцо при ускорителе. Fx.Boost" },
	{ "OneShot", "Land", "Folder", "Пуф приземления. Fx.Land" },
	{ "OneShot", "Crash", "Folder", "Взрыв снега при краше. Fx.Crash" },
	{ "OneShot", "BoneBreak", "Folder", "CRACK на сломанной кости. Fx.BoneBreak" },
	{ "OneShot", "Pickup", "Folder", "Подбор снежинки. Fx.Pickup" },
	{ "OneShot", "Record", "Folder", "Салют с конфетти при рекорде. Fx.Record" },
	{ "Camera", "SnowBox", "Part", "Снегопад у камеры. Ambient (бокс уменьшен для показа)" },
	{ "Camera", "LobbySparkle", "Part", "Блики и пыль в лобби. Ambient (бокс уменьшен)" },
}
local ROW = { Rider = 0, OneShot = 1, Camera = 2 }

local slab = Instance.new("Part")
slab.Name = "SnowSlab"
slab.Anchored, slab.Size, slab.Position = true, Vector3.new(104, 1, 62), Vector3.new(CENTER.X, 0.5, CENTER.Z)
slab.Color, slab.Material = Color3.fromRGB(235, 242, 250), Enum.Material.Snow
slab.Parent = root

local function aim(dir: Vector3): CFrame
	dir = dir.Unit
	local ref = math.abs(dir.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis
	return CFrame.fromMatrix(Vector3.zero, ref:Cross(dir).Unit, dir)
end

local cols = { Rider = 0, OneShot = 0, Camera = 0 }
for _, u in UNITS do
	local group, name, kind, caption = u[1], u[2], u[3], u[4]
	local tpl = vfx[group][name]
	local col = cols[group]
	cols[group] += 1
	local x, z = CENTER.X + (col - 2.5) * STEP, CENTER.Z + (ROW[group] - 1) * STEP
	local unit = Instance.new("Model")
	unit.Name = name
	unit:SetAttribute("Template", name)
	unit:SetAttribute("Group", group)
	unit:SetAttribute("Kind", kind)
	unit:SetAttribute("DevOnly", true)

	local ped = Instance.new("Part")
	ped.Name = "Pedestal"
	ped.Anchored, ped.Size, ped.Position = true, Vector3.new(8, 1.5, 8), Vector3.new(x, 1.75, z)
	ped.Color, ped.Material = Color3.fromRGB(70, 85, 110), Enum.Material.Plastic
	ped.TopSurface = Enum.SurfaceType.Studs
	ped.Parent = unit
	local top = 2.5

	local mount
	if kind == "Part" then
		mount = tpl:Clone()
		mount:SetAttribute("_Size", tpl.Size)
		mount:SetAttribute("_PCF", tpl.CFrame)
		local big = name == "SnowBox"
		mount.Size = big and Vector3.new(12, 1, 12) or Vector3.new(12, 8, 12)
		mount.CFrame = CFrame.new(x, top + (big and 9 or 5), z)
	else
		mount = Instance.new("Part")
		mount.Size, mount.Transparency = Vector3.new(0.4, 0.4, 0.4), 1
		mount.CFrame = CFrame.new(x, top + ((group == "Rider") and 1.2 or 3), z)
		if kind == "Attachment" then
			local a = tpl:Clone()
			a:SetAttribute("_CF", tpl.CFrame)
			local dirs = { Spray = Vector3.new(1, 0.55, 0), BoostStream = Vector3.new(1, 0.55, 0), Carve = Vector3.new(0.45, 0.55, 0.9) }
			if dirs[name] then
				a.CFrame = aim(dirs[name])
			end
			a.Parent = mount
		elseif kind == "Folder" then
			mount:SetAttribute("Burst", true)
			for _, c in tpl:GetChildren() do
				local a = c:Clone()
				a:SetAttribute("_CF", c.CFrame)
				if c:GetAttribute("Flat") then
					a.CFrame = c.CFrame + Vector3.new(0, -2.8, 0)
				end
				a.Parent = mount
			end
		else -- Trail on a moving mount
			mount.CFrame = CFrame.new(x, top + 0.8, z)
			mount:SetAttribute("Mover", true)
			mount:SetAttribute("_Base", mount.CFrame)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Name, a1.Name = "A0", "A1"
			if name == "Groove" then
				a0.Position, a1.Position = Vector3.new(0, 0, -0.42), Vector3.new(0, 0, 0.42)
			else
				a0.Position, a1.Position = Vector3.zero, Vector3.new(0, 2.1, 0)
			end
			for _, a in { a0, a1 } do
				a:SetAttribute("Helper", true)
				a.Parent = mount
			end
			local t = tpl:Clone()
			t:SetAttribute("_Enabled", tpl.Enabled)
			t.Attachment0, t.Attachment1, t.Enabled = a0, a1, true
			t.Parent = mount
		end
	end
	mount.Name = "Mount"
	mount.Anchored, mount.CanCollide, mount.CanQuery = true, false, false
	for _, e in mount:GetDescendants() do
		if e:IsA("ParticleEmitter") then
			e:SetAttribute("_Enabled", e.Enabled)
			local mr = e:GetAttribute("MaxRate")
			if mr then
				e:SetAttribute("_Rate", e.Rate)
				e.Rate = mr
			end
			e.Enabled = kind ~= "Folder" -- bursts: the Driver calls Emit every 2 s
		end
	end
	mount.Parent = unit

	local bb = Instance.new("BillboardGui")
	bb.Name, bb.Adornee, bb.AlwaysOnTop, bb.LightInfluence = "Label", ped, false, 0
	bb.Size, bb.StudsOffsetWorldSpace, bb.MaxDistance = UDim2.new(12.5, 0, 4.2, 0), Vector3.new(0, ({ Rider = 9, OneShot = 14, Camera = 19 })[group], 0), 320
	local fr = Instance.new("Frame")
	fr.Size, fr.BackgroundColor3, fr.BackgroundTransparency, fr.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(20, 26, 38), 0.25, 0
	Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 8)
	local function lbl(text, y, h, font, color)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.new(0.04, 0, y, 0), UDim2.new(0.92, 0, h, 0)
		l.Text, l.TextScaled, l.Font, l.TextColor3 = text, true, font, color
		l.TextWrapped, l.TextXAlignment, l.TextYAlignment = true, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
		l.Parent = fr
	end
	lbl(group .. " / " .. name, 0.05, 0.28, Enum.Font.GothamBold, Color3.new(1, 1, 1))
	lbl(caption, 0.36, 0.6, Enum.Font.Gotham, Color3.fromRGB(190, 205, 225))
	fr.Parent = bb
	bb.Parent = ped
	unit.Parent = root
end

root.Parent = workspace
for n, s in keep do
	s.Parent = root
end
return "VfxShowcase built: " .. #root:GetChildren() .. " children"
