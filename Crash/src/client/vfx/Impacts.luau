--!strict
-- Рецепты эффектов тела и препятствий. Слои: вспышка → форма → вторичные → остаток.
-- s — масштаб силы (≈0.4..1.8): число частиц ∝ s, скорость ∝ √s, размер ∝ s^0.6.

local Config = require(script.Parent.Config)
local Debris = require(script.Parent.Debris)
local Emitters = require(script.Parent.Emitters)
local Host = require(script.Parent.Host)
local Lights = require(script.Parent.Lights)
local Screen = require(script.Parent.Screen)
local Surface = require(script.Parent.Surface)

local C = Config.Color
local cs = ColorSequence.new
local cseq = Emitters.cseq

local Impacts = {}

-- Искры-черты из неона (чёткие, светятся): металл, шипы, камень, машина.
function Impacts.sparks(pos: Vector3, n: Vector3, count: number, s: number, tint: Color3?)
    Debris.spawn(pos, n, {
        count = count,
        size = Vector3.new(0.09, 0.09, 1),
        color = C.SparkHot,
        colors = { C.SparkHot, tint or C.SparkMid, C.SparkEnd },
        material = Enum.Material.Neon,
        shape = "Block",
        speed = NumberRange.new(30 * math.sqrt(s), 75 * math.sqrt(s)),
        spread = 65,
        kind = "spark",
        gravity = 70,
        drag = 2.5,
        life = NumberRange.new(0.25, 0.5),
        bounce = 0.4,
    })
end

local function emit(
    name: string,
    pos: Vector3,
    dir: Vector3,
    count: number,
    s: number,
    opts: { [string]: any }?
)
    local o: { [string]: any } = opts or {}
    Emitters.emit(name, Host.alignY(pos, dir), {
        count = count,
        scale = (o.scale or 1) * s ^ 0.6,
        speed = (o.speed or 1) * math.sqrt(s),
        color = o.color,
        priority = o.priority,
        spread = o.spread,
    })
end

local DUST_COLOR: { [Surface.Kind]: ColorSequence } = {
    sand = cseq({ { 0, C.Sand }, { 1, C.SandDark } }),
    leaf = cseq({ { 0, C.Dirt }, { 1, C.LeafDark } }),
    stone = cseq({ { 0, C.Stone }, { 1, C.StoneDark } }),
    wood = cseq({ { 0, C.Wood }, { 1, C.WoodDark } }),
    hive = cseq({ { 0, C.Honey }, { 1, C.WoodDark } }),
    metal = cseq({ { 0, C.SmokeLight }, { 1, C.Smoke } }),
    spike = cseq({ { 0, C.SmokeLight }, { 1, C.Smoke } }),
    rubber = cseq({ { 0, C.Rubber }, { 1, C.Smoke } }),
    cardboard = cseq({ { 0, C.Cardboard }, { 1, C.WoodDark } }),
    plastic = cseq({ { 0, C.SmokeLight }, { 1, C.Smoke } }),
    glass = cs(C.Glass),
    water = cs(Color3.new(1, 1, 1)),
}

Impacts.DustColor = DUST_COLOR

