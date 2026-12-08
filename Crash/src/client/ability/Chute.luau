--!strict
-- Геометрия желоба для способностей: направление «вперёд по желобу» (вниз по склону пола под телом)
-- и ворота зон впереди (чтобы Couch Rocket не пролетал ворота на диване — их встречает тело).

local Chute = {}

local FLOOR_RAY = 40 -- studs вниз от тела
local MIN_SLOPE = 0.05 -- пол почти плоский → берём горизонталь скорости / направление вылета

local function flat(v: Vector3): Vector3?
    local h = Vector3.new(v.X, 0, v.Z)
    return if h.Magnitude > 1e-3 then h.Unit else nil
end

-- Единичный вектор вдоль желоба вниз по склону. velocity и fallback — запасные направления (горизонталь).
function Chute.forward(
    pos: Vector3,
    velocity: Vector3,
    fallback: Vector3,
    params: RaycastParams
): (Vector3, boolean)
    local hit = workspace:Raycast(pos, Vector3.new(0, -FLOOR_RAY, 0), params)
    local horiz = (if velocity.Magnitude > 5 then flat(velocity) else nil)
        or flat(fallback)
        or Vector3.new(0, 0, -1)
    if hit and hit.Normal.Y > 0.3 then
        local n = hit.Normal
        local down = Vector3.new(0, -1, 0)
        local t = down - n * down:Dot(n)
        if t.Magnitude > MIN_SLOPE then
            return t.Unit, true
        end
        -- плоский пол: горизонталь движения, прижатая к плоскости пола
        local along = horiz - n * horiz:Dot(n)
        return if along.Magnitude > 1e-3 then along.Unit else horiz, true
    end
    return horiz, false -- в воздухе
end

export type Gate = { cf: CFrame, half: Vector3, rank: number, inst: Instance, launch: number }

-- Ворота зон на карте (по имени RarityGate или тегу; Model → её габарит).
function Chute.gates(): { Gate }
    local list: { Gate } = {}
    local map = workspace:FindFirstChild("Map")
    local tunnel = map and map:FindFirstChild("Tunnel")
    if not tunnel then
        return list
    end
    for _, d in tunnel:GetDescendants() do
        if d.Name == "RarityGate" or d:HasTag("RarityGate") then
            local rank = d:GetAttribute("GateRank")
            local launch = d:GetAttribute("GateLaunchSpeed")
            local ls = if typeof(launch) == "number" then launch else 0
            if typeof(rank) == "number" then
                if d:IsA("BasePart") then
                    table.insert(
                        list,
                        { cf = d.CFrame, half = d.Size / 2, rank = rank, inst = d, launch = ls }
                    )
                elseif d:IsA("Model") then
                    local cf, size = d:GetBoundingBox()
                    table.insert(
                        list,
                        { cf = cf, half = size / 2, rank = rank, inst = d, launch = ls }
                    )
                end
            end
        end
    end
    return list
end

function Chute.insideGate(g: Gate, pos: Vector3, margin: number): boolean
    local p = g.cf:PointToObjectSpace(pos)
    local h = g.half
    return math.abs(p.X) <= h.X + margin
        and math.abs(p.Y) <= h.Y + margin
        and math.abs(p.Z) <= h.Z + margin
end

-- Ворота на пути pos → pos + velocity × lookahead (проверка в нескольких точках отрезка).
function Chute.gateAhead(gates: { Gate }, pos: Vector3, velocity: Vector3, lookahead: number): Gate?
    local steps = 4
    for i = 0, steps do
        local p = pos + velocity * (lookahead * i / steps)
        for _, g in gates do
            if Chute.insideGate(g, p, 2) then
                return g
            end
        end
    end
    return nil
end

return Chute
