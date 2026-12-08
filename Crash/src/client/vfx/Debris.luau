--!strict
-- Кинематические осколки (щепки, камни, кусочки кости, листья, пчёлы): пул невидимых для физики деталей,
-- движение считаем сами (скорость, гравитация, сопротивление, вращение, один отскок от карты по лучу).
-- Почему не физика: осколки не должны толкать рэгдолл и мешать расчёту ударов кодера.

local RunService = game:GetService("RunService")

local Host = require(script.Parent.Host)
local Quality = require(script.Parent.Quality)

export type Kind = "chunk" | "leaf" | "bee" | "spark"

export type Spec = {
    count: number,
    size: Vector3, -- базовый размер (± разброс 40 %)
    color: Color3,
    color2: Color3?, -- второй цвет вперемешку
    material: Enum.Material?,
    shape: "Block" | "Wedge"?,
    speed: NumberRange, -- начальная скорость
    spread: number?, -- градусы от направления
    life: NumberRange?,
    gravity: number?,
    drag: number?,
    kind: Kind?,
    bounce: number?, -- доля скорости после отскока
    colors: { Color3 }?, -- для искр: цвета остывания (3 шт.)
}

type Piece = {
    part: BasePart,
    vel: Vector3,
    spin: Vector3,
    t: number,
    life: number,
    size: Vector3,
    gravity: number,
    drag: number,
    kind: Kind,
    bounce: number,
    bounced: boolean,
    home: Vector3, -- для пчёл: вокруг чего кружат
    phase: number,
    c1: Color3,
    c2: Color3,
    c3: Color3,
}

local Debris = {}

local free: { [string]: { BasePart } } = { Block = {}, Wedge = {} }
local live: { Piece } = {}
local rng = Random.new()
local conn: RBXScriptConnection? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function mapFilter()
    local map = workspace:FindFirstChild("Map")
    if map then
        rayParams.FilterDescendantsInstances = { map }
    end
end

local function take(shape: string): BasePart
    local list = free[shape]
    local p = table.remove(list)
    if p then
        return p
    end
    local np: BasePart
    if shape == "Wedge" then
        local w = Instance.new("WedgePart")
        np = w
    else
        np = Instance.new("Part")
    end
    np.Name = "VfxDebris"
    np.Anchored = true
    np.CanCollide = false
    np.CanQuery = false
    np.CanTouch = false
    np.CastShadow = false
    np.Locked = true
    np:SetAttribute("Shape", shape)
    return np
end

local function give(p: BasePart)
    p.Parent = nil
    local shape = p:GetAttribute("Shape")
    table.insert(free[if shape == "Wedge" then "Wedge" else "Block"], p)
end

local function randomDir(dir: Vector3, spreadDeg: number): Vector3
    local base = if dir.Magnitude > 1e-4 then dir.Unit else Vector3.yAxis
    local cf = Host.alignY(Vector3.zero, base)
    local a = math.rad(spreadDeg) * math.sqrt(rng:NextNumber())
    local phi = rng:NextNumber(0, math.pi * 2)
    local local_ =
        Vector3.new(math.sin(a) * math.cos(phi), math.cos(a), math.sin(a) * math.sin(phi))
    return cf:VectorToWorldSpace(local_)
end

-- Множитель времени осколков (Studio-проверка: 0 — заморозить кадр для скриншота).
Debris.timeScale = 1

