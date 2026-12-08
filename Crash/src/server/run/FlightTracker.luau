--!strict
-- История позиций тела на сервере во время полёта (каждые 0.1 с, последние 2 с) и максимальная
-- глубина. Нужна, чтобы проверять проход ворот зон и силу ударов костей (клиенту не верим).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local DepthLogic = require(ReplicatedStorage.shared.logic.DepthLogic)
local FlightValidator = require(ReplicatedStorage.shared.logic.FlightValidator)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)

export type Sample = { t: number, pos: Vector3, speed: number }
export type Tracker = {
    samples: { Sample },
    maxDepth: number,
    depth: number,
    -- §34b: наибольшая глубина, набранная внутри тоннеля, и где тело сейчас (по последнему сэмплу)
    maxInsideDepth: number?,
    inside: boolean,
}

local FlightTracker = {}

local KEEP = 2 -- с

function FlightTracker.new(): Tracker
    return { samples = {}, maxDepth = 0, depth = 0, maxInsideDepth = nil, inside = true }
end

-- Внутри тоннеля = под телом (луч вниз) есть коллизия Map.Tunnel. Тоннель открыт сверху, пол есть
-- всегда; тело, вылетевшее за стену или ниже дна, под собой тоннеля не видит.
local rayParams: RaycastParams? = nil
local rayTunnel: Instance? = nil
function FlightTracker.insideTunnel(pos: Vector3): boolean
    local map = MapRefs.map()
    local tunnel = map and map:FindFirstChild("Tunnel")
    if not tunnel then
        return true -- карты нет — не наказываем
    end
    if rayTunnel ~= tunnel or not rayParams then
        local p = RaycastParams.new()
        p.FilterType = Enum.RaycastFilterType.Include
        p.FilterDescendantsInstances = { tunnel }
        p.RespectCanCollide = true
        rayParams = p
        rayTunnel = tunnel
    end
    local down = Vector3.new(0, -Balance.Validation.TunnelRayDown, 0)
    return workspace:Raycast(pos, down, rayParams) ~= nil
end

local function torsoOf(player: Player): BasePart?
    local c = player.Character
    local p = c and (c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso"))
    return if p and p:IsA("BasePart") then p else nil
end

-- Возвращает текущую глубину (studs) или nil, если тела нет.
function FlightTracker.sample(tr: Tracker, player: Player, cliffY: number?): number?
    local torso = torsoOf(player)
    if not torso then
        return nil
    end
    local now = os.clock()
    table.insert(
        tr.samples,
        { t = now, pos = torso.Position, speed = torso.AssemblyLinearVelocity.Magnitude }
    )
    while #tr.samples > 0 and now - tr.samples[1].t > KEEP do
        table.remove(tr.samples, 1)
    end
    if not cliffY then
        return nil
    end
    local d = DepthLogic.depth(cliffY, torso.Position.Y)
    tr.depth = d
    tr.maxDepth = math.max(tr.maxDepth, d)
    tr.inside = FlightTracker.insideTunnel(torso.Position)
    tr.maxInsideDepth = FlightValidator.trackMaxInside(tr.maxInsideDepth, d, tr.inside)
    return d
end

-- Наибольшая скорость тела за последние `window` секунд (для проверки силы удара кости).
function FlightTracker.maxSpeed(tr: Tracker, player: Player, window: number): number
    local best = 0
    local now = os.clock()
    for _, s in tr.samples do
        if now - s.t <= window then
            best = math.max(best, s.speed)
        end
    end
    local torso = torsoOf(player)
    if torso then
        best = math.max(best, torso.AssemblyLinearVelocity.Magnitude)
    end
    return best
end

-- Ближайшее расстояние тела до точки за последние `window` секунд (по сэмплам и текущей позиции).
function FlightTracker.minDistance(
    tr: Tracker,
    player: Player,
    point: Vector3,
    window: number
): number
    local best = math.huge
    local now = os.clock()
    for _, s in tr.samples do
        if now - s.t <= window then
            best = math.min(best, (s.pos - point).Magnitude)
        end
    end
    local torso = torsoOf(player)
    if torso then
        best = math.min(best, (torso.Position - point).Magnitude)
    end
    return best
end

return FlightTracker
