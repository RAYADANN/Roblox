--!nonstrict
-- build_vfx_cosmetics (vfx-cosmetics 10.11): Edit mode, paste into execute_luau / Command Bar. Safe to rerun.
--   1) ReplicatedStorage.Assets.Vfx.Cosmetic.<Slot>.<Id>  ← shared/FxCosmetic.BuildAll() (same code the client uses)
--   2) ReplicatedStorage.Assets.FxPreview.<Id>            ← frozen key-frame models for the LOCKER ViewportFrame
--   3) workspace.VfxShowcase: a cosmetic row per slot (z −128…−86, west of the old rows) on its own slab, DevOnly.
-- Place is NOT saved by agents: Daniil Ctrl+S (the client rebuilds 1–2 in code anyway when they are missing/older).
local RS = game:GetService("ReplicatedStorage")
local src = RS.Shared.FxCosmetic:Clone() -- fresh copy: require caches per instance
local FxCosmetic = require(src)
local Cfg = require(RS.Shared.CosmeticConfig:Clone())
local vfx = RS.Assets.Vfx

-- 1) templates
local old = vfx:FindFirstChild("Cosmetic")
local cos = FxCosmetic.BuildAll()
cos.Parent = vfx
if old then
	old:Destroy()
end

-- 2) preview models
local pv = RS.Assets:FindFirstChild("FxPreview")
if pv then
	pv:Destroy()
end
pv = Instance.new("Folder")
pv.Name = "FxPreview"
for _, sf in cos:GetChildren() do
	for _, t in sf:GetChildren() do
		FxCosmetic.Snapshot(t).Parent = pv
	end
end
pv.Parent = RS.Assets

