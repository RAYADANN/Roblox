--!strict
-- VFX «Crash» (зона VFX-агента, contracts §16). Вход один: Vfx.play(id, data) из Feedback.play кодера.
-- Все эффекты клиентские, через пулы/банк эмиттеров, с бюджетом качества (Quality: High / Low).
-- Поля data — по coder-stage3a.md (все необязательные — без них эффект ищет тело/машину/поверхность сам):
--   strength (0.5..1.5), position (Vector3), material (Enum.Material.Name), obstacle (имя), tag,
--   part (часть тела / имя детали машины Debris_*), impact (studs/s), bone, crit, mult, combo, rarity,
--   speed, duration. Дополнительно понимает normal/velocity (Vector3) и vehicle (Model), если появятся.
-- Список id и что делает каждый — docs/reports/vfx-stage1.md.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local AbilityFx = require(script.AbilityFx)
local CarFx = require(script.CarFx)
local CaseFx = require(script.CaseFx)
local Config = require(script.Config)
local CutsceneFx = require(script.CutsceneFx)
local Debris = require(script.Debris)
local Emitters = require(script.Emitters)
local Follow = require(script.Follow)
local GateFx = require(script.GateFx)
local Impacts = require(script.Impacts)
local Mutations = require(script.Mutations)
local Quality = require(script.Quality)
local Screen = require(script.Screen)
local Surface = require(script.Surface)
local VehicleFx = require(script.VehicleFx)
local WorldFx = require(script.WorldFx)

export type Data = { [string]: any }

local Vfx = {}

local started = false
local lastLight = 0
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function start()
    if started then
        return
    end
    started = true
    Quality.start()
    -- прогрев шейдеров частиц: всё один раз вне кадра (иначе фриз при первом ударе)
    task.defer(Emitters.prewarm)
    task.defer(GateFx.prime)
end

local function torso(): BasePart?
    local char = Players.LocalPlayer and Players.LocalPlayer.Character
    if not char then
        return nil
    end
    for _, name in { "UpperTorso", "Torso", "HumanoidRootPart" } do
        local p = char:FindFirstChild(name)
        if p and p:IsA("BasePart") then
            return p
        end
    end
    return nil
end

local function num(v: any, default: number): number
    return if typeof(v) == "number" and v == v then v else default
end

local function vec(v: any): Vector3?
    return if typeof(v) == "Vector3" then v else nil
end

-- Масштаб силы: impact (studs/s) важнее strength; ограничен Config.Strength.
local function strengthOf(data: Data, default: number): number
    local S = Config.Strength
    local s = num(data.strength, default)
    local impact = data.impact
    if typeof(impact) == "number" and impact > 0 then
        s = math.max(s, impact / S.ImpactRef)
    end
    return math.clamp(s, S.Min, S.Max)
end

-- Поверхность удара (деталь карты, точка, нормаль): лучом от тела к точке удара кодера, иначе
-- ближайшая поверхность вокруг точки. Точка кодера лежит на поверхности — луч из неё самой начался бы
-- внутри детали, поэтому стреляем снаружи.
local function probeSurface(pos: Vector3, data: Data): (Instance?, Vector3, Vector3)
    local normal = vec(data.normal)
    local map = workspace:FindFirstChild("Map")
    if not map then
        return nil, pos, normal or Vector3.yAxis
    end
    rayParams.FilterDescendantsInstances = { map }
    local t = torso()
    local best: RaycastResult? = nil
    if t then
        local d = pos - t.Position
        if d.Magnitude > 0.2 and d.Magnitude < 14 then
            best = workspace:Raycast(t.Position, d + d.Unit * 2, rayParams)
        end
    end
    if not best then
        local vel = vec(data.velocity)
        local dirs = {
            Vector3.new(0, -1, 0),
            Vector3.new(1, 0, 0),
            Vector3.new(-1, 0, 0),
            Vector3.new(0, 0, 1),
            Vector3.new(0, 0, -1),
            Vector3.new(0, 1, 0),
        }
        if vel and vel.Magnitude > 1 then
            table.insert(dirs, 1, vel.Unit)
        end
        if normal then
            table.insert(dirs, 1, -normal)
        end
        for _, d in dirs do
            local hit = workspace:Raycast(pos - d * 2.5, d * 7, rayParams)
            if hit and (best == nil or hit.Distance < best.Distance) then
                best = hit
            end
        end
    end
    if best then
        return best.Instance, best.Position, normal or best.Normal
    end
    return nil, pos, normal or Vector3.yAxis
