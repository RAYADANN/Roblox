--!strict
-- Доступ к объектам карты строителя по контракту (contracts 2). Только чтение.
-- Всё может отсутствовать (карта строится параллельно) — функции возвращают nil и пишут предупреждение.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)

export type Lane = {
    index: number,
    model: Model,
    startPad: BasePart,
    vehicleSpawn: BasePart,
    track: BasePart?,
    timingStart: BasePart?,
    barrier: BasePart?, -- ядро 2а: барьеров нет (contracts §12); поле оставлено на переходный период
    launchPoint: BasePart,
}
export type ZoneInfo = {
    index: number,
    name: string,
    nameEn: string,
    top: number,
    bottom: number,
    model: Model,
}

local MapRefs = {}

local warned: { [string]: boolean } = {}
local function warnOnce(key: string, msg: string)
    if not warned[key] then
        warned[key] = true
        Logger.warn("Map", msg)
    end
end

function MapRefs.map(): Instance?
    local m = workspace:FindFirstChild("Map")
    if not m then
        warnOnce(
            "map",
            "Workspace.Map не найден (строитель ещё не закончил?)"
        )
    end
    return m
end

local function part(parent: Instance, name: string): BasePart?
    local p = parent:FindFirstChild(name)
    if p and p:IsA("BasePart") then
        return p
    end
    return nil
end

function MapRefs.lanes(): { Lane }
    local result: { Lane } = {}
    local map = MapRefs.map()
    local folder = map and map:FindFirstChild("LaunchLanes")
    if not folder then
        warnOnce("lanes", "Map.LaunchLanes не найден")
        return result
    end
    for _, m in folder:GetChildren() do
        if m:IsA("Model") then
            local startPad = part(m, "StartPad")
            local spawn = part(m, "VehicleSpawn")
            local barrier = part(m, "Barrier")
            local launch = part(m, "LaunchPoint")
            local index = m:GetAttribute("LaneIndex")
            if startPad and spawn and launch and typeof(index) == "number" then
                table.insert(result, {
                    index = index,
                    model = m,
                    startPad = startPad,
                    vehicleSpawn = spawn,
                    track = part(m, "Track"),
                    timingStart = part(m, "TimingStart"),
                    barrier = barrier,
                    launchPoint = launch,
                })
            else
                warnOnce(
                    "lane" .. m.Name,
                    `{m.Name}: нет StartPad/VehicleSpawn/Barrier/LaunchPoint или LaneIndex`
                )
            end
        end
    end
    table.sort(result, function(a, b)
        return a.index < b.index
    end)
    return result
end

function MapRefs.lane(index: number): Lane?
    for _, l in MapRefs.lanes() do
        if l.index == index then
            return l
        end
    end
    return nil
end

-- Ядро 2а: зона разделения машины и игрока на входе в желоб (Part без коллизии, строитель).
function MapRefs.separationZone(): BasePart?
    local map = MapRefs.map()
    local tunnel = map and map:FindFirstChild("Tunnel")
    return tunnel and part(tunnel, "SeparationZone")
end

function MapRefs.cliffEdge(): BasePart?
    local map = MapRefs.map()
    return map and part(map, "CliffEdge")
end

function MapRefs.cliffY(): number?
    local map = MapRefs.map()
    local edge = map and part(map, "CliffEdge")
    if not edge then
        warnOnce(
            "cliff",
            "Map.CliffEdge не найден — глубина не считается"
        )
        return nil
    end
    return edge.Position.Y
end

function MapRefs.zones(): { ZoneInfo }
    local result: { ZoneInfo } = {}
    local map = MapRefs.map()
    local tunnel = map and map:FindFirstChild("Tunnel")
    if not tunnel then
        return result
    end
    for _, z in tunnel:GetChildren() do
        local idx, top, bottom =
            z:GetAttribute("ZoneIndex"), z:GetAttribute("TopDepth"), z:GetAttribute("BottomDepth")
        if
            z:IsA("Model")
            and typeof(idx) == "number"
            and typeof(top) == "number"
            and typeof(bottom) == "number"
        then
            -- contracts §16: всё на английском — ZoneNameEn (если есть), иначе ZoneName (строитель переводит)
            local name = z:GetAttribute("ZoneName")
            local nameEn = z:GetAttribute("ZoneNameEn")
            local english = if typeof(nameEn) == "string"
                then nameEn
                elseif typeof(name) == "string" then name
                else z.Name
            table.insert(result, {
                index = idx,
                name = english,
                nameEn = english,
                top = top,
                bottom = bottom,
                model = z,
            })
        end
    end
    table.sort(result, function(a, b)
        return a.index < b.index
    end)
    return result
