-- 3d-ice import (17.11): Ice yeti guardian (Humanoid rig = bear rig), 6 Ice pets (AnimationController),
-- Ice lootboxes x5, Ice pedestal, base Treadmill. Run in Studio Edit via execute_luau. Args: ONLY (optional list of ids).
-- Rebuild = run again (LoadAsset by assetId, no re-upload). Old models are moved to ServerStorage._Import3d.
local HttpService = game:GetService("HttpService")
local InsertService = game:GetService("InsertService")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local DATA = HttpService:JSONDecode([==[{"chars":{"Guardian_Ice":{"root":"Torso","joints":{"Tail":["Torso",[0,-3.5,5.75]],"LegL":["Torso",[-2.75,0.25,5]],"LegR":["Torso",[2.75,0.25,5]],"FootL":["LegL",[-2.75,0.25,1.5]],"FootR":["LegR",[2.75,0.25,1.5]],"ArmL":["Torso",[-6.25,0,11]],"ArmR":["Torso",[6.25,0,11]],"ForearmL":["ArmL",[-6.25,0.25,7.5]],"ForearmR":["ArmR",[6.25,0.25,7.5]],"HandL":["ForearmL",[-6.25,0.5,4.5]],"HandR":["ForearmR",[6.25,0.5,4.5]],"Head":["Torso",[0,2,11.5]],"Jaw":["Head",[0,6,11.5]],"Torso":["HumanoidRootPart",[0,-0.25,5.0]]},"parts":{"Torso":[0.0,0.25,9.75,11.0,7.5,11.5],"ForearmL":[-6.5,0.25,6.0,5.0,4.5,3.0],"LegL":[-2.75,0.5,3.25,3.5,4.0,3.5],"Head":[0.0,4.5,13.75,11.0,7.0,6.5],"LegR":[2.75,0.5,3.25,3.5,4.0,3.5],"ForearmR":[6.5,0.25,6.0,5.0,4.5,3.0],"ArmL":[-6.5,0.0,10.5,4.0,4.0,6.0],"ArmR":[6.5,0.0,10.5,4.0,4.0,6.0],"Torso_Neon1":[-2.25,-2.75,15.75,0.5,0.5,0.5],"Tail":[0.0,-4.5,5.75,2.0,2.0,1.5],"FootL":[-2.75,0.75,0.75,4.5,5.5,1.5],"FootR":[2.75,0.75,0.75,4.5,5.5,1.5],"ForearmL_Neon1":[-9.25,-0.25,6.25,0.5,0.5,0.5],"ForearmR_Neon1":[9.25,-0.25,6.25,0.5,0.5,0.5],"HandL":[-6.25,0.75,3.5,3.5,4.5,2.0],"HandR":[6.25,0.75,3.5,3.5,4.5,2.0],"Head_Neon1":[0.0,6.75,13.0,4.0,0.5,1.0],"Jaw":[0.0,6.75,11.25,4.0,1.5,1.5]},"bbox":[-9.5,9.5,-5.5,8.0,0.0,17.0],"assetId":91933179361999,"neon":{"ForearmL_Neon1":"#7FE8FF","ForearmR_Neon1":"#7FE8FF","Head_Neon1":"#7FE8FF","Torso_Neon1":"#7FE8FF"}},"Pet_Penguin":{"root":"Body","joints":{"Head":["Body",[0,0,2.25]],"WingL":["Body",[-1,0,2]],"WingR":["Body",[1,0,2]],"LegL":["Body",[-0.5,0.25,0.5]],"LegR":["Body",[0.5,0.25,0.5]],"Body":["HumanoidRootPart",[0,0,1]]},"parts":{"Body":[0.0,-0.125,1.375,2.5,2.25,1.75],"Head":[0.0,0.5,3.0,2.0,2.5,1.5],"WingL":[-1.25,0.0,1.375,0.5,1.0,1.25],"WingR":[1.25,0.0,1.375,0.5,1.0,1.25],"LegL":[-0.5,0.5,0.25,0.5,1.0,0.5],"LegR":[0.5,0.5,0.25,0.5,1.0,0.5]},"bbox":[-1.5,1.5,-1.25,1.75,0.0,3.75],"assetId":106292400141429,"neon":{}},"Pet_ArcticFox":{"root":"Body","joints":{"Head":["Body",[0,0.5,1.75]],"LegFL":["Body",[-0.5,0.5,0.75]],"LegFR":["Body",[0.5,0.5,0.75]],"LegBL":["Body",[-0.5,-0.75,0.75]],"LegBR":["Body",[0.5,-0.75,0.75]],"Tail":["Body",[0,-1,1.5]],"Body":["HumanoidRootPart",[0,0,1.25]]},"parts":{"Body":[0.0,0.0,1.375,1.5,2.0,1.25],"Head":[0.0,1.375,2.625,2.5,2.25,2.25],"LegFL":[-0.5,0.5,0.375,0.5,0.5,0.75],"LegFR":[0.5,0.5,0.375,0.5,0.5,0.75],"LegBL":[-0.5,-0.75,0.375,0.5,0.5,0.75],"LegBR":[0.5,-0.75,0.375,0.5,0.5,0.75],"Tail":[0.0,-1.875,2.0,1.5,1.75,2.0]},"bbox":[-1.25,1.25,-2.75,2.5,0.0,3.75],"assetId":110773849132301,"neon":{}},"Pet_SealPup":{"root":"Body","joints":{"Head":["Body",[0,0.5,1]],"LegFL":["Body",[-0.875,0.375,0.5]],"LegFR":["Body",[0.875,0.375,0.5]],"Tail":["Body",[0,-2,0.375]],"Body":["HumanoidRootPart",[0,0,0.75]]},"parts":{"Body":[0.0,-0.625,0.75,2.0,2.75,1.5],"Head":[0.0,1.25,1.5,2.0,2.0,1.5],"LegFL":[-1.125,0.375,0.25,0.75,0.75,0.5],"LegFR":[1.125,0.375,0.25,0.75,0.75,0.5],"Tail":[0.0,-2.25,0.25,1.5,0.5,0.5]},"bbox":[-1.5,1.5,-2.5,2.25,0.0,2.25],"assetId":120514081507808,"neon":{}},"Pet_SnowOwl":{"root":"Body","joints":{"Head":["Body",[0,0,2]],"WingL":["Body",[-1,0,2]],"WingR":["Body",[1,0,2]],"LegL":["Body",[-0.5,0.25,0.5]],"LegR":["Body",[0.5,0.25,0.5]],"Body":["HumanoidRootPart",[0,0,1]]},"parts":{"Body":[0.0,0.125,1.25,2.0,1.75,1.5],"Head":[0.0,0.25,2.875,2.5,2.5,1.75],"WingL":[-1.25,0.0,1.375,0.5,1.0,1.25],"WingR":[1.25,0.0,1.375,0.5,1.0,1.25],"LegL":[-0.5,0.5,0.25,0.5,1.0,0.5],"LegR":[0.5,0.5,0.25,0.5,1.0,0.5]},"bbox":[-1.5,1.5,-1.0,1.5,0.0,3.75],"assetId":99398772279377,"neon":{}},"Pet_IceWolf":{"root":"Body","joints":{"Head":["Body",[0,1,2.5]],"LegFL":["Body",[-0.5,0.75,1.25]],"LegFR":["Body",[0.5,0.75,1.25]],"LegBL":["Body",[-0.5,-1.0,1.25]],"LegBR":["Body",[0.5,-1.0,1.25]],"Tail":["Body",[0,-1.5,2.25]],"Body":["HumanoidRootPart",[0,0,1.75]]},"parts":{"Body":[0.0,-0.125,2.125,2.0,2.75,2.25],"Head":[0.0,1.875,3.125,1.5,2.25,1.75],"LegBL":[-0.5,-1.0,0.625,0.5,0.5,1.25],"LegFL":[-0.5,0.75,0.625,0.5,0.5,1.25],"LegBR":[0.5,-1.0,0.625,0.5,0.5,1.25],"LegFR":[0.5,0.75,0.625,0.5,0.5,1.25],"Head_Neon1":[0.0,1.875,2.875,1.5,0.25,0.25],"Tail":[0.0,-2.125,2.5,1.0,1.25,1.5]},"bbox":[-1.0,1.0,-2.75,3.0,0.0,4.0],"assetId":102868539009932,"neon":{"Head_Neon1":"#7FE8FF"}},"Pet_FrostDragon":{"root":"Body","joints":{"Head":["Body",[0,0.5,2]],"WingL":["Body",[-0.75,-0.125,2.25]],"WingR":["Body",[0.75,-0.125,2.25]],"LegFL":["Body",[-0.5,0.5,0.75]],"LegFR":["Body",[0.5,0.5,0.75]],"LegBL":["Body",[-0.5,-0.75,0.75]],"LegBR":["Body",[0.5,-0.75,0.75]],"Tail":["Body",[0,-1,1.25]],"Body":["HumanoidRootPart",[0,0,1.25]]},"parts":{"Body":[0.0,0.0,1.5,1.5,2.0,1.5],"Head":[0.0,1.25,2.75,1.5,2.5,2.0],"Head_Neon1":[0.0,1.625,2.625,1.5,0.25,0.25],"WingL":[-1.625,-0.25,2.625,1.75,1.0,1.25],"WingR":[1.625,-0.25,2.625,1.75,1.0,1.25],"LegFL":[-0.5,0.5,0.375,0.5,0.5,0.75],"LegFR":[0.5,0.5,0.375,0.5,0.5,0.75],"LegBL":[-0.5,-0.75,0.375,0.5,0.5,0.75],"LegBR":[0.5,-0.75,0.375,0.5,0.5,0.75],"Tail":[0.0,-1.875,1.5,1.0,1.75,1.0]},"bbox":[-2.5,2.5,-2.75,2.5,0.0,3.75],"assetId":119032953897739,"neon":{"Head_Neon1":"#7FE8FF"}}},"props":{"Pedestal_Ice":{"assetId":110803664791303,"parts":{"Body":[0.25,0.25,1.5,12.5,11.5,3.0],"Body_Neon1":[-0.5,0.75,2.25,9.0,7.5,2.5],"Top":[0.0,0.0,3.0,8.0,8.0,1.0],"Top_Neon1":[0.0,0.0,3.5,5.0,5.0,0.0]},"neon":{"Body_Neon1":"#7FE8FF","Top_Neon1":"#7FE8FF"},"bbox":[-6.0,6.5,-5.5,6.0,0.0,3.5],"pts":{"BoxPoint":[0,0,3.5],"Top":[0,0,3.5]}},"Treadmill":{"assetId":92462314786629,"parts":{"Belt":[0.0,-1.0,1.25,6.0,13.0,0.5],"Frame":[0.0,0.0,6.25,8.0,16.0,12.5],"Frame_Neon1":[0.0,-1.0,0.75,9.0,12.0,0.5]},"neon":{"Frame_Neon1":"#FF7A1A"},"bbox":[-4.5,4.5,-8.0,8.0,0.0,12.5],"pts":{"BeltTop":[0,-1,1.5],"ScreenCenter":[0,4.95,7.25],"Top":[0,5.5,12.5]}},"Lootbox_Ice_Common":{"assetId":133977040071640,"parts":{"Body":[0.0,0.0,1.5,3.6,3.6,3.0],"Lid":[0.0,0.0,3.2,4.0,4.0,1.6]},"neon":{},"bbox":[-2.0,2.0,-2.0,2.0,0.0,4.0],"pts":{"LidHinge":[0,-1.8,3.0],"Top":[0,0,3.6],"Center":[0,0,1.8]}},"Lootbox_Ice_Rare":{"assetId":82592398143588,"parts":{"Body":[0.0,0.0,1.5,3.6,3.6,3.0],"Lid":[0.0,0.0,3.3,4.0,4.0,1.8]},"neon":{},"bbox":[-2.0,2.0,-2.0,2.0,0.0,4.2],"pts":{"LidHinge":[0,-1.8,3.0],"Top":[0,0,3.6],"Center":[0,0,1.8]}},"Lootbox_Ice_Epic":{"assetId":106798889116970,"parts":{"Body":[0.0,0.0,1.5,3.6,3.6,3.0],"Glow_Seam":[0.0,0.0,2.9,3.2,3.2,0.2],"Lid":[0.0,0.0,3.3,4.0,4.0,1.8]},"neon":{"Glow_Seam":"#C070FF"},"bbox":[-2.0,2.0,-2.0,2.0,0.0,4.2],"pts":{"LidHinge":[0,-1.8,3.0],"Top":[0,0,3.6],"Center":[0,0,1.8]}},"Lootbox_Ice_Legendary":{"assetId":71409709558280,"parts":{"Body":[0.0,0.0,1.5,3.6,3.6,3.0],"Float_1":[-2.2,0.2,3.4,0.4,0.4,0.4],"Float_2":[2.4,0.2,3.8,0.4,0.4,0.4],"Float_3":[0.2,-2.2,4.2,0.4,0.4,0.4],"Float_4":[0.2,2.4,3.2,0.4,0.4,0.4],"Glow_Q":[0.0,0.0,1.8,3.6,3.6,2.0],"Glow_QTop":[0.0,0.0,3.5,1.2,2.0,0.2],"Glow_Seam":[0.0,0.0,2.9,3.2,3.2,0.2],"Lid":[0.0,0.0,3.4,4.0,4.0,2.0]},"neon":{"Glow_Q":"#FFC23D","Glow_QTop":"#FFC23D","Glow_Seam":"#FFB238"},"bbox":[-2.4,2.6,-2.4,2.6,0.0,4.4],"pts":{"LidHinge":[0,-1.8,3.0],"Top":[0,0,3.6],"Center":[0,0,1.8]}},"Lootbox_Ice_Mythic":{"assetId":71757746389180,"parts":{"Body":[0.0,0.0,1.5,3.6,3.6,3.0],"Float_1":[-2.2,0.2,3.4,0.4,0.4,0.4],"Float_2":[2.4,0.2,3.8,0.4,0.4,0.4],"Float_3":[0.2,-2.2,4.2,0.4,0.4,0.4],"Float_4":[0.2,2.4,3.2,0.4,0.4,0.4],"Glow_Edge":[0.0,0.0,1.7,3.6,3.6,2.2],"Glow_Q":[0.0,0.0,1.8,3.6,3.6,2.0],"Glow_QTop":[0.0,0.0,3.5,1.2,2.0,0.2],"Glow_Seam":[0.0,0.0,2.9,3.2,3.2,0.2],"Halo":[0.0,0.0,5.4,4.0,4.0,0.4],"Lid":[0.0,0.0,3.5,4.0,4.0,2.2]},"neon":{"Float_1":"#FF4FD8","Float_2":"#FF4FD8","Float_3":"#FF4FD8","Float_4":"#FF4FD8","Glow_Edge":"#FF4FD8","Glow_Q":"#FF7AE6","Glow_QTop":"#FF7AE6","Glow_Seam":"#FF4FD8","Halo":"#FF4FD8"},"bbox":[-2.4,2.6,-2.4,2.6,0.0,5.6],"pts":{"LidHinge":[0,-1.8,3.0],"Top":[0,0,3.6],"Center":[0,0,1.8]}}}}]==])
local BELT_DECAL = 101175267483271 -- set below (decal asset id of the belt chevron), image id resolved via LoadAsset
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
	a.WorldCFrame = CFrame.new(M(blenderPt))
	a.Parent = part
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
	model:SetAttribute("World", "Ice")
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
	model:SetAttribute("World", "Ice")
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

