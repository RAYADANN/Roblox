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
	fuseMachine = {
		{ "socle", false, { 0.0000, 6.0000, -0.3050 }, { 18.1200, 12.0000, 14.7900 }, nil },
		{ "socle_Neon", true, { -1.7812, 4.6000, -0.1750 }, { 13.6625, 7.3000, 13.6100 }, "#3BE8FF" },
		{ "ventiloG", false, { -3.0000, 4.5000, -4.7500 }, { 4.3000, 4.2132, 0.4600 }, nil },
		{ "ventiloG_Neon", true, { -3.0000, 4.4255, -4.5425 }, { 1.4836, 1.4110, 0.0850 }, "#3BE8FF" },
		{ "ventiloD", false, { 3.0000, 4.5000, -4.7500 }, { 4.3000, 4.2132, 0.4600 }, nil },
		{ "ventiloD_Neon", true, { 3.0000, 4.4255, -4.5425 }, { 1.4836, 1.4110, 0.0850 }, "#3BE8FF" },
		{ "dock1", false, { -5.7500, 1.9250, 3.0000 }, { 4.0000, 1.9500, 3.0000 }, nil },
		{ "dock1_Neon", true, { -3.7900, 1.6650, 3.0000 }, { 0.1600, 0.2300, 1.6000 }, "#3BE8FF" },
		{ "dock2", false, { 0.0000, 1.9250, -2.7500 }, { 3.0000, 1.9500, 4.0000 }, nil },
		{ "dock2_Neon", true, { 0.0000, 1.6650, -0.7900 }, { 1.6000, 0.2300, 0.1600 }, "#3BE8FF" },
		{ "dock3", false, { 5.7500, 1.9250, 3.0000 }, { 4.0000, 1.9500, 3.0000 }, nil },
		{ "dock3_Neon", true, { 3.7900, 1.6650, 3.0000 }, { 0.1600, 0.2300, 1.6000 }, "#3BE8FF" },
		{ "pince1", false, { -4.2500, 2.8850, 3.0000 }, { 0.4000, 2.3300, 2.5000 }, nil },
		{ "pince3", false, { 4.2500, 2.8850, 3.0000 }, { 0.4000, 2.3300, 2.5000 }, nil },
		{ "pince2", false, { 0.0000, 2.8850, -1.2500 }, { 2.5000, 2.3300, 0.4000 }, nil },
		{ "plateforme", false, { 0.0000, 1.2750, 3.0000 }, { 3.8993, 1.9500, 4.1000 }, nil },
		{ "plateforme_Neon", true, { 0.0000, 1.8150, 3.0000 }, { 3.5379, 0.7300, 3.7200 }, "#3BE8FF" },
		{ "plaque", false, { 0.0000, 2.7100, 3.0700 }, { 4.0325, 0.9800, 4.3000 }, nil },
		{ "ram1", false, { -3.2500, 1.4650, 6.4250 }, { 2.6000, 1.0300, 0.9500 }, nil },
		{ "ram1_Neon", true, { -3.2500, 2.0787, 6.4400 }, { 2.3467, 0.2825, 0.0600 }, "#3BE8FF" },
		{ "ram2", false, { 0.0000, 1.4650, 6.4250 }, { 2.6000, 1.0300, 0.9500 }, nil },
		{ "ram2_Neon", true, { 0.0000, 2.0787, 6.4400 }, { 2.3467, 0.2825, 0.0600 }, "#3BE8FF" },
		{ "ram3", false, { 3.2500, 1.4650, 6.4250 }, { 2.6000, 1.0300, 0.9500 }, nil },
		{ "ram3_Neon", true, { 3.2500, 2.0787, 6.4400 }, { 2.3467, 0.2825, 0.0600 }, "#3BE8FF" },
		{ "levier", false, { 3.1386, 4.6602, 5.6163 }, { 0.6473, 5.6204, 1.3826 }, nil },
		{ "levier_Neon", true, { 3.1250, 6.8600, 6.1250 }, { 0.7391, 0.7200, 0.7391 }, "#3BE8FF" },
		{ "ecran", false, { 0.0000, 10.3783, -4.3900 }, { 9.7493, 7.1433, 1.2200 }, nil },
		{ "visage_neutre", true, { 0.0000, 10.2500, -4.0300 }, { 4.0000, 2.0000, 0.1800 }, "#3BE8FF" },
		{ "visage_cligne", true, { 0.0000, 10.1250, -4.0300 }, { 3.5000, 1.7500, 0.1800 }, "#3BE8FF" },
		{ "visage_miam", true, { 0.0000, 10.5000, -4.0300 }, { 4.0000, 2.0000, 0.1800 }, "#3BE8FF" },
		{ "visage_regard", true, { 0.1250, 10.3750, -4.0300 }, { 3.7500, 1.7500, 0.1800 }, "#3BE8FF" },
		{ "visage_effort", true, { 0.0000, 10.3750, -4.0300 }, { 3.5000, 2.2500, 0.1800 }, "#3BE8FF" },
		{ "visage_ravi", true, { 0.0000, 10.3750, -4.0300 }, { 5.0000, 2.2500, 0.1800 }, "#3BE8FF" },
		{ "visage_fache", true, { 0.0000, 10.6250, -4.0300 }, { 4.0000, 2.2500, 0.1800 }, "#3BE8FF" },
		{ "visage_sablier", true, { 0.0000, 10.5000, -4.0300 }, { 2.0000, 2.5000, 0.1800 }, "#3BE8FF" },
		{ "anneau", false, { 0.0000, 0.2600, 10.0000 }, { 4.8504, 0.5200, 5.1000 }, nil },
		{ "anneau_Neon", true, { 0.0000, 0.5350, 10.0000 }, { 3.3287, 0.1700, 3.5000 }, "#3BE8FF" },
	},
	firewallVisor = {
		{ "visiere", false, { 0.0000, 5.4377, -0.0000 }, { 2.5500, 1.0154, 2.5500 }, nil },
		{ "visiere_Neon", true, { 0.4200, 5.2400, 0.7750 }, { 0.1621, 0.1872, 0.0900 }, "#FFE56B" },
	},
	dataRunners = {
		{ "piedG", false, { 0.6373, 0.9218, 0.1097 }, { 1.2746, 1.8836, 1.7406 }, nil },
		{ "piedG_Neon", true, { 0.5600, 0.5800, 0.2000 }, { 1.1000, 0.8400, 1.3000 }, "#7FE0FF" },
		{ "piedD", false, { -0.6373, 0.9218, 0.1097 }, { 1.2746, 1.8836, 1.7406 }, nil },
		{ "piedD_Neon", true, { -0.5600, 0.5800, 0.2000 }, { 1.1000, 0.8400, 1.3000 }, "#7FE0FF" },
	},
	rgbWristbands = {
		{ "brasG", false, { 1.6650, 2.5000, 0.0908 }, { 1.4100, 0.6400, 1.5016 }, nil },
		{ "brasG_Neon", true, { 1.7500, 2.5000, 0.4350 }, { 1.3000, 0.0800, 0.5100 }, "#FF5A7A" },
		{ "brasD", false, { -1.6650, 2.5000, 0.0908 }, { 1.4100, 0.6400, 1.5016 }, nil },
		{ "brasD_Neon", true, { -1.7500, 2.5000, 0.4350 }, { 1.3000, 0.0800, 0.5100 }, "#FF5A7A" },
	},
	controllerHolster = {
		{ "ceinture", false, { -0.1050, 1.6500, 0.0900 }, { 2.5300, 1.0200, 1.4600 }, nil },
		{ "ceinture_Neon", true, { 0.0000, 1.8900, 0.8300 }, { 0.1000, 0.1000, 0.0200 }, "#FF4F7A" },
		{ "manette", false, { -1.4000, 1.4106, -0.0000 }, { 0.2000, 1.2288, 0.6314 }, nil },
	},
	hackerHoodie = {
		{ "corps", false, { 0.0000, 2.7400, 0.0400 }, { 2.1600, 2.6400, 1.4000 }, nil },
		{ "corps_Neon", true, { -0.3600, 3.6500, 0.7300 }, { 0.1200, 0.1800, 0.0200 }, "#B6FF5A" },
		{ "capuche", false, { 0.0000, 3.7200, -0.8600 }, { 1.2400, 1.1600, 0.4800 }, nil },
		{ "capuche_Neon", true, { 0.0000, 4.1500, -1.1100 }, { 0.4600, 0.1000, 0.0200 }, "#B6FF5A" },
	},
	katanaExe = {
		{ "fourreau", false, { 0.0000, 3.1800, -0.7541 }, { 1.2565, 1.7600, 1.7482 }, nil },
		{ "lame", false, { -0.7964, 3.5153, -1.0000 }, { 0.9737, 2.1359, 0.3000 }, nil },
		{ "lame_Neon", true, { -0.9482, 3.7858, -0.9500 }, { 0.9436, 2.0884, 0.1800 }, "#5FE6FF" },
	},
	minersHelmet = {
		{ "casque", false, { 0.0000, 5.2800, 0.0500 }, { 2.0091, 0.9600, 2.0091 }, nil },
		{ "casque_Neon", true, { 0.8000, 5.3900, 0.4300 }, { 0.3464, 0.1800, 0.4000 }, "#FFE37A" },
		{ "piece", false, { 0.0625, 5.4375, 0.8750 }, { 0.6000, 0.5796, 0.1400 }, nil },
	},
	coldWalletBelt = {
		{ "ceinture", false, { 0.0000, 1.6750, 0.0650 }, { 2.6400, 0.7500, 1.4700 }, nil },
		{ "pieces", false, { 0.0000, 1.2183, 0.7100 }, { 1.8833, 0.6767, 0.2200 }, nil },
		{ "wallet", false, { 0.0600, 1.6200, 0.7700 }, { 0.3600, 0.8000, 0.2600 }, nil },
		{ "wallet_Neon", true, { 0.0600, 1.4400, 0.8750 }, { 0.2400, 0.3600, 0.0300 }, "#FFB347" },
	},
	heatsinkGauntlets = {
		{ "gantG", false, { 1.5800, 2.5343, 0.0267 }, { 1.3200, 1.3885, 1.3935 }, nil },
		{ "gantG_Neon", true, { 1.8350, 2.4884, 0.2734 }, { 0.8700, 0.3831, 0.7131 }, "#FFD23F" },
		{ "gantD", false, { -1.5800, 2.5343, 0.0267 }, { 1.3200, 1.3885, 1.3935 }, nil },
		{ "gantD_Neon", true, { -1.8350, 2.4884, 0.2734 }, { 0.8700, 0.3831, 0.7131 }, "#FFD23F" },
	},
	liquidCooledBoots = {
		{ "botteG", false, { 0.5600, 0.7400, 0.1150 }, { 1.4400, 1.4800, 1.7900 }, nil },
		{ "vapeurG", true, { 0.5625, -0.1250, 0.0625 }, { 0.7200, 0.2200, 0.6396 }, "#7FE8FF" },
		{ "botteD", false, { -0.5600, 0.7400, 0.1150 }, { 1.4400, 1.4800, 1.7900 }, nil },
		{ "vapeurD", true, { -0.5625, -0.1250, 0.0625 }, { 0.7200, 0.2200, 0.6396 }, "#7FE8FF" },
	},
	neckHeadset = {
		{ "casque", false, { 0.0297, 3.5772, -0.0181 }, { 1.7486, 1.6345, 1.8361 }, nil },
		{ "casque_Neon", true, { 0.0700, 3.7700, 0.6850 }, { 1.2000, 1.0400, 0.1100 }, "#C6FF6A" },
		{ "micro", false, { 0.8750, 4.2725, 0.6900 }, { 0.3500, 0.2550, 0.4200 }, nil },
		{ "micro_Neon", true, { 0.8750, 4.2750, 0.9100 }, { 0.1300, 0.0500, 0.0200 }, "#C6FF6A" },
	},
	controllerChain = {
		{ "chaine", false, { 0.0000, 3.7687, -0.0113 }, { 1.7576, 0.7775, 1.3825 }, nil },
		{ "manette", false, { 0.0000, 2.9800, 0.6600 }, { 0.6159, 0.9200, 0.6159 }, nil },
		{ "manette_Neon", true, { 0.0000, 2.7900, 0.9100 }, { 0.2000, 0.3400, 0.0400 }, "#FFC94A" },
	},
	endlessCoat = {
		{ "corps", false, { 0.0000, 3.0400, 0.0400 }, { 2.1600, 2.1600, 1.4800 }, nil },
		{ "col", false, { 0.0000, 4.2700, -0.1800 }, { 1.5200, 0.4200, 1.1600 }, nil },
		{ "panG", false, { 0.5750, 1.3300, -0.0700 }, { 1.1500, 1.3400, 1.2600 }, nil },
		{ "panD", false, { -0.5750, 1.3300, -0.0700 }, { 1.1500, 1.3400, 1.2600 }, nil },
	},
	singularityWings = {
		{ "aileG", false, { 1.9050, 3.9000, -0.8600 }, { 3.2900, 3.8000, 0.4800 }, nil },
		{ "trouNoir", false, { 0.0625, 3.4375, -0.7600 }, { 0.8855, 0.7935, 0.3200 }, nil },
		{ "trouNoir_Neon", true, { 0.0625, 3.4375, -0.9300 }, { 0.2402, 0.2402, 0.0600 }, "#FF7AE6" },
		{ "aileD", false, { -1.9050, 3.9000, -0.8600 }, { 3.2900, 3.8000, 0.4800 }, nil },
	},
	weldGloves = {
		{ "gantG", false, { 1.6100, 2.5000, -0.0000 }, { 1.4200, 1.2800, 1.4000 }, nil },
		{ "gantG_Neon", true, { 2.2450, 2.4400, 0.1100 }, { 0.1900, 0.6400, 0.4600 }, "#B5FF3A" },
		{ "gantD", false, { -1.6100, 2.5000, -0.0000 }, { 1.4200, 1.2800, 1.4000 }, nil },
		{ "gantD_Neon", true, { -2.2450, 2.4400, 0.1100 }, { 0.1900, 0.6400, 0.4600 }, "#B5FF3A" },
	},
	magnetBoots = {
		{ "botteG", false, { 0.6750, 0.5800, 0.1850 }, { 1.3100, 1.1600, 1.6100 }, nil },
		{ "botteG_Neon", true, { 0.6800, 0.5050, 0.2250 }, { 1.3400, 0.7700, 1.4500 }, "#C0FF3A" },
		{ "botteD", false, { -0.6750, 0.5800, 0.1850 }, { 1.3100, 1.1600, 1.6100 }, nil },
		{ "botteD_Neon", true, { -0.6800, 0.5050, 0.2250 }, { 1.3400, 0.7700, 1.4500 }, "#C0FF3A" },
	},
	platedVest = {
		{ "corps", false, { 0.0000, 3.0200, 0.0750 }, { 2.2000, 2.0400, 1.5500 }, nil },
		{ "corps_Neon", true, { 0.0000, 3.1400, 0.6900 }, { 1.8800, 1.6800, 0.1800 }, "#A6FF3A" },
		{ "col", false, { 0.0000, 4.2014, 0.0320 }, { 1.3200, 0.4428, 1.4239 }, nil },
	},
	scannerVisor = {
		{ "visiere", false, { 0.0606, 5.2000, 0.0058 }, { 1.9852, 0.6229, 2.0224 }, nil },
		{ "visiere_Neon", true, { 0.0000, 5.2300, 0.0484 }, { 1.6508, 0.1400, 1.6433 }, "#E07BFF" },
	},
	cableCape = {
		{ "epaules", false, { 0.0000, 3.8547, -0.2525 }, { 2.0980, 0.5893, 1.1049 }, nil },
		{ "cape", false, { 0.0000, 2.4142, -0.7425 }, { 2.0547, 2.3316, 0.2850 }, nil },
		{ "cape_Neon", true, { 0.0000, 2.0600, -0.8200 }, { 1.7180, 1.5800, 0.1600 }, "#9DFF4A" },
	},
}
M.GEAR_LABELS = {
	firewallVisor = { "Straw Sun Hat", "Yard", "common" },
	dataRunners = { "Frog Rain Boots", "Yard", "legendary" },
	rgbWristbands = { "Rose Bracers", "Thorn", "uncommon" },
	controllerHolster = { "Pruning Shears Belt", "Thorn", "mythic" },
	hackerHoodie = { "Frog Gardener Apron", "Swamp", "rare" },
	katanaExe = { "Watering Can Pack", "Swamp", "mythic" },
	minersHelmet = { "Mushroom Lamp Helmet", "Mines", "uncommon" },
	coldWalletBelt = { "Seed Pouch Belt", "Mines", "epic" },
	heatsinkGauntlets = { "Sunflower Gloves", "Meadow", "rare" },
	liquidCooledBoots = { "Dewdrop Boots", "Meadow", "legendary" },
	neckHeadset = { "Ivy Scarf & Bumblebee", "Grove", "epic" },
	controllerChain = { "Glowing Acorn Amulet", "Grove", "mythic" },
	endlessCoat = { "Topiary Hedge Coat", "Maze", "epic" },
	singularityWings = { "Butterfly Wings", "Maze", "secret" },
	weldGloves = { "Plant Doctor Gloves", "Blight", "rare" },
	magnetBoots = { "Toadstool Boots", "Blight", "epic" },
	platedVest = { "Bark Armor Vest", "Blight", "legendary" },
	scannerVisor = { "Nightbloom Flower Crown", "Blight", "mythic" },
	cableCape = { "Thornvine Leaf Cape", "Blight", "secret" }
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
