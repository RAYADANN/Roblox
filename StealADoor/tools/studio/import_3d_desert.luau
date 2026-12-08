-- 3d-desert import (17.11): Desert stone sphinx guardian (Humanoid rig = bear rig), 6 Desert pets (AnimationController),
-- Desert lootboxes x5, Desert pedestal. Generated from tools/studio/import_3d_ice.luau (same builders). Run in Studio Edit via execute_luau. Args: ONLY (optional list of ids).
-- Rebuild = run again (LoadAsset by assetId, no re-upload). Old models are moved to ServerStorage._Import3d.
local HttpService = game:GetService("HttpService")
local InsertService = game:GetService("InsertService")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local DATA = HttpService:JSONDecode([==[{"chars":{"Guardian_Desert":{"parts":{"Torso":[0.0,-1.0,11.75,19.0,8.0,14.5],"LegL":[-2.75,0.25,3.25,3.5,4.5,3.5],"LegR":[2.75,0.25,3.25,3.5,4.5,3.5],"Head":[0.0,3.5,13.0,9.0,7.0,7.0],"ArmL":[-6.0,0.0,9.75,3.0,4.0,4.5],"ArmR":[6.0,0.0,9.75,3.0,4.0,4.5],"Torso_Neon1":[0.0,3.25,9.5,1.0,0.5,1.0],"Tail":[0.0,-6.0,6.75,2.0,5.0,4.5],"FootL":[-2.75,0.75,1.0,3.5,5.5,2.0],"FootR":[2.75,0.75,1.0,3.5,5.5,2.0],"ForearmL":[-6.25,0.0,6.0,3.5,4.0,3.0],"ForearmR":[6.25,0.0,6.0,3.5,4.0,3.0],"ForearmL_Neon1":[-8.25,0.0,6.0,0.5,1.0,1.0],"ForearmR_Neon1":[8.25,0.0,6.0,0.5,1.0,1.0],"HandL":[-6.25,0.75,3.5,3.5,4.5,2.0],"HandR":[6.25,0.75,3.5,3.5,4.5,2.0],"Jaw":[0.0,4.5,9.5,4.0,3.0,3.0],"Head_Neon1":[0.0,5.75,12.75,5.0,0.5,0.5]},"neon":{"Torso_Neon1":"#FFC83D","ForearmL_Neon1":"#FFC83D","ForearmR_Neon1":"#FFC83D","Head_Neon1":"#FFC83D"},"bbox":[-9.5,9.5,-8.5,7.0,0.0,19.0],"root":"Torso","joints":{"Tail":["Torso",[0,-3.5,5.75]],"LegL":["Torso",[-2.75,0.25,5]],"LegR":["Torso",[2.75,0.25,5]],"FootL":["LegL",[-2.75,0.25,1.5]],"FootR":["LegR",[2.75,0.25,1.5]],"ArmL":["Torso",[-6.25,0,11]],"ArmR":["Torso",[6.25,0,11]],"ForearmL":["ArmL",[-6.25,0.25,7.5]],"ForearmR":["ArmR",[6.25,0.25,7.5]],"HandL":["ForearmL",[-6.25,0.5,4.5]],"HandR":["ForearmR",[6.25,0.5,4.5]],"Head":["Torso",[0,2,11.5]],"Jaw":["Head",[0,6,11.5]],"Torso":["HumanoidRootPart",[0,-0.25,5.0]]},"assetId":105085102873161},"Pet_Fennec":{"parts":{"Body":[0.0,0.125,1.375,1.5,2.25,1.25],"Head":[0.0,1.375,3.25,3.0,2.25,3.5],"LegFL":[-0.5,0.5,0.375,0.5,0.5,0.75],"LegFR":[0.5,0.5,0.375,0.5,0.5,0.75],"LegBL":[-0.5,-0.75,0.375,0.5,0.5,0.75],"LegBR":[0.5,-0.75,0.375,0.5,0.5,0.75],"Tail":[0.0,-1.875,1.75,1.0,1.75,1.5]},"neon":{},"bbox":[-1.5,1.5,-2.75,2.5,0.0,5.0],"root":"Body","joints":{"Head":["Body",[0,0.5,1.75]],"LegFL":["Body",[-0.5,0.5,0.75]],"LegFR":["Body",[0.5,0.5,0.75]],"LegBL":["Body",[-0.5,-0.75,0.75]],"LegBR":["Body",[0.5,-0.75,0.75]],"Tail":["Body",[0,-1,1.5]],"Body":["HumanoidRootPart",[0,0,1.25]]},"assetId":88842607694864},"Pet_Scarab":{"parts":{"Body":[0.0,-0.125,0.625,2.5,1.75,1.25],"WingL":[-0.625,-0.5,1.75,1.25,2.0,1.5],"Head":[0.0,1.625,1.5,1.5,1.75,2.0],"WingR":[0.625,-0.5,1.75,1.25,2.0,1.5],"LegFL":[-1.0,0.5,0.375,0.5,0.5,0.75],"LegFR":[1.0,0.5,0.375,0.5,0.5,0.75],"LegBL":[-1.0,-0.75,0.375,0.5,0.5,0.75],"LegBR":[1.0,-0.75,0.375,0.5,0.5,0.75]},"neon":{},"bbox":[-1.25,1.25,-1.5,2.5,0.0,2.5],"root":"Body","joints":{"WingL":["Body",[-0.5,0.5,1.75]],"WingR":["Body",[0.5,0.5,1.75]],"Head":["Body",[0,1,1]],"LegFL":["Body",[-1.0,0.5,0.75]],"LegFR":["Body",[1.0,0.5,0.75]],"LegBL":["Body",[-1.0,-0.75,0.75]],"LegBR":["Body",[1.0,-0.75,0.75]],"Body":["HumanoidRootPart",[0,0,0.75]]},"assetId":75725582379279},"Pet_CamelCalf":{"parts":{"Body":[0.0,-0.125,2.375,2.0,2.25,1.75],"Head":[0.0,1.75,3.25,2.0,2.0,2.5],"LegFL":[-0.5,0.75,0.75,0.5,0.5,1.5],"LegFR":[0.5,0.75,0.75,0.5,0.5,1.5],"LegBL":[-0.5,-0.75,0.75,0.5,0.5,1.5],"LegBR":[0.5,-0.75,0.75,0.5,0.5,1.5],"Tail":[0.0,-1.375,1.625,0.5,0.25,1.25]},"neon":{},"bbox":[-1.0,1.0,-1.5,2.75,0.0,4.5],"root":"Body","joints":{"Head":["Body",[0,1,2.5]],"LegFL":["Body",[-0.5,0.75,1.5]],"LegFR":["Body",[0.5,0.75,1.5]],"LegBL":["Body",[-0.5,-0.75,1.5]],"LegBR":["Body",[0.5,-0.75,1.5]],"Tail":["Body",[0,-1.25,2.25]],"Body":["HumanoidRootPart",[0,0,2]]},"assetId":101212258840177},"Pet_SandLizard":{"parts":{"Body":[0.0,0.0,0.875,1.5,2.0,1.25],"Head":[0.0,1.625,1.125,3.0,1.75,1.25],"LegFL":[-1.0,0.5,0.25,0.5,0.5,0.5],"LegFR":[1.0,0.5,0.25,0.5,0.5,0.5],"LegBL":[-1.0,-0.75,0.25,0.5,0.5,0.5],"LegBR":[1.0,-0.75,0.25,0.5,0.5,0.5],"Tail":[0.0,-2.125,0.75,1.0,2.25,0.5]},"neon":{},"bbox":[-1.5,1.5,-3.25,2.5,0.0,1.75],"root":"Body","joints":{"Head":["Body",[0,0.75,1]],"LegFL":["Body",[-1.0,0.5,0.5]],"LegFR":["Body",[1.0,0.5,0.5]],"LegBL":["Body",[-1.0,-0.75,0.5]],"LegBR":["Body",[1.0,-0.75,0.5]],"Tail":["Body",[0,-1,0.75]],"Body":["HumanoidRootPart",[0,0,0.75]]},"assetId":116840216859469},"Pet_GoldenCobra":{"parts":{"Body":[0.0,-0.125,0.5,2.5,2.25,1.0],"Head":[0.0,0.875,2.875,2.5,2.25,3.75],"Head_Neon1":[0.0,1.375,4.0,1.5,0.25,0.5],"Tail":[0.0,-1.625,0.5,0.5,0.75,1.0]},"neon":{"Head_Neon1":"#FF3D5A"},"bbox":[-1.25,1.25,-2.0,2.0,0.0,4.75],"root":"Body","joints":{"Head":["Body",[0,0.25,1]],"Tail":["Body",[0,-1.25,0.25]],"Body":["HumanoidRootPart",[0,0,0.5]]},"assetId":122677196982153},"Pet_SphinxCat":{"parts":{"Body":[0.0,0.125,1.25,1.5,2.25,1.0],"Head":[0.0,1.125,3.0,2.5,2.25,3.0],"Head_Neon1":[0.0,1.75,2.5,1.5,0.0,0.5],"LegFL":[-0.5,0.5,0.375,0.5,0.5,0.75],"LegFR":[0.5,0.5,0.375,0.5,0.5,0.75],"LegBL":[-0.5,-0.75,0.375,0.5,0.5,0.75],"LegBR":[0.5,-0.75,0.375,0.5,0.5,0.75],"Tail":[0.0,-1.5,1.875,0.5,1.0,1.25]},"neon":{"Head_Neon1":"#38F0E0"},"bbox":[-1.25,1.25,-2.0,2.25,0.0,4.5],"root":"Body","joints":{"Head":["Body",[0,0.5,1.75]],"LegFL":["Body",[-0.5,0.5,0.75]],"LegFR":["Body",[0.5,0.5,0.75]],"LegBL":["Body",[-0.5,-0.75,0.75]],"LegBR":["Body",[0.5,-0.75,0.75]],"Tail":["Body",[0,-1,1.5]],"Body":["HumanoidRootPart",[0,0,1.25]]},"assetId":127297641569503}},"props":{"Pedestal_Desert":{"parts":{"Body":[0.25,0.25,1.75,13.5,13.5,3.5],"Body_Neon1":[0.0,0.0,1.75,10.0,10.0,0.5],"Top":[0.0,0.0,3.0,8.0,8.0,1.0],"Top_Neon1":[0.0,0.0,3.5,5.0,5.0,0.0]},"neon":{"Body_Neon1":"#FFC83D","Top_Neon1":"#FFC83D"},"bbox":[-6.5,7.0,-6.5,7.0,0.0,3.5],"pts":{"BoxPoint":[0,0,3.5],"Top":[0,0,3.5]},"assetId":72787570099087},"Lootbox_Desert_Common":{"parts":{"Body":[0.0,0.0,1.5,4.4,4.4,3.0],"Lid":[0.0,0.0,3.5,4.0,4.0,1.0]},"neon":{},"bbox":[-2.2,2.2,-2.2,2.2,0.0,4.0],"pts":{"LidHinge":[0,-1.8,3.0],"Top":[0,0,3.6],"Center":[0,0,1.8]},"assetId":115074187426498},"Lootbox_Desert_Rare":{"parts":{"Body":[0.0,0.0,1.5,4.4,4.4,3.0],"Lid":[0.0,0.0,3.6,4.0,4.0,1.2]},"neon":{},"bbox":[-2.2,2.2,-2.2,2.2,0.0,4.2],"pts":{"LidHinge":[0,-1.8,3.0],"Top":[0,0,3.6],"Center":[0,0,1.8]},"assetId":71984084071494},"Lootbox_Desert_Epic":{"parts":{"Body":[0.0,0.0,1.5,4.4,4.4,3.0],"Lid":[0.0,0.0,3.6,4.0,4.0,1.2],"Glow_Seam":[0.0,0.0,2.9,3.2,3.2,0.2]},"neon":{"Glow_Seam":"#C070FF"},"bbox":[-2.2,2.2,-2.2,2.2,0.0,4.2],"pts":{"LidHinge":[0,-1.8,3.0],"Top":[0,0,3.6],"Center":[0,0,1.8]},"assetId":126313121751048},"Lootbox_Desert_Legendary":{"parts":{"Body":[0.0,0.0,1.5,4.4,4.4,3.0],"Lid":[0.0,0.0,3.7,4.0,4.0,1.4],"Glow_Seam":[0.0,0.0,2.9,3.2,3.2,0.2],"Glow_Q":[0.0,0.0,1.8,3.6,3.6,2.0],"Glow_QTop":[0.0,0.0,3.5,1.2,2.0,0.2],"Float_1":[-2.2,0.2,3.4,0.4,0.4,0.4],"Float_2":[2.4,0.2,3.8,0.4,0.4,0.4],"Float_3":[0.2,-2.2,4.2,0.4,0.4,0.4],"Float_4":[0.2,2.4,3.2,0.4,0.4,0.4]},"neon":{"Glow_Q":"#FFC23D","Glow_QTop":"#FFC23D","Glow_Seam":"#FFB238"},"bbox":[-2.4,2.6,-2.4,2.6,0.0,4.4],"pts":{"LidHinge":[0,-1.8,3.0],"Top":[0,0,3.6],"Center":[0,0,1.8]},"assetId":75282604294334},"Lootbox_Desert_Mythic":{"parts":{"Body":[0.0,0.0,1.5,4.4,4.4,3.0],"Glow_Edge":[0.0,0.0,1.7,3.6,3.6,2.2],"Lid":[0.0,0.0,3.8,4.0,4.0,1.6],"Glow_Seam":[0.0,0.0,2.9,3.2,3.2,0.2],"Glow_Q":[0.0,0.0,1.8,3.6,3.6,2.0],"Glow_QTop":[0.0,0.0,3.5,1.2,2.0,0.2],"Float_1":[-2.2,0.2,3.4,0.4,0.4,0.4],"Float_2":[2.4,0.2,3.8,0.4,0.4,0.4],"Float_3":[0.2,-2.2,4.2,0.4,0.4,0.4],"Float_4":[0.2,2.4,3.2,0.4,0.4,0.4],"Halo":[0.0,0.0,5.4,4.0,4.0,0.4]},"neon":{"Float_1":"#FF4FD8","Float_2":"#FF4FD8","Float_3":"#FF4FD8","Float_4":"#FF4FD8","Glow_Edge":"#FF4FD8","Glow_Q":"#FF7AE6","Glow_QTop":"#FF7AE6","Glow_Seam":"#FF4FD8","Halo":"#FF4FD8"},"bbox":[-2.4,2.6,-2.4,2.6,0.0,5.6],"pts":{"LidHinge":[0,-1.8,3.0],"Top":[0,0,3.6],"Center":[0,0,1.8]},"assetId":122526550987247}}}]==])
local ONLY = ...

