-- 3d-B import: druid bear guardian + pets. Run in Studio Edit (execute_luau). Builds
-- ReplicatedStorage.Assets.Guardians.Forest (Humanoid rig) and ReplicatedStorage.Assets.Pets.<PetId> (AnimationController rig).
local HttpService = game:GetService("HttpService")
local InsertService = game:GetService("InsertService")
local RS = game:GetService("ReplicatedStorage")
local RIG = HttpService:JSONDecode([==[{"Guardian_Forest":{"root":"Torso","joints":{"Tail":["Torso",[0,-3.5,5.75]],"LegL":["Torso",[-2.75,0.25,5]],"LegR":["Torso",[2.75,0.25,5]],"FootL":["LegL",[-2.75,0.25,1.5]],"FootR":["LegR",[2.75,0.25,1.5]],"ArmL":["Torso",[-6.25,0,11]],"ArmR":["Torso",[6.25,0,11]],"ForearmL":["ArmL",[-6.25,0.25,7.5]],"ForearmR":["ArmR",[6.25,0.25,7.5]],"HandL":["ForearmL",[-6.25,0.5,4.5]],"HandR":["ForearmR",[6.25,0.5,4.5]],"Head":["Torso",[0,2,11.5]],"Jaw":["Head",[0,6,11.5]],"Torso":["HumanoidRootPart",[0,-0.25,5.0]]},"parts":{"Torso":[0.0,0.0,9.5,10.0,8.0,10.0],"LegL":[-2.75,0.25,3.25,3.5,3.5,3.5],"Head":[0.0,4.75,13.75,8.0,7.5,6.5],"LegR":[2.75,0.25,3.25,3.5,3.5,3.5],"ForearmL":[-6.5,0.25,6.0,4.0,4.5,3.0],"ForearmR":[6.5,0.25,6.0,4.0,4.5,3.0],"Tail":[0.0,-4.25,5.75,2.0,1.5,1.5],"Torso_Neon1":[3.25,-2.25,14.75,0.5,0.5,0.5],"FootL":[-2.75,0.75,0.75,4.5,5.5,1.5],"FootR":[2.75,0.75,0.75,4.5,5.5,1.5],"ArmL":[-6.25,0.0,9.75,3.5,4.0,4.5],"ArmR":[6.25,0.0,9.75,3.5,4.0,4.5],"ForearmL_Neon1":[-7.25,1.25,5.5,3.5,3.5,1.0],"ForearmR_Neon1":[7.25,1.25,5.5,3.5,3.5,1.0],"HandL":[-6.25,1.0,3.5,3.5,5.0,2.0],"HandR":[6.25,1.0,3.5,3.5,5.0,2.0],"Head_Neon1":[0.0,5.75,13.75,5.0,0.5,2.5],"Jaw":[0.0,7.0,11.0,3.0,2.0,1.0]},"bbox":[-9.0,9.0,-5.0,8.5,0.0,17.0],"assetId":106029832530051,"neon":{"default":"#5CF2C8"}},"Pet_Hedgehog":{"root":"Body","joints":{"Head":["Body",[0,0.75,1.25]],"LegFL":["Body",[-0.5,0.5,0.5]],"LegFR":["Body",[0.5,0.5,0.5]],"LegBL":["Body",[-0.5,-0.75,0.5]],"LegBR":["Body",[0.5,-0.75,0.5]],"Body":["HumanoidRootPart",[0,0,1]]},"parts":{"Body":[0.0,-0.375,1.75,3.0,2.75,2.5],"Head":[0.0,1.75,1.5,1.5,2.0,1.5],"LegFL":[-0.5,0.5,0.25,0.5,0.5,0.5],"LegFR":[0.5,0.5,0.25,0.5,0.5,0.5],"LegBL":[-0.5,-0.75,0.25,0.5,0.5,0.5],"LegBR":[0.5,-0.75,0.25,0.5,0.5,0.5]},"bbox":[-1.5,1.5,-1.75,2.75,0.0,3.0],"assetId":86411949129831,"neon":{}},"Pet_FoxCub":{"root":"Body","joints":{"Head":["Body",[0,0.5,1.75]],"LegFL":["Body",[-0.5,0.5,0.75]],"LegFR":["Body",[0.5,0.5,0.75]],"LegBL":["Body",[-0.5,-0.75,0.75]],"LegBR":["Body",[0.5,-0.75,0.75]],"Tail":["Body",[0,-1,1.5]],"Body":["HumanoidRootPart",[0,0,1.25]]},"parts":{"Body":[0.0,0.0,1.25,1.5,2.0,1.0],"Head":[0.0,1.375,2.625,2.0,2.25,2.25],"LegFL":[-0.5,0.5,0.375,0.5,0.5,0.75],"LegFR":[0.5,0.5,0.375,0.5,0.5,0.75],"LegBL":[-0.5,-0.75,0.375,0.5,0.5,0.75],"LegBR":[0.5,-0.75,0.375,0.5,0.5,0.75],"Tail":[0.0,-1.75,1.75,1.0,1.5,1.5]},"bbox":[-1.0,1.0,-2.5,2.5,0.0,3.75],"assetId":84897804856024,"neon":{}},"Pet_Owlet":{"root":"Body","joints":{"Head":["Body",[0,0,2]],"WingL":["Body",[-1,0,2]],"WingR":["Body",[1,0,2]],"LegL":["Body",[-0.5,0.25,0.5]],"LegR":["Body",[0.5,0.25,0.5]],"Body":["HumanoidRootPart",[0,0,1]]},"parts":{"Body":[0.0,0.0,1.25,2.0,2.0,1.5],"Head":[0.0,0.25,3.0,2.5,2.5,2.0],"WingL":[-1.25,0.0,1.375,0.5,1.0,1.25],"WingR":[1.25,0.0,1.375,0.5,1.0,1.25],"LegL":[-0.5,0.375,0.25,0.5,0.75,0.5],"LegR":[0.5,0.375,0.25,0.5,0.75,0.5]},"bbox":[-1.5,1.5,-1.0,1.5,0.0,4.0],"assetId":90250476236584,"neon":{}},"Pet_Bunny":{"root":"Body","joints":{"Head":["Body",[0,0.5,1.5]],"EarL":["Head",[-0.625,0.5,2.75]],"EarR":["Head",[0.625,0.5,2.75]],"LegFL":["Body",[-0.5,0.5,0.5]],"LegFR":["Body",[0.5,0.5,0.5]],"LegBL":["Body",[-0.625,-0.375,0.5]],"LegBR":["Body",[0.625,-0.375,0.5]],"Body":["HumanoidRootPart",[0,0,1]]},"parts":{"Body":[0.0,-0.375,1.125,1.5,1.75,1.25],"Head":[0.0,0.875,2.125,2.0,1.75,1.25],"EarL":[-0.625,0.5,3.5,0.75,0.5,1.5],"EarR":[0.625,0.5,3.5,0.75,0.5,1.5],"LegFL":[-0.5,0.5,0.25,0.5,0.5,0.5],"LegFR":[0.5,0.5,0.25,0.5,0.5,0.5],"LegBL":[-0.625,-0.375,0.25,0.75,1.25,0.5],"LegBR":[0.625,-0.375,0.25,0.75,1.25,0.5]},"bbox":[-1.0,1.0,-1.25,1.75,0.0,4.25],"assetId":137481752729483,"neon":{}},"Pet_FlowerDeer":{"root":"Body","joints":{"Head":["Body",[0,0.75,2.25]],"LegFL":["Body",[-0.5,0.75,1.25]],"LegFR":["Body",[0.5,0.75,1.25]],"LegBL":["Body",[-0.5,-1.0,1.25]],"LegBR":["Body",[0.5,-1.0,1.25]],"Tail":["Body",[0,-1.25,2]],"Body":["HumanoidRootPart",[0,0,1.75]]},"parts":{"Body":[0.0,0.0,1.75,1.5,2.5,1.0],"Head":[0.0,1.5,3.375,2.5,2.0,2.75],"Head_Neon1":[0.0,0.875,4.75,2.0,0.25,0.0],"LegFL":[-0.5,0.75,0.625,0.5,0.5,1.25],"LegFR":[0.5,0.75,0.625,0.5,0.5,1.25],"LegBL":[-0.5,-1.0,0.625,0.5,0.5,1.25],"LegBR":[0.5,-1.0,0.625,0.5,0.5,1.25],"Tail":[0.0,-1.375,2.0,0.5,0.25,0.5]},"bbox":[-1.25,1.25,-1.5,2.5,0.0,4.75],"assetId":89876086880053,"neon":{"default":"#FFE070"}},"Pet_WoodDragon":{"root":"Body","joints":{"Head":["Body",[0,0.5,2]],"WingL":["Body",[-0.75,-0.125,2.25]],"WingR":["Body",[0.75,-0.125,2.25]],"LegFL":["Body",[-0.5,0.5,0.75]],"LegFR":["Body",[0.5,0.5,0.75]],"LegBL":["Body",[-0.5,-0.75,0.75]],"LegBR":["Body",[0.5,-0.75,0.75]],"Tail":["Body",[0,-1,1.25]],"Body":["HumanoidRootPart",[0,0,1.25]]},"parts":{"Body":[0.0,0.0,1.5,1.5,2.0,1.5],"Head":[0.0,1.25,2.75,1.5,2.5,2.0],"Head_Neon1":[0.0,1.625,2.625,1.5,0.25,0.25],"WingL":[-1.625,-0.25,2.625,1.75,1.0,1.25],"WingR":[1.625,-0.25,2.625,1.75,1.0,1.25],"LegFL":[-0.5,0.5,0.375,0.5,0.5,0.75],"LegFR":[0.5,0.5,0.375,0.5,0.5,0.75],"LegBL":[-0.5,-0.75,0.375,0.5,0.5,0.75],"LegBR":[0.5,-0.75,0.375,0.5,0.5,0.75],"Tail":[0.0,-1.875,1.5,1.0,1.75,1.0]},"bbox":[-2.5,2.5,-2.75,2.5,0.0,3.75],"assetId":71507830995868,"neon":{"default":"#9CFF5A"}},"Pet_CrystalUnicorn":{"root":"Body","joints":{"Head":["Body",[0,0.75,2.5]],"LegFL":["Body",[-0.5,0.75,1.25]],"LegFR":["Body",[0.5,0.75,1.25]],"LegBL":["Body",[-0.5,-1.0,1.25]],"LegBR":["Body",[0.5,-1.0,1.25]],"Tail":["Body",[0,-1.25,2.25]],"Body":["HumanoidRootPart",[0,0,1.75]]},"parts":{"Body":[0.0,-0.125,1.875,2.0,2.25,1.25],"Head":[0.0,1.375,3.25,1.5,2.75,2.0],"Head_Neon1":[0.0,1.625,4.5,0.5,0.25,0.5],"LegFL":[-0.5,0.75,0.625,0.5,0.5,1.25],"LegFR":[0.5,0.75,0.625,0.5,0.5,1.25],"LegBL":[-0.5,-1.0,0.625,0.5,0.5,1.25],"LegBR":[0.5,-1.0,0.625,0.5,0.5,1.25],"Tail":[0.0,-1.625,1.875,0.5,0.75,1.75]},"bbox":[-1.0,1.0,-2.0,2.75,0.0,4.75],"assetId":89314976513611,"neon":{"default":"#7FE8FF"}},"Pet_NeonUnicorn":{"root":"Body","joints":{"Head":["Body",[0,0.75,2.5]],"LegFL":["Body",[-0.5,0.75,1.25]],"LegFR":["Body",[0.5,0.75,1.25]],"LegBL":["Body",[-0.5,-1.0,1.25]],"LegBR":["Body",[0.5,-1.0,1.25]],"Tail":["Body",[0,-1.25,2.25]],"Body":["HumanoidRootPart",[0,0,1.75]]},"parts":{"Body":[0.0,-0.125,1.875,2.0,2.25,1.25],"Head":[0.0,1.625,3.0,1.5,2.25,1.5],"Head_Neon1":[0.0,1.0,3.625,0.5,1.5,1.25],"Head_Neon2":[0.0,1.625,4.5,0.5,0.25,0.5],"Head_Neon3":[0.0,0.5,3.375,0.5,1.0,1.75],"LegFL_Neon1":[-0.5,0.75,0.125,0.5,0.5,0.25],"LegFL":[-0.5,0.75,0.75,0.5,0.5,1.0],"LegFR_Neon1":[0.5,0.75,0.125,0.5,0.5,0.25],"LegFR":[0.5,0.75,0.75,0.5,0.5,1.0],"LegBL_Neon1":[-0.5,-1.0,0.125,0.5,0.5,0.25],"LegBL":[-0.5,-1.0,0.75,0.5,0.5,1.0],"LegBR_Neon1":[0.5,-1.0,0.125,0.5,0.5,0.25],"LegBR":[0.5,-1.0,0.75,0.5,0.5,1.0],"Tail_Neon1":[0.0,-1.5,2.25,0.5,0.5,1.0],"Tail_Neon2":[0.0,-1.875,1.625,0.5,0.25,1.25]},"bbox":[-1.0,1.0,-2.0,2.75,0.0,4.75],"assetId":138999896216968,"neon":{"default":"#4FE3FF","Head_Neon1":"#FF4FD8","Head_Neon2":"#FFFFFF","Tail_Neon1":"#FF4FD8"}},"Pet_CrownDragon":{"root":"Body","joints":{"Head":["Body",[0,0.5,2]],"WingL":["Body",[-0.75,-0.125,2.25]],"WingR":["Body",[0.75,-0.125,2.25]],"LegFL":["Body",[-0.5,0.5,0.75]],"LegFR":["Body",[0.5,0.5,0.75]],"LegBL":["Body",[-0.5,-0.75,0.75]],"LegBR":["Body",[0.5,-0.75,0.75]],"Tail":["Body",[0,-1,1.25]],"Body":["HumanoidRootPart",[0,0,1.25]]},"parts":{"Body":[0.0,0.0,1.5,1.5,2.0,1.5],"Head":[0.0,1.25,2.75,1.5,2.5,2.0],"Head_Neon1":[0.0,1.625,2.625,1.5,0.25,0.25],"Head_Neon2":[0.0,1.375,3.375,0.5,0.25,0.25],"WingL":[-1.625,-0.25,2.625,1.75,1.0,1.25],"WingR":[1.625,-0.25,2.625,1.75,1.0,1.25],"LegFL":[-0.5,0.5,0.375,0.5,0.5,0.75],"LegFR":[0.5,0.5,0.375,0.5,0.5,0.75],"LegBL":[-0.5,-0.75,0.375,0.5,0.5,0.75],"LegBR":[0.5,-0.75,0.375,0.5,0.5,0.75],"Tail":[0.0,-1.875,1.5,1.0,1.75,1.0]},"bbox":[-2.5,2.5,-2.75,2.5,0.0,3.75],"assetId":132891846257118,"neon":{"default":"#FFD84A","Head_Neon2":"#FF4FD8"}}}]==])
local ONLY = ... -- optional list of ids