-- Осколки по типу поверхности. Возвращает Spec для Debris или nil.
local function chunks(kind: Surface.Kind, n: number, s: number, big: boolean): Debris.Spec?
    local sp = NumberRange.new(18 * math.sqrt(s), 40 * math.sqrt(s))
    local k = if big then 1.6 else 1
    if kind == "wood" or kind == "hive" then
        return {
            count = n,
            size = Vector3.new(0.18, 0.18, 0.9) * k,
            color = C.Wood,
            color2 = if kind == "hive" then C.Honey else C.WoodDark,
            material = Enum.Material.WoodPlanks,
            shape = "Block",
            speed = sp,
            spread = 60,
        }
    elseif kind == "stone" then
        return {
            count = n,
            size = Vector3.new(0.45, 0.4, 0.45) * k,
            color = C.Stone,
            color2 = C.StoneDark,
            material = Enum.Material.Slate,
            speed = sp,
            spread = 55,
        }
    elseif kind == "sand" then
        return {
            count = n,
            size = Vector3.new(0.3, 0.25, 0.3) * k,
            color = C.SandDark,
            color2 = C.Sand,
            material = Enum.Material.Sand,
            speed = sp,
            spread = 55,
        }
    elseif kind == "leaf" then
        return {
            count = n,
            size = Vector3.new(0.55, 0.05, 0.35) * k,
            color = C.Leaf,
            color2 = C.LeafYellow,
            material = Enum.Material.SmoothPlastic,
            shape = "Block",
            speed = NumberRange.new(10, 26),
            spread = 70,
            kind = "leaf",
            gravity = 18,
            drag = 2.5,
            life = NumberRange.new(1.4, 2.4),
        }
    elseif kind == "cardboard" then
        return {
            count = n,
            size = Vector3.new(0.7, 0.06, 0.5) * k,
            color = C.Cardboard,
            color2 = C.WoodDark,
            material = Enum.Material.Cardboard,
            shape = "Block",
            speed = sp,
            spread = 65,
            gravity = 50,
            drag = 2,
        }
    elseif kind == "plastic" then
        return {
            count = n,
            size = Vector3.new(0.5, 0.1, 0.4) * k,
            color = C.Plastic,
            color2 = Color3.new(1, 1, 1),
            material = Enum.Material.SmoothPlastic,
            speed = sp,
            spread = 65,
        }
    elseif kind == "glass" then
        return {
            count = n,
            size = Vector3.new(0.35, 0.05, 0.5) * k,
            color = C.Glass,
            material = Enum.Material.Glass,
            shape = "Wedge",
            speed = sp,
            spread = 70,
        }
    elseif kind == "metal" or kind == "spike" then
        return {
            count = math.ceil(n * 0.5),
            size = Vector3.new(0.3, 0.08, 0.3) * k,
            color = C.Metal,
            color2 = C.StoneDark,
            material = Enum.Material.Metal,
            speed = sp,
            spread = 55,
        }
    end
    return nil
end

-- Удар тела о поверхность/препятствие. light — частый лёгкий удар (только вторичные, коротко).
function Impacts.surface(kind: Surface.Kind, pos: Vector3, n: Vector3, s: number, light: boolean)
    local dust = DUST_COLOR[kind]
    if light then
        if kind == "metal" or kind == "spike" then
            emit("sparks", pos, n, 6 * s, s * 0.7)
            Impacts.sparks(pos, n, 3 * s, s * 0.7)
        elseif kind == "water" then
            emit("drops", pos, n, 6 * s, s * 0.7)
        else
            emit("dust", pos, n, 3 * s, s * 0.6, { color = dust })
            local spec = chunks(kind, 2 * s, s * 0.6, false)
            if spec then
                Debris.spawn(pos, n, spec)
            end
        end
        return
    end
    -- 1. вспышка-ядро (кратко, почти белая; у мягких поверхностей нет)
    if kind ~= "rubber" and kind ~= "water" and kind ~= "leaf" then
        emit("flash", pos + n * 0.5, n, 1, s * 0.7, { priority = 1 })
    end
    -- 2. форма: волна по поверхности
    if kind == "rubber" then
        -- резиновый «шлёп»: упругое кольцо, без искр
        emit(
            "ring_flat",
            pos + n * 0.2,
            n,
            1,
            s * 0.8,
            { priority = 1, color = cs(Color3.new(1, 1, 1)) }
        )
        emit("dust_ring", pos, n, 4 * s, s * 0.7, { color = dust })
        return
    elseif kind == "water" then
        emit("ring_flat", pos + n * 0.2, n, 1, s, { priority = 1, color = cs(C.Water) })
        emit("drops", pos, n, 18 * s, s, { priority = 1 })
        emit("dust", pos, n, 6 * s, s, { color = dust })
        return
    end
    emit("dust_ring", pos, n, 6 * s, s, { color = dust })
    -- 3. вторичные
    if kind == "metal" or kind == "spike" then
        emit("sparks", pos, n, (if kind == "spike" then 20 else 14) * s, s, { priority = 1 })
        Impacts.sparks(pos, n, (if kind == "spike" then 14 else 10) * s, s)
        emit("embers", pos, n, 6 * s, s)
    elseif kind == "stone" then
        emit("sparks", pos, n, 6 * s, s * 0.8)
        Impacts.sparks(pos, n, 4 * s, s * 0.8)
    elseif kind == "glass" then
        emit("embers", pos, n, 8 * s, s, { color = cs(C.Glass) })
    end
    local spec = chunks(kind, 7 * s, s, false)
    if spec then
        Debris.spawn(pos, n, spec)
    end
    -- 4. остаток: облако пыли
    emit("dust", pos, n, 5 * s, s, { color = dust })
