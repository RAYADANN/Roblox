--!strict
-- Probe (sound v2): чем звучать — кость по имени (тяжёлые кости = тяжёлый хруст, без повтора подряд), поверхность удара
-- по лучу (Rail/Box → металл, Wood → дерево, камень/бетон/металл → камень, иначе снег), высота над снегом.
local CollectionService = game:GetService("CollectionService")

local Probe = {}
local rng = Random.new()

local HEAVY = { "Femur", "Pelvis", "Spine", "Skull", "Hip", "Neck" }
local lastBone = 0
function Probe.BoneKey(name: string): string
	for _, h in HEAVY do
		if string.find(name, h) then
			return "Bone3"
		end
	end
	local pick = { 1, 2, 4 }
	local n = pick[rng:NextInteger(1, 3)]
	if n == lastBone then
		n = pick[(table.find(pick, n) :: number) % 3 + 1]
	end
	lastBone = n
	return "Bone" .. n
end

local ROCK = { [Enum.Material.Rock] = true, [Enum.Material.Slate] = true, [Enum.Material.Concrete] = true,
	[Enum.Material.Granite] = true, [Enum.Material.Basalt] = true, [Enum.Material.Cobblestone] = true,
	[Enum.Material.Brick] = true, [Enum.Material.Pavement] = true, [Enum.Material.Metal] = true,
	[Enum.Material.DiamondPlate] = true, [Enum.Material.CorrodedMetal] = true }
local WOOD = { [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true }

function Probe.SurfaceKey(char: Model, at: Vector3): string
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(at + Vector3.new(0, 1, 0), Vector3.new(0, -6, 0), p)
	if not hit then
		return "HitSnow"
	end
	if CollectionService:HasTag(hit.Instance, "Rail") or CollectionService:HasTag(hit.Instance, "Box") then
		return "GrindStart"
	end
	if WOOD[hit.Material] then
		return "HitWood"
	elseif ROCK[hit.Material] then
		return "HitRock"
	end
	return "HitSnow"
end

-- высота над снегом (для свиста и фильтра музыки)
function Probe.HeightOf(char: Model, root: BasePart): number
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -300, 0), p)
	return if hit then root.Position.Y - hit.Position.Y else 300
end

return Probe
