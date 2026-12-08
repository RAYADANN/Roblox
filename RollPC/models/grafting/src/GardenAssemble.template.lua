-- GardenAssemble (Roll A Plant!, 2026-12-01): Grafting Station + 19 gardener gear wearables, built in Blender
-- (RollPC/models/grafting/src, RollPC/models/gardengear/src; FBX in ../out). ONE CALL after a manual FBX import:
--   require(game.ServerStorage.RobotWave1Tools.GardenAssemble).Assemble(workspace.grafting_v1, workspace.gardengear_v1, "v1")
-- (either import may be nil). It builds finished templates in ReplicatedStorage.BYPC_VoxelGabarits, exactly like the robot
-- gear: `VoxelGabarits.Charger` skips an objet that is already there, so FuseService / EquipementPorte use them unchanged.
--   fuseMachine : 37 pieces, same names as Data.FuseMachineMaillages (rig pivots / FuseMachineAnims unchanged), root socle
--   19 gear ids : same meshes per objet as the robot templates (Data.EquipementPieces / EquipementMaillages unchanged)
-- Each MeshPart: vertex colours (Color white) + StudSA overlay, neon parts Neon. Pivot at the foot (VoxelGabarits.Pivoter).
-- The robot templates move to ServerStorage.BYPC_RobotPilotBackup.VoxelGabarits_RobotVersion (old gear versions are
-- replaced in that backup only if no robot copy is there yet).
-- Import transform is solved from two reference pieces per FBX (scale + yaw), like PestAssemble.
-- .Preview(origin) -> Workspace._GardenPreview (Edit-mode lineup), .Clear() removes it.
local M = {}
-- objet -> { { nom, neon, centre (gabarit studs, +Z front), taille, glow hex }, ... }
M.DATA = {
--@@DATA@@
}
M.GEAR_LABELS = {
--@@LABELS@@
}
M.REFS = { graft = { "fuseMachine", "anneau", "dock2" }, gear = { "singularityWings", "aileG", "aileD" } }

local function index(IMPORT)
	local src = {}
	if not IMPORT then return src end
	for _, d in IMPORT:GetDescendants() do
		if d:IsA("MeshPart") then
			local ob, nom = string.match(d.Name, "^(.-)__(.+)$")
			if ob then src[ob .. "__" .. nom] = d end
		end
	end
	return src
end

local function centreOf(ob, nom)
	for _, r in M.DATA[ob] do if r[1] == nom then return Vector3.new(r[3][1], r[3][2], r[3][3]) end end
end

local function solve(src, ref)
	local ob, a, b = ref[1], ref[2], ref[3]
	local pa, pb = src[ob .. "__" .. a], src[ob .. "__" .. b]
	if not (pa and pb) then return nil end
	local ca, cb = centreOf(ob, a), centreOf(ob, b)
	local di, ds = pb.Position - pa.Position, cb - ca
	local sc = di.Magnitude / ds.Magnitude
	local function yaw(v) return math.atan2(v.X, v.Z) end
	local phi = yaw(Vector3.new(di.X, 0, di.Z)) - yaw(Vector3.new(ds.X, 0, ds.Z))
	return sc, CFrame.Angles(0, -phi, 0), phi
end

local function racineDe(ob)
	local RS = game:GetService("ReplicatedStorage")
	local mods = { RS.Shared.Data.FuseMachineMaillages, RS.Shared.Data.EquipementMaillages }
	for _, mod in mods do
		local o = require(mod).OBJETS[ob]
		if o then for _, p in o.pieces do if p.racine then return p.nom end end end
	end
	return nil
end