-- ---------------------------------------------------------------- treadmill
local function buildTreadmill(mid, info, beltImage)
	local parts = loadParts(mid, info)
	local model = Instance.new("Model")
	model.Name = "Treadmill"
	for n, p in parts do
		p.Anchored = true
		local neon = info.neon[n] ~= nil
		p.CanCollide = not neon; p.CanTouch = not neon
		p.Parent = model
	end
	local belt = parts.Belt
	model.PrimaryPart = parts.Frame
	belt:SetAttribute("TreadmillBelt", true) -- tag "Treadmill" is added on placement (not on the Assets template)
	if beltImage and beltImage ~= "" then
		local t = Instance.new("Texture")
		t.Name = "BeltLines"; t.Face = Enum.NormalId.Top; t.Texture = beltImage
		t.StudsPerTileU = 6; t.StudsPerTileV = 2.5; t.Transparency = 0.2
		t.Parent = belt
	end
	local scr = Instance.new("Part")
	scr.Name = "Screen"
	scr.Size = Vector3.new(5, 1.5, 0.1)
	scr.CFrame = CFrame.new(M(info.pts.ScreenCenter)) * CFrame.Angles(0, math.pi, 0) -- Front face looks at the runner (+Z)
	scr.Anchored = true; scr.CanCollide = false; scr.CanTouch = false
	scr.Material = Enum.Material.SmoothPlastic; scr.Color = Color3.fromHex("#0C111C"); scr.CastShadow = false
	scr.Parent = model
	att(belt, "BeltTop", info.pts.BeltTop)
	att(parts.Frame, "TopPoint", info.pts.Top)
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
	retire(dest:FindFirstChild(name), "3dice")
	model.Name = name
	model.Parent = dest
	table.insert(report, dest.Name .. "." .. name)
	task.wait()