local function hex(h) return Color3.fromHex(h) end
local function M(p) return Vector3.new(p[1], p[3], -p[2]) end -- Blender (x right, y front, z up) -> Roblox (front = -Z)

local function build(mid)
	local info = RIG[mid]
	local obj = InsertService:LoadAsset(info.assetId)
	local parts = {}
	for _, d in obj:GetDescendants() do
		if d:IsA("BasePart") then
			local n = d.Name:gsub("^" .. mid .. "_", "")
			parts[n] = d
		end
	end
	-- detect raw FBX axes: A = (-x, z, y) [front +Z], B = (x, z, -y)
	local function err(mapf)
		local ref, off = nil, nil
		local e = 0
		for n, c in info.parts do
			local p = parts[n]
			if p then
				local m = mapf(c)
				if not off then off = p.Position - m end
				e += ((p.Position - m) - off).Magnitude
			end
		end
		return e
	end
	local mapA = function(c) return Vector3.new(-c[1], c[3], c[2]) end
	local mapB = function(c) return Vector3.new(c[1], c[3], -c[2]) end
	local eA, eB = err(mapA), err(mapB)
	local flip = eA < eB
	local model = Instance.new("Model")
	model.Name = mid
	for n, c in info.parts do
		local p = parts[n]
		assert(p, mid .. " missing part " .. n)
		local rot = p.CFrame.Rotation
		if flip then rot = CFrame.Angles(0, math.pi, 0) * rot end
		p.CFrame = CFrame.new(M(c)) * rot
		p.Name = n
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = true
		local base = n:match("^(.-)_Neon%d+$")
		if base then
			p.Material = Enum.Material.Neon
			p.Color = hex(info.neon[n] or info.neon.default or "#FFFFFF")
			pcall(function() p.TextureID = "" end)
		else
			p.Material = Enum.Material.SmoothPlastic
			p.Color = Color3.new(1, 1, 1)
		end
		p.Parent = model
	end
	obj:Destroy()
	-- root
	local bb = info.bbox -- x0,x1,y0,y1,z0,z1 (Blender)
	local ctr = M({ (bb[1] + bb[2]) / 2, (bb[3] + bb[4]) / 2, (bb[5] + bb[6]) / 2 })
	local size = Vector3.new(bb[2] - bb[1], bb[6] - bb[5], bb[4] - bb[3])
	local isG = mid:match("^Guardian") ~= nil
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Transparency = 1
	hrp.CanCollide = isG
	hrp.CanTouch = isG
	hrp.Anchored = false
	hrp.Size = if isG then Vector3.new(6, 6, 6) else size
	hrp.CFrame = CFrame.new(ctr)
	hrp.Parent = model
	model.PrimaryPart = hrp
	local function get(n)
		return model:FindFirstChild(n) or model:FindFirstChild(n .. "_Neon1")
	end
	-- joints
	local jointed = {}
	for child, jp in info.joints do
		local p0 = get(jp[1])
		local p1 = get(child)
		assert(p0 and p1, mid .. " joint " .. child)
		local cf = CFrame.new(M(jp[2]))
		local m6 = Instance.new("Motor6D")
		m6.Name = child
		m6.Part0 = p0
		m6.Part1 = p1
		m6.C0 = p0.CFrame:Inverse() * cf
		m6.C1 = p1.CFrame:Inverse() * cf
		m6.Parent = p0
		jointed[p1] = true
	end
	-- neon / extra pieces welded to their base part
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p ~= hrp and not jointed[p] then
			local base = p.Name:match("^(.-)_Neon%d+$")
			local b = base and get(base)
			if b == p then b = nil end
			assert(b, mid .. " no base for " .. p.Name)
			local w = Instance.new("WeldConstraint")
			w.Name = "Weld_" .. p.Name
			w.Part0 = b
			w.Part1 = p
			w.Parent = p
		end
	end
	if isG then
		local hum = Instance.new("Humanoid")
		hum.RigType = Enum.HumanoidRigType.R15
		hum.HipHeight = ctr.Y - hrp.Size.Y / 2
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.Parent = model
		Instance.new("Animator").Parent = hum
	else
		local ac = Instance.new("AnimationController")
		ac.Parent = model
		Instance.new("Animator").Parent = ac
	end
	model:SetAttribute("AssetId", info.assetId)
	model:SetAttribute("Height", size.Y)
	return model, flip, eA, eB
end

local assets = RS:FindFirstChild("Assets") or Instance.new("Folder", RS)
assets.Name = "Assets"
local function folder(n)
	local f = assets:FindFirstChild(n)
	if not f then f = Instance.new("Folder"); f.Name = n; f.Parent = assets end
	return f
end
local out = {}
for mid in RIG do
	if ONLY and not table.find(ONLY, mid) then continue end
	local model, flip, eA, eB = build(mid)
	local dest, name
	if mid:match("^Guardian_") then dest, name = folder("Guardians"), mid:gsub("^Guardian_", "") else dest, name = folder("Pets"), mid:gsub("^Pet_", "") end
	local old = dest:FindFirstChild(name)
	if old then old.Parent = nil; old:Destroy() end
	model.Name = name
	model:PivotTo(CFrame.new(0, 0, 0) * model:GetPivot().Rotation + model:GetPivot().Position)
	model.Parent = dest
	table.insert(out, string.format("%s flipA=%s eA=%.2f eB=%.2f", name, tostring(flip), eA, eB))
	task.wait()
end
return table.concat(out, "\n")
