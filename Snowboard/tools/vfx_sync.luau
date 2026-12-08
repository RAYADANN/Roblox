--!nonstrict
-- vfx_sync: workspace.VfxShowcase -> ReplicatedStorage.Assets.Vfx (replaces templates with clones of the showcase units).
-- Run: Command Bar `require(workspace.VfxShowcase.Sync)()`  or paste this whole file into execute_luau.
-- Backup of the whole Assets.Vfx before replacing: ServerStorage._Snapshots/vfx_<UTC time>/Vfx.
-- Units: Model with attrs Template (name), Group (Rider/OneShot/Camera or Cosmetic/<Slot>), Kind (Attachment/Folder/Trail/Part/CosTrail), child "Mount".
local function run()
	local RS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage")
	local root = workspace:FindFirstChild("VfxShowcase")
	local vfx = RS:FindFirstChild("Assets") and RS.Assets:FindFirstChild("Vfx")
	assert(root and vfx, "vfx_sync: no workspace.VfxShowcase or ReplicatedStorage.Assets.Vfx")

	local snaps = SS:FindFirstChild("_Snapshots")
	if not snaps then
		snaps = Instance.new("Folder")
		snaps.Name = "_Snapshots"
		snaps.Parent = SS
	end
	local snap = Instance.new("Folder")
	snap.Name = "vfx_" .. os.date("!%Y%m%d_%H%M%S")
	local bk = vfx:Clone()
	bk.Parent = snap
	snap.Parent = snaps

	-- showcase helpers -> template values (the showcase differs from the template only by these "_" attributes)
	local function restore(i: Instance)
		local a = i:GetAttributes()
		if i:IsA("Attachment") and a._CF then
			i.CFrame = a._CF
		elseif i:IsA("ParticleEmitter") then
			if a.MaxRate ~= nil then
				i:SetAttribute("MaxRate", i.Rate) -- edit Rate in the showcase = edit MaxRate in the template
				if a._Rate ~= nil then
					i.Rate = a._Rate
				end
			end
			if a._Enabled ~= nil then
				i.Enabled = a._Enabled
			end
		elseif i:IsA("Trail") then
			if a._Enabled ~= nil then
				i.Enabled = a._Enabled
			end
			i.Attachment0, i.Attachment1 = nil, nil
		elseif i:IsA("BasePart") then
			if a._Size then
				i.Size = a._Size
			end
			if a._PCF then
				i.CFrame = a._PCF
			end
		end
		for k in a do
			if k:sub(1, 1) == "_" then
				i:SetAttribute(k, nil)
			end
		end
	end
	local function clean(inst: Instance): Instance
		for _, d in inst:GetDescendants() do
			if d:GetAttribute("Helper") then
				d:Destroy()
			end
		end
		restore(inst)
		for _, d in inst:GetDescendants() do
			restore(d)
		end
		return inst
	end

	local done, skipped = {}, {}
	for _, unit in root:GetChildren() do
		local name, group, kind = unit:GetAttribute("Template"), unit:GetAttribute("Group"), unit:GetAttribute("Kind")
		local mount = unit:FindFirstChild("Mount")
		local parent = group and vfx
		for part in string.gmatch(group or "", "[^/]+") do -- "Cosmetic/Trail" = nested (vfx-cosmetics)
			parent = parent and parent:FindFirstChild(part)
		end
		if group == nil then
			parent = nil
		end
		if not (name and parent and mount) then
			if name then
				table.insert(skipped, tostring(name))
			end
			continue
		end
		local ok, new = pcall(function()
			local n
			if kind == "Part" then
				n = mount:Clone()
			elseif kind == "Folder" then
				n = Instance.new("Folder")
				for _, c in mount:GetChildren() do
					if not c:GetAttribute("Helper") then
						c:Clone().Parent = n
					end
				end
			elseif kind == "Trail" then
				n = mount:FindFirstChildWhichIsA("Trail"):Clone()
			elseif kind == "CosTrail" then -- cosmetic trail: Folder { Ribbon (Trail), Emit (Attachment) }, attr Height
				n = Instance.new("Folder")
				local t = mount:FindFirstChildWhichIsA("Trail")
				if t then
					t = t:Clone()
					t.Name = "Ribbon"
					t.Parent = n
				end
				local em = mount:FindFirstChild("Emit")
				if em then
					em:Clone().Parent = n
				end
				n:SetAttribute("Height", mount:GetAttribute("Height"))
			else -- Attachment
				n = mount:FindFirstChild(name):Clone()
			end
			n.Name = name
			if string.sub(group, 1, 9) == "Cosmetic/" then
				n:SetAttribute("Slot", string.sub(group, 10))
			end
			return clean(n)
		end)
		if ok and new then
			local old = parent:FindFirstChild(name)
			new.Parent = parent
			if old then
				old:Destroy()
			end
			table.insert(done, group .. "/" .. name)
		else
			table.insert(skipped, tostring(name) .. " (" .. tostring(new) .. ")")
		end
	end
	local msg = ("vfx_sync: %d templates updated, backup ServerStorage._Snapshots/%s%s"):format(
		#done, snap.Name, #skipped > 0 and ("; skipped: " .. table.concat(skipped, ", ")) or "")
	print(msg)
	return msg
end

if typeof(script) == "Instance" and script:IsA("ModuleScript") then
	return run
end
return run()