end

local function bodyPos(data: Data): Vector3?
    local p = vec(data.position)
    if p then
        return p
    end
    local t = torso()
    return t and t.Position
end

local handlers: { [string]: (Data) -> () } = {}

local function bodyHit(data: Data, light: boolean)
    local pos = bodyPos(data)
    if not pos then
        return
    end
    local part, at, n = probeSurface(pos, data)
    local kind = Surface.classify(part, data.obstacle, data.material)
    Impacts.surface(kind, at, n, strengthOf(data, if light then 0.6 else 1), light)
end

handlers.body_hit_light = function(data)
    -- частое событие: не чаще ~12 раз в секунду
    local now = os.clock()
    if now - lastLight < 0.08 then
        return
    end
    lastLight = now
    bodyHit(data, true)
end

handlers.body_hit_heavy = function(data)
    bodyHit(data, false)
end

handlers.bumper = function(data)
    bodyHit(data, false)
end

handlers["break"] = function(data)
    local pos = bodyPos(data)
    if not pos then
        return
    end
    local part, _, n = probeSurface(pos, data)
    local kind = Surface.classify(part, data.obstacle, data.material)
    Impacts.breakObstacle(kind, pos, n, strengthOf(data, 1))
end

handlers.bone_break = function(data)
    local pos = bodyPos(data)
    if not pos then
        return
    end
    local s = strengthOf(data, 1)
    local bone = data.bone
    local strong = s >= 1.2 or bone == "Skull" or bone == "Spine" or num(data.impact, 0) >= 160
    Impacts.bone(pos, s, strong)
end

handlers.crit = function(data)
    local pos = bodyPos(data)
    if pos then
        Impacts.crit(pos, strengthOf(data, 1.2))
    end
end

handlers.combo_step = function(data)
    local pos = bodyPos(data)
    if pos then
        Impacts.comboStep(pos, num(data.mult, 2))
    end
end

handlers.slowmo_start = function(data)
    -- согласовано с камерой кодера: камеру не трогаем — только экранная волна и виньетка
    Screen.wave(Color3.new(1, 1, 1), 7, 0.5)
    Screen.vignette(0.45, num(data.duration, 0.45), Color3.fromRGB(20, 10, 30))
end

handlers.bounce = function(data)
    local pos = bodyPos(data)
    if not pos then
        return
    end
    local _, at, n = probeSurface(pos, data)
    Impacts.bounce(at, n, strengthOf(data, 1))
end

handlers.boost = function(data)
    local t = torso()
    local vel = vec(data.velocity) or (t and t.AssemblyLinearVelocity) or Vector3.zAxis
    Impacts.boost(function()
        local tt = torso()
        return if tt then tt.Position else vec(data.position)
    end, vel, strengthOf(data, 1))
end

-- Скорость тела для скоростных линий: кодер шлёт speed_loop только звуку, поэтому в полёте
-- (от separation до stop) читаем скорость торса сами; speed_loop, если придёт, тоже принимаем.
local flightConn: RBXScriptConnection? = nil
local function trackSpeed(on: boolean)
    if flightConn then
        flightConn:Disconnect()
        flightConn = nil
    end
    if not on then
        Screen.speed(0)
        return
    end
    local acc = 0
    flightConn = RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 0.1 then
            return
        end
        acc = 0
        local t = torso()
        Screen.speed(if t then t.AssemblyLinearVelocity.Magnitude else 0)
    end)
end

handlers.separation = function(data)
    CarFx.separation(data, bodyPos(data))
    trackSpeed(true)
end

handlers.car_part = function(data)
    CarFx.partLost(data)
end

local function settle(data: Data)
    local pos = bodyPos(data)
    if pos then
        local part, at = probeSurface(pos, data)
        Impacts.settle(Surface.classify(part, nil, data.material), at)
    end
    CarFx.runEnded()
    trackSpeed(false)
end

handlers.stop = settle
handlers.stop_catch = settle

-- Ворота редкости (vfx-gates-abilities.md): пролом и отскок
handlers.gate_break = GateFx.breakGate
handlers.gate_block = GateFx.block