local function M(p) return Vector3.new(p[1], p[3], -p[2]) end -- Blender (x right, y front, z up) -> Roblox (front = -Z)
local function hex(h) return Color3.fromHex(h) end

local assets = RS:FindFirstChild("Assets") or Instance.new("Folder", RS)
assets.Name = "Assets"
local function folder(parent, n)
	local f = parent:FindFirstChild(n)
	if not f then f = Instance.new("Folder"); f.Name = n; f.Parent = parent end
	return f
end
local trash = folder(SS, "_Import3d")
local function retire(inst, tag)
	if inst then inst.Name = inst.Name .. "_old_" .. tag; inst.Parent = trash end
end

-- load FBX model, put every part at its Blender centre (fixes the +Z-forward FBX flip), set materials
local function loadParts(mid, info)
	local obj
	for _ = 1, 4 do local ok, r = pcall(function() return InsertService:LoadAsset(info.assetId) end) if ok then obj = r break end task.wait(1) end
	assert(obj, "LoadAsset failed " .. info.assetId)
	local raw = {}
	for _, d in obj:GetDescendants() do
		if d:IsA("BasePart") then raw[(d.Name:gsub("^" .. mid .. "_", ""))] = d end
	end
	local function err(mapf)
		local off, e = nil, 0
		for n, c in info.parts do
			local p = raw[n]
			if p then
				local m = mapf(c)
				if not off then off = p.Position - m end
				e += ((p.Position - m) - off).Magnitude
			end
		end
		return e
	end
	local flip = err(function(c) return Vector3.new(-c[1], c[3], c[2]) end) <= err(function(c) return Vector3.new(c[1], c[3], -c[2]) end) -- tie (symmetric box) -> FBX is always +Z forward
	local out = {}
	for n, c in info.parts do
		local p = raw[n]
		assert(p, mid .. " missing part " .. n)
		local rot = p.CFrame.Rotation
		if flip then rot = CFrame.Angles(0, math.pi, 0) * rot end
		p.CFrame = CFrame.new(M(c)) * rot
		p.Name = n
		p.Parent = nil -- detach before obj:Destroy()
		p.CastShadow = true
		local nh = info.neon[n]
		if nh then
			p.Material = Enum.Material.Neon
			p.Color = hex(nh)
			pcall(function() p.TextureID = "" end)
			p.CastShadow = false
		else
			p.Material = Enum.Material.SmoothPlastic
			p.Color = Color3.new(1, 1, 1)
		end
		out[n] = p
	end
	obj:Destroy()
	return out, flip
