-- builder-boards-hut (12.11): Hut_DAILY -> Hut_BOARDS, Zone_Daily -> Zone_Boards (Opens=Boards),
-- снос Lobby.Showcase (BOARDS за Cash у PREMIUM) + декор на освободившемся месте. Edit, один вызов.
local CS = game:GetService("CollectionService")
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local L = workspace.Lobby
local log = {}

-- 0. Снимок
local snaps = SS:FindFirstChild("_Snapshots") or Instance.new("Folder", SS); snaps.Name = "_Snapshots"
if not snaps:FindFirstChild("lobby_boardshut_before") then
	local f = Instance.new("Folder"); f.Name = "lobby_boardshut_before"
	for _, src in { L.Huts:FindFirstChild("Hut_DAILY"), L:FindFirstChild("Zone_Daily"), L:FindFirstChild("Showcase") } do
		if src then
			local c = src:Clone()
			for _, d in { c, unpack(c:GetDescendants()) } do
				local t = CS:GetTags(d)
				if #t > 0 then d:SetAttribute("_Tags", table.concat(t, ",")); for _, x in t do CS:RemoveTag(d, x) end end
				if d:IsA("BaseScript") then d.Enabled = false end
			end
			c.Parent = f
		end
	end
	f.Parent = snaps
	table.insert(log, "snapshot ok")
end

-- 1. Лавка
local hut = L.Huts:FindFirstChild("Hut_DAILY") or L.Huts:FindFirstChild("Hut_BOARDS")
hut.Name = "Hut_BOARDS"
for _, n in { "SignLetters", "SignShadow", "MatLabel" } do
	local p = hut.Dressing:FindFirstChild(n)
	local tl = p and p:FindFirstChildWhichIsA("SurfaceGui") and p:FindFirstChildWhichIsA("SurfaceGui"):FindFirstChildWhichIsA("TextLabel")
	if tl then tl.Text = "BOARDS" end
end
hut.Goods:ClearAllChildren()
local X0, Y0 = -26, 4880.9 -- центр лавки по X, пол
local function wbottom(m) local cf, s = m:GetBoundingBox() return cf.Y - 0.5 * (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) end
local wood = Color3.fromRGB(110, 74, 46)
local function part(name, size, cf, color, mat)
	local p = Instance.new("Part"); p.Name = name; p.Size = size; p.CFrame = cf
	p.Color = color or wood; p.Material = mat or Enum.Material.Wood
	p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.TopSurface = 0; p.BottomSurface = 0
	p.Parent = hut.Goods; return p
end
-- стойка-рейка у задней стены (как у SHOP: доски с наклоном у стены)
local ZW = 12222.2
for _, dx in { -6.6, 6.6 } do
	part("RackPost", Vector3.new(0.7, 9, 0.7), CFrame.new(X0 + dx, Y0 + 4.5 + 0.3, ZW))
end
part("RackRail", Vector3.new(14, 0.6, 0.7), CFrame.new(X0, Y0 + 7.2, ZW))
part("RackRail", Vector3.new(14, 0.6, 0.7), CFrame.new(X0, Y0 + 1.4, ZW - 0.8))
part("RackBase", Vector3.new(14.4, 0.5, 2.6), CFrame.new(X0, Y0 + 0.55, ZW - 0.6))
local rot = CFrame.fromMatrix(Vector3.zero, Vector3.new(1,0,0), Vector3.new(0,0.207911685,-0.978147626), Vector3.new(0,0.978147626,0.207911685))
local picks = { { "Shark", -4.4 }, { "Phoenix", 0 }, { "Katana", 4.4 } }
for _, pk in picks do
	local src = RS.Assets.Boards:FindFirstChild(pk[1])
	if src then
		local m = src:Clone(); m.Name = "Board_" .. pk[1]
		m:ScaleTo(m:GetScale() * 1.6)
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanTouch = false end end
		m:PivotTo(CFrame.new(X0 + pk[2], 0, ZW - 1.2) * rot)
		m:PivotTo(m:GetPivot() + Vector3.new(0, (Y0 + 0.85) - wbottom(m), 0))
		m:SetAttribute("BoardId", pk[1])
		m.Parent = hut.Goods
	end
end
-- одна доска плашмя на прилавке (товар «в руки»)
local cnt = hut.Structure:FindFirstChild("Counter")
if cnt then
	local src = RS.Assets.Boards:FindFirstChild("Glacier")
	if src then
		local m = src:Clone(); m.Name = "Board_Counter_Glacier"
		m:ScaleTo(m:GetScale() * 1.2)
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanTouch = false end end
		local top = cnt.Position.Y + cnt.Size.Y / 2
		m:PivotTo(CFrame.new(cnt.Position.X, 0, cnt.Position.Z) * CFrame.Angles(0, math.rad(90 + 8), 0))
		local cf, sz = m:GetBoundingBox()
		m:PivotTo(m:GetPivot() + Vector3.new(0, top - (cf.Position.Y - sz.Y / 2) + 0.05, 0))
		m:SetAttribute("BoardId", "Glacier")
		m.Parent = hut.Goods
	end
end
table.insert(log, "hut ok goods=" .. #hut.Goods:GetChildren())

-- 3. Снос витрины BOARDS у PREMIUM (до переименования зоны)
local sc = L:FindFirstChild("Showcase")
if sc then sc:Destroy(); table.insert(log, "Showcase removed") end

-- 2. Зона
local z = L:FindFirstChild("Zone_Daily") or L:FindFirstChild("Zone_Boards")
z.Name = "Zone_Boards"
z:SetAttribute("Opens", "Boards"); z:SetAttribute("Label", "BOARDS"); z:SetAttribute("Section", nil); z:SetAttribute("Product", nil)
CS:AddTag(z, "LobbyInteract")

-- 4. Декор на месте витрины
local fill = L.Decor:FindFirstChild("ShowcaseFill") or Instance.new("Model")
fill.Name = "ShowcaseFill"; fill:ClearAllChildren(); fill.Parent = L.Decor
local function ground(x, z)
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { workspace.Terrain }
	local r = workspace:Raycast(Vector3.new(x, Y0 + 60, z), Vector3.new(0, -120, 0), rp)
	return r and r.Position.Y or Y0
end
local function place(src, x, zz, yaw, scale, sink)
	local m = src:Clone()
	if scale then m:ScaleTo(m:GetScale() * scale) end
	m:PivotTo(CFrame.new(x, m:GetPivot().Position.Y, zz) * CFrame.Angles(0, math.rad(yaw), 0))
	local cf, sz = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(0, ground(x, zz) - (cf.Position.Y - sz.Y / 2) - (sink or 0.4), 0))
	m.Parent = fill; return m
end
local P = L.Decor.Pines
local pM = P:FindFirstChild("Pine_M_Snow"); local pS = P:FindFirstChild("Pine_S_Snow"); local pL = P:FindFirstChild("Pine_L_Snow")
place(pL, -31, 12150, 40, 0.8)
place(pM, -24, 12160, 160, 0.95)
place(pS, -19, 12148, 250, 0.9)
local D = L.Decor.Drifts
place(D:FindFirstChild("Drift_B"), -27, 12156, 35, 0.9, 1.2)
place(D:FindFirstChild("Drift_A"), -17, 12164, 120, 0.8, 1)
place(D:FindFirstChild("Drift_A"), -34, 12140, 70, 0.9, 1)
place(L.Decor.Lamps.Lamp, -15, 12158, 0, 1, 0.1)
table.insert(log, "fill " .. #fill:GetChildren())
return table.concat(log, " | ")