end

-- Глубина дна карты (Tunnel.Bottom), иначе нижняя граница последней зоны.
function MapRefs.maxDepth(): number?
    local cliff = MapRefs.cliffY()
    local map = MapRefs.map()
    local tunnel = map and map:FindFirstChild("Tunnel")
    local bottom = tunnel and part(tunnel, "Bottom")
    if cliff and bottom then
        return cliff - (bottom.Position.Y - bottom.Size.Y / 2)
    end
    local deepest: number? = nil
    for _, z in MapRefs.zones() do
        deepest = math.max(deepest or 0, z.bottom)
    end
    return deepest
end

function MapRefs.garage(garageIndex: number): Model?
    local map = MapRefs.map()
    local garages = map and map:FindFirstChild("Garages")
    if not garages then
        return nil
    end
    for _, g in garages:GetChildren() do
        if g:IsA("Model") and g:GetAttribute("GarageIndex") == garageIndex then
            return g
        end
    end
    return nil
end

-- Деталь места Slot_N гаража (верх = пол места, LookVector = куда смотрит машина).
function MapRefs.garageSlot(garageIndex: number, slotIndex: number): BasePart?
    local g = MapRefs.garage(garageIndex)
    local slots = g and g:FindFirstChild("Slots")
    if not slots then
        return nil
    end
    for _, s in slots:GetChildren() do
        if s:IsA("BasePart") and s:GetAttribute("SlotIndex") == slotIndex then
            return s
        end
    end
    return nil
end

function MapRefs.garagePart(garageIndex: number, name: string): BasePart?
    local g = MapRefs.garage(garageIndex)
    local p = g and g:FindFirstChild(name)
    return if p and p:IsA("BasePart") then p else nil
end

function MapRefs.garageSpawn(garageIndex: number): BasePart?
    local map = MapRefs.map()
    local garages = map and map:FindFirstChild("Garages")
    if not garages then
        return nil
    end
    for _, g in garages:GetChildren() do
        if g:GetAttribute("GarageIndex") == garageIndex then
            return part(g, "Spawn")
        end
    end
    return nil
end

-- Магазины хаба (contracts §13, строитель): Hub.CaseShop.Pedestal_<CaseId> (атрибут CaseId; до v3 — Tier),
-- Hub.WeeklyShop.Pedestal_W1..W3 (атрибут Index). Возвращает подставки по ключу (Tier или номер).
function MapRefs.casePedestals(): { [string]: BasePart }
    local map = MapRefs.map()
    local hub = map and map:FindFirstChild("Hub")
    local shop = hub and hub:FindFirstChild("CaseShop")
    local out: { [string]: BasePart } = {}
    if shop then
        for _, p in shop:GetChildren() do
            -- v3: CaseId (новые подставки) или Tier (старые, до v3)
            local key = p:GetAttribute("CaseId") or p:GetAttribute("Tier")
            if p:IsA("BasePart") and typeof(key) == "string" then
                out[key] = p
            end
        end
    end
    return out
end

function MapRefs.weeklyPedestals(): { [number]: BasePart }
    local map = MapRefs.map()
    local hub = map and map:FindFirstChild("Hub")
    local shop = hub and hub:FindFirstChild("WeeklyShop")
    local out: { [number]: BasePart } = {}
    if shop then
        for _, p in shop:GetChildren() do
            local index = p:GetAttribute("Index")
            if p:IsA("BasePart") and typeof(index) == "number" then
                out[index] = p
            end
        end
    end
    return out
end

function MapRefs.garageCount(): number
    local map = MapRefs.map()
    local garages = map and map:FindFirstChild("Garages")
    return if garages then #garages:GetChildren() else 0
end

return MapRefs