function M.Assemble(IMPORT_GRAFT: Instance?, IMPORT_GEAR: Instance?, VERSION: string?)
	VERSION = VERSION or "v1"
	local RS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage")
	local VG = require(RS.Shared.Modules.VoxelGabarits)
	local studSA = SS.RobotWave1Tools.StudSA
	local folder = RS:FindFirstChild(VG.DOSSIER)
	if not folder then folder = Instance.new("Folder"); folder.Name = VG.DOSSIER; folder.Parent = RS end
	local bkRoot = SS:FindFirstChild("BYPC_RobotPilotBackup") or SS
	local bk = bkRoot:FindFirstChild("VoxelGabarits_RobotVersion")
	if not bk then bk = Instance.new("Folder"); bk.Name = "VoxelGabarits_RobotVersion"; bk.Parent = bkRoot end
	local report = {}
	for kind, IMPORT in { graft = IMPORT_GRAFT, gear = IMPORT_GEAR } do
		if not IMPORT then continue end
		local src = index(IMPORT)
		local sc, R, phi = solve(src, M.REFS[kind])
		if not sc then table.insert(report, kind .. ": reference meshes missing"); continue end
		table.insert(report, string.format("%s: scale=%.3f yaw=%.1f", kind, sc, math.deg(phi)))
		for ob, recs in M.DATA do
			if (ob == "fuseMachine") ~= (kind == "graft") then continue end
			local old = folder:FindFirstChild(ob)
			local model = Instance.new("Model"); model.Name = ob
			local parts, missing = {}, {}
			for _, r in recs do
				local nom, neon, c, glow = r[1], r[2], r[3], r[5]
				local s = src[ob .. "__" .. nom]
				if not s then table.insert(missing, nom); continue end
				local q = s:Clone()
				for _, ch in q:GetChildren() do ch:Destroy() end
				q.Name = nom
				q.Size = s.Size / sc
				q.CFrame = CFrame.new(c[1], c[2], c[3]) * (R * s.CFrame.Rotation)
				q.Anchored = true; q.CanCollide = false; q.CanTouch = false; q.CanQuery = false
				q.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
				q.Color = if neon then Color3.fromHex(glow or "#3BE8FF"):Lerp(Color3.new(0, 0, 0), 0.2) else Color3.new(1, 1, 1)
				q.CastShadow = (ob == "fuseMachine") and not neon
				pcall(function() q.RenderFidelity = Enum.RenderFidelity.Automatic end)
				pcall(function() q.CollisionFidelity = Enum.CollisionFidelity.Box end)
				local op = old and old:FindFirstChild(nom)
				if op and op:IsA("BasePart") then q.Transparency = op.Transparency end
				if not neon then studSA:Clone().Parent = q end
				q.Parent = model
				parts[nom] = q
			end
			local rac = racineDe(ob)
			model.PrimaryPart = rac and parts[rac] or nil
			VG.Pivoter(model, CFrame.identity)
			model:SetAttribute(VG.ATTRIBUT_OBJET, ob)
			model:SetAttribute("GardenVersion", VERSION)
			if M.GEAR_LABELS[ob] then
				model:SetAttribute("GardenLabel", M.GEAR_LABELS[ob][1]); model:SetAttribute("GardenSet", M.GEAR_LABELS[ob][2])
			end
			local extra = {}
			if old then
				for _, p in old:GetChildren() do
					if p:IsA("BasePart") and not parts[p.Name] then table.insert(extra, p.Name) end
				end
				if old:GetAttribute("GardenVersion") or bk:FindFirstChild(ob) then old:Destroy() else old.Parent = bk end
			end
			model.Parent = folder
			table.insert(report, string.format("%s root=%s parts=%d missing=[%s] notInNew=[%s]", ob, tostring(rac),
				#model:GetChildren(), table.concat(missing, ","), table.concat(extra, ",")))
		end
	end
	game:GetService("ChangeHistoryService"):SetWaypoint("GardenAssemble " .. VERSION)
	return table.concat(report, "\n")
end

function M.Clear()
	local f = workspace:FindFirstChild("_GardenPreview"); if f then f:Destroy() end
end

function M.Preview(origin: Vector3)
	M.Clear()
	local folder = game:GetService("ReplicatedStorage"):FindFirstChild("BYPC_VoxelGabarits")
	local f = Instance.new("Folder"); f.Name = "_GardenPreview"
	local i = 0
	for ob in M.DATA do
		local t = folder and folder:FindFirstChild(ob)
		if not t then continue end
		local c = t:Clone()
		if ob == "fuseMachine" then
			c:PivotTo(CFrame.new(origin) * CFrame.Angles(0, math.pi, 0))
		else
			c:PivotTo(CFrame.new(origin + Vector3.new(-14 + (i % 10) * 3.2, 0, 16 + math.floor(i / 10) * 8)) * CFrame.Angles(0, math.pi, 0))
			i += 1
		end
		c.Parent = f
	end
	f.Parent = workspace
	return f
end

return M
