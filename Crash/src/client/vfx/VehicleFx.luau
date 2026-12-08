--!strict
-- VFX машин «Crash» v2 «individual» (зона VFX-агента). НЕ мутации и НЕ похоже на мутации:
--   никаких эмблем/мандал на полу, колец, столбов света, прожекторов, аур/glow-оболочек, «сердцебиений».
--   У КАЖДОЙ машины свой эффект, придуманный под модель: он вылетает из её собственных деталей и рассказывает
--   её историю (тележка — ценники и скрип колеса, газонокосилка — трава из выброса, ванна — пена и утка…).
--   Редкость = насыщенность и громкость этого индивидуального эффекта, а не общие слои.
-- API (без изменений):
--   VehicleFx.apply(vehicle, opts?) -> boolean   -- построить (редкость: атрибут Rarity; эффект: по имени модели)
--   VehicleFx.clear(vehicle)                      -- убрать
--   VehicleFx.burst(vehicle)                      -- «машина открыта»: тематический выплеск того же эффекта (без apply тоже)
--   VehicleFx.stats(vehicle), VehicleFx.signature(vehicle), VehicleFx.startShowcase(animate?)
--   opts = { parent: Instance?, animate: boolean? } (parent по умолчанию Workspace.VfxLocal; модель НЕ трогаем)
-- Совместимость с Mutations: мы не трогаем землю и вертикаль вообще; при атрибуте Mutation частоты x0.7,
--   смена Mutation перестраивает эффект (порядок вызовов неважен).
-- Детали модели читаются в момент apply по точным именам; нет детали — запасная точка по габаритам.
-- Анимация — общий цикл Mutations (addTicker): BulkMoveTo, cull по дистанции, Low = 20 Гц, частоты x0.5, без света.
-- Отчёт: docs/reports/vfx-vehicles.md (раздел «v2 individual»).

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Host = require(script.Parent.Host)
local Mutations = require(script.Parent.Mutations)
local Quality = require(script.Parent.Quality)

local VehicleFx = {}

local FX_NAME = "VehicleFX"
local CULL_DIST = 320
local NEAR_DIST = 140

type Mover = { part: BasePart, rel: (number) -> CFrame }
type Pulse = { every: number, jitter: number, nextAt: number, fn: (boolean) -> (), n: number }
type State = {
    model: Model,
    rarity: string,
    sig: string?,
    folder: Folder,
    body: BasePart,
    tweens: { Tween },
    toggles: { Instance },
    movers: { Mover },
    pulses: { Pulse },
    conns: { RBXScriptConnection },
    active: boolean,
    acc: number,
    animate: boolean,
    parent: Instance,
    mutated: boolean,
}
type Ctx = {
    st: State,
    folder: Folder,
    mount: BasePart,
    body: BasePart,
    floorY: number,
    topY: number,
    center: Vector3,
    size: Vector3,
    footprint: number,
    H: number,
    low: boolean,
    ks: number, -- rate multiplier (Low x0.5, mutated x0.7)
    model: Model,
    lights: number,
    reveal: boolean, -- building for burst(): no movers/props
}

local states: { [Model]: State } = {}

-- ===== helpers =====
local C = Color3.fromRGB
local function seq(points: { any }): ColorSequence
    local kps = {}
    for _, p in points do
        table.insert(kps, ColorSequenceKeypoint.new(p[1], p[2]))
    end
    return ColorSequence.new(kps)