local function step(rawDt: number)
    local dt = rawDt * Debris.timeScale
    local i = 1
    while i <= #live do
        local pc = live[i]
        pc.t += dt
        local p = pc.part
        if pc.t >= pc.life or p.Parent == nil then
            give(p)
            live[i] = live[#live]
            live[#live] = nil
            continue
        end
        local pos = p.Position
        if pc.kind == "bee" then
            -- пчела кружит вокруг улья, рывками, и разлетается
            pc.phase += dt * 9
            local orbit =
                Vector3.new(math.cos(pc.phase), math.sin(pc.phase * 1.7) * 0.5, math.sin(pc.phase))
            pc.home += pc.vel * dt
            pc.vel *= math.exp(-1.5 * dt)
            local target = pc.home + orbit * (2 + pc.t * 2)
            p.CFrame = CFrame.lookAt(target, target + (target - pos))
        else
            pc.vel *= math.exp(-pc.drag * dt)
            pc.vel += Vector3.new(0, -pc.gravity * dt, 0)
            if pc.kind == "leaf" then
                -- лист планирует: качается и почти не падает
                pc.vel = Vector3.new(pc.vel.X, math.max(pc.vel.Y, -9), pc.vel.Z)
                    + Vector3.new(
                        math.sin(pc.t * 7 + pc.phase) * 14 * dt,
                        0,
                        math.cos(pc.t * 5 + pc.phase) * 14 * dt
                    )
            end
            local move = pc.vel * dt
            if not pc.bounced and move.Magnitude > 0.05 then
                local hit = workspace:Raycast(pos, move, rayParams)
                if hit then
                    pc.bounced = true
                    local n = hit.Normal
                    pc.vel = (pc.vel - 2 * pc.vel:Dot(n) * n) * pc.bounce
                    pc.spin *= 0.5
                    move = hit.Position + n * 0.1 - pos
                end
            end
            if pc.kind == "spark" then
                -- искра-черта: смотрит по скорости, длина растёт со скоростью
                local sp = pc.vel.Magnitude
                local len = math.clamp(sp * 0.035, 0.25, 2.2) * (pc.size.Z / 1)
                p.Size = Vector3.new(pc.size.X, pc.size.Y, len)
                local np = pos + move
                if sp > 0.5 then
                    p.CFrame = CFrame.lookAt(np, np + pc.vel)
                else
                    p.CFrame = p.CFrame + move
                end
            else
                local rot = CFrame.Angles(pc.spin.X * dt, pc.spin.Y * dt, pc.spin.Z * dt)
                p.CFrame = (p.CFrame + move) * rot
            end
        end
        -- уменьшение в последние 30 % жизни (не пропадает резко)
        local k = pc.t / pc.life
        if pc.kind == "spark" then
            -- искра остывает: жёлто-белая → оранжевая → красная, тоньше к концу
            p.Color = if k < 0.35 then pc.c1 elseif k < 0.7 then pc.c2 else pc.c3
        elseif k > 0.7 then
            p.Size = pc.size * math.max(0.05, 1 - (k - 0.7) / 0.3)
        end
        i += 1
    end
    if #live == 0 and conn then
        conn:Disconnect()
        conn = nil
    end
end

function Debris.spawn(pos: Vector3, dir: Vector3, spec: Spec): number
    local budget = Quality.budget()
    local room = budget.debrisMax - #live
    local n = math.min(math.floor(spec.count * budget.particleMult + rng:NextNumber()), room)
    if n <= 0 then
        return 0
    end
    if spec.count > 0 and n < 1 then
        n = 1
    end
    mapFilter()
    local folder = Host.folder()
    local kind: Kind = spec.kind or "chunk"
    for _ = 1, n do
        local shape = spec.shape or (if rng:NextNumber() < 0.5 then "Wedge" else "Block")
        local p = take(shape)
        local s = spec.size * rng:NextNumber(0.6, 1.4)
        p.Size = s
        p.Color = if spec.color2 and rng:NextNumber() < 0.4 then spec.color2 else spec.color
        p.Material = spec.material or Enum.Material.SmoothPlastic
        p.Transparency = 0
        p.CFrame = CFrame.new(pos + randomDir(dir, 90) * 0.4)
            * CFrame.Angles(
                rng:NextNumber(0, 6.28),
                rng:NextNumber(0, 6.28),
                rng:NextNumber(0, 6.28)
            )
        p.Parent = folder
        local life = spec.life or NumberRange.new(0.9, 1.6)
        table.insert(live, {
            part = p,
            vel = randomDir(dir, spec.spread or 50)
                * rng:NextNumber(spec.speed.Min, spec.speed.Max),
            spin = Vector3.new(
                rng:NextNumber(-14, 14),
                rng:NextNumber(-14, 14),
                rng:NextNumber(-14, 14)
            ),
            t = 0,
            life = rng:NextNumber(life.Min, life.Max),
            size = s,
            gravity = spec.gravity or 80,
            drag = spec.drag or 1.2,
            kind = kind,
            bounce = spec.bounce or 0.35,
            bounced = false,
            home = pos,
            phase = rng:NextNumber(0, 6.28),
            c1 = if spec.colors then spec.colors[1] else spec.color,
            c2 = if spec.colors then spec.colors[2] else spec.color,
            c3 = if spec.colors then spec.colors[3] else spec.color,
        })
    end
    if not conn then
        conn = RunService.RenderStepped:Connect(step)
    end
    return n
end

function Debris.liveCount(): number
    return #live
end

return Debris
