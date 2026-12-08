--!strict
-- Единый маппинг поверхность → бакет втыкания для звука (CombatAudio) и VFX (CombatFx).
-- Порядок: 1) атрибут KnifeStick на детали (или на ближайшем предке-Model/Folder, до 4 уровней),
-- 2) имя материала, пришедшее в Stuck (сервер кладёт туда атрибут или Material.Name),
-- 3) Enum.Material детали. Бакеты: "metal" | "concrete" | "wood" | "ground" | "other".
-- Карты помечены атрибутом KnifeStick = Metal/Concrete/Wood/Plastic; основная масса деталей без атрибута
-- имеет Material SmoothPlastic/Plastic — для арены это стены/полы, считаем бетоном.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SurfaceKind = {}

export type Kind = "metal" | "concrete" | "wood" | "ground" | "other"

local ATTRIBUTE = "KnifeStick"
do
	local ok, cfg = pcall(function()
		return require(ReplicatedStorage.shared.config.CombatConfig) :: any
	end)
	if ok and type(cfg.StickMaterialAttribute) == "string" then
		ATTRIBUTE = cfg.StickMaterialAttribute
	end
end

-- ключи в нижнем регистре
local BY_NAME: { [string]: Kind } = {}
local function add(kind: Kind, names: { string })
	for _, n in names do
		BY_NAME[string.lower(n)] = kind
	end
end
add("metal", { "Metal", "DiamondPlate", "CorrodedMetal", "Foil", "Glass", "Ice", "Neon", "Steel", "Iron" })
add("wood", { "Wood", "WoodPlanks", "Fabric", "Cardboard", "Plywood" })
add("concrete", {
	"Concrete", "Brick", "Rock", "Slate", "Granite", "Cobblestone", "Pavement", "Asphalt", "Marble", "Basalt",
	"Limestone", "Sandstone", "Pebble", "Stone", "Plaster", "CeramicTiles", "ClayRoofTiles", "RoofShingles",
	-- безатрибутные детали карт: строительный пластик = бетонные стены/полы арены
	"Plastic", "SmoothPlastic", "Concrete", "Tile",
})
add("ground", { "Ground", "Grass", "LeafyGrass", "Sand", "Mud", "Snow", "Salt", "Dirt", "Soil" })

function SurfaceKind.fromName(name: string?): Kind?
	if name == nil or name == "" then
		return nil
	end
	return BY_NAME[string.lower(name)]
end

local function attributeOf(part: Instance?): string?
	local node = part
	for _ = 1, 5 do
		if not node or node == workspace then
			return nil
		end
		local v = node:GetAttribute(ATTRIBUTE)
		if typeof(v) == "string" and v ~= "" then
			return v
		end
		node = node.Parent
	end
	return nil
end

-- part — деталь, в которую воткнулся нож (может быть nil), materialName — строка из Stuck (может быть nil).
function SurfaceKind.resolve(part: Instance?, materialName: string?): Kind
	local attr = attributeOf(part)
	local kind = SurfaceKind.fromName(attr)
	if kind then
		return kind
	end
	kind = SurfaceKind.fromName(materialName)
	if kind then
		return kind
	end
	if part and part:IsA("BasePart") then
		kind = SurfaceKind.fromName(part.Material.Name)
		if kind then
			return kind
		end
	end
	return "other"
end

return SurfaceKind
