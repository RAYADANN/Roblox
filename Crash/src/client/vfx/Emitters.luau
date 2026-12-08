--!strict
-- Банк эмиттеров-всплесков. Каждый пресет — несколько копий (Attachment + ParticleEmitter) на общей
-- детали-якоре; Emit() вызывается по кругу копий. Почему копии: Size/Color эмиттера применяются и к уже
-- живым частицам — новый всплеск другого размера не должен менять старый. Ничего не создаётся на лету.

local Config = require(script.Parent.Config)
local Host = require(script.Parent.Host)
local Quality = require(script.Parent.Quality)

local C = Config.Color

export type Preset = {
    texture: string,
    copies: number?,
    lifetime: NumberRange,
    speed: NumberRange,
    size: { { number } }, -- точки {время, размер} (размер умножается на масштаб всплеска)
    transparency: NumberSequence,
    color: ColorSequence,
    spread: Vector2?,
    drag: number?,
    acceleration: Vector3?,
    lightEmission: number?,
    lightInfluence: number?,
    brightness: number?,
    rotation: NumberRange?,
    rotSpeed: NumberRange?,
    orientation: Enum.ParticleOrientation?,
    squash: NumberSequence?,
    zOffset: number?,
    shape: Enum.ParticleEmitterShape?,
    shapeStyle: Enum.ParticleEmitterShapeStyle?,
    shapeInOut: Enum.ParticleEmitterShapeInOut?,
}

type Slot = {
    att: Attachment,
    em: ParticleEmitter,
    size: { { number } },
    lastScale: number,
    lastColor: ColorSequence?,
}