-- 3) showcase row
local root = workspace:FindFirstChild("VfxShowcase")
local count = 0
if root then
	for _, u in root:GetChildren() do
		if u:GetAttribute("Cosmetic") then
			u:Destroy()
		end
	end
	local ORDER = { "Trail", "Landing", "UberFx", "CrashFinisher" }
	local X0, Z0, STEP, ROWSTEP = -362, -128, 14, 15
	local slab = Instance.new("Part")
	slab.Name = "CosmeticSlab"
	slab:SetAttribute("Cosmetic", true)
	-- vfx-v4: slab grows with the longest row (Trail = 10 with the Weekly trails)
	local maxCols = 0
	for _, sl in ORDER do
		local n = if sl == "Trail" then 1 else 0
		for _, it in Cfg.List do
			if it.Slot == sl and cos[sl]:FindFirstChild(it.Id) then
				n += 1
			end
		end
		maxCols = math.max(maxCols, n)
	end
	local slabW = math.max(104, (maxCols - 1) * STEP + 20)
	slab.Anchored, slab.Size, slab.Position = true, Vector3.new(slabW, 1, 66), Vector3.new(X0 - 10 + slabW / 2, 0.5, Z0 + 22)
	slab.Color, slab.Material = Color3.fromRGB(235, 242, 250), Enum.Material.Snow
	slab.Parent = root
	local rarityCol = { Common = Color3.fromRGB(190, 200, 215), Uncommon = Color3.fromRGB(90, 220, 120), Rare = Color3.fromRGB(80, 170, 255),
		Epic = Color3.fromRGB(190, 110, 255), Legendary = Color3.fromRGB(255, 190, 50) }
	local title = Instance.new("Part")
	title.Name = "CosmeticsTitle"
	title:SetAttribute("Cosmetic", true)
	title.Anchored, title.Transparency, title.CanCollide = true, 1, false
	title.Size, title.Position = Vector3.new(1, 1, 1), Vector3.new(X0 + 42, 16, Z0 - 6)
	local tg = Instance.new("BillboardGui")
	tg.Size, tg.AlwaysOnTop, tg.MaxDistance, tg.LightInfluence = UDim2.new(40, 0, 6, 0), false, 400, 0
	local tl = Instance.new("TextLabel")
	tl.Size, tl.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	tl.Text = "COSMETICS — на одобрение Daniil (Approved=false)"
	tl.TextScaled, tl.Font, tl.TextColor3 = true, Enum.Font.GothamBlack, Color3.fromRGB(255, 205, 60)
	local ts = Instance.new("UIStroke")
	ts.Thickness, ts.Color = 3, Color3.fromRGB(20, 26, 38)
	ts.Parent = tl
	tl.Parent = tg
	tg.Parent = title
	title.Parent = root
	local LIST = table.clone(Cfg.List)
	table.insert(LIST, 1, { Id = "TrailBasic", Slot = "Trail", Name = "Basic Trail (default)", Rarity = "Common" })
	for row, slot in ORDER do
		local col = 0
		for _, it in LIST do
			local tpl = it.Slot == slot and cos[slot]:FindFirstChild(it.Id)
			if not tpl then
				continue
			end
			local x, z = X0 + col * STEP, Z0 + (row - 1) * ROWSTEP
			col += 1
			local unit = Instance.new("Model")
			unit.Name = "Cos_" .. it.Id
			unit:SetAttribute("Cosmetic", true)
			unit:SetAttribute("DevOnly", true)
			unit:SetAttribute("Template", it.Id)
			unit:SetAttribute("Group", if slot == "Trail" then "Cosmetic/" .. slot else nil)
			unit:SetAttribute("Kind", if slot == "Trail" then "CosTrail" else "Folder")
			local ped = Instance.new("Part")
			ped.Name = "Pedestal"
			ped.Anchored, ped.Size, ped.Position = true, Vector3.new(8, 1.5, 8), Vector3.new(x, 1.75, z)
			ped.Color, ped.Material = Color3.fromRGB(70, 85, 110), Enum.Material.Plastic
			ped.TopSurface = Enum.SurfaceType.Studs
			ped.Parent = unit
			local mount = Instance.new("Part")
			mount.Name = "Mount"
			mount.Size, mount.Transparency = Vector3.new(0.4, 0.4, 0.4), 1
			mount.Anchored, mount.CanCollide, mount.CanQuery = true, false, false
			if slot == "Trail" then
				-- board-mannequin circling the pedestal (Driver: attr Circle = radius); Trail across its tail
				mount.Size, mount.Transparency = Vector3.new(1.3, 0.25, 4.6), 0
				mount.Color, mount.Material = Color3.fromRGB(40, 48, 66), Enum.Material.SmoothPlastic
				mount.CFrame = CFrame.new(x, 2.9, z)
				mount:SetAttribute("Circle", 4.5)
				mount:SetAttribute("_Base", mount.CFrame)
				mount:SetAttribute("Width", tpl:GetAttribute("Width"))
				mount:SetAttribute("Lift", tpl:GetAttribute("Lift"))
				local w = tpl:GetAttribute("Width") or 1.5
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Name, a1.Name = "A0", "A1"
				a0.Position, a1.Position = Vector3.new(-w / 2, 0, -2.1), Vector3.new(w / 2, 0, -2.1)
				a0:SetAttribute("Helper", true)
				a1:SetAttribute("Helper", true)
				a0.Parent, a1.Parent = mount, mount
				local rib = tpl:FindFirstChild("Ribbon")
				if rib then
					local t = rib:Clone()
					t:SetAttribute("_Enabled", rib.Enabled)
					t.Attachment0, t.Attachment1, t.Enabled = a0, a1, true
					t.Parent = mount
				end
				local em = tpl:FindFirstChild("Emit")
				if em then
					local a = em:Clone()
					a:SetAttribute("_CF", em.CFrame)
					a.CFrame = CFrame.new(0, 0.3, -2.2) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, Vector3.new(0, 0.5, -1).Unit)
					a.Parent = mount
				end
			else
				-- vfx-v2: one-shots play through shared/FxShapes on a mannequin (Driver: Mount attrs CosSlot/CosId, every 3 s)
				local lie = slot == "CrashFinisher"
				local rootY = if slot == "UberFx" then 2.5 + 2.9 + 3 elseif lie then 2.5 + 1.1 else 2.5 + 2.9
				mount.CFrame = CFrame.new(x, rootY, z)
				mount:SetAttribute("CosSlot", slot)
				mount:SetAttribute("CosId", it.Id)
				mount:SetAttribute("Phase", 0.4 + col * 0.35 + (row - 2) * 0.15)
				unit:SetAttribute("Kind", "CosShape")
				unit:SetAttribute("Group", nil) -- vfx_sync skips it (templates are code-built)
				local d = Instance.new("Model")
				d.Name = "Dummy"
				local function bp(name, size, off, col3, shape)
					local p = Instance.new("Part")
					p.Name = name
					p.Anchored, p.CanCollide, p.CanQuery = true, false, true
					p.Size = size
					p.Color, p.Material = col3, Enum.Material.SmoothPlastic
					if shape then
						p.Shape = shape
					end
					local base = CFrame.new(x, rootY, z) * (if lie then CFrame.Angles(math.rad(-78), math.rad(25), 0) else CFrame.Angles(0, math.rad(200), 0))
					p.CFrame = base * CFrame.new(off)
					p.Parent = d
					return p
				end
				local suit, pants, skin = Color3.fromRGB(255, 120, 40), Color3.fromRGB(40, 70, 140), Color3.fromRGB(255, 205, 160)
				local tor = bp("UpperTorso", Vector3.new(2, 1.7, 1.05), Vector3.new(0, 0.55, 0), suit)
				bp("LowerTorso", Vector3.new(1.9, 0.6, 1), Vector3.new(0, -0.55, 0), pants)
				bp("Head", Vector3.new(1.45, 1.45, 1.45), Vector3.new(0, 2.15, 0), skin, Enum.PartType.Ball)
				bp("LeftArm", Vector3.new(0.75, 1.9, 0.75), Vector3.new(-1.4, 0.45, 0), suit)
				bp("RightArm", Vector3.new(0.75, 1.9, 0.75), Vector3.new(1.4, 0.45, 0), suit)
				bp("LeftLeg", Vector3.new(0.85, 2, 0.85), Vector3.new(-0.5, -1.85, 0), pants)
				bp("RightLeg", Vector3.new(0.85, 2, 0.85), Vector3.new(0.5, -1.85, 0), pants)
				if not lie then
					bp("Board", Vector3.new(4.8, 0.25, 1.3), Vector3.new(0, -2.95, 0), Color3.fromRGB(40, 48, 66))
				end
				d.PrimaryPart = tor
				d.Parent = unit
			end
			for _, e in mount:GetDescendants() do
				if e:IsA("ParticleEmitter") then
					e:SetAttribute("_Enabled", e.Enabled)
					local mr = e:GetAttribute("MaxRate")
					if mr then
						e:SetAttribute("_Rate", e.Rate)
						e.Rate = mr
						e.Enabled = true
					else
						e.Enabled = false -- bursts: the Driver calls Emit every 2 s
					end
				end
			end
			mount.Parent = unit
			local bb = Instance.new("BillboardGui")
			bb.Name, bb.Adornee, bb.AlwaysOnTop, bb.LightInfluence = "Label", ped, false, 0
			bb.Size, bb.StudsOffsetWorldSpace, bb.MaxDistance = UDim2.new(11, 0, 2.6, 0), Vector3.new(0, -2.6, -5.2), 320
			local fr = Instance.new("Frame")
			fr.Size, fr.BackgroundColor3, fr.BackgroundTransparency, fr.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(20, 26, 38), 0.2, 0
			Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 8)
			local st = Instance.new("UIStroke")
			st.Color, st.Thickness = rarityCol[it.Rarity] or Color3.new(1, 1, 1), 2
			st.Parent = fr
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.92, 0.84)
			l.Text = slot .. " / " .. it.Id .. "\n" .. it.Name .. " · " .. it.Rarity
			l.TextScaled, l.Font, l.TextColor3, l.TextWrapped = true, Enum.Font.GothamBold, Color3.new(1, 1, 1), true
			l.Parent = fr
			fr.Parent = bb
			bb.Parent = ped
			unit.Parent = root
			count += 1
		end
	end
end
src:Destroy()
local n = 0
for _, sf in cos:GetChildren() do
	n += #sf:GetChildren()
end
return ("cosmetic templates %d, previews %d, showcase units %d"):format(n, #pv:GetChildren(), count)