end

local function weld(p0, p1, name)
	local w = Instance.new("WeldConstraint")
	w.Name = name or ("Weld_" .. p1.Name)
	w.Part0 = p0; w.Part1 = p1; w.Parent = p1
	return w
end
local function att(part, name, blenderPt, axisX)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = part -- parent FIRST: WorldCFrame on an unparented Attachment is taken as a local offset (3d-desert bug)
	a.WorldCFrame = CFrame.new(M(blenderPt))
	return a
end

-- ---------------------------------------------------------------- characters (copy of import_3dB logic)
local function buildChar(mid, info)
	local parts = loadParts(mid, info)
	local model = Instance.new("Model")
	model.Name = mid
	for n, p in parts do
		p.Anchored = false; p.CanCollide = false; p.CanTouch = false; p.Massless = true
		p.Parent = model
	end
	local bb = info.bbox
	local ctr = M({ (bb[1] + bb[2]) / 2, (bb[3] + bb[4]) / 2, (bb[5] + bb[6]) / 2 })
	local size = Vector3.new(bb[2] - bb[1], bb[6] - bb[5], bb[4] - bb[3])
	local isG = mid:match("^Guardian") ~= nil
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"; hrp.Transparency = 1
	hrp.CanCollide = isG; hrp.CanTouch = isG; hrp.Anchored = false
	hrp.Size = if isG then Vector3.new(6, 6, 6) else size
	hrp.CFrame = CFrame.new(ctr)
	hrp.Parent = model
	model.PrimaryPart = hrp
	local function get(n) return model:FindFirstChild(n) or model:FindFirstChild(n .. "_Neon1") end
	local jointed = {}
	for child, jp in info.joints do
		local p0, p1 = get(jp[1]), get(child)
		assert(p0 and p1, mid .. " joint " .. child)
		local cf = CFrame.new(M(jp[2]))
		local m6 = Instance.new("Motor6D")
		m6.Name = child; m6.Part0 = p0; m6.Part1 = p1
		m6.C0 = p0.CFrame:Inverse() * cf; m6.C1 = p1.CFrame:Inverse() * cf
		m6.Parent = p0
		jointed[p1] = true
	end
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p ~= hrp and not jointed[p] then
			local base = p.Name:match("^(.-)_Neon%d+$")
			local b = base and get(base)
			assert(b and b ~= p, mid .. " no base for " .. p.Name)
			weld(b, p)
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
		local ac = Instance.new("AnimationController"); ac.Parent = model
		Instance.new("Animator").Parent = ac
	end
	model:SetAttribute("AssetId", info.assetId)
	model:SetAttribute("Height", size.Y)
	model:SetAttribute("World", "Desert")
	return model
