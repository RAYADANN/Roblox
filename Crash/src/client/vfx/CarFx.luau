--!strict
-- Машина: разделение, отрыв деталей (искры, куски, дым, огненный/дымный след у детали), дым и огонь из
-- моторного отсека у сильно разбитой машины до конца захода. Сила — по редкости (Config.Rarity).

local Players = game:GetService("Players")

local Config = require(script.Parent.Config)
local Debris = require(script.Parent.Debris)
local Emitters = require(script.Parent.Emitters)
local Follow = require(script.Parent.Follow)
local Host = require(script.Parent.Host)
local Impacts = require(script.Parent.Impacts)
local Lights = require(script.Parent.Lights)
local Quality = require(script.Parent.Quality)

local C = Config.Color
local cseq = Emitters.cseq

local CarFx = {}

type State = {
    model: Model?,
    seen: { [BasePart]: boolean },
    broken: number,
    trails: number,
    engine: Follow.Handle?,
    engineFire: boolean,
    handles: { Follow.Handle }, -- дым/огонь мотора (гасятся в конце захода)
}

local function fresh(): State
    return {
        model = nil,
        seen = {},
        broken = 0,
        trails = 0,
        engine = nil,
        engineFire = false,
        handles = {},
    }
end

local state: State = fresh()

local function emit(
    name: string,
    pos: Vector3,
    dir: Vector3,
    count: number,
    s: number,
    color: ColorSequence?
)
    Emitters.emit(name, Host.alignY(pos, dir), {
        count = count,
        scale = s ^ 0.6,
        speed = math.sqrt(s),
        color = color,
        priority = 1,
    })
end

-- Машина этого игрока в Workspace.Runs (атрибут OwnerUserId, VehicleSpawner кодера).
function CarFx.findVehicle(hint: any): Model?
    if typeof(hint) == "Instance" and hint:IsA("Model") then
        return hint
    end
    if state.model and state.model.Parent then
        return state.model
    end
    local runs = workspace:FindFirstChild("Runs")
    local me = Players.LocalPlayer
    if not runs or not me then
        return nil
    end
    for _, d in runs:GetDescendants() do
        if d:IsA("Model") and d:GetAttribute("OwnerUserId") == me.UserId and d.PrimaryPart then
            return d
        end
    end
    return nil
end

local function rarityOf(model: Model?, hint: any)
    local r = if typeof(hint) == "string"
        then hint
        elseif model then model:GetAttribute("Rarity")
        else nil
    return Config.Rarity[r :: any] or Config.Rarity.Common
end

local function sparkColor(tint: Color3?): ColorSequence?
    if not tint then
        return nil
    end
    return cseq({ { 0, C.SparkHot }, { 0.35, tint }, { 1, C.SparkEnd } })
end

-- Новый заход: забыть прошлую машину, погасить огонь.
function CarFx.reset()
    for _, h in state.handles do
        h:stop(0)
    end
    state = fresh()
end

function CarFx.separation(data: { [string]: any }, bodyPos: Vector3?)
    CarFx.reset()
    local model = CarFx.findVehicle(data.vehicle)
    state.model = model
    local r = rarityOf(model, data.rarity)
    local s = r.scale
    local pos = if typeof(data.position) == "Vector3"
        then data.position
        elseif model and model.PrimaryPart then model.PrimaryPart.Position
        else bodyPos
    if not pos then
        return
    end
    emit("flash", pos, Vector3.yAxis, 1, s)
    emit("sparks", pos, Vector3.yAxis, 22 * s, s, sparkColor(r.tint))
    Impacts.sparks(pos, Vector3.yAxis, 14 * s, s, r.tint)
    emit(
        "dust_ring",
        pos,
        Vector3.yAxis,
        10 * s,
        s * 1.3,
        cseq({ { 0, C.Sand }, { 1, C.SandDark } })
    )
    emit("dust", pos, Vector3.yAxis, 8 * s, s * 1.2, cseq({ { 0, C.Sand }, { 1, C.SandDark } }))
end

-- Какая деталь оторвалась: data.part, иначе первая Debris_*, у которой больше нет сварки.
local function detachedPart(model: Model?, hint: any): BasePart?
    if typeof(hint) == "Instance" and hint:IsA("BasePart") then
        return hint
    end
    if not model then
        return nil
    end
    if typeof(hint) == "string" then
        local named = model:FindFirstChild(hint, true)
        if named and named:IsA("BasePart") then
            return named
        end
    end
    local welded: { [BasePart]: boolean } = {}
    for _, d in model:GetDescendants() do
        if d:IsA("WeldConstraint") then
            if d.Part0 then
                welded[d.Part0] = true
            end
            if d.Part1 then
                welded[d.Part1] = true
            end
        end
    end
    for _, d in model:GetDescendants() do
        if
            d:IsA("BasePart")
            and string.sub(d.Name, 1, 7) == "Debris_"
            and not welded[d]
            and not state.seen[d]
        then
            return d
        end
    end
    return nil