local function seq(points: { { number } }): NumberSequence
    local kps = {}
    for _, p in points do
        table.insert(kps, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
    end
    return NumberSequence.new(kps)
end

local function cseq(points: { { any } }): ColorSequence
    local kps = {}
    for _, p in points do
        table.insert(kps, ColorSequenceKeypoint.new(p[1], p[2]))
    end
    return ColorSequence.new(kps)
end

-- Быстрый старт — медленный хвост: альфа 0 почти всю жизнь, растворение в конце.
local FADE_LATE = seq({ { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } })
local FADE_SOFT = seq({ { 0, 0.35 }, { 0.15, 0.25 }, { 1, 1 } })
local FADE_FLASH = seq({ { 0, 0 }, { 0.4, 0.3 }, { 1, 1 } })
local SPARK_SQUASH = seq({ { 0, 2.2 }, { 1, 1.2 } })

local Presets: { [string]: Preset } = {
    -- вспышка-ядро (слой 1): почти белая, 0.1 с
    flash = {
        texture = Config.texture("glow"),
        copies = 4,
        lifetime = NumberRange.new(0.08, 0.12),
        speed = NumberRange.new(0),
        size = { { 0, 3 }, { 0.3, 5 }, { 1, 6 } },
        transparency = FADE_FLASH,
        color = ColorSequence.new(C.HotCore),
        lightEmission = 1,
        lightInfluence = 0,
        brightness = 3,
        zOffset = 2,
    },
    -- кадр удара: рваная звезда-клякса («хрусь»)
    burst = {
        texture = Config.texture("burst"),
        copies = 4,
        lifetime = NumberRange.new(0.1, 0.14),
        speed = NumberRange.new(0),
        size = { { 0, 2 }, { 0.5, 4 }, { 1, 4.6 } },
        transparency = FADE_FLASH,
        color = ColorSequence.new(C.White),
        rotation = NumberRange.new(0, 360),
        lightEmission = 1,
        lightInfluence = 0,
        brightness = 2,
        zOffset = 1.5,
    },
    -- искры-черты по скорости (вторичные), тормозят и падают
    sparks = {
        texture = Config.texture("spark"),
        copies = 4,
        lifetime = NumberRange.new(0.2, 0.45),
        speed = NumberRange.new(35, 80),
        size = { { 0, 0.35 }, { 0.7, 0.2 }, { 1, 0 } },
        transparency = seq({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }),
        color = cseq({ { 0, C.SparkHot }, { 0.4, C.SparkMid }, { 1, C.SparkEnd } }),
        spread = Vector2.new(60, 60),
        drag = 4,
        acceleration = Vector3.new(0, -70, 0),
        lightEmission = 1,
        lightInfluence = 0,
        brightness = 4,
        orientation = Enum.ParticleOrientation.VelocityParallel,
        squash = SPARK_SQUASH,
    },
    -- огоньки-звёздочки (вторичные, мелкие)
    embers = {
        texture = Config.texture("star"),
        copies = 3,
        lifetime = NumberRange.new(0.3, 0.7),
        speed = NumberRange.new(10, 30),
        size = { { 0, 0.6 }, { 1, 0 } },
        transparency = FADE_LATE,
        color = cseq({ { 0, C.SparkHot }, { 1, C.SparkMid } }),
        spread = Vector2.new(80, 80),
        drag = 3,
        acceleration = Vector3.new(0, -25, 0),
        rotation = NumberRange.new(0, 360),
        rotSpeed = NumberRange.new(-200, 200),
        lightEmission = 1,
        lightInfluence = 0,
        brightness = 2,
    },
    -- пыль/крошка облаком от поверхности (третичные)
    dust = {
        texture = Config.texture("puff"),
        copies = 4,
        lifetime = NumberRange.new(0.6, 1.3),
        speed = NumberRange.new(6, 16),
        size = { { 0, 1.2 }, { 0.3, 2.6 }, { 1, 3.6 } },
        transparency = FADE_SOFT,
        color = ColorSequence.new(C.Sand),
        spread = Vector2.new(70, 70),
        drag = 3,
        acceleration = Vector3.new(0, 2, 0),
        rotation = NumberRange.new(0, 360),
        rotSpeed = NumberRange.new(-40, 40),
        lightEmission = 0.15,
        lightInfluence = 0.35,
    },
    -- пыль, расползающаяся вдоль поверхности кольцом
    dust_ring = {
        texture = Config.texture("puff"),
        copies = 3,
        lifetime = NumberRange.new(0.5, 0.9),
        speed = NumberRange.new(18, 30),
        size = { { 0, 1 }, { 1, 3 } },
        transparency = FADE_SOFT,
        color = ColorSequence.new(C.Sand),
        spread = Vector2.new(88, 88),
        drag = 6,
        rotation = NumberRange.new(0, 360),
        lightEmission = 0.15,
        lightInfluence = 0.35,
    },
    -- плоская ударная волна на поверхности (форма)
    ring_flat = {
        texture = Config.texture("ring"),
        copies = 4,
        lifetime = NumberRange.new(0.3, 0.3),
        speed = NumberRange.new(0.01),
        size = { { 0, 1 }, { 0.25, 6 }, { 1, 9 } },
        transparency = seq({ { 0, 0 }, { 0.5, 0.4 }, { 1, 1 } }),
        color = ColorSequence.new(C.White),
        spread = Vector2.new(0, 0),
        lightEmission = 1,
        lightInfluence = 0,
        brightness = 2,
        orientation = Enum.ParticleOrientation.VelocityPerpendicular,
    },
    -- ударная волна лицом к камере (сильная кость, CRIT)
    ring_cam = {
        texture = Config.texture("ring"),
        copies = 4,
        lifetime = NumberRange.new(0.28, 0.28),
        speed = NumberRange.new(0),
        size = { { 0, 1 }, { 0.3, 7 }, { 1, 10 } },
        transparency = seq({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }),
        color = ColorSequence.new(C.White),
        lightEmission = 1,
        lightInfluence = 0,
        brightness = 2,
        zOffset = 1,
    },
    -- звёзды CRIT / комбо
    stars = {
        texture = Config.texture("star"),
        copies = 3,
        lifetime = NumberRange.new(0.45, 0.8),
        speed = NumberRange.new(18, 42),
        size = { { 0, 0.3 }, { 0.15, 0.9 }, { 1, 0 } },
        transparency = FADE_LATE,
        color = cseq({ { 0, C.CritHot }, { 1, C.Crit } }),
        spread = Vector2.new(180, 180),
        drag = 4,
        rotation = NumberRange.new(0, 360),
        rotSpeed = NumberRange.new(-180, 180),
        lightEmission = 0.6,
        lightInfluence = 0,
        brightness = 1.5,
        zOffset = 1,
    },
    -- капли (вода, мёд): мягкий круг, вытянутый по скорости, падает
    drops = {
        texture = Config.texture("glow"),
        copies = 3,
        lifetime = NumberRange.new(0.4, 0.8),
        speed = NumberRange.new(20, 45),
        size = { { 0, 0.5 }, { 1, 0.25 } },
        transparency = seq({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }),
        color = ColorSequence.new(C.Water),
        spread = Vector2.new(45, 45),
        drag = 1,
        acceleration = Vector3.new(0, -90, 0),
        lightEmission = 0.3,
        lightInfluence = 0.5,
        orientation = Enum.ParticleOrientation.VelocityParallel,
        squash = seq({ { 0, 1.2 }, { 1, 0.6 } }),
    },
    -- дым (тёмный, alpha — не светится), поднимается
    smoke = {
        texture = Config.texture("puff"),
        copies = 4,
        lifetime = NumberRange.new(1.0, 1.8),
        speed = NumberRange.new(3, 8),
        size = { { 0, 1.2 }, { 0.4, 3 }, { 1, 5 } },
        transparency = seq({ { 0, 0.4 }, { 0.2, 0.3 }, { 1, 1 } }),
        color = cseq({ { 0, C.SmokeLight }, { 1, C.Smoke } }),
        spread = Vector2.new(40, 40),
        drag = 1.5,
        acceleration = Vector3.new(0, 7, 0),
        rotation = NumberRange.new(0, 360),
        rotSpeed = NumberRange.new(-30, 30),
        lightEmission = 0,
        lightInfluence = 0.8,
    },
    -- огненный шар (взрыв детали): ядро → оранжевый → тёмный
    fireball = {
        texture = Config.texture("flame"),
        copies = 3,
        lifetime = NumberRange.new(0.25, 0.45),
        speed = NumberRange.new(4, 12),
        size = { { 0, 1.5 }, { 0.3, 3 }, { 1, 1 } },
        transparency = FADE_LATE,
        color = cseq({ { 0, C.FireHot }, { 0.4, C.Fire }, { 1, C.SparkEnd } }),
        spread = Vector2.new(180, 180),
        drag = 2,
        acceleration = Vector3.new(0, 10, 0),
        rotation = NumberRange.new(0, 360),
        lightEmission = 1,
        lightInfluence = 0,
        brightness = 3,
        zOffset = 1.5, -- огонь рисуется перед своим дымом
    },
    -- полосы скорости (ускоритель): вытянутые черты вдоль направления
    streaks = {
        texture = Config.texture("glow"),
        copies = 3,
        lifetime = NumberRange.new(0.2, 0.35),
        speed = NumberRange.new(60, 110),
        size = { { 0, 0.35 }, { 1, 0 } },
        transparency = seq({ { 0, 0.1 }, { 1, 1 } }),
        color = cseq({ { 0, C.White }, { 1, C.Boost } }),
        spread = Vector2.new(10, 10),
        lightEmission = 1,
        lightInfluence = 0,
        brightness = 2,
        orientation = Enum.ParticleOrientation.VelocityParallel,
        squash = seq({ { 0, 3 }, { 1, 2 } }),
    },
}

local Emitters = {}
Emitters.Presets = Presets
Emitters.seq = seq
Emitters.cseq = cseq

local bank: { [string]: { slots: { Slot }, next: number } } = {}

local function scaledSize(points: { { number } }, k: number): NumberSequence
    local out = {}
    for _, p in points do
        table.insert(out, { p[1], p[2] * k, (p[3] or 0) * k })
    end
    return seq(out)
end

local function build(name: string, preset: Preset): Slot
    local att = Instance.new("Attachment")
    att.Name = name
    local em = Instance.new("ParticleEmitter")
    em.Name = name
    em.Enabled = false
    em.Rate = 0
    em.Texture = preset.texture
    em.Lifetime = preset.lifetime
    em.Speed = preset.speed
    em.Size = scaledSize(preset.size, 1)
    em.Transparency = preset.transparency
    em.Color = preset.color
    em.SpreadAngle = preset.spread or Vector2.new(0, 0)
    em.Drag = preset.drag or 0
    em.Acceleration = preset.acceleration or Vector3.zero
    em.LightEmission = preset.lightEmission or 0
    em.LightInfluence = preset.lightInfluence or 0
    em.Brightness = preset.brightness or 1
    em.Rotation = preset.rotation or NumberRange.new(0)
    em.RotSpeed = preset.rotSpeed or NumberRange.new(0)
    em.Orientation = preset.orientation or Enum.ParticleOrientation.FacingCamera
    em.Squash = preset.squash or NumberSequence.new(0)
    em.ZOffset = preset.zOffset or 0
    em.EmissionDirection = Enum.NormalId.Top
    em.LockedToPart = false
    if preset.shape then
        em.Shape = preset.shape
        em.ShapeStyle = preset.shapeStyle or Enum.ParticleEmitterShapeStyle.Volume
        em.ShapeInOut = preset.shapeInOut or Enum.ParticleEmitterShapeInOut.Outward
    end
    em.Parent = att
    att.Parent = Host.anchor()
    return { att = att, em = em, size = preset.size, lastScale = 1, lastColor = nil }
end

local function entry(name: string): { slots: { Slot }, next: number }
    local found = bank[name]
    if found then
        return found
    end
    local preset = Presets[name]
    assert(preset, `VFX: нет пресета {name}`)
    local slots = {}
    for i = 1, preset.copies or 3 do
        table.insert(slots, build(name, preset))
        local _ = i
    end
    local e = { slots = slots, next = 1 }
    bank[name] = e
    return e
end

export type EmitOpts = {
    count: number,
    scale: number?, -- размер частиц
    speed: number?, -- множитель скорости
    color: ColorSequence?,
    priority: number?, -- 1 — не резать до нуля
    spread: Vector2?,
}

-- Выпустить частицы пресета в точке cf (ось Y cf = направление выброса).
function Emitters.emit(name: string, cf: CFrame, opts: EmitOpts): number
    local n = Quality.count(opts.count, opts.priority)
    if n <= 0 then
        return 0
    end
    local e = entry(name)
    local slot = e.slots[e.next]
    e.next = e.next % #e.slots + 1
    local preset = Presets[name]
    local k = opts.scale or 1
    if math.abs(k - slot.lastScale) > 0.02 then
        slot.em.Size = scaledSize(slot.size, k)
        slot.lastScale = k
    end
    local color = opts.color or preset.color
    if color ~= slot.lastColor then
        slot.em.Color = color
        slot.lastColor = color
    end
    local sm = opts.speed or 1
    slot.em.Speed = NumberRange.new(preset.speed.Min * sm, preset.speed.Max * sm)
    slot.em.SpreadAngle = opts.spread or preset.spread or Vector2.new(0, 0)
    slot.att.WorldCFrame = cf
    slot.em:Emit(n)
    return n
end

-- Прогрев: создать все пресеты и выпустить по одной частице далеко внизу (компиляция без фриза в бою).
function Emitters.prewarm()
    local far = CFrame.new(0, -5000, 0)
    for name in Presets do
        local e = entry(name)
        for _, slot in e.slots do
            slot.att.WorldCFrame = far
            slot.em:Emit(1)
        end
    end
end

return Emitters