end
local function nseq(points: { any }): NumberSequence
    local kps = {}
    for _, p in points do
        table.insert(kps, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
    end
    return NumberSequence.new(kps)
end
local function solid(c: Color3): ColorSequence
    return ColorSequence.new(c)
end
local function rid(n: number): string
    return "rbxassetid://" .. tostring(n)
end

-- Same Creator Store pack as Mutations / CaseFx + engine built-ins (no default squares/dots).
local TEX = {
    hexagon = rid(3113323162), -- flat scrap / tag / leaf / sprinkle (squashed + flutter)
    ringGlow = rid(1266170131), -- bubble
    glint = rid(14198353638), -- big soft 4-point glint
    glintSharp = rid(11815755770), -- sharp 4-point star (sparks, twinkles)
    star5 = rid(12362732821), -- solid star (jingle / bell ding)
    beamSoft = rid(15270335786),
    dashRing = rid(9563796105),
    streak = rid(14191603094), -- long streak (feathers, intake air)
    lightning = rid(1277447946),
    glow = rid(867619398), -- soft ball (lamp glow, drops)
    fire = "rbxasset://textures/particles/fire_main.dds",
    smoke = "rbxasset://textures/particles/smoke_main.dds",
}

local P = {
    white = C(255, 255, 255),
    silver = C(225, 230, 238),
    gold = C(255, 195, 60),
    goldHi = C(255, 242, 190),
    amber = C(255, 150, 30),
    lavaHi = C(255, 232, 150),
    lava = C(255, 135, 35),
    crimson = C(225, 25, 50),
    blood = C(90, 8, 20),
    red = C(255, 35, 45),
    blue = C(40, 110, 255),
    emerald = C(25, 212, 122),
    emeraldHi = C(170, 255, 210),
    smokeDark = C(55, 52, 50),
    smokeMid = C(120, 116, 112),
    smokeLight = C(200, 196, 190),
    ghost = C(170, 255, 225),
    ghostHi = C(235, 255, 248),
    cyan = C(80, 230, 255),
    magenta = C(255, 60, 200),
    violet = C(150, 70, 255),
    ink = C(45, 20, 75),
    inkDark = C(15, 8, 28),
    water = C(170, 225, 255),
    grass = C(95, 190, 50),
    grassHi = C(170, 235, 90),
    dirt = C(120, 82, 50),
    sand = C(225, 196, 140),
    paper = C(245, 242, 232),
    slime = C(140, 220, 60),
}

local FLAME = seq({
    { 0, C(255, 250, 220) },
    { 0.2, C(255, 205, 90) },
    { 0.55, C(255, 110, 30) },
    { 1, C(140, 25, 10) },
})
local NITRO =
    seq({ { 0, P.white }, { 0.25, P.cyan }, { 0.6, C(60, 110, 255) }, { 1, C(110, 40, 200) } })
local EMBER = seq({ { 0, P.lavaHi }, { 0.3, P.lava }, { 0.75, P.crimson }, { 1, P.blood } })
local SMOKE = seq({ { 0, P.smokeMid }, { 1, P.smokeDark } })
local FLUTTER =
    nseq({ { 0, 0 }, { 0.2, 0.75 }, { 0.4, -0.6 }, { 0.6, 0.75 }, { 0.8, -0.6 }, { 1, 0 } })

local function isLow(): boolean
    local ok, tier = pcall(Quality.tier)
    return ok and tier == "Low"
end

local function weld(a: BasePart, b: BasePart)
    local w = Instance.new("WeldConstraint")
    w.Part0 = a
    w.Part1 = b
    w.Parent = a
end

local function attach(parent: Instance, name: string, pos: Vector3, up: Vector3?): Attachment
    local a = Instance.new("Attachment")
    a.Name = name
    if up then
        a.CFrame = Host.alignY(pos, up)
    else
        a.Position = pos
    end
    a.Parent = parent
    return a
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
    local e = Instance.new("ParticleEmitter")
    e.LightInfluence = 0
    e.LightEmission = 1
    e.Brightness = 1.5
    e.ZOffset = 0.5
    e.Rate = 0
    for k, v in props do
        (e :: any)[k] = v
    end
    e.Parent = parent
    return e
end

local function beam(a0: Attachment, a1: Attachment, props: { [string]: any }): Beam
    local b = Instance.new("Beam")
    b.Attachment0 = a0
    b.Attachment1 = a1
    b.LightEmission = 1
    b.LightInfluence = 0
    b.FaceCamera = true
    b.Segments = 12
    b.TextureMode = Enum.TextureMode.Wrap
    for k, v in props do
        (b :: any)[k] = v
    end
    b.Parent = a0.Parent
    return b
end

local function emit(e: ParticleEmitter?, n: number, low: boolean)
    if e and e.Parent then
        e:Emit(if low then math.max(1, math.floor(n / 2)) else n)
    end
end

local function surge(e: ParticleEmitter?, mult: number, t: number)
    if not (e and e.Parent) then
        return
    end
    local base = e:GetAttribute("BaseRate")
    if typeof(base) ~= "number" then
        base = e.Rate
        e:SetAttribute("BaseRate", base)
    end
    e.Rate = (base :: number) * mult
    task.delay(t, function()
        if e.Parent then
            e.Rate = base :: number
        end
    end)
end

-- ===== part lookup (exact names, priority order: first name that exists wins) =====
local function pickParts(c: Ctx, names: { string }, limit: number?): { BasePart }
    for _, n in names do
        local out = {}
        for _, d in c.model:GetDescendants() do
            if d:IsA("BasePart") and d.Name == n then
                table.insert(out, d)
            end
        end
        if #out > 0 then
            if limit and #out > limit then
                local kept = {}
                for i = 1, limit do
                    table.insert(kept, out[math.floor((i - 1) * #out / limit) + 1])
                end
                return kept
            end
            return out
        end
    end
    return {}
end
local function rel(c: Ctx, p: BasePart): Vector3
    return c.body.CFrame:PointToObjectSpace(p.Position)
end
local function pick(c: Ctx, names: { string }, limit: number?): { Vector3 }
    local out = {}
    for _, p in pickParts(c, names, limit) do
        table.insert(out, rel(c, p))
    end
    return out
end
local function one(c: Ctx, names: { string }, fb: Vector3): Vector3
    local pts = pick(c, names, 1)
    return if #pts > 0 then pts[1] else fb
end
local function orFallback(pts: { Vector3 }, fb: { Vector3 }): { Vector3 }
    return if #pts > 0 then pts else fb
end
-- bbox helpers (body space; forward = -Z, rear = +Z)
local function topPt(c: Ctx): Vector3
    return Vector3.new(c.center.X, c.topY, c.center.Z)
end
local function rearPts(c: Ctx, n: number): { Vector3 }
    local z = c.center.Z + c.size.Z * 0.48
    local y = c.floorY + math.min(1.2, c.H * 0.25)
    if n == 1 then
        return { Vector3.new(c.center.X, y, z) }
    end
    return {
        Vector3.new(c.center.X - c.size.X * 0.22, y, z),
        Vector3.new(c.center.X + c.size.X * 0.22, y, z),
    }
end
local function sortX(pts: { Vector3 }): { Vector3 }
    table.sort(pts, function(a, b)
        return a.X < b.X
    end)
    return pts
end

-- wheels: positions + radius (Debris_Wheel* parts; fallback = 4 bbox corners)
type Wheel = { pos: Vector3, r: number, rear: boolean, side: number }
local function wheels(c: Ctx): { Wheel }
    local out: { Wheel } = {}
    for _, d in c.model:GetDescendants() do
        if d:IsA("BasePart") and string.sub(d.Name, 1, 12) == "Debris_Wheel" then
            local p = rel(c, d)
            local r = math.max(d.Size.Y, d.Size.Z, d.Size.X) / 2
            table.insert(out, {
                pos = p,
                r = math.min(r, c.H * 0.4),
                rear = p.Z > c.center.Z,
                side = if p.X > c.center.X + 0.2 then 1 elseif p.X < c.center.X - 0.2 then -1 else 0,
            })
        end
    end
    if #out == 0 then
        for _, sx in { -1, 1 } do
            for _, sz in { -1, 1 } do
                table.insert(out, {
                    pos = Vector3.new(
                        c.center.X + sx * c.size.X * 0.4,
                        c.floorY + 0.8,
                        c.center.Z + sz * c.size.Z * 0.35
                    ),
                    r = 0.8,
                    rear = sz > 0,
                    side = sx,
                })
            end
        end
    end
    return out
end
local function rearWheels(c: Ctx): { Wheel }
    local out = {}
    for _, w in wheels(c) do
        if w.rear then
            table.insert(out, w)
        end
    end
    return out
end

local function addPulse(
    c: Ctx,
    every: number,
    jitter: number,
    first: number,
    n: number,
    fn: (boolean) -> ()
)
    table.insert(c.st.pulses, { every = every, jitter = jitter, nextAt = first, fn = fn, n = n })
end
local function addMover(c: Ctx, part: BasePart, f: (number) -> CFrame)
    table.insert(c.st.movers, { part = part, rel = f })
end

local function lightAt(
    c: Ctx,
    at: Attachment,
    color: Color3,
    range: number,
    base: number
): PointLight?
    if c.low or c.lights >= 2 then
        return nil
    end
    c.lights += 1
    local l = Instance.new("PointLight")
    l.Color = color
    l.Range = range
    l.Brightness = base
    l.Shadows = false
    l.Parent = at
    return l
end
local function lightPulse(l: PointLight?, base: number, peak: number, t: number)
    if l and l.Parent then
        l.Brightness = peak
        TweenService:Create(l, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Brightness = base,
        }):Play()
    end
end

-- invisible welded volume that copies a model part (emit FROM the part's own shape)
local function volOn(c: Ctx, name: string, part: BasePart, scale: Vector3?): BasePart
    local p = Host.part(name)
    p.Anchored = false
    p.Massless = true
    p.Locked = false
    p.Size = part.Size * (scale or Vector3.one)
    p.CFrame = part.CFrame
    p.Parent = c.folder
    weld(p, c.mount)
    return p
end
local function volAt(c: Ctx, name: string, pos: Vector3, size: Vector3): BasePart
    local p = Host.part(name)
    p.Anchored = false
    p.Massless = true
    p.Locked = false
    p.Size = size
    p.CFrame = c.body.CFrame * CFrame.new(pos)
    p.Parent = c.folder
    weld(p, c.mount)
    return p
end

-- ===== emitter kit (all model-anchored, small, themed) =====
-- flat things that flutter: paper, tags, leaves, grass, petals, sprinkles (lit, not glowing)
local function scraps(c: Ctx, parent: Instance, o: { [string]: any }): ParticleEmitter
    local s = (o.size or 0.3) * 1.7 -- toy scale: read clearly at showcase distance
    return emitter(parent, {
        Name = o.name or "Scraps",
        Texture = o.tex or TEX.hexagon,
        Color = o.color,
        LightEmission = o.le or 0,
        LightInfluence = 0.55,
        Brightness = o.bright or 1.6,
        Size = nseq({ { 0, s * 0.6 }, { 0.1, s, s * 0.3 }, { 0.85, s }, { 1, 0 } }),
        Squash = o.squash or FLUTTER,
        Transparency = nseq({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
        Lifetime = o.life or NumberRange.new(1.6, 2.4),
        Rate = (o.rate or 0) * c.ks,
        Speed = o.speed or NumberRange.new(2, 4),
        SpreadAngle = o.spread or Vector2.new(30, 30),
        Acceleration = o.acc or Vector3.new(0, -7, 0),
        Drag = o.drag or 1.6,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = o.rot or NumberRange.new(-260, 260),
        ZOffset = o.z or 0.6,
    })
end

-- falling drops (water, lava, slime, ice cream, mud): stretched balls with gravity
local function drops(c: Ctx, parent: Instance, o: { [string]: any }): ParticleEmitter
    local s = (o.size or 0.22) * 1.5
    return emitter(parent, {
        Name = o.name or "Drops",
        Texture = TEX.glow,
        Color = o.color,
        LightEmission = o.le or 0.25,
        LightInfluence = o.li or 0.3,
        Brightness = o.bright or 1.6,
        Size = nseq({ { 0, s * 0.5 }, { 0.25, s }, { 1, s * 0.7 } }),
        Squash = nseq({ { 0, 0 }, { 0.3, 0.5 }, { 1, 0.9 } }),
        Transparency = nseq({ { 0, 0.05 }, { 0.85, 0.1 }, { 1, 1 } }),
        Lifetime = o.life or NumberRange.new(0.5, 0.7),
        Rate = (o.rate or 0) * c.ks,
        Speed = o.speed or NumberRange.new(0.1, 0.5),
        SpreadAngle = o.spread or Vector2.new(10, 10),
        Acceleration = o.acc or Vector3.new(0, -30, 0),
        ZOffset = 0.8,
    })
end

-- twinkles on a surface / volume (chrome glints, jewels, sparkles)
local function twinkle(c: Ctx, parent: Instance, o: { [string]: any }): ParticleEmitter
    local s = (o.size or 0.5) * 1.35
    return emitter(parent, {
        Name = o.name or "Twinkle",
        Texture = o.tex or TEX.glintSharp,
        Color = o.color,
        LightEmission = o.le or 0.6,
        Brightness = o.bright or 2,
        Size = nseq({ { 0, 0 }, { 0.35, s, s * 0.2 }, { 1, 0 } }),
        Lifetime = o.life or NumberRange.new(0.45, 0.7),
        Rate = (o.rate or 0) * c.ks,
        Speed = o.speed or NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        RotSpeed = o.rot or NumberRange.new(-90, 90),
        LockedToPart = o.locked ~= false,
        Acceleration = o.acc or Vector3.zero,
        ZOffset = o.z or 1.2,
    })
end

-- small lamp glow sitting ON a lamp part (never a body-sized shell)
local function lamp(
    c: Ctx,
    at: Attachment,
    color: ColorSequence,
    size: number,
    alpha: number,
    rate: number?
): ParticleEmitter
    return emitter(at, {
        Name = "Lamp",
        Texture = TEX.glow,
        Color = color,
        LightEmission = 0.8,
        Size = nseq({ { 0, size * 0.8 }, { 0.5, size }, { 1, size * 0.8 } }),
        Transparency = nseq({ { 0, 1 }, { 0.3, alpha }, { 0.7, alpha }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.9),
        Rate = (rate or 1.8) * (if c.low then 0.5 else 1),
        Speed = NumberRange.new(0),
        LockedToPart = true,
        ZOffset = 1,
    })
end

-- one-shot flash on a lamp (strobes, blinkers): Rate 0, Emit(1) from a pulse
local function blinker(
    _c: Ctx,
    at: Attachment,
    color: ColorSequence,
    size: number,
    life: number
): ParticleEmitter
    return emitter(at, {
        Name = "Blink",
        Texture = TEX.glow,
        Color = color,
        LightEmission = 1,
        Brightness = 2.2,
        Size = nseq({ { 0, size * 0.7 }, { 0.3, size }, { 1, size * 0.6 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(life),
        Speed = NumberRange.new(0),
        LockedToPart = true,
        ZOffset = 1.5,
    })
end

local function flameAt(
    c: Ctx,
    name: string,
    pos: Vector3,
    dir: Vector3,
    scale: number,
    color: ColorSequence?,
    rate: number?
): (Attachment, ParticleEmitter)
    local at = attach(c.mount, name, pos, dir)
    local e = emitter(at, {
        Name = "Flame",
        Texture = TEX.fire,
        Color = color or FLAME,
        -- x1.5 + low LightEmission: fire must read as solid colour on the bright daylight pads
        Size = nseq({ { 0, 1.05 * scale }, { 0.35, 1.5 * scale, 0.2 * scale }, { 1, 0.2 * scale } }),
        Transparency = nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.2, 0.32),
        LightEmission = 0.35,
        Rate = (rate or 0) * c.ks,
        Speed = NumberRange.new(5 * scale, 8 * scale),
        SpreadAngle = Vector2.new(8, 8),
        Drag = 3,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-180, 180),
        Brightness = 3,
        ZOffset = 0.8,
    })
    return at, e
end

local function smokeAt(
    c: Ctx,
    at: Attachment,
    color: ColorSequence,
    rate: number,
    scale: number,
    speed: number?
): ParticleEmitter
    return emitter(at, {
        Name = "Smoke",
        Texture = TEX.smoke,
        Color = color,
        LightEmission = 0,
        LightInfluence = 0.75,
        Brightness = 1,
        Size = nseq({ { 0, 0.45 * scale }, { 1, 2 * scale } }),
        Transparency = nseq({ { 0, 1 }, { 0.12, 0.55 }, { 0.6, 0.75 }, { 1, 1 } }),
        Lifetime = NumberRange.new(1.2, 1.7),
        Rate = rate * c.ks,
        Speed = NumberRange.new((speed or 2.5) * 0.7, speed or 2.5),
        SpreadAngle = Vector2.new(10, 10),
        Acceleration = Vector3.new(0.3, 0.8, 0.6),
        Drag = 0.8,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-30, 30),
        ZOffset = 0.2,
    })
end

-- heat haze: near-invisible warm shimmer (alpha, not additive) over a hot part
local function haze(
    c: Ctx,
    at: Attachment,
    scale: number,
    rate: number,
    speed: number?
): ParticleEmitter
    return emitter(at, {
        Name = "Haze",
        Texture = TEX.smoke,
        Color = solid(C(255, 238, 215)),
        LightEmission = 0.15,
        LightInfluence = 0.2,
        Brightness = 1,
        Size = nseq({ { 0, 0.4 * scale }, { 1, 1.6 * scale } }),
        Transparency = nseq({ { 0, 1 }, { 0.2, 0.86 }, { 0.7, 0.9 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.6, 0.9),
        Rate = rate * c.ks,
        Speed = NumberRange.new((speed or 3) * 0.7, speed or 3),
        SpreadAngle = Vector2.new(12, 12),
        Acceleration = Vector3.new(0, 2.5, 0),
        Drag = 1.2,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-90, 90),
        ZOffset = 0.3,
    })
end

local function sparksAt(
    _c: Ctx,
    at: Attachment,
    color: ColorSequence?,
    size: number?
): ParticleEmitter
    return emitter(at, {
        Name = "Sparks",
        Texture = TEX.glintSharp,
        Color = color or seq({ { 0, P.lavaHi }, { 1, P.lava } }),
        Size = nseq({ { 0, (size or 0.3) * 1.4 }, { 1, 0 } }),
        Squash = nseq({ { 0, 0.6 }, { 1, 0.2 } }),
        Orientation = Enum.ParticleOrientation.VelocityParallel,
        Lifetime = NumberRange.new(0.25, 0.45),
        Speed = NumberRange.new(7, 12),
        SpreadAngle = Vector2.new(30, 30),
        Acceleration = Vector3.new(0, -24, 0),
        Drag = 2,
        ZOffset = 1.5,
    })
end

local function popAt(at: Attachment, color: ColorSequence, size: number): ParticleEmitter
    return emitter(at, {
        Name = "Pop",
        Texture = TEX.glint,
        Color = color,
        Size = nseq({ { 0, size * 0.25 }, { 0.25, size }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.16),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        LockedToPart = true,
        ZOffset = 2,
    })
end

local function bubblesAt(
    c: Ctx,
    parent: Instance,
    rate: number,
    size: number?,
    color: ColorSequence?
): ParticleEmitter
    local s = (size or 0.35) * 1.6
    return emitter(parent, {
        Name = "Bubbles",
        Texture = TEX.ringGlow,
        Color = color or seq({ { 0, P.white }, { 1, P.water } }),
        LightEmission = 0.5,
        Size = nseq({ { 0, s * 0.3 }, { 0.3, s, s * 0.3 }, { 0.9, s * 1.1 }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0.15 }, { 0.85, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(1.3, 2),
        Rate = rate * c.ks,
        Speed = NumberRange.new(1, 2.2),
        SpreadAngle = Vector2.new(30, 30),
        Acceleration = Vector3.new(0, 1.2, 0),
        Drag = 0.8,
        ZOffset = 1,
    })
end

local function wispsAt(
    c: Ctx,
    at: Attachment,
    color: ColorSequence,
    rate: number,
    scale: number,
    le: number?
): ParticleEmitter
    return emitter(at, {
        Name = "Wisps",
        Texture = TEX.smoke,
        Color = color,
        LightEmission = le or 0.5,
        Brightness = 1.3,
        Size = nseq({ { 0, 0.35 * scale }, { 0.5, 1.2 * scale }, { 1, 1.7 * scale } }),
        Transparency = nseq({ { 0, 1 }, { 0.2, 0.45 }, { 0.6, 0.62 }, { 1, 1 } }),
        Lifetime = NumberRange.new(1.8, 2.5),
        Rate = rate * c.ks,
        Speed = NumberRange.new(0.8, 1.6),
        SpreadAngle = Vector2.new(20, 20),
        Acceleration = Vector3.new(0.4, 0.8, 0.3),
        Drag = 0.5,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-60, 60),
        ZOffset = 0.6,
    })
end

-- exhaust with backfire: smoke puff + pop + sparks + flame surge (pulse)
type Backfire = {
    at: Attachment,
    pop: ParticleEmitter,
    sparks: ParticleEmitter,
    puff: ParticleEmitter,
    flame: ParticleEmitter?,
}
local function backfireKit(c: Ctx, at: Attachment, flame: ParticleEmitter?, hot: Color3?): Backfire
    local pop = popAt(at, seq({ { 0, P.white }, { 0.4, hot or P.lava }, { 1, P.crimson } }), 1.8)
    local sparks = sparksAt(c, at, seq({ { 0, P.lavaHi }, { 1, hot or P.lava } }), 0.3)
    local puff = smokeAt(c, at, SMOKE, 0, 0.8, 3)
    puff.Name = "Puff"
    return { at = at, pop = pop, sparks = sparks, puff = puff, flame = flame }
end
local function fireBackfire(b: Backfire, low: boolean)
    emit(b.pop, 1, false)
    emit(b.sparks, 5, low)
    emit(b.puff, 2, low)
    surge(b.flame, 3, 0.25)
end
local function exitDir(c: Ctx, p: Vector3): Vector3
    if p.Y > c.floorY + c.H * 0.62 then
        return Vector3.new(0, 1, 0.25).Unit
    end
    local sx = if p.X > c.center.X + 0.3 then 1 elseif p.X < c.center.X - 0.3 then -1 else 0
    return Vector3.new(sx * 0.2, 0.18, 1).Unit
end

-- plain exhaust: little smoke puffs + optional cough (Common/Uncommon/Rare charm)
local function exhaustPuff(
    c: Ctx,
    names: { string },
    rate: number,
    scale: number,
    color: ColorSequence?,
    cough: number?
): { Attachment }
    local pts = orFallback(pick(c, names, 2), rearPts(c, 1))
    local ats = {}
    local puffs = {}
    for i, p in pts do
        local at = attach(c.mount, "Exhaust" .. i, p, exitDir(c, p))
        local e = smokeAt(
            c,
            at,
            color or seq({ { 0, P.smokeLight }, { 1, P.smokeMid } }),
            rate / #pts,
            scale,
            2
        )
        table.insert(ats, at)
        table.insert(puffs, e)
    end
    if cough then
        addPulse(c, cough, cough * 0.3, 1 + math.random(), 3, function(low)
            emit(puffs[math.random(#puffs)], 3, low)
        end)
    end
    return ats
end

local function exhaustFlames(
    c: Ctx,
    names: { string },
    limit: number,
    scale: number,
    every: number,
    color: ColorSequence?,
    hot: Color3?,
    rate: number?
): { Backfire }
    local pts = orFallback(pick(c, names, limit), rearPts(c, 2))
    local kits: { Backfire } = {}
    for i, p in pts do
        local at, fl = flameAt(c, "Pipe" .. i, p, exitDir(c, p), scale, color, rate or 5)
        table.insert(kits, backfireKit(c, at, fl, hot))
    end
    addPulse(c, every, every * 0.4, 1 + math.random(), 16, function(low)
        fireBackfire(kits[math.random(#kits)], low)
        task.delay(0.12, function()
            fireBackfire(kits[math.random(#kits)], low)
        end)
    end)
    return kits
end

-- flies: tiny dark parts buzzing on Lissajous loops (0 particles)
local function flies(c: Ctx, around: Vector3, n: number, radius: number)
    if c.reveal then
        return
    end
    n = if c.low then math.max(1, math.floor(n / 2)) else n
    for i = 1, n do
        local f = Host.part("Fly")
        f.Shape = Enum.PartType.Ball
        f.Size = Vector3.new(0.3, 0.3, 0.3)
        f.Color = C(25, 25, 25)
        f.Material = Enum.Material.SmoothPlastic
        f.Transparency = 0
        f.Locked = false
        f.Parent = c.folder
        local wing = Host.part("Wings")
        wing.Size = Vector3.new(0.42, 0.02, 0.14)
        wing.Color = C(220, 235, 240)
        wing.Material = Enum.Material.Glass
        wing.Transparency = 0.4
        wing.Locked = false
        wing.Parent = c.folder
        local ph = i * 2.1
        local sp = 1.6 + i * 0.37
        local function at(t: number): Vector3
            return around
                + Vector3.new(
                    math.sin(t * sp * 1.3 + ph) * radius,
                    math.sin(t * sp * 2.1 + ph * 0.5) * radius * 0.35 + radius * 0.3,
                    math.cos(t * sp + ph) * radius
                )
        end
        addMover(c, f, function(t)
            return CFrame.new(at(t))
        end)
        addMover(c, wing, function(t)
            return CFrame.new(at(t) + Vector3.new(0, 0.08, 0))
                * CFrame.Angles(0, t * 3, math.sin(t * 60) * 0.5)
        end)
    end
end

-- neon comet orbiting a wheel rim (Trail on a moving part; 0 particles)
local function wheelComet(c: Ctx, w: Wheel, color: ColorSequence, phase: number, speed: number)
    if c.reveal then
        return
    end
    local p = Host.part("WheelComet")
    p.Locked = false
    p.Parent = c.folder
    local a0 = attach(p, "T0", Vector3.new(0, 0, 0))
    local a1 = attach(p, "T1", Vector3.new(0, -0.3, 0))
    local t = Instance.new("Trail")
    t.Attachment0 = a0
    t.Attachment1 = a1
    t.Color = color
    t.LightEmission = 1
    t.LightInfluence = 0
    t.Lifetime = 0.3
    t.MinLength = 0.05
    t.FaceCamera = false
    t.Transparency = nseq({ { 0, 0 }, { 0.6, 0.5 }, { 1, 1 } })
    t.WidthScale = nseq({ { 0, 1 }, { 1, 0.2 } })
    t.Parent = p
    local r = w.r * 1.02
    local side = if w.side ~= 0 then w.side else 1
    local hub = w.pos + Vector3.new(side * 0.15, 0, 0)
    addMover(c, p, function(time)
        return CFrame.new(hub) * CFrame.Angles(-(time * speed) + phase, 0, 0) * CFrame.new(0, r, 0)
    end)
end

-- ===== INDIVIDUAL EFFECTS (by model name) =====
-- tier richness is authored per vehicle. color = reveal tint.
type Def = { color: Color3, build: (Ctx) -> () }
local DEF: { [string]: Def } = {}

-- ---------- Junk Crate (Common): small, charming, ≤15 ----------
DEF.ShoppingCart = {
    color = C(255, 230, 120),
    build = function(c)
        -- price tags + receipt slips flutter off the sale sign
        local sign = one(c, { "AdBoard", "Debris_SaleSign" }, topPt(c))
        scraps(c, attach(c.mount, "Tags", sign, Vector3.new(0, 1, 0.4)), {
            name = "PriceTags",
            color = seq({ { 0, C(255, 220, 60) }, { 0.5, P.paper }, { 1, C(255, 120, 90) } }),
            size = 0.32,
            rate = 0.45,
            life = NumberRange.new(2.2, 2.8),
            speed = NumberRange.new(1.5, 2.6),
            spread = Vector2.new(40, 40),
            acc = Vector3.new(0, -3.2, 0.6),
        })
        -- wheel squeak: a caster sparks + a tiny white "squeak" star
        local kits = {}
        for i, w in wheels(c) do
            local a = attach(
                c.mount,
                "Squeak" .. i,
                w.pos - Vector3.new(0, w.r * 0.8, 0),
                Vector3.new(w.side * 0.5, 0.6, 0.6)
            )
            table.insert(kits, {
                s = sparksAt(c, a, seq({ { 0, P.white }, { 1, P.goldHi } }), 0.22),
                p = popAt(a, solid(P.white), 0.9),
            })
        end
        addPulse(c, 2.8, 0.8, 1.4, 5, function(low)
            local k = kits[math.random(#kits)]
            emit(k.s, 4, low)
            emit(k.p, 1, false)
        end)
        -- bike light blinks
        local bl = pick(c, { "BikeLight" }, 1)
        if #bl > 0 then
            local b = blinker(
                c,
                attach(c.mount, "BikeLight", bl[1]),
                seq({ { 0, P.white }, { 1, C(255, 80, 60) } }),
                0.9,
                0.3
            )
            addPulse(c, 1.1, 0, 0.5, 1, function()
                emit(b, 1, false)
            end)
        end
    end,
}

DEF.LawnMower = {
    color = P.grassHi,
    build = function(c)
        -- grass clippings spray out of the side chute
        local chute = pickParts(c, { "Chute" }, 1)[1]
        local deck = one(c, { "Deck" }, Vector3.new(c.center.X, c.floorY + 0.6, c.center.Z))
        local cp = if chute then rel(c, chute) else deck + Vector3.new(c.size.X * 0.45, 0, 0)
        local out = Vector3.new(cp.X - deck.X, 0, cp.Z - deck.Z)
        out = if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis
        local spray = scraps(c, attach(c.mount, "Chute", cp, out + Vector3.new(0, 0.55, 0)), {
            name = "Clippings",
            color = seq({ { 0, P.grassHi }, { 1, P.grass } }),
            size = 0.2,
            squash = nseq({ { 0, 0.6 }, { 0.5, -0.4 }, { 1, 0.6 } }),
            rate = 4.5,
            life = NumberRange.new(0.8, 1.2),
            speed = NumberRange.new(5, 8),
            spread = Vector2.new(22, 22),
            acc = Vector3.new(0, -16, 0),
            drag = 1.2,
        })
        addPulse(c, 3.2, 0.8, 1.5, 6, function(low)
            emit(spray, 6, low)
        end)
        exhaustPuff(c, { "ExhaustCap", "Exhaust" }, 0.7, 0.5)
    end,
}

DEF.OfficeChairRacer = {
    color = C(255, 245, 160),
    build = function(c)
        -- coffee steam curling from the mug
        local mug = one(c, { "Coffee", "Debris_Mug" }, topPt(c))
        local st = wispsAt(
            c,
            attach(c.mount, "Steam", mug + Vector3.new(0, 0.15, 0), Vector3.yAxis),
            seq({ { 0, P.white }, { 1, C(205, 215, 230) } }),
            1.1,
            0.6,
            0.1
        )
        st.LightInfluence = 0.6
        -- sticky notes peel off now and then
        local notes = one(c, { "StickyNote", "WingPaper" }, topPt(c))
        scraps(c, attach(c.mount, "Notes", notes, Vector3.new(0, 1, 0.6)), {
            name = "StickyNotes",
            color = seq({
                { 0, C(255, 235, 90) },
                { 0.5, C(255, 150, 200) },
                { 1, C(120, 220, 255) },
            }),
            size = 0.3,
            rate = 0.35,
            life = NumberRange.new(2, 2.6),
            speed = NumberRange.new(1, 2),
            acc = Vector3.new(0, -2.5, 0.8),
        })
        -- extinguisher "boost": a CO2 jet puff from the nozzle
        local nz = one(c, { "NozzleGlow", "Nozzle" }, rearPts(c, 1)[1])
        local jet = emitter(attach(c.mount, "CO2", nz, Vector3.new(0, -0.1, 1)), {
            Name = "CO2",
            Texture = TEX.smoke,
            Color = solid(P.white),
            LightEmission = 0,
            LightInfluence = 0.6,
            Size = nseq({ { 0, 0.3 }, { 1, 1.6 } }),
            Transparency = nseq({ { 0, 0.2 }, { 1, 1 } }),
            Lifetime = NumberRange.new(0.5, 0.8),
            Speed = NumberRange.new(8, 11),
            SpreadAngle = Vector2.new(8, 8),
            Drag = 3,
            Rotation = NumberRange.new(0, 360),
        })
        addPulse(c, 3.6, 0.8, 1.8, 6, function(low)
            emit(jet, 6, low)
        end)
    end,
}

DEF.BathtubOnWheels = {
    color = P.water,
    build = function(c)
        -- soap bubbles rising off the bath water
        local water = pickParts(c, { "Water" }, 1)[1]
        local src: BasePart = if water
            then volOn(c, "WaterVol", water, Vector3.new(0.85, 1, 0.85))
            else volAt(c, "WaterVol", topPt(c), Vector3.new(2, 0.2, 3))
        bubblesAt(
            c,
            src,
            2.4,
            0.42,
            seq({ { 0, P.white }, { 0.5, C(220, 200, 255) }, { 1, P.water } })
        )
        -- the tap drips
        local sp = one(c, { "Spout", "Debris_Faucet" }, topPt(c))
        drops(c, attach(c.mount, "Drip", sp - Vector3.new(0, 0.15, 0)), {
            name = "TapDrip",
            color = seq({ { 0, P.white }, { 1, P.water } }),
            size = 0.2,
            rate = 1.4,
        })
        -- the rubber duck squeaks: sparkle + pop
        local duck = one(c, { "DuckHead", "Debris_Duck" }, topPt(c))
        local da = attach(c.mount, "Duck", duck + Vector3.new(0, 0.35, 0), Vector3.yAxis)
        local tw = twinkle(c, da, {
            color = seq({ { 0, P.white }, { 1, C(255, 230, 80) } }),
            size = 0.55,
            speed = NumberRange.new(2, 3),
            locked = false,
        })
        tw.SpreadAngle = Vector2.new(50, 50)
        tw.Drag = 4
        local pop = popAt(da, seq({ { 0, P.white }, { 1, C(255, 230, 80) } }), 1)
        addPulse(c, 3, 0.7, 1.2, 4, function(low)
            emit(tw, 3, low)
            emit(pop, 1, false)
        end)
    end,
}

DEF.TrashBinKart = {
    color = P.slime,
    build = function(c)
        local lid = one(c, { "Debris_Lid", "BinHandle" }, topPt(c))
        flies(c, lid + Vector3.new(0, 1, 0), 3, 1.3)
        -- paper scraps blow out of the bin
        local paper = one(c, { "CrumpledPaper", "NewspaperStack", "NewsPaper" }, topPt(c))
        scraps(c, attach(c.mount, "Paper", paper, Vector3.new(0, 1, 0.5)), {
            name = "PaperScraps",
            color = seq({ { 0, P.paper }, { 1, C(210, 200, 175) } }),
            size = 0.3,
            rate = 0.6,
            life = NumberRange.new(2, 2.6),
            speed = NumberRange.new(1.2, 2.2),
            acc = Vector3.new(0.4, -2.6, 0.8),
        })
        -- faint green stink lines (alpha, not glowing)
        local stink = wispsAt(
            c,
            attach(c.mount, "Stink", lid + Vector3.new(0, 0.3, 0), Vector3.yAxis),
            seq({ { 0, C(170, 210, 90) }, { 1, C(120, 150, 70) } }),
            0.7,
            0.4,
            0
        )
        stink.Transparency = nseq({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } })
        -- slime drips
        local sl = one(c, { "SlimeDrip" }, lid)
        drops(c, attach(c.mount, "Slime", sl - Vector3.new(0, 0.2, 0)), {
            name = "Slime",
            color = seq({ { 0, P.slime }, { 1, C(90, 170, 40) } }),
            size = 0.22,
            rate = 0.8,
            life = NumberRange.new(0.7, 0.9),
            acc = Vector3.new(0, -18, 0),
        })
    end,
}

DEF.WheelbarrowRacer = {
    color = C(255, 215, 60),
    build = function(c)
        -- sunflower petals drift off the flower
        local fl = one(c, { "FlowerDisc", "Petal", "Debris_Sunflower" }, topPt(c))
        scraps(c, attach(c.mount, "Petals", fl, Vector3.new(0, 1, 0.6)), {
            name = "Petals",
            color = seq({ { 0, C(255, 220, 50) }, { 1, C(255, 170, 30) } }),
            size = 0.3,
            rate = 0.45,
            life = NumberRange.new(2.4, 3),
            speed = NumberRange.new(0.8, 1.6),
            acc = Vector3.new(0.3, -1.6, 0.8),
        })
        -- the watering can sprinkles
        local rose = one(c, { "CanRose", "CanSpout" }, topPt(c))
        drops(c, attach(c.mount, "Rose", rose, Vector3.new(0, -0.3, -1)), {
            name = "Sprinkle",
            color = seq({ { 0, P.white }, { 1, P.water } }),
            size = 0.16,
            rate = 2,
            speed = NumberRange.new(1.5, 2.5),
            spread = Vector2.new(18, 18),
        })
        -- dirt crumbs spill from the tray
        local dirt = one(c, { "Dirt", "Debris_SoilBag" }, topPt(c))
        scraps(c, attach(c.mount, "Dirt", dirt, Vector3.new(0, 0.4, 1)), {
            name = "DirtCrumbs",
            color = seq({ { 0, P.dirt }, { 1, C(80, 55, 35) } }),
            size = 0.16,
            squash = nseq({ { 0, 0 }, { 1, 0 } }),
            rate = 0.8,
            life = NumberRange.new(0.6, 0.9),
            speed = NumberRange.new(1, 2),
            acc = Vector3.new(0, -22, 0),
        })
        -- the bell dings
        local bell = one(c, { "Bell" }, topPt(c))
        local ding =
            twinkle(c, attach(c.mount, "Bell", bell + Vector3.new(0, 0.25, 0), Vector3.yAxis), {
                tex = TEX.star5,
                color = seq({ { 0, P.white }, { 1, P.goldHi } }),
                size = 0.4,
                speed = NumberRange.new(2, 3),
                locked = false,
            })
        ding.SpreadAngle = Vector2.new(60, 60)
        ding.Drag = 4
        addPulse(c, 3.6, 0.8, 2, 3, function(low)
            emit(ding, 3, low)
        end)
    end,
}

-- ---------- Toolbox (Uncommon): a bit livelier, ≤15 ----------
DEF.GoKart = {
    color = C(255, 120, 40),
    build = function(c)
        local ats = exhaustPuff(c, { "ExhaustTip", "ExhaustPipe" }, 1.6, 0.55)
        local kit = backfireKit(c, ats[1], nil, nil)
        kit.pop.Size = nseq({ { 0, 0.2 }, { 0.25, 1 }, { 1, 0 } })
        addPulse(c, 3, 0.8, 1.5, 5, function(low)
            emit(kit.pop, 1, false)
            emit(kit.sparks, 3, low)
        end)
        -- floor pan scrapes the track: a spark spray from under the nose
        local nose = one(
            c,
            { "NoseLip", "Debris_NoseCone" },
            Vector3.new(c.center.X, c.floorY + 0.2, c.center.Z - c.size.Z * 0.45)
        )
        local sa = attach(
            c.mount,
            "Scrape",
            Vector3.new(nose.X, c.floorY + 0.15, nose.Z + 0.5),
            Vector3.new(0, 0.35, 1)
        )
        local scrape =
            sparksAt(c, sa, seq({ { 0, P.white }, { 0.4, P.goldHi }, { 1, P.amber } }), 0.25)
        addPulse(c, 2.2, 0.8, 1, 6, function(low)
            emit(scrape, 6, low)
        end)
        local ft = pick(c, { "FlagTip" }, 1)
        if #ft > 0 then
            twinkle(
                c,
                attach(c.mount, "FlagTip", ft[1]),
                { color = solid(P.white), size = 0.45, rate = 0.7 }
            )
        end
    end,
}

DEF.PizzaScooter = {
    color = C(255, 170, 60),
    build = function(c)
        -- hot pizza steam leaking from the box
        local box = one(c, { "BoxLid", "Debris_PizzaBox" }, topPt(c))
        local st = wispsAt(
            c,
            attach(c.mount, "Steam", box + Vector3.new(0, 0.2, 0), Vector3.yAxis),
            seq({ { 0, P.white }, { 1, C(215, 210, 205) } }),
            1.4,
            0.75,
            0.05
        )
        st.LightInfluence = 0.6
        -- warm glints off the pizza sign
        local sl = one(c, { "Crust", "Debris_PizzaSign" }, topPt(c))
        twinkle(
            c,
            attach(c.mount, "Slice", sl),
            { color = seq({ { 0, P.white }, { 1, C(255, 200, 90) } }), size = 0.45, rate = 0.8 }
        )
        -- two-stroke blue puffs
        exhaustPuff(
            c,
            { "Exhaust" },
            1.2,
            0.5,
            seq({ { 0, C(205, 215, 235) }, { 1, C(140, 150, 175) } }),
            3
        )
        -- turn signals blink amber (alternate)
        local bs = {}
        for i, p in pick(c, { "Blinker" }, 2) do
            table.insert(
                bs,
                blinker(
                    c,
                    attach(c.mount, "Blinker" .. i, p),
                    seq({ { 0, P.white }, { 1, P.amber } }),
                    0.8,
                    0.3
                )
            )
        end
        if #bs > 0 then
            local ph = 0
            addPulse(c, 0.55, 0, 0.3, 1, function()
                ph += 1
                emit(bs[(ph % #bs) + 1], 1, false)
            end)
        end
    end,
}

DEF.GolfCart = {
    color = C(220, 255, 220),
    build = function(c)
        -- grass tufts kicked off the rear tyres
        for i, w in rearWheels(c) do
            local a = attach(
                c.mount,
                "Turf" .. i,
                w.pos + Vector3.new(0, -w.r * 0.6, w.r * 0.8),
                Vector3.new(w.side * 0.2, 0.8, 1)
            )
            scraps(c, a, {
                name = "Turf",
                color = seq({ { 0, P.grassHi }, { 1, P.grass } }),
                size = 0.2,
                rate = 0.7,
                life = NumberRange.new(0.7, 1),
                speed = NumberRange.new(3, 5),
                acc = Vector3.new(0, -18, 0),
            })
        end
        -- soda fizz from the cup holder
        local dr = one(c, { "Straw", "Drink" }, topPt(c))
        local fz = bubblesAt(
            c,
            attach(c.mount, "Fizz", dr + Vector3.new(0, 0.3, 0), Vector3.yAxis),
            2.2,
            0.14
        )
        fz.Lifetime = NumberRange.new(0.6, 0.9)
        -- "FORE!": the golf ball ornament flashes
        local ball = one(c, { "GolfBallOrnament", "Badge" }, topPt(c))
        local fa = attach(c.mount, "Fore", ball + Vector3.new(0, 0.2, -0.2))
        local p = popAt(fa, seq({ { 0, P.white }, { 1, C(220, 255, 220) } }), 1.4)
        local tw = twinkle(
            c,
            fa,
            { color = solid(P.white), size = 0.35, speed = NumberRange.new(3, 4), locked = false }
        )
        tw.SpreadAngle = Vector2.new(180, 180)
        tw.Drag = 5
        addPulse(c, 3.8, 0.8, 2, 5, function(low)
            emit(p, 1, false)
            emit(tw, 4, low)
        end)
    end,
}

DEF.Forklift = {
    color = P.amber,
    build = function(c)
        -- amber warning beacon
        local bc = one(c, { "BeaconDome", "Debris_Beacon" }, topPt(c))
        local ba = attach(c.mount, "Beacon", bc + Vector3.new(0, 0.1, 0))
        local f =
            blinker(c, ba, seq({ { 0, P.white }, { 0.3, P.amber }, { 1, P.amber } }), 1.6, 0.3)
        local l = lightAt(c, ba, P.amber, 10, 0)
        addPulse(c, 0.8, 0, 0.3, 1, function()
            emit(f, 1, false)
            lightPulse(l, 0, 1.6, 0.4)
        end)
        -- gas tank valve hiss
        local tv = one(c, { "TankValve", "GasTank" }, rearPts(c, 1)[1])
        local hiss = emitter(attach(c.mount, "Hiss", tv, Vector3.new(0, 1, 0.5)), {
            Name = "Hiss",
            Texture = TEX.smoke,
            Color = solid(P.white),
            LightEmission = 0,
            LightInfluence = 0.6,
            Size = nseq({ { 0, 0.2 }, { 1, 1 } }),
            Transparency = nseq({ { 0, 0.3 }, { 1, 1 } }),
            Lifetime = NumberRange.new(0.5, 0.7),
            Speed = NumberRange.new(5, 7),
            SpreadAngle = Vector2.new(10, 10),
            Drag = 3,
        })
        addPulse(c, 4, 1, 2, 4, function(low)
            emit(hiss, 4, low)
        end)
        -- wood splinters from the pallet
        local pal = one(
            c,
            { "Debris_Pallet", "PalletBoard" },
            Vector3.new(c.center.X, c.floorY + 0.5, c.center.Z - c.size.Z * 0.45)
        )
        scraps(c, attach(c.mount, "Splinters", pal, Vector3.new(0, 0.3, -1)), {
            name = "Splinters",
            color = seq({ { 0, C(215, 170, 110) }, { 1, C(160, 115, 70) } }),
            size = 0.16,
            rate = 0.6,
            life = NumberRange.new(0.8, 1.1),
            speed = NumberRange.new(1, 2),
            acc = Vector3.new(0, -20, 0),
        })
    end,
}

DEF.MiniTractor = {
    color = C(255, 230, 140),
    build = function(c)
        -- chugging stack: dark puffs on a beat
        local sp = one(c, { "ExhaustFlap", "ExhaustStack" }, topPt(c))
        local chug = smokeAt(
            c,
            attach(c.mount, "Stack", sp + Vector3.new(0, 0.2, 0), Vector3.new(0, 1, 0.2)),
            SMOKE,
            0,
            0.6,
            3
        )
        addPulse(c, 0.7, 0.1, 0.4, 1, function()
            emit(chug, 1, false)
        end)
        -- straw flies off the hay bale
        local hay = one(c, { "Debris_HayBale", "Straw" }, topPt(c))
        scraps(c, attach(c.mount, "Straw", hay, Vector3.new(0, 1, 0.6)), {
            name = "Straw",
            color = seq({ { 0, C(250, 220, 110) }, { 1, C(215, 175, 70) } }),
            size = 0.22,
            squash = nseq({ { 0, 1.2 }, { 0.5, 0.6 }, { 1, 1.2 } }),
            rate = 0.8,
            life = NumberRange.new(1.6, 2.2),
            acc = Vector3.new(0.3, -3, 0.6),
        })
        -- the chicken flaps: a few white feathers
        local ch = one(c, { "Debris_Chicken", "ChickenHead" }, topPt(c))
        local fe =
            scraps(c, attach(c.mount, "Chicken", ch + Vector3.new(0, 0.3, 0), Vector3.yAxis), {
                name = "Feathers",
                color = solid(P.white),
                size = 0.26,
                life = NumberRange.new(1.4, 1.9),
                speed = NumberRange.new(2, 3.5),
                spread = Vector2.new(60, 60),
                acc = Vector3.new(0, -2.5, 0),
            })
        addPulse(c, 4.2, 1, 2, 4, function(low)
            emit(fe, 4, low)
        end)
    end,
}

DEF.QuadBike = {
    color = C(150, 230, 255),
    build = function(c)
        -- mud flecks flung from the rear tyres
        for i, w in rearWheels(c) do
            local a = attach(
                c.mount,
                "Mud" .. i,
                w.pos + Vector3.new(0, w.r * 0.2, w.r * 0.9),
                Vector3.new(w.side * 0.2, 0.9, 1)
            )
            drops(c, a, {
                name = "Mud",
                color = seq({ { 0, P.dirt }, { 1, C(70, 50, 32) } }),
                le = 0,
                li = 0.7,
                size = 0.2,
                rate = 1,
                life = NumberRange.new(0.6, 0.8),
                speed = NumberRange.new(4, 6),
                spread = Vector2.new(25, 25),
            })
        end
        -- LED light bar shimmer
        local lb = pickParts(c, { "LightBar" }, 1)[1]
        if lb then
            twinkle(
                c,
                volOn(c, "LightBarVol", lb),
                { color = seq({ { 0, P.white }, { 1, P.cyan } }), size = 0.45, rate = 1.4 }
            )
        end
        exhaustPuff(c, { "ExhaustTip", "Exhaust" }, 1, 0.5, nil, 3.4)
    end,
}

-- ---------- Garage Vault (Rare): lively, ≤40 ----------
DEF.OldTaxi = {
    color = C(255, 210, 60),
    build = function(c)
        -- tired old engine: sputtering exhaust + cough
        exhaustPuff(c, { "Exhaust" }, 1.6, 0.7, SMOKE, 3.2)
        -- the TAXI sign hums and flickers
        local sg = one(c, { "SignGlow", "Debris_RoofSign" }, topPt(c))
        local sa = attach(c.mount, "Sign", sg + Vector3.new(0, 0.1, 0))
        local lampE = lamp(c, sa, seq({ { 0, P.goldHi }, { 1, P.gold } }), 2, 0.6, 1.5)
        local l = lightAt(c, sa, P.gold, 9, 0.8)
        addPulse(c, 2.4, 1.5, 1, 1, function()
            surge(lampE, 0, 0.12)
            lightPulse(l, 0.8, 0.1, 0.1)
            task.delay(0.18, function()
                lightPulse(l, 0.1, 0.8, 0.1)
            end)
        end)
        -- the meter "ka-ching": gold stars pop off the roof sign
        local coins = twinkle(c, sa, {
            tex = TEX.star5,
            color = seq({ { 0, P.goldHi }, { 1, P.gold } }),
            size = 0.35,
            speed = NumberRange.new(4, 6),
            locked = false,
            acc = Vector3.new(0, -18, 0),
        })
        coins.SpreadAngle = Vector2.new(30, 30)
        coins.Lifetime = NumberRange.new(0.7, 0.9)
        addPulse(c, 4.4, 1, 2.4, 5, function(low)
            emit(coins, 5, low)
        end)
        -- chrome hood ornament glint
        local orn = pick(c, { "Ornament" }, 1)
        if #orn > 0 then
            twinkle(
                c,
                attach(c.mount, "Ornament", orn[1]),
                { color = solid(P.white), size = 0.6, rate = 0.6 }
            )
        end
    end,
}

DEF.IceCreamTruck = {
    color = C(255, 160, 210),
    build = function(c)
        -- rainbow sprinkles falling off the giant cone scoop
        local cream = one(c, { "Cream", "Scoop2", "Debris_Cone" }, topPt(c))
        local spr =
            scraps(c, attach(c.mount, "Sprinkles", cream + Vector3.new(0, 0.4, 0), Vector3.yAxis), {
                name = "Sprinkles",
                color = seq({
                    { 0, C(255, 80, 120) },
                    { 0.25, C(255, 220, 60) },
                    { 0.5, C(90, 220, 255) },
                    { 0.75, C(140, 255, 120) },
                    { 1, C(200, 120, 255) },
                }),
                le = 0.15,
                size = 0.16,
                squash = nseq({ { 0, 1.5 }, { 1, 1.5 } }),
                rate = 3.2,
                life = NumberRange.new(1.2, 1.6),
                speed = NumberRange.new(2.5, 4),
                spread = Vector2.new(45, 45),
                acc = Vector3.new(0, -14, 0),
                drag = 0.6,
            })
        -- a melting drip from the cone
        local cone = one(c, { "Waffle", "Debris_Cone" }, cream)
        drops(c, attach(c.mount, "Melt", cone - Vector3.new(0, 0.2, 0)), {
            name = "Melt",
            color = seq({ { 0, C(255, 240, 245) }, { 1, C(255, 170, 210) } }),
            le = 0.1,
            li = 0.6,
            size = 0.28,
            rate = 1,
            life = NumberRange.new(0.7, 0.9),
            acc = Vector3.new(0, -16, 0),
        })
        -- jingle from the speaker: little stars bob out
        local sp = one(c, { "SpeakerBell", "Speaker" }, topPt(c))
        local notes = twinkle(c, attach(c.mount, "Jingle", sp, Vector3.new(0, 1, -0.4)), {
            tex = TEX.star5,
            color = seq({
                { 0, C(255, 120, 200) },
                { 0.5, C(120, 220, 255) },
                { 1, C(255, 230, 90) },
            }),
            size = 0.4,
            rate = 0.9,
            life = NumberRange.new(1.4, 1.8),
            speed = NumberRange.new(1.5, 2.5),
            locked = false,
            acc = Vector3.new(0, 0.6, 0),
        })
        notes.SpreadAngle = Vector2.new(30, 30)
        notes.Drag = 0.8
        local ch = pick(c, { "Cherry" }, 1)
        if #ch > 0 then
            twinkle(
                c,
                attach(c.mount, "Cherry", ch[1] + Vector3.new(0.1, 0.1, -0.1)),
                { color = solid(P.white), size = 0.5, rate = 0.7 }
            )
        end
        addPulse(c, 3.4, 0.6, 1.5, 8, function(low)
            emit(spr, 8, low)
        end)
    end,
}

DEF.SchoolMinibus = {
    color = C(255, 200, 40),
    build = function(c)
        -- school-bus flashers: amber pairs, then the red pair + stop-arm lamps
        local AMB = seq({ { 0, P.white }, { 0.3, P.amber }, { 1, P.amber } })
        local RED = seq({ { 0, P.white }, { 0.3, P.red }, { 1, P.red } })
        local A, R = {}, {}
        for i, p in sortX(pick(c, { "WarnAmber" }, 4)) do
            table.insert(A, blinker(c, attach(c.mount, "Amber" .. i, p), AMB, 1.3, 0.28))
        end
        for i, p in sortX(pick(c, { "WarnRed" }, 4)) do
            table.insert(R, blinker(c, attach(c.mount, "Red" .. i, p), RED, 1.3, 0.28))
        end
        for i, p in pick(c, { "StopLamp" }, 2) do
            table.insert(R, blinker(c, attach(c.mount, "Stop" .. i, p), RED, 1, 0.28))
        end
        local ph = 0
        addPulse(c, 0.5, 0, 0.3, 2, function()
            ph += 1
            local list = if (ph // 4) % 2 == 0 then A else R
            for k, e in list do
                if (k + ph) % 2 == 0 then
                    emit(e, 1, false)
                end
            end
        end)
        -- homework escapes from the backpack on the roof rack
        local bp = one(c, { "Backpack", "Book" }, topPt(c))
        scraps(
            c,
            attach(c.mount, "Homework", bp + Vector3.new(0, 0.3, 0), Vector3.new(0, 1, 0.6)),
            {
                name = "Homework",
                color = seq({ { 0, P.paper }, { 1, C(230, 240, 255) } }),
                size = 0.4,
                rate = 0.55,
                life = NumberRange.new(2.2, 2.8),
                speed = NumberRange.new(1.2, 2.2),
                acc = Vector3.new(0.4, -2.2, 0.9),
            }
        )
        exhaustPuff(c, { "Exhaust" }, 1, 0.6)
    end,
}

DEF.TowTruck = {
    color = P.amber,
    build = function(c)
        -- rotating amber light bar: a chase back and forth across the beacons
        local bc = sortX(pick(c, { "Beacon" }, 6))
        local bs = {}
        for i, p in bc do
            table.insert(
                bs,
                blinker(
                    c,
                    attach(c.mount, "Beacon" .. i, p + Vector3.new(0, 0.1, 0)),
                    seq({ { 0, P.white }, { 0.3, P.amber }, { 1, P.amber } }),
                    1.3,
                    0.22
                )
            )
        end
        local l = if #bc > 0
            then lightAt(
                c,
                attach(c.mount, "BarLight", bc[math.ceil(#bc / 2)] + Vector3.new(0, 0.5, 0)),
                P.amber,
                12,
                0
            )
            else nil
        if #bs > 0 then
            local ph = 0
            addPulse(c, 0.12, 0, 0.3, 1, function()
                ph += 1
                local n = #bs
                local k = ph % (n * 2)
                local idx = if k < n then k + 1 else n * 2 - k
                emit(bs[idx], 1, false)
                if idx == 1 or idx == n then
                    lightPulse(l, 0, 1.6, 0.35)
                end
            end)
        end
        -- twin stacks breathe diesel
        for i, p in pick(c, { "StackTip", "Stack" }, 2) do
            smokeAt(
                c,
                attach(c.mount, "Stack" .. i, p + Vector3.new(0, 0.2, 0), Vector3.new(0, 1, 0.2)),
                SMOKE,
                0.9,
                0.55,
                2.6
            )
        end
        -- the hook swings and clinks sparks
        local hk = one(c, { "HookTip", "Hook" }, rearPts(c, 1)[1])
        local hs = sparksAt(
            c,
            attach(c.mount, "Hook", hk, Vector3.new(0, 0.4, 1)),
            seq({ { 0, P.white }, { 1, P.goldHi } }),
            0.25
        )
        addPulse(c, 3.4, 0.8, 1.6, 5, function(low)
            emit(hs, 5, low)
        end)
    end,
}

DEF.PoliceCruiser = {
    color = C(120, 140, 255),
    build = function(c)
        -- red/blue light bar: double-flash left red, double-flash right blue
        local REDC = seq({ { 0, P.white }, { 0.25, P.red }, { 1, P.red } })
        local BLUEC = seq({ { 0, P.white }, { 0.25, P.blue }, { 1, P.blue } })
        local bc = sortX(pick(c, { "Beacon" }, 7))
        local L, Rr = {}, {}
        for i, p in bc do
            local left = i <= #bc / 2
            local e = blinker(
                c,
                attach(c.mount, "Beacon" .. i, p + Vector3.new(0, 0.12, 0)),
                if left then REDC else BLUEC,
                1.6,
                0.12
            )
            table.insert(if left then L else Rr, e)
        end
        -- grille strobes / push-bar flashes echo the bar
        for i, p in sortX(pick(c, { "GrilleStrobe", "PushFlash" }, 2)) do
            local e = blinker(
                c,
                attach(c.mount, "Grille" .. i, p + Vector3.new(0, 0, -0.1)),
                if i == 1 then REDC else BLUEC,
                1,
                0.1
            )
            table.insert(if i == 1 then L else Rr, e)
        end
        local mid = if #bc > 0 then bc[math.ceil(#bc / 2)] + Vector3.new(0, 0.6, 0) else topPt(c)
        local l = lightAt(c, attach(c.mount, "BarLight", mid), P.red, 14, 0)
        local ph = 0
        addPulse(c, 0.09, 0, 0.3, 1, function()
            ph = (ph + 1) % 12
            local list = if ph < 6 then L else Rr
            if ph % 6 == 0 or ph % 6 == 2 then
                for _, e in list do
                    emit(e, 1, false)
                end
                if l then
                    l.Color = if ph < 6 then P.red else P.blue
                    lightPulse(l, 0, 2.4, 0.12)
                end
            end
        end)
        -- searchlight lens glint
        local sp = pick(c, { "SpotLens" }, 1)
        if #sp > 0 then
            twinkle(
                c,
                attach(c.mount, "Spot", sp[1]),
                { color = solid(P.white), size = 0.7, rate = 0.5 }
            )
        end
    end,
}

DEF.GarbageTruck = {
    color = P.slime,
    build = function(c)
        local hop = one(c, { "HopperMouth", "Debris_Hopper" }, rearPts(c, 1)[1])
        flies(c, hop + Vector3.new(0, 0.8, 0.4), 4, 1.3)
        -- stink rolling out of the hopper (alpha, greenish)
        local stink = wispsAt(
            c,
            attach(c.mount, "Stink", hop, Vector3.new(0, 1, 0.4)),
            seq({ { 0, C(170, 210, 90) }, { 1, C(110, 140, 70) } }),
            1,
            0.6,
            0
        )
        stink.Transparency = nseq({ { 0, 1 }, { 0.3, 0.72 }, { 1, 1 } })
        -- litter falls out the back
        local fp = one(c, { "FallPaper", "FallBag" }, hop)
        scraps(c, attach(c.mount, "Litter", fp, Vector3.new(0, 0.6, 1)), {
            name = "Litter",
            color = seq({ { 0, P.paper }, { 0.5, C(120, 200, 230) }, { 1, C(230, 210, 160) } }),
            size = 0.32,
            rate = 0.8,
            life = NumberRange.new(1.8, 2.4),
            speed = NumberRange.new(1.5, 2.5),
            acc = Vector3.new(0.4, -4, 0.6),
        })
        -- amber roof beacons
        local bs = {}
        for i, p in pick(c, { "BeaconDome" }, 2) do
            table.insert(
                bs,
                blinker(
                    c,
                    attach(c.mount, "Beacon" .. i, p + Vector3.new(0, 0.1, 0)),
                    seq({ { 0, P.white }, { 0.3, P.amber }, { 1, P.amber } }),
                    1.4,
                    0.3
                )
            )
        end
        if #bs > 0 then
            local ph = 0
            addPulse(c, 0.45, 0, 0.3, 1, function()
                ph += 1
                emit(bs[(ph % #bs) + 1], 1, false)
            end)
        end
        -- diesel stack
        local st = one(c, { "StackCap", "Stack" }, topPt(c))
        smokeAt(
            c,
            attach(c.mount, "Stack", st + Vector3.new(0, 0.2, 0), Vector3.new(0, 1, 0.2)),
            SMOKE,
            1,
            0.6,
            2.6
        )
    end,
}

-- ---------- Nitro Engine (Epic): punchy, ≤40 ----------
-- zoomie headers spit flames, double-crack backfires (HotRod / DragRacer)
local function zoomies(c: Ctx, scale: number): { Backfire }
    local flames = pick(c, { "ZoomieFlame" })
    local pipes = pick(c, { "Zoomie" })
    if #flames == 0 or #pipes == 0 then
        return exhaustFlames(c, { "ExhaustTip", "Exhaust" }, 2, 0.9, 2.4)
    end
    local chosen = {}
    for _, side in { -1, 1 } do
        local list = {}
        for _, p in flames do
            if (p.X - c.center.X) * side > 0 then
                table.insert(list, p)
            end
        end
        table.sort(list, function(a, b)
            return a.Z < b.Z
        end)
        if #list > 0 then
            table.insert(chosen, list[1])
            if #list > 1 then
                table.insert(chosen, list[#list])
            end
        end
    end
    local kits: { Backfire } = {}
    for i, p in chosen do
        local best, bd = pipes[1], math.huge
        for _, q in pipes do
            local d = (q - p).Magnitude
            if d < bd then
                best, bd = q, d
            end
        end
        local dir = p - best
        if dir.Magnitude < 0.05 then
            dir = exitDir(c, p)
        end
        local at, fl = flameAt(c, "Zoomie" .. i, p, dir, scale, nil, 3.5)
        haze(c, at, 0.6, 1, 2)
        table.insert(kits, backfireKit(c, at, fl))
    end
    addPulse(c, 2.4, 1, 1.2, 16, function(low)
        fireBackfire(kits[math.random(#kits)], low)
        task.delay(0.11, function()
            fireBackfire(kits[math.random(#kits)], low)
        end)
    end)
    return kits
end

DEF.HotRod = {
    color = C(255, 140, 40),
    build = function(c)
        zoomies(c, 0.85)
        -- heat shimmer off the blower scoop
        local sc = one(c, { "ScoopMouth", "Blower" }, topPt(c))
        haze(c, attach(c.mount, "Scoop", sc + Vector3.new(0, 0.3, 0), Vector3.yAxis), 1, 2.2, 2)
        -- NOS purge: a white frost jet from the bottles
        local nos = pick(c, { "NOSCap", "NOS" }, 1)
        if #nos > 0 then
            local purge = emitter(attach(c.mount, "Purge", nos[1], Vector3.new(0, 1, 0.3)), {
                Name = "NOSPurge",
                Texture = TEX.smoke,
                Color = seq({ { 0, P.white }, { 1, C(200, 235, 255) } }),
                LightEmission = 0.1,
                LightInfluence = 0.5,
                Size = nseq({ { 0, 0.3 }, { 1, 2 } }),
                Transparency = nseq({ { 0, 0.15 }, { 1, 1 } }),
                Lifetime = NumberRange.new(0.6, 0.9),
                Speed = NumberRange.new(9, 12),
                SpreadAngle = Vector2.new(6, 6),
                Drag = 3,
                Rotation = NumberRange.new(0, 360),
            })
            addPulse(c, 5, 1, 3, 6, function(low)
                emit(purge, 6, low)
            end)
        end
    end,
}

DEF.DragRacer = {
    color = C(255, 120, 30),
    build = function(c)
        zoomies(c, 0.85)
        -- burnout smoke boiling off the fat rear slicks
        for i, w in rearWheels(c) do
            local a = attach(
                c.mount,
                "Burnout" .. i,
                w.pos + Vector3.new(0, -w.r * 0.75, w.r * 0.6),
                Vector3.new(w.side * 0.3, 0.6, 1)
            )
            local e = smokeAt(
                c,
                a,
                seq({ { 0, C(235, 235, 235) }, { 1, C(180, 180, 185) } }),
                1.1,
                1,
                2.2
            )
            e.Name = "Burnout"
        end
        local sc = one(c, { "ScoopMouth", "Blower" }, topPt(c))
        haze(c, attach(c.mount, "Scoop", sc + Vector3.new(0, 0.3, 0), Vector3.yAxis), 1, 1.6, 2)
    end,
}

DEF.MuscleCar = {
    color = C(255, 120, 40),
    build = function(c)
        -- side pipes rumble: flames + backfire + heat haze
        local kits = exhaustFlames(c, { "PipeTip", "QuadTip" }, 2, 0.75, 2.5, nil, nil, 3)
        for _, k in kits do
            haze(c, k.at, 0.8, 1.6, 2.5)
        end
        -- quad tail tips glow hot
        for i, p in pick(c, { "TipGlow" }, 2) do
            lamp(
                c,
                attach(c.mount, "TipGlow" .. i, p),
                seq({ { 0, P.lavaHi }, { 1, P.lava } }),
                0.9,
                0.5,
                1.2
            )
        end
        -- shaker scoop heat
        local sc = one(c, { "ScoopMouth", "ScoopTop" }, topPt(c))
        haze(c, attach(c.mount, "Scoop", sc + Vector3.new(0, 0.2, 0), Vector3.yAxis), 0.9, 1.6, 2)
    end,
}

DEF.DuneBuggy = {
    color = P.sand,
    build = function(c)
        exhaustFlames(c, { "ExhaustFlame", "Header" }, 2, 0.7, 3)
        -- rooster tails of sand behind the rear tyres
        for i, w in rearWheels(c) do
            local a = attach(
                c.mount,
                "Sand" .. i,
                w.pos + Vector3.new(0, -w.r * 0.5, w.r * 0.8),
                Vector3.new(w.side * 0.3, 0.9, 1)
            )
            local s = smokeAt(c, a, seq({ { 0, P.sand }, { 1, C(170, 140, 95) } }), 0.9, 0.8, 2.4)
            s.Name = "SandDust"
            drops(c, a, {
                name = "Grains",
                color = seq({ { 0, P.sand }, { 1, C(190, 160, 110) } }),
                le = 0,
                li = 0.7,
                size = 0.14,
                rate = 3,
                life = NumberRange.new(0.5, 0.7),
                speed = NumberRange.new(5, 7),
                spread = Vector2.new(20, 20),
            })
        end
        -- roof light pod lenses flare in sequence
        local fl = {}
        for i, p in sortX(pick(c, { "PodLens" }, 4)) do
            table.insert(
                fl,
                popAt(
                    attach(c.mount, "Pod" .. i, p + Vector3.new(0, 0, -0.15)),
                    seq({ { 0, P.white }, { 1, C(255, 240, 200) } }),
                    1.6
                )
            )
        end
        if #fl > 0 then
            addPulse(c, 3.4, 0.8, 2, 4, function()
                for k, e in fl do
                    task.delay(k * 0.06, function()
                        emit(e, 1, false)
                    end)
                end
            end)
        end
    end,
}

DEF.RallyCar = {
    color = C(120, 200, 255),
    build = function(c)
        -- anti-lag pops from the single big exhaust
        exhaustFlames(c, { "ExhaustFlame", "Exhaust" }, 1, 0.9, 1.8, nil, nil, 3)
        -- gravel + dust off all four tyres
        for i, w in wheels(c) do
            local a = attach(
                c.mount,
                "Gravel" .. i,
                w.pos + Vector3.new(0, -w.r * 0.7, w.r * 0.7),
                Vector3.new(w.side * 0.4, 0.8, 1)
            )
            if w.rear then
                local d = smokeAt(
                    c,
                    a,
                    seq({ { 0, C(205, 190, 165) }, { 1, C(160, 145, 120) } }),
                    0.7,
                    0.75,
                    2
                )
                d.Name = "Dust"
            end
            drops(c, a, {
                name = "Gravel",
                color = seq({ { 0, C(150, 140, 125) }, { 1, C(95, 88, 80) } }),
                le = 0,
                li = 0.8,
                size = 0.13,
                rate = 1.4,
                life = NumberRange.new(0.45, 0.6),
                speed = NumberRange.new(4, 6),
                spread = Vector2.new(25, 25),
            })
        end
        -- light pod star flares sweep
        local fl = {}
        for i, p in sortX(pick(c, { "PodLens", "Headlight" }, 4)) do
            table.insert(
                fl,
                popAt(
                    attach(c.mount, "Pod" .. i, p + Vector3.new(0, 0, -0.2)),
                    seq({ { 0, P.white }, { 1, C(220, 240, 255) } }),
                    1.8
                )
            )
        end
        addPulse(c, 3, 0.6, 1.6, #fl, function()
            for k, e in fl do
                task.delay(k * 0.07, function()
                    emit(e, 1, false)
                end)
            end
        end)
    end,
}

DEF.FireTruck = {
    color = C(255, 70, 50),
    build = function(c)
        -- water monitor: a mist arc + drops from the nozzle tip
        local nz = one(c, { "NozzleTip", "Nozzle" }, topPt(c))
        local na = attach(c.mount, "Nozzle", nz, Vector3.new(0, 0.9, -1))
        emitter(na, {
            Name = "Mist",
            Texture = TEX.smoke,
            Color = seq({ { 0, P.white }, { 1, P.water } }),
            LightEmission = 0.15,
            LightInfluence = 0.6,
            Size = nseq({ { 0, 0.3 }, { 1, 1.8 } }),
            Transparency = nseq({ { 0, 0.55 }, { 1, 1 } }),
            Lifetime = NumberRange.new(0.9, 1.2),
            Rate = 2.4 * c.ks,
            Speed = NumberRange.new(6, 8),
            SpreadAngle = Vector2.new(7, 7),
            Acceleration = Vector3.new(0, -12, 0),
            Drag = 0.6,
            Rotation = NumberRange.new(0, 360),
        })
        drops(c, na, {
            name = "Spray",
            color = seq({ { 0, P.white }, { 1, P.water } }),
            size = 0.18,
            rate = 5,
            life = NumberRange.new(0.8, 1),
            speed = NumberRange.new(7, 9),
            spread = Vector2.new(8, 8),
            acc = Vector3.new(0, -22, 0),
        })
        -- red / white beacon strobes + red light
        local bc = sortX(pick(c, { "Beacon", "CornerBeacon" }, 6))
        local bs = {}
        for i, p in bc do
            local col = if i % 2 == 1
                then seq({ { 0, P.white }, { 0.3, P.red }, { 1, P.red } })
                else solid(P.white)
            table.insert(
                bs,
                blinker(
                    c,
                    attach(c.mount, "Beacon" .. i, p + Vector3.new(0, 0.12, 0)),
                    col,
                    1.5,
                    0.14
                )
            )
        end
        local l = if #bc > 0
            then lightAt(
                c,
                attach(c.mount, "BeaconLight", bc[1] + Vector3.new(0, 0.6, 0)),
                P.red,
                12,
                0
            )
            else nil
        if #bs > 0 then
            local ph = 0
            addPulse(c, 0.16, 0, 0.5, 1, function()
                ph += 1
                emit(bs[(ph % #bs) + 1], 1, false)
                if ph % 3 == 0 then
                    lightPulse(l, 0, 2.2, 0.2)
                end
            end)
        end
        -- brass bell rings
        local bell = pick(c, { "Bell" }, 1)
        if #bell > 0 then
            local d = twinkle(
                c,
                attach(c.mount, "Bell", bell[1] + Vector3.new(0, 0.3, 0), Vector3.yAxis),
                {
                    tex = TEX.star5,
                    color = seq({ { 0, P.white }, { 1, P.goldHi } }),
                    size = 0.4,
                    speed = NumberRange.new(2.5, 3.5),
                    locked = false,
                }
            )
            d.SpreadAngle = Vector2.new(60, 60)
            d.Drag = 4
            addPulse(c, 4, 0.8, 2.2, 4, function(low)
                emit(d, 4, low)
            end)
        end
    end,
}

-- ---------- Crystal Core (Legendary): rich, ≤70 ----------
local function stacks(
    c: Ctx,
    names: { string },
    limit: number,
    flames: boolean,
    smokeRate: number
): { Backfire }
    local pts = orFallback(pick(c, names, limit), rearPts(c, 1))
    local kits: { Backfire } = {}
    for i, p in pts do
        local dir = Vector3.new(0, 1, 0.15)
        local at = attach(c.mount, "Stack" .. i, p + Vector3.new(0, 0.3, 0), dir)
        smokeAt(c, at, SMOKE, smokeRate, 0.9, 3)
        local fl: ParticleEmitter? = nil
        if flames then
            local _, f = flameAt(c, "StackFlame" .. i, p + Vector3.new(0, 0.3, 0), dir, 0.8, nil, 3)
            fl = f
        end
        table.insert(kits, backfireKit(c, at, fl))
    end
    addPulse(c, 3.6, 1, 1.5, #kits * 10, function(low)
        for _, k in kits do
            fireBackfire(k, low)
            emit(k.puff, 2, low)
        end
    end)
    return kits
end

DEF.OrangeCrusher = {
    color = C(150, 230, 255),
    build = function(c)
        stacks(c, { "ExhaustTip", "Exhaust" }, 2, true, 1.6)
        -- the crystal cargo hums: prism glints + motes rising off the shards
        for i, s in pickParts(c, { "Shard" }, 3) do
            twinkle(c, volOn(c, "Shard" .. i, s, Vector3.new(0.9, 0.9, 0.9)), {
                color = seq({
                    { 0, P.white },
                    { 0.5, C(170, 240, 255) },
                    { 1, C(220, 170, 255) },
                }),
                size = 0.6,
                rate = 1.6,
            })
        end
        local cb = one(c, { "CrystalBase", "Debris_Crystal" }, topPt(c))
        local motes = twinkle(
            c,
            attach(c.mount, "CrystalMotes", cb + Vector3.new(0, 0.4, 0), Vector3.yAxis),
            {
                color = seq({ { 0, P.white }, { 1, C(160, 230, 255) } }),
                size = 0.3,
                rate = 2.2,
                life = NumberRange.new(1.2, 1.6),
                speed = NumberRange.new(1, 2),
                locked = false,
            }
        )
        motes.SpreadAngle = Vector2.new(35, 35)
        -- light bar sweeps
        local bs = {}
        for i, p in sortX(pick(c, { "LBLight" }, 4)) do
            table.insert(
                bs,
                blinker(
                    c,
                    attach(c.mount, "LB" .. i, p + Vector3.new(0, 0, -0.1)),
                    seq({ { 0, P.white }, { 1, C(255, 230, 170) } }),
                    1.2,
                    0.2
                )
            )
        end
        if #bs > 0 then
            addPulse(c, 2.8, 0.5, 1.4, #bs, function()
                for k, e in bs do
                    task.delay(k * 0.08, function()
                        emit(e, 1, false)
                    end)
                end
            end)
        end
    end,
}

DEF.BigRed07 = {
    color = C(255, 90, 60),
    build = function(c)
        stacks(c, { "StackTip", "Stack" }, 2, true, 1.6)
        for i, p in pick(c, { "StackGlow" }, 2) do
            lamp(
                c,
                attach(c.mount, "StackGlow" .. i, p),
                seq({ { 0, P.lavaHi }, { 1, P.lava } }),
                1,
                0.45,
                1.2
            )
        end
        -- supercharger: heat shimmer + belt glint
        local bl = one(c, { "ScoopMouth", "Blower" }, topPt(c))
        local ba = attach(c.mount, "Blower", bl + Vector3.new(0, 0.4, 0), Vector3.yAxis)
        haze(c, ba, 1.2, 2.4, 2.2)
        twinkle(c, ba, { color = seq({ { 0, P.white }, { 1, P.goldHi } }), size = 0.9, rate = 0.8 })
        -- mud clods flung by the monster tyres
        for i, w in rearWheels(c) do
            local a = attach(
                c.mount,
                "Clods" .. i,
                w.pos + Vector3.new(0, w.r * 0.3, w.r * 0.8),
                Vector3.new(w.side * 0.3, 1, 1)
            )
            drops(c, a, {
                name = "Clods",
                color = seq({ { 0, P.dirt }, { 1, C(70, 50, 32) } }),
                le = 0,
                li = 0.8,
                size = 0.3,
                rate = 1.2,
                life = NumberRange.new(0.7, 0.9),
                speed = NumberRange.new(6, 8),
                spread = Vector2.new(25, 25),
            })
        end
    end,
}

DEF.SharkCar = {
    color = P.cyan,
    build = function(c)
        -- the gills breathe bubbles
        for i, p in orFallback(pick(c, { "Gill" }, 4), { c.center }) do
            bubblesAt(c, attach(c.mount, "Gill" .. i, p, Vector3.new(0, 1, 0)), 1.4)
        end
        -- sea water drips from the snout
        for i, p in pick(c, { "Snout" }, 3) do
            drops(c, attach(c.mount, "JawDrip" .. i, p - Vector3.new(0, 0.2, 0)), {
                name = "SeaDrip",
                color = seq({ { 0, P.white }, { 1, P.water } }),
                size = 0.2,
                rate = 0.9,
            })
        end
        -- dorsal fin cuts the air: spray burst
        local fin = one(c, { "FinEdge", "Debris_DorsalFin" }, topPt(c))
        local spray =
            drops(c, attach(c.mount, "Fin", fin + Vector3.new(0, 0.4, 0), Vector3.new(0, 1, 0.6)), {
                name = "FinSpray",
                color = seq({ { 0, P.white }, { 1, P.water } }),
                le = 0.4,
                size = 0.22,
                life = NumberRange.new(0.6, 0.9),
                speed = NumberRange.new(5, 8),
                spread = Vector2.new(35, 35),
                acc = Vector3.new(0, -26, 0),
            })
        -- wet sheen glints along the hull
        local hull = pickParts(c, { "Hull" }, 1)[1]
        if hull then
            twinkle(
                c,
                volOn(c, "HullVol", hull, Vector3.new(1.02, 1.02, 1.02)),
                { color = seq({ { 0, P.white }, { 1, P.cyan } }), size = 0.45, rate = 2.4 }
            )
        end
        for i, p in pick(c, { "Glint" }, 2) do
            twinkle(
                c,
                attach(c.mount, "Eye" .. i, p),
                { color = solid(P.white), size = 0.6, rate = 0.5 }
            )
        end
        addPulse(c, 3.2, 0.8, 1.6, 10, function(low)
            emit(spray, 10, low)
        end)
    end,
}

DEF.MiniTank = {
    color = P.lava,
    build = function(c)
        local mz = one(
            c,
            { "MuzzleGlow", "MuzzleBrake" },
            Vector3.new(c.center.X, c.topY - 1, c.center.Z - c.size.Z / 2)
        )
        local fwd = Vector3.new(0, 0.05, -1)
        local at = attach(c.mount, "Muzzle", mz + Vector3.new(0, 0, -0.3), fwd)
        local wisp = smokeAt(c, at, SMOKE, 0.8, 0.5, 0.6)
        wisp.Acceleration = Vector3.new(0, 1.2, 0)
        local flash = popAt(at, seq({ { 0, P.white }, { 0.3, P.lavaHi }, { 1, P.lava } }), 3.2)
        local _, fire = flameAt(c, "MuzzleFire", mz + Vector3.new(0, 0, -0.3), fwd, 1.5, nil, 0)
        local blast = smokeAt(c, at, seq({ { 0, C(200, 190, 175) }, { 1, P.smokeMid } }), 0, 1.3, 9)
        blast.Name = "Blast"
        blast.SpreadAngle = Vector2.new(35, 35)
        blast.Drag = 3
        local l = lightAt(c, at, P.lava, 14, 0)
        -- recoil kicks dust off the tracks
        local dusts = {}
        for i, sx in { -1, 1 } do
            local a = attach(
                c.mount,
                "TrackDust" .. i,
                Vector3.new(c.center.X + sx * c.size.X * 0.42, c.floorY + 0.2, c.center.Z),
                Vector3.new(sx, 0.5, 0)
            )
            local d =
                smokeAt(c, a, seq({ { 0, C(205, 190, 165) }, { 1, C(160, 145, 120) } }), 0, 1, 3)
            d.SpreadAngle = Vector2.new(30, 60)
            table.insert(dusts, d)
        end
        addPulse(c, 4.5, 1.2, 2.5, 20, function(low)
            emit(flash, 1, false)
            emit(fire, 6, low)
            emit(blast, 6, low)
            for _, d in dusts do
                emit(d, 3, low)
            end
            lightPulse(l, 0, 4, 0.3)
        end)
        for i, p in pick(c, { "ExhaustGlow", "Exhaust" }, 2) do
            smokeAt(
                c,
                attach(c.mount, "Exhaust" .. i, p, Vector3.new(0, 0.6, 1)),
                SMOKE,
                0.8,
                0.6,
                2
            )
        end
        local ab = pick(c, { "AntennaBall" }, 1)
        if #ab > 0 then
            twinkle(
                c,
                attach(c.mount, "Antenna", ab[1]),
                { color = seq({ { 0, P.white }, { 1, P.goldHi } }), size = 0.5, rate = 0.6 }
            )
        end
    end,
}

DEF.Bulldozer = {
    color = P.amber,
    build = function(c)
        stacks(c, { "RainCap", "Stack" }, 1, false, 1.8)
        local bc = pick(c, { "Beacon" }, 1)
        if #bc > 0 then
            local at = attach(c.mount, "Beacon", bc[1] + Vector3.new(0, 0.2, 0))
            local f =
                blinker(c, at, seq({ { 0, P.white }, { 0.3, P.amber }, { 1, P.amber } }), 1.8, 0.3)
            local l = lightAt(c, at, P.amber, 12, 0)
            addPulse(c, 0.7, 0, 0.3, 1, function()
                emit(f, 1, false)
                lightPulse(l, 0, 2, 0.35)
            end)
        end
        -- dirt spills off the blade edge
        local edge = pickParts(c, { "CuttingEdge", "Debris_Blade" }, 1)[1]
        if edge then
            scraps(c, volOn(c, "BladeVol", edge, Vector3.new(0.9, 0.5, 0.5)), {
                name = "BladeDirt",
                color = seq({ { 0, P.dirt }, { 1, C(80, 55, 35) } }),
                size = 0.22,
                squash = nseq({ { 0, 0 }, { 1, 0 } }),
                rate = 2.4,
                life = NumberRange.new(0.6, 0.9),
                speed = NumberRange.new(0.3, 1),
                acc = Vector3.new(0, -24, 0),
            })
        end
        -- ripper teeth scrape sparks
        local rs = {}
        for i, p in pick(c, { "ToothTip", "RipperTooth" }, 3) do
            table.insert(
                rs,
                sparksAt(c, attach(c.mount, "Ripper" .. i, p, Vector3.new(0, 0.5, 1)), nil, 0.3)
            )
        end
        if #rs > 0 then
            addPulse(c, 2.6, 0.8, 1.3, 6, function(low)
                emit(rs[math.random(#rs)], 6, low)
            end)
        end
    end,
}

DEF.JetCar = {
    color = P.cyan,
    build = function(c)
        -- afterburners: blue core flames + core glow + heat shimmer
        local kits = {}
        for i, p in orFallback(pick(c, { "BurnerCore", "Nozzle" }, 2), rearPts(c, 1)) do
            local at, fl = flameAt(c, "Burner" .. i, p, Vector3.new(0, 0.03, 1), 1.1, NITRO, 9)
            fl.Lifetime = NumberRange.new(0.16, 0.26)
            haze(c, at, 1.2, 3, 6)
            lamp(c, at, seq({ { 0, P.cyan }, { 1, C(120, 160, 255) } }), 1.4, 0.5, 1.2)
            table.insert(kits, backfireKit(c, at, fl, P.cyan))
        end
        for i, p in pick(c, { "ShockDiamond" }, 2) do
            lamp(
                c,
                attach(c.mount, "Diamond" .. i, p),
                seq({ { 0, P.white }, { 1, P.cyan } }),
                0.9,
                0.45,
                1.4
            )
        end
        -- intakes suck air: faint streaks flowing into the nacelles
        for i, p in pick(c, { "IntakeDark", "IntakeLip" }, 2) do
            local v =
                volAt(c, "IntakeVol" .. i, p + Vector3.new(0, 0, -2.2), Vector3.new(1.4, 1.4, 0.2))
            emitter(v, {
                Name = "Intake",
                Texture = TEX.streak,
                Color = solid(C(220, 245, 255)),
                LightEmission = 0.4,
                Size = nseq({ { 0, 0.12 }, { 1, 0.05 } }),
                Squash = nseq({ { 0, 2 }, { 1, 2 } }),
                Orientation = Enum.ParticleOrientation.VelocityParallel,
                Transparency = nseq({ { 0, 1 }, { 0.3, 0.5 }, { 1, 1 } }),
                Lifetime = NumberRange.new(0.3),
                Rate = 3 * c.ks,
                Speed = NumberRange.new(7),
                EmissionDirection = Enum.NormalId.Back,
                ZOffset = 0.6,
            })
        end
        addPulse(c, 2.8, 0.8, 1.3, 8 * #kits, function(low)
            for _, k in kits do
                fireBackfire(k, low)
            end
        end)
        -- tail-plane nav lights blink red / green
        local tb = {}
        for i, p in sortX(pick(c, { "TipLight" }, 2)) do
            table.insert(
                tb,
                blinker(
                    c,
                    attach(c.mount, "Tip" .. i, p),
                    seq({ { 0, P.white }, { 1, if i == 1 then P.red else P.emerald } }),
                    0.9,
                    0.2
                )
            )
        end
        if #tb > 0 then
            addPulse(c, 1.2, 0, 0.6, 1, function()
                for _, e in tb do
                    emit(e, 1, false)
                end
            end)
        end
    end,
}

-- ---------- Dragon Egg (Mythic): dramatic, ≤70 ----------
DEF.DragonTruck = {
    color = P.lava,
    build = function(c)
        local ns = orFallback(
            pick(c, { "Nostril" }, 2),
            { Vector3.new(c.center.X, c.topY - 1.5, c.center.Z - c.size.Z / 2) }
        )
        for i, p in ns do
            local at = attach(c.mount, "Nostril" .. i, p, Vector3.new(0, 0.6, -1))
            smokeAt(c, at, SMOKE, 1.3, 0.45, 1.4)
            emitter(at, {
                Name = "NostrilEmbers",
                Texture = TEX.glintSharp,
                Color = EMBER,
                Size = nseq({ { 0, 0.18 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.6, 0.9),
                Rate = 1.2 * c.ks,
                Speed = NumberRange.new(1.5, 2.5),
                SpreadAngle = Vector2.new(25, 25),
                Acceleration = Vector3.new(0, 3, 0),
                ZOffset = 1,
            })
        end
        for i, p in pick(c, { "Eye" }, 2) do
            lamp(
                c,
                attach(c.mount, "Eye" .. i, p + Vector3.new(0, 0, -0.15)),
                seq({ { 0, P.lavaHi }, { 1, P.lava } }),
                1.1,
                0.45,
                1.2
            )
        end
        -- dragon breath: fire tongue forward from the snout + embers + smoke
        local sn = if #ns >= 2 then (ns[1] + ns[2]) / 2 else ns[1]
        local at = attach(c.mount, "Breath", sn + Vector3.new(0, 0, -0.4), Vector3.new(0, 0.12, -1))
        local fire = emitter(at, {
            Name = "Breath",
            Texture = TEX.fire,
            Color = FLAME,
            LightEmission = 0.7,
            Size = nseq({ { 0, 0.6 }, { 0.4, 2.2, 0.4 }, { 1, 0.6 } }),
            Transparency = nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
            Lifetime = NumberRange.new(0.35, 0.55),
            Speed = NumberRange.new(10, 15),
            SpreadAngle = Vector2.new(12, 12),
            Drag = 3,
            Rotation = NumberRange.new(0, 360),
            RotSpeed = NumberRange.new(-200, 200),
            Brightness = 2.5,
            ZOffset = 1.5,
        })
        local embers = sparksAt(c, at, EMBER, 0.3)
        embers.Acceleration = Vector3.new(0, 4, 0)
        embers.Lifetime = NumberRange.new(0.6, 1)
        local puff = smokeAt(c, at, SMOKE, 0, 1.2, 6)
        puff.Name = "BreathSmoke"
        local l = lightAt(c, at, P.lava, 16, 0)
        addPulse(c, 4.4, 1, 2, 22, function(low)
            emit(fire, 10, low)
            emit(embers, 8, low)
            task.delay(0.25, function()
                emit(puff, 4, low)
            end)
            lightPulse(l, 0, 4, 0.6)
        end)
        -- crystal shards glint
        for i, s in pickParts(c, { "Shard" }, 2) do
            twinkle(c, volOn(c, "Shard" .. i, s), {
                color = seq({ { 0, P.white }, { 1, C(255, 160, 120) } }),
                size = 0.55,
                rate = 1.2,
            })
        end
        -- embers drift off the wing membranes
        for i, w in pickParts(c, { "WingEdge", "WingMembrane" }, 2) do
            emitter(volOn(c, "Wing" .. i, w), {
                Name = "WingEmbers",
                Texture = TEX.glintSharp,
                Color = EMBER,
                Size = nseq({ { 0, 0.22 }, { 1, 0 } }),
                Lifetime = NumberRange.new(1.2, 1.8),
                Rate = 1.6 * c.ks,
                Speed = NumberRange.new(0.5, 1.2),
                Acceleration = Vector3.new(0, 1.8, 0),
                Drag = 0.5,
                ZOffset = 1,
            })
        end
    end,
}

DEF.RocketCouch = {
    color = C(255, 160, 60),
    build = function(c)
        -- side boosters + main rocket
        local fls = {}
        for i, p in orFallback(pick(c, { "BoosterFlame", "BoosterNozzle" }, 2), rearPts(c, 2)) do
            local _, fl = flameAt(c, "Booster" .. i, p, Vector3.new(0, -0.1, 1), 0.9, nil, 6)
            table.insert(fls, fl)
        end
        local nz = one(c, { "NozzleGlow", "FlameCore", "Nozzle" }, rearPts(c, 1)[1])
        local ra, rf = flameAt(c, "Rocket", nz, Vector3.new(0, -0.05, 1), 1.3, nil, 8)
        table.insert(fls, rf)
        -- smoke trail curling behind
        local trail = smokeAt(c, ra, seq({ { 0, P.smokeLight }, { 1, P.smokeMid } }), 1.6, 1, 4)
        trail.Name = "RocketTrail"
        local sp = sparksAt(c, ra, nil, 0.3)
        -- popcorn pops out of the bucket!
        local pc = one(c, { "Popcorn", "Kernel" }, topPt(c))
        local corn =
            scraps(c, attach(c.mount, "Popcorn", pc + Vector3.new(0, 0.3, 0), Vector3.yAxis), {
                name = "Popcorn",
                tex = TEX.glow,
                le = 0.1,
                color = seq({ { 0, C(255, 252, 235) }, { 1, C(255, 235, 170) } }),
                squash = nseq({ { 0, 0.2 }, { 1, -0.2 } }),
                size = 0.26,
                life = NumberRange.new(0.8, 1.1),
                speed = NumberRange.new(5, 7),
                spread = Vector2.new(35, 35),
                acc = Vector3.new(0, -26, 0),
                drag = 0.5,
            })
        -- soda fizz
        local sd = one(c, { "Straw", "SodaCan" }, topPt(c))
        local fz = bubblesAt(
            c,
            attach(c.mount, "Fizz", sd + Vector3.new(0, 0.3, 0), Vector3.yAxis),
            1.6,
            0.14
        )
        fz.Lifetime = NumberRange.new(0.6, 0.9)
        local l = lightAt(c, ra, P.lava, 12, 0.6)
        addPulse(c, 3.2, 0.8, 1.6, 18, function(low)
            for _, f in fls do
                surge(f, 2.5, 0.35)
            end
            emit(sp, 6, low)
            emit(corn, 6, low)
            lightPulse(l, 0.6, 3, 0.5)
        end)
    end,
}

DEF.UFOHover = {
    color = P.cyan,
    build = function(c)
        local s = one(
            c,
            { "BeamEmitter", "BeamRing" },
            Vector3.new(c.center.X, c.floorY + c.H * 0.4, c.center.Z)
        )
        -- tractor beam under the saucer (it IS the UFO's own emitter)
        local a0 = attach(c.mount, "Tractor0", s)
        local a1 = attach(c.mount, "Tractor1", Vector3.new(s.X, c.floorY + 0.1, s.Z))
        if not c.reveal then
            beam(a0, a1, {
                Name = "TractorBeam",
                LightEmission = 0.8,
                Texture = TEX.beamSoft,
                Color = seq({ { 0, P.ghostHi }, { 1, P.cyan } }),
                Width0 = c.footprint * 0.18,
                Width1 = c.footprint * 0.45,
                Transparency = nseq({ { 0, 0.45 }, { 0.8, 0.6 }, { 1, 0.9 } }),
                TextureSpeed = -0.7,
                TextureLength = 3,
            })
            if not c.low then
                beam(a0, a1, {
                    Name = "TractorRings",
                    Texture = TEX.dashRing,
                    Color = seq({ { 0, P.cyan }, { 1, P.emeraldHi } }),
                    Width0 = c.footprint * 0.15,
                    Width1 = c.footprint * 0.38,
                    Transparency = nseq({ { 0, 0.65 }, { 1, 0.9 } }),
                    TextureSpeed = -1.4,
                    TextureLength = 1.2,
                    TextureMode = Enum.TextureMode.Static,
                })
            end
        end
        -- pebbles + sparkles being lifted
        local v = volAt(
            c,
            "TractorVol",
            Vector3.new(s.X, c.floorY + 0.25, s.Z),
            Vector3.new(c.footprint * 0.3, 0.2, c.footprint * 0.3)
        )
        local lifted = twinkle(c, v, {
            color = seq({ { 0, P.white }, { 1, P.cyan } }),
            size = 0.4,
            rate = 3.5,
            life = NumberRange.new(1, 1.4),
            speed = NumberRange.new(1.5, 3),
            locked = false,
        })
        lifted.EmissionDirection = Enum.NormalId.Top
        lifted.SpreadAngle = Vector2.new(5, 5)
        local peb = scraps(c, v, {
            name = "Pebbles",
            color = seq({ { 0, C(150, 140, 125) }, { 1, C(110, 100, 90) } }),
            size = 0.2,
            squash = nseq({ { 0, 0 }, { 1, 0 } }),
            rate = 1.2,
            life = NumberRange.new(1.2, 1.5),
            speed = NumberRange.new(1.5, 2.5),
            spread = Vector2.new(5, 5),
            acc = Vector3.new(0, 0.5, 0),
            drag = 0.3,
        })
        peb.EmissionDirection = Enum.NormalId.Top
        -- rim lights chase around the disc
        local rim = pick(c, { "RimLight" }, 18)
        table.sort(rim, function(a, b)
            return math.atan2(a.Z - c.center.Z, a.X - c.center.X)
                < math.atan2(b.Z - c.center.Z, b.X - c.center.X)
        end)
        local rb = {}
        for i, p in rim do
            if i % 2 == 0 then
                table.insert(
                    rb,
                    blinker(
                        c,
                        attach(c.mount, "Rim" .. i, p),
                        seq({ { 0, P.white }, { 1, P.emeraldHi } }),
                        0.9,
                        0.35
                    )
                )
            end
        end
        if #rb > 0 then
            local ph = 0
            addPulse(c, 0.1, 0, 0.3, 1, function()
                ph += 1
                emit(rb[(ph % #rb) + 1], 1, false)
            end)
        end
        for i, p in pick(c, { "JetGlow" }, 4) do
            lamp(
                c,
                attach(c.mount, "Jet" .. i, p),
                seq({ { 0, P.cyan }, { 1, P.emeraldHi } }),
                1.2,
                0.5,
                1
            )
        end
        local l = lightAt(c, a1, P.cyan, 12, 1)
        addPulse(c, 2.6, 0.5, 1, 0, function()
            lightPulse(l, 1, 2.4, 0.8)
        end)
    end,
}

DEF.KrakenCar = {
    color = C(150, 90, 255),
    build = function(c)
        -- ink bubbles from the suction cups
        for i, p in orFallback(pick(c, { "Cup" }, 5), { c.center }) do
            bubblesAt(
                c,
                attach(c.mount, "Cup" .. i, p, Vector3.new(0, 1, 0)),
                1.2,
                0.35,
                seq({ { 0, C(230, 210, 255) }, { 1, C(150, 90, 255) } })
            )
        end
        for i, p in pick(c, { "BioSpot" }, 4) do
            lamp(
                c,
                attach(c.mount, "Bio" .. i, p),
                seq({ { 0, P.cyan }, { 1, C(150, 90, 255) } }),
                0.9,
                0.5,
                1
            )
        end
        -- raised tentacles drip sea water
        local tents = pick(c, { "Debris_TentacleUL" }, 1)
        for _, p in pick(c, { "Debris_TentacleUR" }, 1) do
            table.insert(tents, p)
        end
        for i, p in tents do
            drops(c, attach(c.mount, "TDrip" .. i, p - Vector3.new(0, 0.4, 0)), {
                name = "SeaDrip",
                color = seq({ { 0, P.white }, { 1, P.water } }),
                size = 0.2,
                rate = 1,
            })
        end
        -- ink clouds puffed from the rear tentacles
        local tips = pick(c, { "Debris_TentacleRL" }, 1)
        for _, p in pick(c, { "Debris_TentacleRR" }, 1) do
            table.insert(tips, p)
        end
        tips = orFallback(tips, rearPts(c, 2))
        local inks = {}
        for i, p in tips do
            table.insert(
                inks,
                emitter(attach(c.mount, "Ink" .. i, p, Vector3.new(0, 0.3, 1)), {
                    Name = "Ink",
                    Texture = TEX.smoke,
                    Color = seq({ { 0, P.ink }, { 1, P.inkDark } }),
                    LightEmission = 0,
                    LightInfluence = 0.4,
                    Brightness = 1,
                    Size = nseq({ { 0, 0.6 }, { 0.4, 2 }, { 1, 2.8 } }),
                    Transparency = nseq({ { 0, 0.2 }, { 0.6, 0.45 }, { 1, 1 } }),
                    Lifetime = NumberRange.new(1.4, 2),
                    Speed = NumberRange.new(2, 4),
                    SpreadAngle = Vector2.new(40, 40),
                    Drag = 1.5,
                    Rotation = NumberRange.new(0, 360),
                    RotSpeed = NumberRange.new(-40, 40),
                    ZOffset = 0.2,
                })
            )
        end
        local cr = pick(c, { "Crown" }, 1)
        if #cr > 0 then
            twinkle(
                c,
                attach(c.mount, "Crown", cr[1] + Vector3.new(0, 0.3, 0)),
                { color = seq({ { 0, P.white }, { 1, P.goldHi } }), size = 0.6, rate = 0.8 }
            )
        end
        addPulse(c, 4, 1, 2.2, 8, function(low)
            for _, e in inks do
                emit(e, 4, low)
            end
        end)
    end,
}

DEF.LavaGolem = {
    color = P.lava,
    build = function(c)
        for i, p in orFallback(pick(c, { "LavaDrip" }, 4), { c.center }) do
            drops(c, attach(c.mount, "Drip" .. i, p - Vector3.new(0, 0.2, 0)), {
                name = "LavaDrip",
                color = seq({ { 0, P.lavaHi }, { 0.5, P.lava }, { 1, P.crimson } }),
                le = 0.9,
                li = 0,
                bright = 2.5,
                size = 0.4,
                rate = 1.3,
                life = NumberRange.new(0.55, 0.75),
                acc = Vector3.new(0, -24, 0),
            })
        end
        -- glowing cracks in the forearms ooze embers
        for i, s in pickParts(c, { "ArmCrack" }, 2) do
            emitter(volOn(c, "Crack" .. i, s), {
                Name = "CrackEmbers",
                Texture = TEX.glintSharp,
                Color = EMBER,
                Size = nseq({ { 0, 0.22 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.8, 1.2),
                Rate = 1.5 * c.ks,
                Speed = NumberRange.new(0.5, 1.5),
                Acceleration = Vector3.new(0, 2.5, 0),
                ZOffset = 1,
            })
        end
        local belches = {}
        for i, p in orFallback(pick(c, { "Vent" }, 2), { topPt(c) }) do
            local at =
                attach(c.mount, "Vent" .. i, p + Vector3.new(0, 0.2, 0), Vector3.new(0, 1, 0.3))
            smokeAt(c, at, seq({ { 0, C(90, 70, 60) }, { 1, P.smokeDark } }), 1.2, 0.7, 2.2)
            local emb = emitter(at, {
                Name = "VentEmbers",
                Texture = TEX.glintSharp,
                Color = EMBER,
                Size = nseq({ { 0, 0.25 }, { 1, 0 } }),
                Lifetime = NumberRange.new(1, 1.5),
                Rate = 1.5 * c.ks,
                Speed = NumberRange.new(3, 6),
                SpreadAngle = Vector2.new(25, 25),
                Acceleration = Vector3.new(0, -4, 0),
                Drag = 0.8,
                ZOffset = 1.2,
            })
            local _, fl = flameAt(
                c,
                "VentFire" .. i,
                p + Vector3.new(0, 0.2, 0),
                Vector3.new(0, 1, 0.2),
                1.1,
                FLAME,
                0
            )
            table.insert(belches, { emb = emb, fl = fl })
        end
        local core = pick(c, { "MagmaCore" }, 1)
        local l: PointLight? = nil
        if #core > 0 then
            local at = attach(c.mount, "Core", core[1] + Vector3.new(0, 0, -0.3))
            lamp(c, at, seq({ { 0, P.lavaHi }, { 1, P.lava } }), 2, 0.5, 1.3)
            l = lightAt(c, at, P.lava, 14, 1)
        end
        addPulse(c, 3.8, 1, 1.8, 14, function(low)
            for _, b in belches do
                emit(b.fl, 6, low)
                emit(b.emb, 6, low)
            end
            lightPulse(l, 1, 3.5, 0.6)
        end)
    end,
}

DEF.PhoenixBike = {
    color = P.lava,
    build = function(c)
        -- fire feathers shed from the wings and tail, fluttering up and back
        local FEATHER =
            seq({ { 0, P.lavaHi }, { 0.35, P.lava }, { 0.75, P.crimson }, { 1, P.blood } })
        local srcs = pickParts(c, { "Debris_WingL" }, 1)
        for _, n in { "Debris_WingR", "Debris_Tail" } do
            for _, p in pickParts(c, { n }, 1) do
                table.insert(srcs, p)
            end
        end
        local back = c.body.CFrame:VectorToWorldSpace(Vector3.new(0, 0, 1.2))
        local fe = {}
        for i, s in srcs do
            table.insert(
                fe,
                emitter(volOn(c, "FeatherVol" .. i, s, Vector3.new(0.9, 0.6, 0.9)), {
                    Name = "FireFeathers",
                    Texture = TEX.streak,
                    Color = FEATHER,
                    LightEmission = 0.7,
                    Brightness = 2,
                    Size = nseq({ { 0, 0.2 }, { 0.2, 0.5, 0.1 }, { 1, 0 } }),
                    Squash = nseq({ { 0, 1.2 }, { 0.3, 0.4 }, { 0.6, 1.1 }, { 1, 0.5 } }),
                    Transparency = nseq({ { 0, 0 }, { 0.8, 0.25 }, { 1, 1 } }),
                    Lifetime = NumberRange.new(1.2, 1.7),
                    Rate = 1.8 * c.ks,
                    Speed = NumberRange.new(0.6, 1.4),
                    Acceleration = Vector3.new(0, 1.4, 0) + back,
                    Drag = 0.6,
                    Rotation = NumberRange.new(-30, 30),
                    RotSpeed = NumberRange.new(-90, 90),
                    ZOffset = 1,
                })
            )
        end
        -- exhaust pipes: flames
        for i, p in pick(c, { "ExhaustFlame" }, 2) do
            flameAt(c, "Pipe" .. i, p, Vector3.new(0, 0.15, 1), 0.7, nil, 4)
        end
        -- tail feathers trail embers
        local tail = one(c, { "TailEye", "TailFeather" }, rearPts(c, 1)[1])
        local te = emitter(attach(c.mount, "Tail", tail, Vector3.new(0, 0.4, 1)), {
            Name = "TailEmbers",
            Texture = TEX.glintSharp,
            Color = EMBER,
            Size = nseq({ { 0, 0.25 }, { 1, 0 } }),
            Lifetime = NumberRange.new(0.9, 1.3),
            Rate = 3 * c.ks,
            Speed = NumberRange.new(1.5, 3),
            SpreadAngle = Vector2.new(35, 35),
            Acceleration = Vector3.new(0, 2, 0),
            Drag = 0.8,
            ZOffset = 1.2,
        })
        local gem = pick(c, { "ChestGem" }, 1)
        if #gem > 0 then
            lamp(
                c,
                attach(c.mount, "Gem", gem[1]),
                seq({ { 0, P.lavaHi }, { 1, P.lava } }),
                1,
                0.45,
                1.2
            )
        end
        local l = lightAt(c, attach(c.mount, "Heart", c.center), P.lava, 12, 0.6)
        -- wing beat: a burst of feathers from both wings
        addPulse(c, 3.6, 0.8, 1.6, 4 * #fe + 4, function(low)
            for _, e in fe do
                emit(e, 4, low)
            end
            emit(te, 4, low)
            lightPulse(l, 0.6, 2.6, 0.5)
        end)
    end,
}

-- ---------- Golden Trophy (Exclusive): premium, ≤70, never washes out the model ----------
DEF.GhostHearse = {
    color = P.ghost,
    build = function(c)
        -- ghost wisps drift out of the haunted windows
        for i, p in
            orFallback(
                pick(c, { "GhostWindow" }, 2),
                { Vector3.new(c.center.X, c.topY - 1, c.center.Z) }
            )
        do
            local sx = if p.X > c.center.X then 1 else -1
            wispsAt(
                c,
                attach(
                    c.mount,
                    "Win" .. i,
                    p + Vector3.new(sx * 0.2, 0, 0),
                    Vector3.new(sx, 0.5, 0.2)
                ),
                seq({ { 0, P.ghostHi }, { 1, P.ghost } }),
                1.3,
                0.8,
                0.45
            )
        end
        -- lanterns flicker (candle-like, small)
        local lan = pick(c, { "Lantern", "CoachLampGlass" }, 4)
        for i, p in lan do
            local e = lamp(
                c,
                attach(c.mount, "Lantern" .. i, p),
                seq({ { 0, P.ghostHi }, { 1, P.ghost } }),
                1,
                0.45,
                2.4
            )
            e.Lifetime = NumberRange.new(0.25, 0.45)
            e.Size = nseq({ { 0, 0.7 }, { 0.5, 1, 0.25 }, { 1, 0.7 } })
        end
        local l = if #lan > 0
            then lightAt(c, attach(c.mount, "LanternLight", lan[1]), P.ghost, 10, 0.8)
            else nil
        addPulse(c, 1.3, 0.8, 0.6, 0, function()
            lightPulse(l, 0.8, 0.25, 0.12)
            task.delay(0.14, function()
                lightPulse(l, 0.25, 0.8, 0.2)
            end)
        end)
        -- ghostly fog rolls out of the exhaust
        for i, p in orFallback(pick(c, { "ExhaustGlow", "Exhaust" }, 2), rearPts(c, 2)) do
            local e = wispsAt(
                c,
                attach(c.mount, "Fog" .. i, p, Vector3.new(0, 0.1, 1)),
                seq({ { 0, P.ghost }, { 1, C(120, 200, 180) } }),
                1,
                1,
                0.3
            )
            e.Name = "GhostFog"
            e.Acceleration = Vector3.new(0, -0.2, 0.4)
        end
        -- soul eyes twinkle
        for i, p in pick(c, { "SoulEye", "MiniGhostEye" }, 4) do
            twinkle(
                c,
                attach(c.mount, "Soul" .. i, p),
                { color = seq({ { 0, P.white }, { 1, P.ghost } }), size = 0.4, rate = 0.6 }
            )
        end
        -- a ghost swoops up out of the coffin
        local cf = one(c, { "CoffinGlow", "Coffin" }, topPt(c))
        local soul = wispsAt(
            c,
            attach(c.mount, "Coffin", cf + Vector3.new(0, 0.3, 0), Vector3.yAxis),
            seq({ { 0, P.ghostHi }, { 1, P.ghost } }),
            0,
            1.4,
            0.6
        )
        soul.Speed = NumberRange.new(3, 4)
        soul.Lifetime = NumberRange.new(1.4, 1.8)
        addPulse(c, 4.6, 1, 2.4, 3, function(low)
            emit(soul, 3, low)
        end)
    end,
}

DEF.MechWalker = {
    color = P.cyan,
    build = function(c)
        -- reactor core: glow + crackling arcs + light on the beat
        local core = one(c, { "Core", "CoreHeart" }, c.center)
        local ca = attach(c.mount, "Reactor", core)
        lamp(c, ca, seq({ { 0, P.white }, { 1, P.cyan } }), 1.6, 0.4, 1.4)
        emitter(ca, {
            Name = "ReactorArcs",
            Texture = TEX.lightning,
            Color = seq({ { 0, P.white }, { 1, P.cyan } }),
            LightEmission = 0.8,
            Size = nseq({ { 0, 0.5 }, { 1, 0.2 } }),
            Squash = nseq({ { 0, 1.2 }, { 1, 1.2 } }),
            Lifetime = NumberRange.new(0.08, 0.14),
            Rate = 4 * c.ks,
            Speed = NumberRange.new(0),
            Rotation = NumberRange.new(0, 360),
            LockedToPart = true,
            ZOffset = 1.5,
        })
        local l = lightAt(c, ca, P.cyan, 12, 0.8)
        -- steam vents hiss in a ripple (white, alpha)
        local steams = {}
        for i, p in pick(c, { "SideVent" }, 4) do
            local sx = if p.X > c.center.X then 1 else -1
            table.insert(
                steams,
                emitter(attach(c.mount, "Vent" .. i, p, Vector3.new(sx, 0.4, 0.2)), {
                    Name = "Steam",
                    Texture = TEX.smoke,
                    Color = solid(P.white),
                    LightEmission = 0,
                    LightInfluence = 0.6,
                    Size = nseq({ { 0, 0.3 }, { 1, 1.8 } }),
                    Transparency = nseq({ { 0, 0.3 }, { 1, 1 } }),
                    Lifetime = NumberRange.new(0.6, 0.9),
                    Speed = NumberRange.new(6, 8),
                    SpreadAngle = Vector2.new(10, 10),
                    Drag = 3,
                    Acceleration = Vector3.new(0, 3, 0),
                    Rotation = NumberRange.new(0, 360),
                })
            )
        end
        -- exhaust stacks: heat shimmer
        for i, p in pick(c, { "StackGlow", "Stack" }, 2) do
            haze(
                c,
                attach(c.mount, "Stack" .. i, p + Vector3.new(0, 0.2, 0), Vector3.yAxis),
                0.8,
                1.6,
                2.5
            )
        end
        -- back thrusters idle
        for i, p in pick(c, { "ThrusterGlow" }, 2) do
            local _, f = flameAt(c, "Thruster" .. i, p, Vector3.new(0, -0.4, 1), 0.6, NITRO, 4)
            f.Lifetime = NumberRange.new(0.12, 0.2)
        end
        for i, p in pick(c, { "BarrelGlow", "MuzzleGlow" }, 2) do
            lamp(
                c,
                attach(c.mount, "Muzzle" .. i, p),
                seq({ { 0, P.white }, { 1, P.cyan } }),
                0.8,
                0.5,
                1
            )
        end
        addPulse(c, 3.4, 0.6, 1.6, 4 * #steams, function(low)
            lightPulse(l, 0.8, 3, 0.5)
            for k, e in steams do
                task.delay(k * 0.07, function()
                    emit(e, 4, low)
                end)
            end
        end)
    end,
}

DEF.GoldenHypercar = {
    color = P.gold,
    build = function(c)
        local GOLD = seq({ { 0, P.white }, { 0.4, P.goldHi }, { 1, P.gold } })
        -- crown gem: a crisp star glint (small)
        local gem =
            one(c, { "CrownGem" }, Vector3.new(c.center.X, c.topY, c.center.Z - c.size.Z * 0.4))
        twinkle(
            c,
            attach(c.mount, "CrownGem", gem + Vector3.new(0, 0.15, 0)),
            { color = GOLD, size = 1, rate = 0.7, life = NumberRange.new(0.5) }
        )
        -- gold glitter + heat from the exhausts
        for i, p in orFallback(pick(c, { "ExhaustGlow", "Exhaust" }, 2), rearPts(c, 2)) do
            local a = attach(c.mount, "Exhaust" .. i, p, Vector3.new(0, 0.15, 1))
            local g = twinkle(c, a, {
                color = GOLD,
                size = 0.3,
                rate = 4,
                life = NumberRange.new(0.7, 1),
                speed = NumberRange.new(3, 5),
                locked = false,
                acc = Vector3.new(0, -5, 0),
            })
            g.SpreadAngle = Vector2.new(18, 18)
            g.Drag = 2
            haze(c, a, 0.8, 1.6, 3)
        end
        -- engine bay heat shimmer under the glass
        local eg = one(c, { "EngineGlass", "Plenum" }, topPt(c))
        haze(c, attach(c.mount, "Bay", eg + Vector3.new(0, 0.2, 0), Vector3.yAxis), 1.2, 2, 2)
        -- glints race along the gold character lines
        for i, p in pickParts(c, { "CharLine" }, 2) do
            twinkle(c, volOn(c, "Line" .. i, p), { color = GOLD, size = 0.5, rate = 1.6 })
        end
        -- headlights flick on in a sweep
        local fl = {}
        for i, p in sortX(pick(c, { "Headlight" }, 4)) do
            table.insert(
                fl,
                popAt(
                    attach(c.mount, "Head" .. i, p + Vector3.new(0, 0, -0.2)),
                    seq({ { 0, P.white }, { 1, P.goldHi } }),
                    1.4
                )
            )
        end
        addPulse(c, 3.4, 0.6, 1.6, #fl, function()
            for k, e in fl do
                task.delay(k * 0.06, function()
                    emit(e, 1, false)
                end)
            end
        end)
    end,
}

DEF.DiamondLimo = {
    color = C(200, 235, 255),
    build = function(c)
        local ICE = seq({ { 0, P.white }, { 0.5, C(200, 240, 255) }, { 1, C(225, 205, 255) } })
        -- diamond glints running along the chrome (belt line, roof chrome, grille + tail ice)
        local chrome = {}
        for _, n in { "BeltIceR", "BeltIceL", "RoofChromeR", "RoofChromeL", "GrilleIce", "TailIce" } do
            for _, p in pickParts(c, { n }, 1) do
                table.insert(chrome, p)
            end
        end
        local gl = {}
        for i, p in chrome do
            table.insert(
                gl,
                twinkle(
                    c,
                    volOn(c, "Chrome" .. i, p, Vector3.new(1, 1.4, 1)),
                    { color = ICE, size = 0.55, rate = 1.1, life = NumberRange.new(0.4, 0.6) }
                )
            )
        end
        -- the crystal crest throws prism sparkles (small, sharp)
        for _, n in { "CrystalMainTip", "CrystalL1Tip", "CrystalR1Tip" } do
            for _, p in pick(c, { n }, 1) do
                twinkle(
                    c,
                    attach(c.mount, n, p),
                    { color = ICE, size = if n == "CrystalMainTip" then 0.9 else 0.6, rate = 0.7 }
                )
            end
        end
        -- champagne fizz from the bottle in the cabin
        local bt = one(c, { "BottleFoil", "Bottle" }, topPt(c))
        local fz = bubblesAt(
            c,
            attach(c.mount, "Champagne", bt + Vector3.new(0, 0.2, 0), Vector3.yAxis),
            2.4,
            0.16,
            seq({ { 0, P.white }, { 1, P.goldHi } })
        )
        fz.Lifetime = NumberRange.new(0.8, 1.1)
        -- hub gems wink
        for i, p in pick(c, { "HubGemCore", "HubGem" }, 4) do
            twinkle(c, attach(c.mount, "Hub" .. i, p), { color = ICE, size = 0.5, rate = 0.4 })
        end
        -- "shine pass": a glint sweeps along the chrome
        addPulse(c, 3.2, 0.6, 1.5, #gl * 2, function(low)
            for k, e in gl do
                task.delay(k * 0.05, function()
                    emit(e, 2, low)
                end)
            end
        end)
    end,
}

DEF.RoyalChariot = {
    color = P.gold,
    build = function(c)
        local GOLD = seq({ { 0, P.white }, { 0.4, P.goldHi }, { 1, P.gold } })
        -- gold dust sifts down from the crown
        local cr = one(c, { "Orb", "CrownCap", "Debris_Crown" }, topPt(c))
        local dust =
            twinkle(c, attach(c.mount, "Crown", cr + Vector3.new(0, 0.1, 0), Vector3.yAxis), {
                color = GOLD,
                size = 0.25,
                rate = 4,
                life = NumberRange.new(1.6, 2.2),
                speed = NumberRange.new(0.6, 1.4),
                locked = false,
                acc = Vector3.new(0, -1.6, 0),
            })
        dust.SpreadAngle = Vector2.new(70, 70)
        dust.Drag = 0.6
        for i, p in pick(c, { "CrownGemCore", "CrownGem" }, 4) do
            twinkle(
                c,
                attach(c.mount, "CrownGem" .. i, p),
                { color = seq({ { 0, P.white }, { 1, C(120, 170, 255) } }), size = 0.5, rate = 0.5 }
            )
        end
        -- four lanterns flicker like candles
        local lans = {}
        for _, n in { "LanternFLGlass", "LanternFRGlass", "LanternBLGlass", "LanternBRGlass" } do
            for _, p in pick(c, { n }, 1) do
                table.insert(lans, p)
            end
        end
        for i, p in lans do
            local e = lamp(
                c,
                attach(c.mount, "Lantern" .. i, p),
                seq({ { 0, P.goldHi }, { 1, P.amber } }),
                1,
                0.4,
                2.4
            )
            e.Lifetime = NumberRange.new(0.25, 0.45)
            e.Size = nseq({ { 0, 0.7 }, { 0.5, 1, 0.25 }, { 1, 0.7 } })
        end
        local l = if #lans > 0
            then lightAt(c, attach(c.mount, "LanternLight", lans[1]), P.amber, 9, 0.8)
            else nil
        addPulse(c, 1.1, 0.7, 0.5, 0, function()
            lightPulse(l, 0.8, 0.3, 0.1)
            task.delay(0.12, function()
                lightPulse(l, 0.3, 0.8, 0.2)
            end)
        end)
        -- jewels along the rim and arch twinkle
        local jw = pick(c, { "RimJewelCore", "RimJewel" }, 5)
        for _, p in pick(c, { "ArchJewelCore", "ArchJewel" }, 3) do
            table.insert(jw, p)
        end
        for i, p in jw do
            twinkle(c, attach(c.mount, "Jewel" .. i, p), {
                color = seq({
                    { 0, P.white },
                    { 0.5, C(255, 120, 150) },
                    { 1, C(120, 170, 255) },
                }),
                size = 0.45,
                rate = 0.45,
            })
        end
        -- royal fanfare: gold dust shower from the crown
        addPulse(c, 4, 0.8, 2, 10, function(low)
            emit(dust, 10, low)
        end)
    end,
}

DEF.NeonJetBike = {
    color = P.magenta,
    build = function(c)
        local MAG = seq({ { 0, P.white }, { 0.3, P.magenta }, { 1, P.violet } })
        local CY = seq({ { 0, P.white }, { 0.3, P.cyan }, { 1, C(60, 120, 255) } })
        -- neon light comets racing around both wheel rims
        for i, w in wheels(c) do
            local col = if i % 2 == 1 then MAG else CY
            wheelComet(c, w, col, 0, 9)
            wheelComet(c, w, col, math.pi, 9)
        end
        -- main thruster: magenta jet + heat shimmer
        local th = one(c, { "ThrusterHot", "ThrusterCore", "Thruster" }, rearPts(c, 1)[1])
        local ta, tf = flameAt(c, "Thruster", th, Vector3.new(0, 0.05, 1), 0.9, MAG, 8)
        tf.Lifetime = NumberRange.new(0.14, 0.22)
        haze(c, ta, 0.9, 2, 4)
        -- side jets: cyan cores
        local jets = { tf }
        for i, p in pick(c, { "NozzleHot", "NozzleCore" }, 2) do
            local _, f = flameAt(c, "Jet" .. i, p, Vector3.new(0, 0.05, 1), 0.6, CY, 5)
            f.Lifetime = NumberRange.new(0.12, 0.2)
            table.insert(jets, f)
        end
        -- tesla coils crackle
        local coils = pick(c, { "CoilGlow1" }, 1)
        for _, p in pick(c, { "CoilGlow3" }, 1) do
            table.insert(coils, p)
        end
        for i, p in coils do
            emitter(attach(c.mount, "Coil" .. i, p), {
                Name = "CoilArc",
                Texture = TEX.lightning,
                Color = MAG,
                LightEmission = 0.8,
                Size = nseq({ { 0, 0.45 }, { 1, 0.15 } }),
                Lifetime = NumberRange.new(0.08, 0.12),
                Rate = 3 * c.ks,
                Speed = NumberRange.new(0),
                Rotation = NumberRange.new(0, 360),
                LockedToPart = true,
                ZOffset = 1.5,
            })
        end
        local l = lightAt(c, ta, P.magenta, 10, 0.6)
        addPulse(c, 3, 0.6, 1.4, 0, function()
            for _, f in jets do
                surge(f, 2.5, 0.3)
            end
            lightPulse(l, 0.6, 2.6, 0.4)
        end)
    end,
}

local function sigKey(model: Model): string?
    local forced = model:GetAttribute("VehicleFx")
    if typeof(forced) == "string" and DEF[forced] then
        return forced
    end
    local key = string.gsub(model.Name, "[%s_%-]", "")
    if DEF[key] then
        return key
    end
    return nil
end

-- unknown future vehicle: a tiny, rarity-scaled glint on its own body (no aura)
local FALLBACK_RATE: { [string]: number } = {
    Common = 0.3,
    Uncommon = 0.5,
    Rare = 0.8,
    Epic = 1.1,
    Legendary = 1.5,
    Mythic = 1.8,
    Exclusive = 1.8,
}
local function fallbackBuild(c: Ctx, rarity: string)
    local v = volAt(
        c,
        "BodyVol",
        Vector3.new(c.center.X, c.center.Y + c.H * 0.15, c.center.Z),
        Vector3.new(c.size.X * 0.8, c.H * 0.6, c.size.Z * 0.8)
    )
    twinkle(c, v, {
        color = seq({ { 0, P.white }, { 1, P.silver } }),
        size = 0.6,
        rate = FALLBACK_RATE[rarity] or 0.3,
    })
end

-- ===== core =====
local RARITIES = {
    Common = true,
    Uncommon = true,
    Rare = true,
    Epic = true,
    Legendary = true,
    Mythic = true,
    Exclusive = true,
}
local ALIAS: { [string]: string } = { Secret = "Mythic", Robux = "Exclusive" }
local CASE_RARITY: { [string]: string } = {
    JunkCrate = "Common",
    Toolbox = "Uncommon",
    GarageVault = "Rare",
    NitroEngine = "Epic",
    CrystalCore = "Legendary",
    DragonEgg = "Mythic",
    GoldenTrophy = "Exclusive",
}

local function rarityOf(model: Model): string
    local r = model:GetAttribute("Rarity")
    if typeof(r) == "string" then
        if RARITIES[r] then
            return r
        elseif ALIAS[r] then
            return ALIAS[r]
        end
    end
    local case = model:GetAttribute("Case")
    if typeof(case) ~= "string" then
        case = model.Parent and model.Parent.Name
    end
    local key = string.gsub(tostring(case), "^Case_", "")
    key = string.gsub(key, "%s", "")
    return CASE_RARITY[key] or "Common"
end

local function bodyOf(model: Model): BasePart?
    local b = model.PrimaryPart or model:FindFirstChild("Body")
    if b and b:IsA("BasePart") then
        return b
    end
    return model:FindFirstChildWhichIsA("BasePart", true)
end

local function isMutated(model: Model): boolean
    return typeof(model:GetAttribute("Mutation")) == "string"
end

-- rarity = richness of the vehicle's own effect (rate multiplier on top of the authored values)
local RICH: { [string]: number } = {
    Common = 1,
    Uncommon = 1,
    Rare = 1.1,
    Epic = 1.15,
    Legendary = 1.25,
    Mythic = 1.35,
    Exclusive = 1.4,
}

local function makeCtx(model: Model, body: BasePart, st: State, reveal: boolean): Ctx
    local cf, size = model:GetBoundingBox()
    local center = body.CFrame:PointToObjectSpace(cf.Position)
    local low = isLow()
    local mount = Host.part("VehicleMount")
    mount.Anchored = false
    mount.Massless = true
    mount.Locked = false
    mount.CFrame = body.CFrame
    mount.Parent = st.folder
    weld(mount, body)
    return {
        st = st,
        folder = st.folder,
        mount = mount,
        body = body,
        floorY = center.Y - size.Y / 2,
        topY = center.Y + size.Y / 2,
        center = center,
        size = size,
        footprint = math.max(size.X, size.Z),
        H = size.Y,
        low = low,
        ks = (if low then 0.5 else 1) * (if st.mutated then 0.7 else 1) * (RICH[st.rarity] or 1),
        model = model,
        lights = 0,
        reveal = reveal,
    }
end

local function newState(
    model: Model,
    rarity: string,
    sig: string?,
    parent: Instance,
    body: BasePart,
    animate: boolean
): State
    local folder = Instance.new("Folder")
    folder.Name = FX_NAME
    local target = Instance.new("ObjectValue")
    target.Name = "Target"
    target.Value = model
    target.Parent = folder
    folder:SetAttribute("Rarity", rarity)
    folder:SetAttribute("Signature", sig or "")
    folder:SetAttribute("Version", "v2-individual")
    folder.Parent = parent
    return {
        model = model,
        rarity = rarity,
        sig = sig,
        folder = folder,
        body = body,
        tweens = {},
        toggles = {},
        movers = {},
        pulses = {},
        conns = {},
        active = true,
        acc = 0,
        animate = animate,
        parent = parent,
        mutated = isMutated(model),
    }
end

local function build(c: Ctx, rarity: string, sig: string?)
    local ok, err = pcall(function()
        if sig then
            DEF[sig].build(c)
        else
            fallbackBuild(c, rarity)
        end
    end)
    if not ok then
        warn(`[VFX] VehicleFx {sig or "fallback"} on {c.model.Name}: {err}`)
    end
end

local function place(st: State, t: number)
    local base = st.body.CFrame
    local parts: { BasePart } = {}
    local cfs: { CFrame } = {}
    for _, m in st.movers do
        if m.part.Parent then
            table.insert(parts, m.part)
            table.insert(cfs, base * m.rel(t))
        end
    end
    if #parts > 0 then
        workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
    end
end

local function setActive(st: State, on: boolean)
    for _, inst in st.toggles do
        if inst.Parent then
            (inst :: any).Enabled = on
        end
    end
end

local function stepVehicles(dt: number, clock: number, low: boolean, camPos: Vector3?)
    for _, st in states do
        if not (st.animate and st.body.Parent) then
            continue
        end
        local dist = if camPos then (st.body.Position - camPos).Magnitude else 0
        local on = dist < CULL_DIST
        if on ~= st.active then
            st.active = on
            setActive(st, on)
        end
        if not on then
            continue
        end
        st.acc += dt
        local interval = if low or dist > NEAR_DIST then 1 / 20 else 0
        if st.acc >= interval then
            st.acc = 0
            place(st, clock)
        end
        for _, p in st.pulses do
            if p.nextAt <= 0 then
                p.nextAt = clock - p.nextAt
            elseif clock >= p.nextAt then
                p.nextAt = clock + p.every + (math.random() * 2 - 1) * p.jitter
                p.fn(low)
            end
        end
    end
end

local function findFx(model: Model): { Folder }
    local found = {}
    local function scan(root: Instance?)
        if not root then
            return
        end
        for _, ch in root:GetChildren() do
            if ch.Name == FX_NAME and ch:IsA("Folder") then
                local t = ch:FindFirstChild("Target")
                if t and t:IsA("ObjectValue") and t.Value == model then
                    table.insert(found, ch)
                end
            end
        end
    end
    scan(model)
    scan(workspace:FindFirstChild("VfxLocal"))
    return found
end

-- v2: every known vehicle (all tiers) has its own effect key
function VehicleFx.signature(model: Model): string?
    return sigKey(model)
end

function VehicleFx.clear(model: Model)
    local st = states[model]
    if st then
        for _, tw in st.tweens do
            tw:Cancel()
        end
        for _, cn in st.conns do
            cn:Disconnect()
        end
        states[model] = nil
    end
    for _, f in findFx(model) do
        f:Destroy()
    end
    if next(states) == nil then
        Mutations.removeTicker(VehicleFx)
    end
end

function VehicleFx.apply(model: Model, opts: { parent: Instance?, animate: boolean? }?): boolean
    VehicleFx.clear(model)
    local body = bodyOf(model)
    if not body then
        warn(`[VFX] VehicleFx.apply: no body for {model:GetFullName()}`)
        return false
    end
    local o = opts or {}
    local animate = if o.animate ~= nil then o.animate else RunService:IsRunning()
    local rarity = rarityOf(model)
    local sig = sigKey(model)
    local st = newState(model, rarity, sig, o.parent or Host.folder(), body, animate)
    local c = makeCtx(model, body, st, false)
    build(c, rarity, sig)
    for _, d in st.folder:GetDescendants() do
        if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
            table.insert(st.toggles, d)
        end
    end
    for _, p in st.pulses do
        p.nextAt = -p.nextAt
    end
    place(st, 0)
    states[model] = st
    table.insert(
        st.conns,
        model:GetAttributeChangedSignal("Mutation"):Connect(function()
            if states[model] == st and st.mutated ~= isMutated(model) then
                task.defer(VehicleFx.apply, model, { parent = st.parent, animate = st.animate })
            end
        end)
    )
    if animate then
        table.insert(
            st.conns,
            model.AncestryChanged:Connect(function(_, parent)
                if parent == nil then
                    VehicleFx.clear(model)
                end
            end)
        )
        Mutations.addTicker(VehicleFx, stepVehicles)
    end
    return true
end

-- One-shot "new vehicle revealed": the vehicle's OWN effect blooms for a moment (every emitter puffs a
-- themed handful, every pulse fires — twice from Rare up), plus one small star glint above the roof.
-- No pillar / ring / flash over the model. Richer tiers = more particles + a tinted light kick.
local REVEAL: { [string]: { cap: number, twice: boolean, light: number } } = {
    Common = { cap = 4, twice = false, light = 0 },
    Uncommon = { cap = 5, twice = false, light = 0 },
    Rare = { cap = 6, twice = true, light = 2.5 },
    Epic = { cap = 7, twice = true, light = 3 },
    Legendary = { cap = 9, twice = true, light = 4 },
    Mythic = { cap = 10, twice = true, light = 4.5 },
    Exclusive = { cap = 10, twice = true, light = 4.5 },
}
function VehicleFx.burst(model: Model)
    local body = bodyOf(model)
    if not body then
        return
    end
    local rarity = rarityOf(model)
    local sig = sigKey(model)
    local R = REVEAL[rarity] or REVEAL.Common
    local st = newState(model, rarity, sig, Host.folder(), body, false)
    st.folder.Name = "VehicleBurst"
    local c = makeCtx(model, body, st, true)
    local low = c.low
    build(c, rarity, sig)
    local ok, err = pcall(function()
        local ems = {}
        for _, d in st.folder:GetDescendants() do
            if d:IsA("ParticleEmitter") then
                table.insert(ems, d)
                if d.Rate > 0 then
                    emit(d, math.clamp(math.floor(d.Rate * 1.5 + 2), 2, R.cap), low)
                end
            end
        end
        for _, p in st.pulses do
            task.spawn(p.fn, low)
            if R.twice then
                task.delay(0.45, p.fn, low)
            end
        end
        local def = if sig then DEF[sig] else nil
        local col = if def then def.color else P.white
        local top = attach(c.mount, "RevealStar", Vector3.new(c.center.X, c.topY + 0.8, c.center.Z))
        local star =
            popAt(top, seq({ { 0, P.white }, { 1, col } }), math.min(3, c.footprint * 0.25))
        star.Lifetime = NumberRange.new(0.3)
        emit(star, 1, false)
        if R.light > 0 and not low then
            local l = Instance.new("PointLight")
            l.Color = col
            l.Range = c.footprint * 1.6
            l.Shadows = false
            l.Parent = top
            lightPulse(l, 0, R.light, 0.9)
        end
        -- ambient emitters stop after the bloom so the burst ends cleanly
        task.delay(1.4, function()
            for _, e in ems do
                if e.Parent then
                    e.Enabled = false
                end
            end
        end)
    end)
    if not ok then
        warn(`[VFX] VehicleFx.burst {rarity}: {err}`)
    end
    Debris:AddItem(st.folder, 3.5)
    local live = states[model]
    if live and live.animate then
        for _, p in live.pulses do
            task.spawn(p.fn, low)
        end
    end
end

-- Budget check: particles alive at steady state (Σ Rate × mean Lifetime) + one round of every pulse (peak).
function VehicleFx.stats(model: Model): { [string]: any }?
    local st = states[model]
    if not st then
        return nil
    end
    local steady, emitters, beams, trails, lights, pulseN = 0, 0, 0, 0, 0, 0
    for _, d in st.folder:GetDescendants() do
        if d:IsA("ParticleEmitter") then
            emitters += 1
            steady += d.Rate * (d.Lifetime.Min + d.Lifetime.Max) / 2
        elseif d:IsA("Beam") then
            beams += 1
        elseif d:IsA("Trail") then
            trails += 1
        elseif d:IsA("PointLight") then
            lights += 1
        end
    end
    for _, p in st.pulses do
        -- fast strobes (≤1 s period) keep only ~1 particle alive
        pulseN += if p.every <= 1 then 1 else p.n
    end
    return {
        rarity = st.rarity,
        signature = st.sig,
        mutated = st.mutated,
        steady = math.floor(steady + 0.5),
        peak = math.floor(steady + pulseN + 0.5),
        emitters = emitters,
        beams = beams,
        trails = trails,
        lights = lights,
        movers = #st.movers,
        pulses = #st.pulses,
    }
end

-- Showcase: every vehicle in Workspace._VehicleRoster/<Case>/<Vehicle> (re-run to pick up new vehicles).
function VehicleFx.startShowcase(animate: boolean?)
    local roster = workspace:FindFirstChild("_VehicleRoster")
    if not roster then
        return 0
    end
    local vl = workspace:FindFirstChild("VfxLocal")
    if vl then
        for _, f in vl:GetChildren() do
            if f.Name == FX_NAME then
                local t = f:FindFirstChild("Target")
                local m = t and (t :: ObjectValue).Value
                if not (m and m:IsDescendantOf(workspace)) then
                    f:Destroy()
                end
            end
        end
    end
    local n = 0
    for _, case in roster:GetChildren() do
        for _, m in case:GetChildren() do
            if m:IsA("Model") and bodyOf(m) then
                if
                    VehicleFx.apply(
                        m,
                        { animate = if animate ~= nil then animate else RunService:IsRunning() }
                    )
                then
                    n += 1
                end
            end
        end
    end
    return n
end

VehicleFx.signatures = DEF
return VehicleFx