end

-- ---------------------------------------------------------------- lootbox (same structure as Forest LootboxVariants)
local function buildLootbox(mid, info, rarity)
	local parts = loadParts(mid, info)
	local model = Instance.new("Model")
	model.Name = rarity
	for _, p in parts do
		p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = true
		p.Parent = model
	end
	local body, lid = parts.Body, parts.Lid
	model.PrimaryPart = body
	for n, p in parts do
		if p ~= body then
			if n == "Glow_QTop" then weld(lid, p) elseif n == "Lid" then weld(body, p, "Weld_Lid") else weld(body, p) end
		end
	end
	att(lid, "LidHinge", info.pts.LidHinge)
	att(body, "Top", info.pts.Top)
	att(body, "Center", info.pts.Center)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("World", "Desert")
	model:SetAttribute("AssetId", info.assetId)
	model.PrimaryPart.PivotOffset = model.PrimaryPart.CFrame:Inverse() -- pivot = bottom centre, identity rotation (WorldPivot setter gave a tilted pivot)
	return model
end

-- ---------------------------------------------------------------- pedestal (PrimaryPart Top = highest part)
local function buildPedestal(mid, info)
	local parts = loadParts(mid, info)
	local model = Instance.new("Model")
	model.Name = "Pedestal"
	for n, p in parts do
		p.Anchored = true
		local neon = info.neon[n] ~= nil
		p.CanCollide = not neon; p.CanTouch = not neon
		p.Parent = model
	end
	model.PrimaryPart = parts.Top
	att(parts.Top, "BoxPoint", info.pts.BoxPoint)
	model:SetAttribute("AssetId", info.assetId)
	model.PrimaryPart.PivotOffset = model.PrimaryPart.CFrame:Inverse() -- pivot = bottom centre, identity rotation (WorldPivot setter gave a tilted pivot)
	return model