end

-- Разрушение препятствия (Breakable): крупные куски, облако, у улья — пчёлы и мёд, у фонаря — свет.
function Impacts.breakObstacle(kind: Surface.Kind, pos: Vector3, n: Vector3, s: number)
    local dust = DUST_COLOR[kind]
    emit("flash", pos, n, 1, s * 1.1, { priority = 1 })
    emit("burst", pos, n, 1, s * 0.9, { priority = 1, color = cs(C.HotCore) })
    emit("dust_ring", pos, n, 8 * s, s * 1.2, { color = dust })
    local spec = chunks(kind, 14 * s, s * 1.2, true)
    if spec then
        Debris.spawn(pos, n, spec)
    end
    local small = chunks(kind, 8 * s, s, false)
    if small then
        Debris.spawn(pos, n, small)
    end
    if kind == "hive" then
        emit("drops", pos, n, 14 * s, s, { color = cs(C.Honey), priority = 1 })
        Debris.spawn(pos, Vector3.yAxis, {
            count = 8,
            size = Vector3.new(0.22, 0.22, 0.32),
            color = C.Bee,
            color2 = Color3.fromRGB(30, 25, 20),
            material = Enum.Material.SmoothPlastic,
            shape = "Block",
            speed = NumberRange.new(4, 10),
            spread = 80,
            kind = "bee",
            life = NumberRange.new(1.6, 2.6),
        })
    elseif kind == "glass" then
        Lights.flash(pos, C.FireHot, 4, 16, 0.35)
        emit("embers", pos, n, 12 * s, s)
    elseif kind == "metal" then
        emit("sparks", pos, n, 16 * s, s, { priority = 1 })
        Impacts.sparks(pos, n, 10 * s, s)
    elseif kind == "leaf" then
        local leaves = chunks("leaf", 10 * s, s, true)
        if leaves then
            Debris.spawn(pos, Vector3.yAxis, leaves)
        end
    end
    emit("dust", pos, n, 8 * s, s * 1.2, { color = dust })
end

-- Сломанная кость: белая вспышка + «хрусь» (рваная звезда + белые осколки); сильная — кольцо.
function Impacts.bone(pos: Vector3, s: number, strong: boolean)
    local dir = Vector3.yAxis
    emit("flash", pos, dir, 1, s * 0.8, { priority = 1, color = cs(C.Bone) })
    emit("burst", pos, dir, 1, s * 0.75, { priority = 1, color = cs(C.Bone) })
    emit("embers", pos, dir, 5 * s, s, { color = cseq({ { 0, C.Bone }, { 1, C.BoneShade } }) })
    Debris.spawn(pos, dir, {
        count = 3 + 3 * s,
        size = Vector3.new(0.12, 0.12, 0.45),
        color = C.Bone,
        color2 = C.BoneShade,
        material = Enum.Material.SmoothPlastic,
        shape = "Block",
        speed = NumberRange.new(14, 30),
        spread = 90,
        life = NumberRange.new(0.6, 1.0),
    })
    if strong then
        emit("ring_cam", pos, dir, 1, s * 0.9, { priority = 1, color = cs(C.Bone) })
    end