end

local function updateEngine(model: Model, s: number)
    local body = model.PrimaryPart
    if not body then
        return
    end
    local half = body.Size * 0.5
    -- моторный отсек: передняя часть кузова (LookVector = вперёд), чуть над верхом
    local offset = CFrame.new(0, half.Y * 0.8, -half.Z * 0.6)
    if state.broken >= Config.Car.SmokeAfterParts and not state.engine then
        local h = Follow.attach(body, offset, 120, {
            { preset = "smoke", rate = 10 * s * Quality.budget().particleMult + 2, scale = s },
        })
        state.engine = h
        table.insert(state.handles, h)
    end
    if
        state.broken >= Config.Car.FireAfterParts
        and not state.engineFire
        and Quality.budget().engineFire
    then
        state.engineFire = true
        if state.engine then
            state.engine:setRate(0.4)
        end
        local rate = Quality.budget().particleMult
        local h = Follow.attach(body, offset, 120, {
            { preset = "fireball", rate = 26 * s * rate + 6, scale = 0.75 * s, speed = 0.8 },
            { preset = "embers", rate = 8 * s * rate + 1, scale = 0.8 },
            {
                preset = "smoke",
                rate = 4 * s * rate + 1,
                scale = 0.9 * s,
                color = cseq({ { 0, C.Smoke }, { 1, Color3.fromRGB(30, 28, 26) } }),
            },
        })
        table.insert(state.handles, h)
    end
end

function CarFx.partLost(data: { [string]: any })
    local model = CarFx.findVehicle(data.vehicle)
    if model then
        state.model = model
    end
    local r = rarityOf(model, data.rarity)
    local strength = if typeof(data.strength) == "number" then data.strength else 1
    local s = r.scale * math.clamp(strength, 0.5, 1.5)
    local part = detachedPart(model, data.part)
    local pos: Vector3? = if typeof(data.position) == "Vector3"
        then data.position
        elseif part then part.Position
        elseif model and model.PrimaryPart then model.PrimaryPart.Position
        else nil
    if not pos then
        return
    end
    state.broken += 1
    local up = Vector3.yAxis
    -- вспышка → искры (с оттенком редкости) → куски металла цвета кузова → клуб дыма + огненный шар
    emit("flash", pos, up, 1, s * 0.9)
    emit("sparks", pos, up, 20 * s, s, sparkColor(r.tint))
    Impacts.sparks(pos, up, 10 * s, s, r.tint)
    emit("fireball", pos, up, 4 * s, s * 0.8)
    emit("smoke", pos, up, 5 * s, s)
    local body = model and model.PrimaryPart
    Debris.spawn(pos, up, {
        count = 5 * s,
        size = Vector3.new(0.4, 0.12, 0.4),
        color = if body then body.Color else C.Metal,
        color2 = C.Metal,
        material = Enum.Material.Metal,
        speed = NumberRange.new(20, 45),
        spread = 70,
    })
    Lights.flash(pos, C.Fire, 3, 14, 0.3)
    -- след у самой детали: огненный у сильного удара/редкой машины, иначе дымный
    if part then
        state.seen[part] = true
        if state.trails < Quality.budget().trails then
            state.trails += 1
            local fiery = s >= 1.2
            Follow.attach(part, CFrame.new(), 2.2, {
                {
                    preset = if fiery then "fireball" else "smoke",
                    rate = if fiery then 30 else 18,
                    scale = if fiery then 0.45 else 0.5,
                    speed = 0.3,
                },
            }, {
                color = if fiery
                    then cseq({ { 0, C.FireHot }, { 0.3, C.Fire }, { 1, C.Smoke } })
                    else cseq({ { 0, C.SmokeLight }, { 1, C.Smoke } }),
                width = if fiery then 0.9 else 0.7,
                lifetime = 0.45,
                lightEmission = if fiery then 1 else 0,
            })
        end
    end
    if model then
        updateEngine(model, r.scale)
    end
end

-- Конец захода: дым и огонь машины гаснут через WreckFadeAfterStop с.
function CarFx.runEnded()
    for _, h in state.handles do
        h:stop(Config.Car.WreckFadeAfterStop)
    end
end

-- Для Studio-проверки: сколько деталей потеряно в этом заходе.
function CarFx.broken(): number
    return state.broken
end

return CarFx