end

local report = {}
local function want(id) return not ONLY or table.find(ONLY, id) ~= nil end

-- characters
for mid, info in DATA.chars do
	if not want(mid) then continue end
	local model = buildChar(mid, info)
	local dest, name
	if mid:match("^Guardian_") then dest, name = folder(assets, "Guardians"), (mid:gsub("^Guardian_", "")) else dest, name = folder(assets, "Pets"), (mid:gsub("^Pet_", "")) end
	retire(dest:FindFirstChild(name), "3ddesert")
	model.Name = name
	model.Parent = dest
	table.insert(report, dest.Name .. "." .. name)
	task.wait()
end
-- lootboxes
local variants = folder(folder(assets, "LootboxVariants"), "Desert")
for _, rarity in { "Common", "Rare", "Epic", "Legendary", "Mythic" } do
	local mid = "Lootbox_Desert_" .. rarity
	if not want(mid) then continue end
	local m = buildLootbox(mid, DATA.props[mid], rarity)
	retire(variants:FindFirstChild(rarity), "3ddesert")
	m.Parent = variants
	if rarity == "Common" then
		local lbs = folder(assets, "Lootboxes")
		retire(lbs:FindFirstChild("Desert"), "3ddesert")
		local c = m:Clone(); c.Name = "Desert"; c.Parent = lbs
	end
	table.insert(report, "LootboxVariants.Desert." .. rarity)
	task.wait()