-- Способности (coder-abilities.md §7)
handlers.ability_ready = AbilityFx.ready
handlers.ability_couch_rocket_start = AbilityFx.couchStart
handlers.ability_couch_rocket_end = AbilityFx.couchEnd
handlers.ability_couch_rocket_hit = AbilityFx.couchHit
handlers.ability_second_chance_start = AbilityFx.krakenStart
handlers.ability_second_chance_hit = AbilityFx.krakenHit
handlers.ability_second_chance_end = AbilityFx.krakenEnd
handlers.ability_water_cannon_start = AbilityFx.waterStart
handlers.ability_water_cannon_hit = AbilityFx.waterHit
handlers.ability_water_cannon_end = AbilityFx.waterEnd

-- Мир: объявление редкой машины (небесный луч у гаража + блёстки) и открытие кейса у соседей
handlers.rare_pull = WorldFx.rarePull
handlers.case_open_world = WorldFx.caseOpenWorld

-- Катсцена открытия кейса (contracts §33)
handlers.cs_launch = CutsceneFx.launch
handlers.cs_ladder_step = CutsceneFx.ladderStep
handlers.cs_upgrade = CutsceneFx.upgrade
handlers.cs_impact = CutsceneFx.impact
handlers.cs_wall_break = CutsceneFx.wallBreak
handlers.cs_pillar = CutsceneFx.pillar
handlers.cs_drive_out = CutsceneFx.driveOut
handlers.cs_reveal = CutsceneFx.reveal
handlers.cs_confetti = CutsceneFx.confetti
handlers.cs_mutation = CutsceneFx.mutation

handlers.speed_loop = function(data)
    Screen.speed(num(data.speed, 0))
end

function Vfx.play(id: string, data: Data?)
    start()
    local h = handlers[id]
    if not h then
        return
    end
    local ok, err = pcall(function()
        h(data or {})
    end)
    if not ok then
        warn(`[VFX] {id}: {err}`)
    end
end

-- "Low" | "High" | nil (авто). Для настроек игры и для проверки в Studio.
function Vfx.setQuality(tier: Config.Tier?)
    Quality.set(tier)
end

function Vfx.stats(): { [string]: any }
    return {
        tier = Quality.tier(),
        fps = Quality.fps(),
        debris = Debris.liveCount(),
        followers = Follow.count(),
        carParts = CarFx.broken(),
    }
end

Vfx.ids = handlers

-- Мутации машин (Gold / Neon / Rainbow): Vfx.Mutations.apply(model, kind) / .clear(model) — см. Mutations.luau.
Vfx.Mutations = Mutations

-- Эффекты кейсов (по тиру/имени, без мутаций): Vfx.CaseFx.apply(case) / .clear(case) / .burst(case) — см. CaseFx.luau.
Vfx.CaseFx = CaseFx

-- Эффекты машин по редкости + подпись модели (не мутации): Vfx.VehicleFx.apply(v) / .clear(v) / .burst(v) — см. VehicleFx.luau.
Vfx.VehicleFx = VehicleFx

-- Событийные эффекты (ворота, способности, мир) — для проверки в Studio.
Vfx.GateFx = GateFx
Vfx.AbilityFx = AbilityFx
Vfx.WorldFx = WorldFx

-- Золотое небо Server x2: следит за workspace.ServerX2EndsAt весь сеанс. Ворота — запомнить вид до поломки.
task.defer(function()
    local ok, err = pcall(WorldFx.startGoldenSky)
    if not ok then
        warn(`[VFX] golden sky: {err}`)
    end
end)
task.delay(1, function()
    pcall(GateFx.prime)
end)

-- ВРЕМЕННО: витрина мутаций на Workspace._VehicleStyleVariants (убрать вместе с витриной).
task.delay(2, function()
    local ok, err = pcall(Mutations.startShowcase)
    if not ok then
        warn(`[VFX] mutation showcase: {err}`)
    end
    -- ВРЕМЕННО: витрина кейсов на Workspace._CaseLineup (убрать вместе с витриной).
    local ok2, err2 = pcall(CaseFx.startShowcase, true)
    if not ok2 then
        warn(`[VFX] case showcase: {err2}`)
    end
    -- ВРЕМЕННО: витрина машин на Workspace._VehicleRoster (убрать вместе с витриной).
    local ok3, err3 = pcall(VehicleFx.startShowcase, true)
    if not ok3 then
        warn(`[VFX] vehicle showcase: {err3}`)
    end
end)

return Vfx