end

-- CRIT: крупная вспышка, двойная ударная волна, звёзды, свет, тонкая волна по экрану.
function Impacts.crit(pos: Vector3, s: number)
    local dir = Vector3.yAxis
    local k = math.max(s, 1)
    emit("flash", pos, dir, 1, k * 1.2, { priority = 1, color = cs(C.CritHot) })
    emit("burst", pos, dir, 1, k * 1.8, { priority = 1, color = cs(C.Crit) })
    emit("ring_cam", pos, dir, 1, k * 1.6, { priority = 1, color = cs(C.Crit) })
    emit("stars", pos, dir, 10 * k, 1, { priority = 1 })
    emit(
        "sparks",
        pos,
        dir,
        14 * k,
        k,
        { spread = Vector2.new(180, 180), color = cseq({ { 0, C.CritHot }, { 1, C.Crit } }) }
    )
    Lights.flash(pos, C.Crit, 6, 22, 0.4)
    task.delay(0.07, function()
        emit("ring_cam", pos, dir, 1, k * 2.4, { priority = 1, color = cs(C.White) })
    end)
    Screen.wave(C.Crit, 5, 0.35)
end

-- Шаг комбо: маленький цветной всплеск у тела (цвет — по множителю серии).
function Impacts.comboStep(pos: Vector3, mult: number)
    local color = Config.ComboColor[mult] or Config.ComboColor[2]
    emit("ring_cam", pos, Vector3.yAxis, 1, 0.5 + mult * 0.1, { priority = 1, color = cs(color) })
    emit("stars", pos, Vector3.yAxis, 4 + mult, 0.6, { color = cs(color) })
end

-- Батут: упругая волна по площадке (два кольца с задержкой) + брызги вверх.
function Impacts.bounce(pos: Vector3, n: Vector3, s: number)
    emit("ring_flat", pos + n * 0.3, n, 1, s * 1.2, { priority = 1, color = cs(C.Bounce) })
    task.delay(0.09, function()
        emit(
            "ring_flat",
            pos + n * 0.3,
            n,
            1,
            s * 1.8,
            { priority = 1, color = cs(Color3.new(1, 1, 1)) }
        )
    end)
    emit("streaks", pos, n, 8 * s, s * 0.7, {
        color = cseq({ { 0, Color3.new(1, 1, 1) }, { 1, C.Bounce } }),
        spread = Vector2.new(25, 25),
    })
    emit("embers", pos, n, 6 * s, s, { color = cs(C.Bounce) })
end

-- Ускоритель: полосы скорости назад от тела несколько кадров подряд.
function Impacts.boost(getPos: () -> Vector3?, vel: Vector3, s: number)
    local back = if vel.Magnitude > 1 then -vel.Unit else -Vector3.zAxis
    for i = 0, 5 do
        task.delay(i * 0.06, function()
            local p = getPos()
            if not p then
                return
            end
            local side = Host.alignY(Vector3.zero, back)
            local off = side.RightVector * math.random(-20, 20) / 10
                + side.LookVector * math.random(-20, 20) / 10
            emit("streaks", p + off, back, 4 * s, s, { priority = 0.8 })
        end)
    end
    local p0 = getPos()
    if p0 then
        emit("ring_cam", p0, back, 1, 0.7 * s, { color = cs(C.Boost) })
    end
end

-- Остановка/ловушка: оседающее облако пыли.
function Impacts.settle(kind: Surface.Kind, pos: Vector3)
    emit("dust_ring", pos, Vector3.yAxis, 10, 1.2, { color = DUST_COLOR[kind] })
    emit("dust", pos, Vector3.yAxis, 6, 1.2, { color = DUST_COLOR[kind] })
end

return Impacts
