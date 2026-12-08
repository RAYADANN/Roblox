-- 3d-tex-fix2 (12.11): Edit-only. Swaps the client-broken board meshes (GetAssetFetchStatus = Failure on the client)
-- for re-uploaded copies (same geometry, vertex 0 nudged +0.0001 so Roblox does not dedupe to the old Mesh asset).
-- Every MeshPart in Workspace / ReplicatedStorage / ServerStorage whose MeshId is an old id gets :ApplyMesh(new),
-- Size / CFrame / TextureID / Material / Color / Transparency are restored afterwards. Returns a report string.
local IS = game:GetService("InsertService")
local NEW_MODELS = { -- Model asset ids (assets/models/fix2/<Id>.fbx)
	Cloud = 139387086605563, Shark = 83314530665758, IceBlade = 72711483690403,
	Crystal = 95478981305764, GalaxyWhale = 118015165894830, WeeklyTiger = 136866882296587,
}
local OLD = { -- part name -> old (broken) mesh id
	Cloud_Board = "72173283059669", Shark_Board = "127428046549266",
	IceBlade_Board = "122980274066078", IceBlade_Neon = "119762902261404",
	Crystal_Board = "108423673065440", Crystal_Neon = "74428832280082",
	GalaxyWhale_Board = "126573965138739", GalaxyWhale_Neon = "83499048154797", GalaxyWhale_Neon2 = "116132457341965",
	WeeklyTiger_Board = "121268785510096", WeeklyTiger_Neon = "126892605186942", WeeklyTiger_Neon2 = "74319395473494",
}
local src = {} -- old id -> new MeshPart
local log = {}
for board, id in NEW_MODELS do
	local ok, m
	for _ = 1, 4 do
		ok, m = pcall(IS.LoadAsset, IS, id)
		if ok then break end
		task.wait(1)
	end
	assert(ok, board .. " LoadAsset: " .. tostring(m))
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") and OLD[d.Name] then
			src[OLD[d.Name]] = d
			table.insert(log, d.Name .. " " .. OLD[d.Name] .. " -> " .. d.MeshId:match("%d+"))
		end
	end
end
local n, where = 0, {}
for _, root in { workspace, game:GetService("ReplicatedStorage"), game:GetService("ServerStorage") } do
	for _, p in root:GetDescendants() do
		if p:IsA("MeshPart") then
			local new = src[p.MeshId:match("%d+") or ""]
			if new then
				local size, cf, tex, mat, col, tr = p.Size, p.CFrame, p.TextureID, p.Material, p.Color, p.Transparency
				p:ApplyMesh(new)
				p.Size, p.CFrame, p.TextureID, p.Material, p.Color, p.Transparency = size, cf, tex, mat, col, tr
				n += 1
				local top = p:GetFullName():match("^[^%.]+%.[^%.]+") or "?"
				where[top] = (where[top] or 0) + 1
			end
		end
	end
	task.wait()
end
local w = {}
for k, v in where do table.insert(w, k .. " x" .. v) end
return ("replaced %d MeshParts (%s)\n%s"):format(n, table.concat(w, ", "), table.concat(log, "\n"))
