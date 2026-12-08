-- BladeArena maps v5 builder (generated data above). Builds ServerStorage.Maps_v5_build.<Id>; does not delete anything.
local CS = game:GetService("CollectionService")
local SS = game:GetService("ServerStorage")
local KIT = SS:FindFirstChild("MapKit_v5")
assert(KIT, "ServerStorage.MapKit_v5 missing")
local MESH = KIT:FindFirstChild("Meshes")
local stage = SS:FindFirstChild("Maps_v5_build") or Instance.new("Folder")
stage.Name = "Maps_v5_build"; stage.Parent = SS
local old = stage:FindFirstChild(DATA.id)
if old then old.Name = DATA.id .. "_old" .. os.time(); old.Parent = SS:FindFirstChild("_old_maps") or stage end
local model = Instance.new("Model"); model.Name = DATA.id
model:SetAttribute("DisplayName", DATA.display); model:SetAttribute("LayoutVersion", "v5")
model.ModelStreamingMode = Enum.ModelStreamingMode.Default
local folders = {}
local function F(name)
	local f = folders[name]
	if not f then f = Instance.new("Folder"); f.Name = name; f.Parent = model; folders[name] = f end
	return f
end
local function C(c) return Color3.fromRGB(c[1], c[2], c[3]) end
local VAR = { panel = { Enum.Material.SmoothPlastic, "BA_ProtoPanel" }, floor = { Enum.Material.Concrete, "BA_ProtoFloor" },
	grid = { Enum.Material.SmoothPlastic, "BA_ProtoGrid" }, hazard = { Enum.Material.SmoothPlastic, "BA_Hazard" },
	wood = { Enum.Material.SmoothPlastic, "BA_ProtoPanel" } }
local function mat(p, m)
	local v = VAR[m]
	if v then p.Material = v[1]; p.MaterialVariant = v[2]; return end
	if m == "neon" then p.Material = Enum.Material.Neon
	elseif m == "fabric" then p.Material = Enum.Material.Fabric
	elseif m == "water" then p.Material = Enum.Material.Glass; p.Transparency = 0.45; p.Reflectance = 0.1
	elseif m == "metal" then p.Material = Enum.Material.SmoothPlastic; p.Reflectance = 0.04
	else p.Material = Enum.Material.SmoothPlastic end
end
local FACE = { North = Enum.NormalId.Front, South = Enum.NormalId.Back, East = Enum.NormalId.Right, West = Enum.NormalId.Left,
	Top = Enum.NormalId.Top, Bottom = Enum.NormalId.Bottom }
local FACEV = { North = Vector3.new(0, 0, -1), South = Vector3.new(0, 0, 1), East = Vector3.new(1, 0, 0), West = Vector3.new(-1, 0, 0) }
local DIRV = { ["+x"] = Vector3.new(1, 0, 0), ["-x"] = Vector3.new(-1, 0, 0), ["+z"] = Vector3.new(0, 0, 1), ["-z"] = Vector3.new(0, 0, -1) }
local byName = {}
local count = 0
local function finish(p, d)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = C(d.c); mat(p, d.m)
	if d.tr and d.tr > 0 then p.Transparency = d.tr end
	if d.col == false then p.CanCollide = false; p.CanQuery = false; p.CanTouch = false end
	if d.sh == false then p.CastShadow = false end
	for _, t in d.tags do CS:AddTag(p, t) end
	if d.kind then p:SetAttribute("Kind", d.kind) end
	byName[p.Name] = p; count += 1
end
local n = 0
for _, d in DATA.parts do
	local sx, sy, sz = d.x1 - d.x0, d.y1 - d.y0, d.z1 - d.z0
	local pos = Vector3.new((d.x0 + d.x1) / 2, (d.y0 + d.y1) / 2, (d.z0 + d.z1) / 2)
	local p
	if d.t == "wedge" then
		local dv = DIRV[d.up]
		local len = if math.abs(dv.X) > 0 then sx else sz
		local wid = if math.abs(dv.X) > 0 then sz else sx
		p = Instance.new("WedgePart"); p.Name = d.n; p.Size = Vector3.new(wid, sy, len); p.CFrame = CFrame.lookAt(pos, pos - dv)
	elseif d.t == "cyl" then
		p = Instance.new("Part"); p.Name = d.n; p.Shape = Enum.PartType.Cylinder; p.Size = Vector3.new(sy, sx, sz)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	else
		p = Instance.new("Part"); p.Name = d.n; p.Size = Vector3.new(sx, sy, sz); p.CFrame = CFrame.new(pos)
	end
	finish(p, d)
	p.Parent = F(d.f)
	n += 1
	if n % 60 == 0 then task.wait() end