end
-- lootboxes
local variants = folder(folder(assets, "LootboxVariants"), "Ice")
for _, rarity in { "Common", "Rare", "Epic", "Legendary", "Mythic" } do
	local mid = "Lootbox_Ice_" .. rarity
	if not want(mid) then continue end
	local m = buildLootbox(mid, DATA.props[mid], rarity)
	retire(variants:FindFirstChild(rarity), "3dice")
	m.Parent = variants
	if rarity == "Common" then
		local lbs = folder(assets, "Lootboxes")
		retire(lbs:FindFirstChild("Ice"), "3dice")
		local c = m:Clone(); c.Name = "Ice"; c.Parent = lbs
	end
	table.insert(report, "LootboxVariants.Ice." .. rarity)
	task.wait()
end
-- pedestal into ServerStorage.Worlds.Ice (replaces the Part stub, keeps its bottom-centre + rotation)
if want("Pedestal_Ice") then
	local m = buildPedestal("Pedestal_Ice", DATA.props.Pedestal_Ice)
	local world = SS:FindFirstChild("Worlds") and SS.Worlds:FindFirstChild("Ice")
	local old = world and world:FindFirstChild("Pedestal", true)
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
		retire(old, "3dice_stub")
		m.Parent = parent
		table.insert(report, "Pedestal -> " .. parent:GetFullName() .. " top Y=" .. string.format("%.2f", m.PrimaryPart.Position.Y + m.PrimaryPart.Size.Y / 2))
	else
		m.Parent = folder(assets, "Pedestals")
		m.Name = "Ice"
		table.insert(report, "Pedestal: no Worlds.Ice stub -> Assets.Pedestals.Ice")
	end
end
-- treadmill
if want("Treadmill") then
	local img = ""
	if BELT_DECAL ~= 0 then
		local ok, o = pcall(function() return InsertService:LoadAsset(BELT_DECAL) end)
		if ok then
			local d = o:FindFirstChildWhichIsA("Decal", true)
			img = d and d.Texture or ""
			o:Destroy()
		end
	end
	local m = buildTreadmill("Treadmill", DATA.props.Treadmill, img)
	retire(assets:FindFirstChild("Treadmill"), "3dice")
	m.Parent = assets
	table.insert(report, "Assets.Treadmill belt image=" .. img)
end
return table.concat(report, "\n")
