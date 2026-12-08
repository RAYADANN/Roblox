--!strict
-- Скользкий тоннель (contracts §12, ядро 2а; 2в — трение растёт по зонам): пол и борта тоннеля
-- получают трение при старте сервера; зона — атрибут ZoneIndex модели Zone_N (новые зоны подхватываются сами). Числа — Balance.Slide. Детали ищем по именам строителя в Map.Tunnel.*.Geometry:
-- Floor_N (пол), WallL_N / WallR_N / FunnelWall* (борта), *Fillet* (скосы пол–борт: SandFillet зоны 1,
-- MossFillet / RubbleFillet / Fillet зон 2–8 — раньше были простым Plastic 0.3 и тело «сидело» на них у борта).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local TunnelPhysics = {}

local PREFIXES = { "Floor_", "WallL_", "WallR_", "FunnelWall" }
-- скосы строитель называет с приставкой стиля зоны (SandFillet, MossFillet, RubbleFillet, Fillet) — ищем подстроку
local CONTAINS = { "Fillet" }

function TunnelPhysics.isSurface(name: string): boolean
    for _, prefix in PREFIXES do
        if string.sub(name, 1, #prefix) == prefix then
            return true
        end
    end
    for _, part in CONTAINS do
        if string.find(name, part, 1, true) then
            return true
        end
    end
    return false
end

-- Номер зоны детали: ближайший предок с атрибутом ZoneIndex (Zone_N строителя), иначе nil.
local function zoneOf(part: Instance, tunnel: Instance): number?
    local inst = part.Parent
    while inst and inst ~= tunnel do
        local z = inst:GetAttribute("ZoneIndex")
        if typeof(z) == "number" then
            return z
        end
        inst = inst.Parent
    end
    return nil
end

function TunnelPhysics.frictionFor(zoneIndex: number?): number
    local S = Balance.Slide
    local list = S.ZoneFriction
    if not zoneIndex or #list == 0 then
        return S.TunnelFriction
    end
    return list[math.clamp(math.floor(zoneIndex), 1, #list)]
end

-- Пол — трение зоны; борта и скосы — не выше Slide.WallFrictionMax (speed bands 02.11): тело, ползущее вдоль
-- борта, не «прилипает» к нему в зонах с высоким трением пола (4, 5, 7, 8), а сползает на пол.
function TunnelPhysics.surfaceFriction(name: string, zoneIndex: number?): number
    local f = TunnelPhysics.frictionFor(zoneIndex)
    if string.sub(name, 1, 6) == "Floor_" then
        return f
    end
    return math.min(f, Balance.Slide.WallFrictionMax)
end

function TunnelPhysics.apply(): number
    local map = workspace:FindFirstChild("Map")
    local tunnel = map and map:FindFirstChild("Tunnel")
    if not tunnel then
        Logger.warn("Tunnel", "нет Workspace.Map.Tunnel — трение не задано")
        return 0
    end
    local S = Balance.Slide
    local count = 0
    local perZone: { [string]: number } = {}
    for _, d in tunnel:GetDescendants() do
        if d:IsA("BasePart") and TunnelPhysics.isSurface(d.Name) then
            local zone = zoneOf(d, tunnel)
            local current = d.CurrentPhysicalProperties
            d.CustomPhysicalProperties = PhysicalProperties.new(
                current.Density,
                TunnelPhysics.surfaceFriction(d.Name, zone),
                S.TunnelElasticity,
                S.TunnelFrictionWeight,
                1
            )
            local key = tostring(zone or "-")
            perZone[key] = (perZone[key] or 0) + 1
            count += 1
        end
    end
    local parts = {}
    for k, n in perZone do
        table.insert(
            parts,
            `зона {k}: {n} (трение {TunnelPhysics.frictionFor(tonumber(k))})`
        )
    end
    table.sort(parts)
    Logger.info(
        "Tunnel",
        `скользких поверхностей: {count}; {table.concat(parts, ", ")}`
    )
    return count
end

return TunnelPhysics