end
-- props from kit
local SHADOWLESS = { Cone = true, Barrel = true, Bollard = true, Railing = true, Pallet = true, CraneHook = true, LampGlow = true }
local missing = {}
for _, d in DATA.props do
	local src = MESH and MESH:FindFirstChild(d.k)
	if not src then missing[d.k] = true; continue end
	local p = src:Clone()
	d.sc = d.sc or 1; d.y = d.y or 0; d.r = d.r or 0; d.m = d.m or "plain"; d.col = d.col or "box"
	p.Size = src.Size * d.sc
	local rot = CFrame.Angles(0, math.rad(-d.r), 0)
	local off = (src:GetAttribute("OriginOffset") or Vector3.new(0, src.Size.Y / 2, 0)) * d.sc
	p.CFrame = CFrame.new(d.x, d.y, d.z) * rot * CFrame.new(off)
	p.Anchored = true
	p.Color = C(d.c); mat(p, d.m)
	p.CastShadow = not SHADOWLESS[d.k] and d.sh ~= false
	if d.col == "none" then p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	elseif d.col == "hull" then p.CollisionFidelity = Enum.CollisionFidelity.Hull
	else p.CollisionFidelity = Enum.CollisionFidelity.Box end
	p.CanTouch = false
	if d.k == "Lamp" then
		local g = MESH:FindFirstChild("LampGlow"):Clone()
		g.Anchored = true; g.Material = Enum.Material.Neon; g.Color = Color3.fromRGB(255, 236, 190); g.CanCollide = false; g.CanQuery = false; g.CanTouch = false; g.CastShadow = false
		local goff = g:GetAttribute("OriginOffset") or Vector3.zero
		g.CFrame = CFrame.new(d.x, d.y, d.z) * rot * CFrame.new(goff); g.Parent = F(d.f)
	end
	if d.k == "Container" or d.k == "Crate" or d.k == "TankBody" then CS:AddTag(p, "Climbable") end
	p.Parent = F(d.f)
	n += 1
	if n % 60 == 0 then task.wait() end
end
-- decals: sign plates on faces
local IMG = KIT:GetAttributes()
for _, d in DATA.decals do
	local host = byName[d.p]
	local img = IMG["img_" .. d.img]
	if host and img then
		local v = FACEV[d.face]
		local hs = host.Size
		local wide = string.sub(d.img, 1, 3) == "Lbl"
		local w = if wide then 18 else 7
		local h = if wide then 4.5 else 7
		local depth = if math.abs(v.X) > 0 then hs.X else hs.Z
		local y = math.min(hs.Y / 2 - h / 2 - 1.5, 1.5)
		local pos = host.Position + v * (depth / 2 + 0.06) + Vector3.new(0, y, 0)
		local plate = Instance.new("Part"); plate.Name = "Sign_" .. d.img; plate.Size = Vector3.new(w, h, 0.05)
		plate.CFrame = CFrame.lookAt(pos, pos + v); plate.Transparency = 1; plate.Anchored = true
		plate.CanCollide = false; plate.CanQuery = false; plate.CanTouch = false; plate.CastShadow = false
		local dc = Instance.new("Decal"); dc.Texture = img; dc.Face = Enum.NormalId.Front; dc.Color3 = C(d.c); dc.Transparency = d.tr or 0
		dc.Parent = plate; plate.Parent = F("Signs")
	end
end
-- lights
for i, l in DATA.lights do
	local a = Instance.new("Part"); a.Name = "Light" .. i; a.Size = Vector3.new(1, 0.2, 1); a.Transparency = 1; a.Anchored = true
	a.CanCollide = false; a.CanQuery = false; a.CanTouch = false; a.CastShadow = false; a.Position = Vector3.new(l.x, l.y, l.z)
	local L
	if l.k == "surface" then L = Instance.new("SurfaceLight"); L.Face = Enum.NormalId.Bottom; L.Angle = l.a or 90
	else L = Instance.new("PointLight") end
	L.Color = C(l.c); L.Brightness = l.b; L.Range = l.r; L.Shadows = l.sh
	L.Parent = a; a.Parent = F("Lights")
end
-- spawns / bot points
for i, s in DATA.spawns do
	local pos = Vector3.new(s[1], s[3] - 0.5, s[2])
	local look = Vector3.new(s[4], 0, s[5])
	local p = Instance.new("Part"); p.Name = string.format("Spawn%02d", i); p.Size = Vector3.new(4, 1, 4)
	p.CFrame = CFrame.lookAt(pos, pos + look); p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.Transparency = 1; p.Color = Color3.fromRGB(60, 200, 90); p.Parent = F("Spawns")
end
for i, b in DATA.bots do
	local p = Instance.new("Part"); p.Name = string.format("BP%02d", i); p.Size = Vector3.new(2, 1, 2)
	p.CFrame = CFrame.new(b[1], b[3] - 0.5, b[2]); p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.Transparency = 1; p.Parent = F("BotPoints")
end
-- recommended lighting (applied by code later / by lead): attributes on folder "Lighting"
local lf = Instance.new("Configuration"); lf.Name = "LightingPreset"
for k, v in DATA.attrs do
	if type(v) == "table" then lf:SetAttribute(k, C(v)) else lf:SetAttribute(k, v) end
end
lf.Parent = model
model.Parent = stage
local miss = {} for k in missing do table.insert(miss, k) end
return "built " .. DATA.id .. " parts=" .. count .. " total=" .. #model:GetDescendants() .. " missingKit=" .. table.concat(miss, ",")