end
-- pedestal -> Assets.Pedestals.Desert (builder clones it into Worlds.Desert as "Pedestal"; Worlds are not touched here)
if want("Pedestal_Desert") then
	local m = buildPedestal("Pedestal_Desert", DATA.props.Pedestal_Desert)
	retire(folder(assets, "Pedestals"):FindFirstChild("Desert"), "3ddesert")
	local world = SS:FindFirstChild("Worlds") and SS.Worlds:FindFirstChild("Desert")
	local old = nil -- 3d does not edit Worlds (builder zone)
	if old then
		local parent = old.Parent
		local base
		if old:IsA("BasePart") then
			base = old.CFrame * CFrame.new(0, -old.Size.Y / 2, 0)
			for _, ch in old:GetChildren() do
				if not ch:IsA("BasePart") and not ch:IsA("WeldConstraint") then ch.Parent = m.PrimaryPart end
			end
			for k, v in old:GetAttributes() do m.PrimaryPart:SetAttribute(k, v) end
		else
			base = old:GetPivot()
		end
		m:PivotTo(base)
		retire(old, "3ddesert_stub")
		m.Parent = parent
		table.insert(report, "Pedestal -> " .. parent:GetFullName() .. " top Y=" .. string.format("%.2f", m.PrimaryPart.Position.Y + m.PrimaryPart.Size.Y / 2))
	else
		m.Parent = folder(assets, "Pedestals")
		m.Name = "Desert"
		table.insert(report, "Pedestal: no Worlds.Desert stub -> Assets.Pedestals.Desert")
	end
end
return table.concat(report, "\n")
