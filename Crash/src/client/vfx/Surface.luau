--!strict
-- Обо что ударились → тип поверхности для эффекта. Порядок: поле data.material от кодера → имя
-- препятствия/детали → материал детали → зона (пол/стены: Свалка — песок, Лес — листья, Шахта — камень).

local Surface = {}

-- metal | spike | wood | hive | sand | leaf | stone | rubber | cardboard | plastic | glass | water
export type Kind = string

-- Имя детали/препятствия (без _N) → тип. Имена — из карты строителя (builder-zone1..3).
local BY_NAME: { [string]: Kind } = {
    Spike = "spike",
    Rail = "metal",
    Barrel = "metal",
    Dome = "metal",
    ArchSeg = "metal",
    RailKicker = "metal",
    Beam = "wood",
    Tire = "rubber",
    Pad = "rubber",
    Branch = "wood",
    Log = "wood",
    Stump = "wood",
    Stack = "wood",
    Crate = "wood",
    Hive = "hive",
    Bush = "leaf",
    Box = "cardboard",
    Cone = "plastic",
    Lantern = "glass",
    Rock = "stone",
    Water = "water",
    Floor = "sand",
}

local BY_MATERIAL: { [string]: Kind } = {
    Metal = "metal",
    CorrodedMetal = "metal",
    DiamondPlate = "metal",
    Foil = "metal",
    Wood = "wood",
    WoodPlanks = "wood",
    Slate = "stone",
    Rock = "stone",
    Granite = "stone",
    Basalt = "stone",
    Cobblestone = "stone",
    Pebble = "stone",
    Concrete = "stone",
    Sand = "sand",
    Sandstone = "sand",
    Ground = "sand",
    Mud = "sand",
    Grass = "leaf",
    LeafyGrass = "leaf",
    Rubber = "rubber",
    Glass = "glass",
    Neon = "glass",
    Ice = "glass",
    Cardboard = "cardboard",
    Water = "water",
}

-- Поверхность тоннеля (пол/стены/скосы) по зоне.
local BY_ZONE: { [number]: Kind } = { [1] = "sand", [2] = "leaf", [3] = "stone" }

local KINDS: { [string]: boolean } = {
    metal = true,
    spike = true,
    wood = true,
    hive = true,
    sand = true,
    leaf = true,
    stone = true,
    rubber = true,
    cardboard = true,
    plastic = true,
    glass = true,
    water = true,
}

local function baseName(name: string): string
    return (string.gsub(string.gsub(name, "_%d+$", ""), "%d+$", ""))
end

function Surface.zoneOf(inst: Instance?): number?
    local a = inst
    while a and a ~= workspace do
        local z = a:GetAttribute("ZoneIndex")
        if typeof(z) == "number" then
            return z
        end
        a = a.Parent
    end
    return nil
end

local function isGeometry(inst: Instance): boolean
    local a: Instance? = inst.Parent
    while a and a ~= workspace do
        if a.Name == "Geometry" then
            return true
        end
        a = a.Parent
    end
    return false
end

-- part — деталь, обо что удар (луч VFX); obstacle — имя препятствия (data.obstacle) или инстанс;
-- hint — data.material (Enum.Material.Name или атрибут Material препятствия).
function Surface.classify(part: Instance?, obstacle: any, hint: any): Kind
    if typeof(hint) == "string" then
        -- тип поверхности строчными (metal, wood…) — явная подсказка; Enum.Material.Name пишется
        -- с заглавной («Plastic») и сюда не попадает
        if KINDS[hint] then
            return hint
        end
        -- имя материала (напр. «Plastic» у прототипных препятствий) мало говорит — сначала имя детали
    end
    if typeof(obstacle) == "string" then
        local k = BY_NAME[baseName(obstacle)]
        if k and k ~= "sand" then
            return k
        end
    end
    local obstacleInst: Instance? = if typeof(obstacle) == "Instance" then obstacle else nil
    for _, inst in { obstacleInst, part } do
        if inst then
            if inst:GetAttribute("Spiky") == true then
                return "spike"
            end
            local k = BY_NAME[baseName(inst.Name)]
            if k == "sand" and inst:IsA("BasePart") then
                -- пол: по зоне
                k = BY_ZONE[Surface.zoneOf(inst) or 1] or "sand"
            end
            if k then
                return k
            end
        end
    end
    local p = part or obstacleInst
    if p and p:IsA("BasePart") then
        local mat = BY_MATERIAL[p.Material.Name]
        if mat and not isGeometry(p) then
            return mat
        end
        local zone = Surface.zoneOf(p)
        if zone and BY_ZONE[zone] then
            return BY_ZONE[zone]
        end
        if mat then
            return mat
        end
    end
    if typeof(hint) == "string" and BY_MATERIAL[hint] then
        return BY_MATERIAL[hint]
    end
    return "sand"
end

return Surface
