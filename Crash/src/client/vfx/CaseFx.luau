--!strict
-- VFX кейсов «Crash» (зона VFX-агента). У кейсов нет мутаций — эффекты только подчёркивают саму модель,
-- в её стилистике, а громкость растёт с тиром: Common почти ничего, Mythic/Robux — самое богатое.
-- API:
--   CaseFx.apply(caseModel, opts?)   -- построить пресет (по атрибуту Tier, иначе по имени Case_*)
--   CaseFx.clear(caseModel)          -- убрать эффекты
--   CaseFx.burst(caseModel)          -- короткий всплеск «распаковка готова» (по окончании таймера)
--   CaseFx.preset(caseModel) -> string?, CaseFx.stats(caseModel) -> оценка частиц/Beam/света
--   opts = { parent: Instance?, animate: boolean? }
--     parent  — куда класть эффекты (по умолчанию Workspace.VfxLocal; в модель НЕ кладём — её правит 3D)
--     animate — пульсы/орбиты/вращение (по умолчанию = RunService:IsRunning(); в Edit — статичный кадр)
-- Эффекты читают Body (PrimaryPart) и детали модели по имени (LockCap, ExhaustHole, LavaCrack, ...) в момент
-- apply; модель не изменяется (только WeldConstraint внутри наших деталей FX). Нет детали — запасная точка.
-- Анимация — общий цикл Mutations (addTicker): BulkMoveTo, дистанционный cull, Low = 20 Гц.
-- Пресеты, текстуры, бюджеты — docs/reports/vfx-cases.md.

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Host = require(script.Parent.Host)
local Mutations = require(script.Parent.Mutations)
local Quality = require(script.Parent.Quality)

local CaseFx = {}

local FX_NAME = "CaseFX"
local CULL_DIST = 320
local NEAR_DIST = 140

type Mover = { part: BasePart, rel: (number) -> CFrame }
type Pulse = { every: number, jitter: number, nextAt: number, fn: (boolean) -> () }
type State = {
    model: Model,
    preset: string,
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
}
type Ctx = {
    st: State,
    folder: Folder,
    mount: BasePart, -- invisible, CFrame = Body.CFrame, welded to Body: attachments use body-space offsets
    hub: BasePart, -- anchored, spins around the case (moved by the loop)
    body: BasePart,
    floorY: number, -- pad level in body space
    topY: number, -- top of the model in body space
    center: Vector3, -- bounding box centre in body space
    size: Vector3,
    footprint: number,
    R: number,
    H: number,
    low: boolean,
    k: number,
    model: Model,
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
local function rid(n: number): string
    return "rbxassetid://" .. tostring(n)
end

-- Same Creator Store pack as the mutations (Alex's VFX Texture Pack Expansion, 15527901599) + engine built-ins.
local TEX = {
    mandala = rid(12403097047),
    sunRays = rid(12363853508),
    techRing = rid(9563595028),
    dashRing = rid(9563796105),
    hexagon = rid(3113323162),
    ringThin = rid(12363857500),
    ringGlow = rid(1266170131),
    glint = rid(14198353638),
    glintSharp = rid(11815755770),
    star5 = rid(12362732821),
    spikyRing = rid(15268142082),
    beamSoft = rid(15270335786),
    streak = rid(14191603094),
    glow = rid(867619398),
    fire = "rbxasset://textures/particles/fire_main.dds",
    smoke = "rbxasset://textures/particles/smoke_main.dds",
    spark = "rbxasset://textures/particles/sparkles_main.dds",
}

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
        a.CFrame = Host.alignY(pos, up) -- particles (EmissionDirection Top) go along `up`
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

-- all parts of the model whose name starts with one of `names` → offsets in body space
local function find(c: Ctx, names: { string }, limit: number?): { Vector3 }
    local out = {}
    for _, d in c.model:GetDescendants() do
        if d:IsA("BasePart") then
            for _, n in names do
                if string.sub(d.Name, 1, #n) == n then
                    table.insert(out, c.body.CFrame:PointToObjectSpace(d.Position))
                    break
                end
            end
        end
    end
    if limit and #out > limit then
        -- keep an even spread
        local kept = {}
        for i = 1, limit do
            table.insert(kept, out[math.floor((i - 1) * #out / limit) + 1])
        end
        return kept
    end
    return out
end

local function partNamed(c: Ctx, name: string): BasePart?
    local p = c.model:FindFirstChild(name, true)
    return if p and p:IsA("BasePart") then p else nil
end

local function rel(c: Ctx, p: BasePart): Vector3
    return c.body.CFrame:PointToObjectSpace(p.Position)
end

local function addPulse(c: Ctx, every: number, jitter: number, first: number, fn: (boolean) -> ())
    table.insert(c.st.pulses, { every = every, jitter = jitter, nextAt = first, fn = fn })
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
    if c.low then
        return nil
    end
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

local function _loopTween(
    c: Ctx,
    inst: Instance,
    time: number,
    goal: { [string]: any },
    style: Enum.EasingStyle?
)
    if not c.st.animate then
        return
    end
    local tw = TweenService:Create(
        inst,
        TweenInfo.new(time, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        goal
    )
    tw:Play()
    table.insert(c.st.tweens, tw)
end

-- volume part (for Box-shaped emitters), welded to the mount
local function volPart(c: Ctx, name: string, offset: Vector3, size: Vector3): Part
    local p = Host.part(name)
    p.Anchored = false
    p.Massless = true
    p.Locked = false
    p.Size = size
    p.CFrame = c.body.CFrame * CFrame.new(offset)
    p.Parent = c.folder
    weld(p, c.mount)
    return p
end

-- ===== GROUND emblem: SurfaceGui disk at pad level (engine tweens rotate it, no Lua per frame) =====
type Layer = { tex: string, color: Color3, scale: number, alpha: number, period: number }
type PulseRing = { tex: string, color: Color3, period: number, count: number, alpha: number? }
local function emblem(
    c: Ctx,
    scale: number,
    brightness: number,
    layers: { Layer },
    pulse: PulseRing?,
    stars: {
        tex: string,
        color: Color3,
        n: number,
        radius: number,
        size: number,
        period: number,
    }?
)
    local d = c.footprint * scale
    local disk = Host.part("CaseEmblem")
    disk.Anchored = false
    disk.Massless = true
    disk.Locked = false
    disk.Size = Vector3.new(d, 0.05, d)
    disk.CFrame = c.body.CFrame * CFrame.new(c.center.X, c.floorY + 0.03, c.center.Z)
    disk.Parent = c.folder
    weld(disk, c.mount)

    local gui = Instance.new("SurfaceGui")
    gui.Name = "Emblem"
    gui.Face = Enum.NormalId.Top
    gui.LightInfluence = 0
    gui.Brightness = brightness
    gui.CanvasSize = Vector2.new(512, 512)
    gui.ClipsDescendants = false
    gui.ResetOnSpawn = false
    gui.Adornee = disk

    local function img(
        parent: Instance,
        tex: string,
        color: Color3,
        s: number,
        alpha: number,
        z: number
    ): ImageLabel
        local i = Instance.new("ImageLabel")
        i.BackgroundTransparency = 1
        i.AnchorPoint = Vector2.new(0.5, 0.5)
        i.Position = UDim2.fromScale(0.5, 0.5)
        i.Size = UDim2.fromScale(s, s)
        i.Image = tex
        i.ImageColor3 = color
        i.ImageTransparency = alpha
        i.ZIndex = z
        i.Parent = parent
        return i
    end
    local function spin(inst: GuiObject, period: number)
        if c.st.animate and period ~= 0 then
            local tw = TweenService:Create(
                inst,
                TweenInfo.new(
                    math.abs(period),
                    Enum.EasingStyle.Linear,
                    Enum.EasingDirection.In,
                    -1
                ),
                { Rotation = if period > 0 then 360 else -360 }
            )
            tw:Play()
            table.insert(c.st.tweens, tw)
        end
    end

    for idx, l in layers do
        local i = img(gui, l.tex, l.color, l.scale, l.alpha, idx)
        i.Name = "Layer" .. idx
        spin(i, l.period)
    end
    if stars then
        -- ring of stars (laurel / champion crown) on its own rotating frame
        local f = Instance.new("Frame")
        f.Name = "StarRing"
        f.BackgroundTransparency = 1
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.Position = UDim2.fromScale(0.5, 0.5)
        f.Size = UDim2.fromScale(1, 1)
        f.ZIndex = #layers + 1
        f.Parent = gui
        for k = 1, stars.n do
            local a = (k - 1) / stars.n * math.pi * 2
            local s = img(f, stars.tex, stars.color, stars.size, 0, #layers + 1)
            s.Position =
                UDim2.fromScale(0.5 + math.cos(a) * stars.radius, 0.5 + math.sin(a) * stars.radius)
            s.Rotation = math.deg(a) + 90
        end
        spin(f, stars.period)
    end
    if pulse then
        for k = 1, pulse.count do
            local r = img(gui, pulse.tex, pulse.color, 0.3, pulse.alpha or 0, #layers + 1 + k)
            r.Name = "Pulse" .. k
            if c.st.animate then
                local tw = TweenService:Create(
                    r,
                    TweenInfo.new(
                        pulse.period,
                        Enum.EasingStyle.Quad,
                        Enum.EasingDirection.Out,
                        -1,
                        false,
                        (k - 1) * pulse.period / pulse.count
                    ),
                    { Size = UDim2.fromScale(1.02, 1.02), ImageTransparency = 1 }
                )
                tw:Play()
                table.insert(c.st.tweens, tw)
            else
                r.Size = UDim2.fromScale(0.5 + 0.25 * k, 0.5 + 0.25 * k)
                r.ImageTransparency = math.min(1, (pulse.alpha or 0) + 0.25 + 0.2 * k)
            end
        end
    end
    gui.Parent = disk
end

-- flat ring on the pad that expands once (VelocityPerpendicular particle, emitted by pulses)
local function shockEmitter(
    c: Ctx,
    name: string,
    tex: string,
    color: ColorSequence,
    s0: number,
    s1: number,
    life: number
): ParticleEmitter
    local at = attach(c.mount, name, Vector3.new(c.center.X, c.floorY + 0.08, c.center.Z))
    return emitter(at, {
        Name = name,
        Texture = tex,
        Color = color,
        Size = nseq({ { 0, s0 }, { 1, s1 } }),
        Transparency = nseq({ { 0, 0 }, { 0.55, 0.25 }, { 1, 1 } }),
        Lifetime = NumberRange.new(life),
        Rate = 0,
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        EmissionDirection = Enum.NormalId.Top,
        LockedToPart = true,
        ZOffset = 0.1,
    })
end

local function flashEmitter(
    _c: Ctx,
    at: Attachment,
    color: ColorSequence,
    size: number,
    life: number?
): ParticleEmitter
    return emitter(at, {
        Name = "Flash",
        Texture = TEX.glint,
        Color = color,
        Size = nseq({ { 0, size * 0.3 }, { 0.2, size }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0 }, { 1, 0.4 } }),
        Lifetime = NumberRange.new(life or 0.35),
        Rate = 0,
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 45),
        LockedToPart = true,
        ZOffset = 3,
    })
end

local function glowShell(c: Ctx, color: ColorSequence, alpha: number)
    if c.low then
        return
    end
    local at = attach(c.mount, "Shell", c.center)
    emitter(at, {
        Name = "GlowShell",
        Texture = TEX.glow,
        Color = color,
        Size = nseq({ { 0, c.footprint * 1.25 }, { 1, c.footprint * 1.35 } }),
        Transparency = nseq({ { 0, 1 }, { 0.3, alpha }, { 0.7, alpha }, { 1, 1 } }),
        Lifetime = NumberRange.new(2),
        Rate = 1.2,
        Speed = NumberRange.new(0),
        LockedToPart = true,
        ZOffset = -6,
    })
end

local function pillar(
    c: Ctx,
    name: string,
    tex: string,
    color: ColorSequence,
    w0: number,
    w1: number,
    alpha0: number,
    height: number,
    speed: number
): Beam
    local a0 = attach(c.mount, name .. "0", Vector3.new(c.center.X, c.floorY + 0.1, c.center.Z))
    local a1 = attach(c.mount, name .. "1", Vector3.new(c.center.X, c.floorY + height, c.center.Z))
    return beam(a0, a1, {
        Name = name,
        LightEmission = 0.6,
        Texture = tex,
        Color = color,
        Width0 = w0,
        Width1 = w1,
        Transparency = nseq({
            { 0, alpha0 },
            { 0.15, alpha0 },
            { 0.65, (alpha0 + 1) / 2 },
            { 1, 1 },
        }),
        TextureSpeed = speed,
        TextureLength = 6,
    })
end

-- helix motes: emitters on hub attachments (hub turns → rising spiral)
local function helix(c: Ctx, n: number, radius: number, props: { [string]: any })
    for i = 1, n do
        local a = (i - 1) * math.pi * 2 / n
        local at = attach(c.hub, "Helix" .. i, CFrame.Angles(0, a, 0) * Vector3.new(radius, 0.3, 0))
        local p = table.clone(props)
        p.Name = "Helix"
        p.Rate = (props.Rate or 2) * c.k
        emitter(at, p)
    end
end

-- ===== palettes =====
local P = {
    dust = C(150, 132, 108),
    dustDark = C(95, 88, 80),
    sparkHot = C(255, 245, 200),
    sparkOrange = C(255, 150, 50),
    lime = C(155, 230, 40),
    limeHi = C(225, 255, 170),
    blue = C(60, 160, 255),
    blueHi = C(205, 235, 255),
    steam = C(230, 238, 246),
    purple = C(170, 80, 255),
    purpleHi = C(235, 205, 255),
    magenta = C(255, 70, 200),
    nitroCore = C(170, 210, 255),
    gold = C(255, 195, 60),
    goldHi = C(255, 242, 190),
    amber = C(255, 140, 35),
    lavaHi = C(255, 232, 150),
    lava = C(255, 135, 35),
    crimson = C(225, 25, 50),
    blood = C(90, 8, 20),
    emerald = C(25, 212, 122),
    emeraldHi = C(170, 255, 210),
    white = C(255, 255, 255),
}

-- ===== presets =====
-- Each builder adds layers to the ctx. Budget (particles alive incl. pulses, High):
-- Common/Uncommon <= 20, Rare/Epic <= 50, Legendary/Mythic/Robux <= 100. Low: rates x0.5, bursts /2,
-- no lights / glow shells / extra beams.

local Presets: { [string]: { tier: string, spin: number, build: (Ctx) -> (), burst: (Ctx) -> () } } =
    {}

-- ---------- Junk Crate (Common): dust, a loose-wire spark, two flies. Nothing glows. ----------
Presets.JunkCrate = {
    tier = "Common",
    spin = 0,
    build = function(c)
        -- dust puffs creeping from the pallet (alpha smoke, no light)
        for i, x in { -1, 1 } do
            local at = attach(
                c.mount,
                "Dust" .. i,
                Vector3.new(x * c.size.X * 0.42, c.floorY + 0.25, -c.size.Z * 0.35 * x),
                Vector3.new(x * 0.6, 1, -0.3)
            )
            emitter(at, {
                Name = "Dust",
                Texture = TEX.smoke,
                Color = seq({ { 0, P.dust }, { 1, P.dustDark } }),
                LightEmission = 0,
                LightInfluence = 0.7,
                Brightness = 1,
                Size = nseq({ { 0, 0.35 }, { 1, 1.5, 0.3 } }),
                Transparency = nseq({ { 0, 1 }, { 0.2, 0.72 }, { 1, 1 } }),
                Lifetime = NumberRange.new(2.2, 3.2),
                Rate = 0.7 * c.k,
                Speed = NumberRange.new(0.3, 0.8),
                SpreadAngle = Vector2.new(40, 40),
                Drag = 0.6,
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-20, 20),
                ZOffset = 0,
            })
        end
        -- tiny dust specks hanging in the air (barely lit)
        local specks = volPart(
            c,
            "SpeckVol",
            c.center + Vector3.new(0, 0.3, 0),
            c.size * Vector3.new(1.1, 0.8, 1.1)
        )
        emitter(specks, {
            Name = "Specks",
            Texture = TEX.glow,
            Color = seq({ { 0, C(235, 220, 195) }, { 1, C(235, 220, 195) } }),
            LightEmission = 0.15,
            Size = nseq({ { 0, 0 }, { 0.3, 0.09 }, { 1, 0 } }),
            Transparency = nseq({ { 0, 0.3 }, { 1, 0.6 } }),
            Lifetime = NumberRange.new(2.5, 3.5),
            Rate = 1.8 * c.k,
            Speed = NumberRange.new(0.1, 0.25),
            SpreadAngle = Vector2.new(180, 180),
            Shape = Enum.ParticleEmitterShape.Box,
            ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
        })
        -- loose wire: sparks from the springs popping out of the lid (occasional, double crackle)
        local springs = find(c, { "SpringCap" }, 3)
        if #springs == 0 then
            springs = { Vector3.new(0, c.topY - 0.3, -c.size.Z * 0.4) }
        end
        local sparkers: { { e: ParticleEmitter, f: ParticleEmitter } } = {}
        for i, pos in springs do
            local at = attach(c.mount, "Wire" .. i, pos, Vector3.new(0, 1, -0.6))
            local e = emitter(at, {
                Name = "WireSpark",
                Texture = TEX.spark,
                Color = seq({ { 0, P.sparkHot }, { 0.4, C(255, 210, 90) }, { 1, P.sparkOrange } }),
                Size = nseq({ { 0, 0.22 }, { 1, 0.04 } }),
                Squash = nseq({ { 0, -1.2 }, { 1, -0.6 } }),
                Orientation = Enum.ParticleOrientation.VelocityParallel,
                Lifetime = NumberRange.new(0.25, 0.5),
                Rate = 0,
                Speed = NumberRange.new(5, 9),
                SpreadAngle = Vector2.new(55, 55),
                Acceleration = Vector3.new(0, -35, 0),
                Drag = 1.5,
                ZOffset = 1,
            })
            local f = emitter(at, {
                Name = "WireFlash",
                Texture = TEX.glint,
                Color = seq({ { 0, P.sparkHot }, { 1, P.sparkOrange } }),
                Size = nseq({ { 0, 0.9 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.12),
                Rate = 0,
                Speed = NumberRange.new(0),
                Rotation = NumberRange.new(0, 90),
                LockedToPart = true,
                ZOffset = 1.5,
            })
            table.insert(sparkers, { e = e, f = f })
        end
        addPulse(c, 3.4, 1.6, 1.2, function(low)
            local s = sparkers[math.random(1, #sparkers)]
            emit(s.e, 5, low)
            emit(s.f, 1, false)
            task.delay(0.09 + math.random() * 0.08, function()
                emit(s.e, 3, low)
                emit(s.f, 1, false)
            end)
        end)
        -- two flies buzzing over the open lid
        local flyCount = if c.low then 1 else 2
        local lidC = Vector3.new(c.center.X, c.topY + 0.35, c.center.Z)
        for i = 1, flyCount do
            local fly = Host.part("Fly")
            fly.Locked = false
            fly.Shape = Enum.PartType.Ball
            fly.Size = Vector3.new(0.16, 0.16, 0.16)
            fly.Color = C(25, 25, 22)
            fly.Material = Enum.Material.SmoothPlastic
            fly.Transparency = 0
            fly.Parent = c.folder
            local wings = Instance.new("Part")
            wings.Name = "Wings"
            wings.Anchored = false
            wings.Massless = true
            wings.CanCollide = false
            wings.CanQuery = false
            wings.CanTouch = false
            wings.CastShadow = false
            wings.Size = Vector3.new(0.26, 0.02, 0.1)
            wings.Color = C(200, 215, 225)
            wings.Material = Enum.Material.Glass
            wings.Transparency = 0.55
            wings.CFrame = fly.CFrame * CFrame.new(0, 0.07, 0)
            wings.Parent = fly
            weld(wings, fly)
            local ph = i * 2.1
            local rx, rz = 0.8 + i * 0.25, 0.7 + i * 0.2
            addMover(c, fly, function(t)
                local tt = t * (1.25 + i * 0.2) + ph
                local p = lidC
                    + Vector3.new(
                        math.sin(tt) * rx + math.sin(t * 9.1 + ph) * 0.08,
                        math.sin(tt * 1.7) * 0.35 + math.sin(t * 13 + ph) * 0.05,
                        math.sin(tt * 2 + 0.6) * rz * 0.6
                    )
                local v = Vector3.new(math.cos(tt) * rx, 0, math.cos(tt * 2 + 0.6) * rz * 1.2)
                return CFrame.lookAt(p, p + (if v.Magnitude > 0.01 then v else Vector3.zAxis))
            end)
        end
    end,
    burst = function(c)
        local at = attach(c.mount, "B", c.center + Vector3.new(0, 0.3, 0))
        local gr = attach(
            c.mount,
            "BG",
            Vector3.new(c.center.X, c.floorY + 0.3, c.center.Z),
            Vector3.yAxis
        )
        emit(
            flashEmitter(c, at, seq({ { 0, P.sparkHot }, { 1, P.sparkOrange } }), c.footprint * 0.7),
            1,
            false
        )
        emit(
            emitter(gr, {
                Texture = TEX.smoke,
                Color = seq({ { 0, P.dust }, { 1, P.dustDark } }),
                LightEmission = 0,
                LightInfluence = 0.7,
                Size = nseq({ { 0, 0.6 }, { 1, 2.6, 0.5 } }),
                Transparency = nseq({ { 0, 0.45 }, { 1, 1 } }),
                Lifetime = NumberRange.new(1, 1.6),
                Rate = 0,
                Speed = NumberRange.new(5, 8),
                SpreadAngle = Vector2.new(85, 85),
                Drag = 4,
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-60, 60),
                ZOffset = 0,
            }),
            9,
            c.low
        )
        emit(
            emitter(at, {
                Texture = TEX.spark,
                Color = seq({ { 0, P.sparkHot }, { 1, P.sparkOrange } }),
                Size = nseq({ { 0, 0.3 }, { 1, 0.05 } }),
                Squash = nseq({ { 0, -1 }, { 1, -0.5 } }),
                Orientation = Enum.ParticleOrientation.VelocityParallel,
                Lifetime = NumberRange.new(0.35, 0.7),
                Rate = 0,
                Speed = NumberRange.new(9, 15),
                SpreadAngle = Vector2.new(70, 70),
                Acceleration = Vector3.new(0, -40, 0),
                Drag = 1.2,
            }),
            10,
            c.low
        )
    end,
}

-- ---------- Toolbox (Uncommon, lime): glints on tools, wrench-spin sparkle, faint lime ring ----------
Presets.Toolbox = {
    tier = "Uncommon",
    spin = 0.4,
    build = function(c)
        emblem(c, 1.35, 1.6, {
            { tex = TEX.ringGlow, color = P.lime, scale = 0.92, alpha = 0.55, period = 0 },
            { tex = TEX.dashRing, color = P.lime, scale = 0.74, alpha = 0.72, period = 24 },
        }, { tex = TEX.ringThin, color = P.limeHi, period = 2.8, count = 1, alpha = 0.35 })
        -- glints travelling over the chrome tools
        local tools = find(c, { "WrenchHead", "WrenchJaw", "SmallWrench", "WrenchShaft" }, 4)
        if #tools == 0 then
            tools = { Vector3.new(0, c.topY - 0.4, 0) }
        end
        local spins: { ParticleEmitter } = {}
        local sparks: { ParticleEmitter } = {}
        for i, pos in tools do
            local at = attach(c.mount, "Tool" .. i, pos)
            emitter(at, {
                Name = "ToolGlint",
                Texture = TEX.glintSharp,
                Color = seq({ { 0, P.limeHi }, { 1, P.lime } }),
                Size = nseq({ { 0, 0 }, { 0.35, 0.65 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.5, 0.7),
                Rate = 0.4 * c.k,
                Speed = NumberRange.new(0),
                Rotation = NumberRange.new(0, 90),
                RotSpeed = NumberRange.new(-90, 90),
                LockedToPart = true,
                ZOffset = 1,
            })
            table.insert(
                spins,
                emitter(at, {
                    Name = "WrenchSpin",
                    Texture = TEX.glintSharp,
                    Color = seq({ { 0, P.white }, { 0.4, P.limeHi }, { 1, P.lime } }),
                    Size = nseq({ { 0, 0.2 }, { 0.2, 1.5 }, { 1, 0 } }),
                    Lifetime = NumberRange.new(0.75),
                    Rate = 0,
                    Speed = NumberRange.new(0),
                    Rotation = NumberRange.new(0, 90),
                    RotSpeed = NumberRange.new(520, 620),
                    LockedToPart = true,
                    ZOffset = 1.5,
                })
            )
            table.insert(
                sparks,
                emitter(at, {
                    Name = "WrenchSparkle",
                    Texture = TEX.glintSharp,
                    Color = seq({ { 0, P.limeHi }, { 1, P.lime } }),
                    Size = nseq({ { 0, 0.32 }, { 1, 0 } }),
                    Lifetime = NumberRange.new(0.5, 0.8),
                    Rate = 0,
                    Speed = NumberRange.new(2.5, 4),
                    SpreadAngle = Vector2.new(180, 180),
                    Drag = 3,
                    Rotation = NumberRange.new(0, 90),
                    ZOffset = 1,
                })
            )
        end
        addPulse(c, 3.2, 1.2, 1.5, function(low)
            local i = math.random(1, #spins)
            emit(spins[i], 1, false)
            emit(sparks[i], 5, low)
        end)
        -- slow lime motes rising from the ring
        helix(c, 2, c.footprint * 0.5, {
            Texture = TEX.glow,
            Color = seq({ { 0, P.limeHi }, { 1, P.lime } }),
            Size = nseq({ { 0, 0 }, { 0.2, 0.16 }, { 1, 0 } }),
            Transparency = nseq({ { 0, 0.1 }, { 1, 0.5 } }),
            Lifetime = NumberRange.new(2, 2.6),
            Rate = 0.9,
            Speed = NumberRange.new(0.9, 1.4),
            SpreadAngle = Vector2.new(10, 10),
        })
    end,
    burst = function(c)
        local at = attach(c.mount, "B", c.center + Vector3.new(0, 0.4, 0))
        emit(
            flashEmitter(c, at, seq({ { 0, P.white }, { 1, P.lime } }), c.footprint * 0.9),
            1,
            false
        )
        emit(
            shockEmitter(
                c,
                "BShock",
                TEX.ringThin,
                seq({ { 0, P.limeHi }, { 1, P.lime } }),
                c.footprint * 0.5,
                c.footprint * 2,
                0.6
            ),
            1,
            false
        )
        emit(
            emitter(at, {
                Texture = TEX.glintSharp,
                Color = seq({ { 0, P.limeHi }, { 1, P.lime } }),
                Size = nseq({ { 0, 0.3 }, { 0.15, 0.7, 0.2 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.6, 1),
                Rate = 0,
                Speed = NumberRange.new(10, 16),
                SpreadAngle = Vector2.new(180, 180),
                Drag = 4,
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-300, 300),
            }),
            14,
            c.low
        )
        emit(
            emitter(at, {
                Texture = TEX.glintSharp,
                Color = seq({ { 0, P.white }, { 1, P.lime } }),
                Size = nseq({ { 0, 0.2 }, { 0.2, 1.4 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.6, 0.8),
                Rate = 0,
                Speed = NumberRange.new(3, 5),
                SpreadAngle = Vector2.new(180, 180),
                Drag = 4,
                RotSpeed = NumberRange.new(500, 600),
            }),
            3,
            c.low
        )
    end,
}

-- ---------- Garage Vault (Rare, blue): lock-glow pulse, steam from exhausts, soft blue ring ----------
Presets.GarageVault = {
    tier = "Rare",
    spin = 0.45,
    build = function(c)
        emblem(c, 1.4, 1.8, {
            { tex = TEX.ringGlow, color = P.blue, scale = 0.95, alpha = 0.35, period = 0 },
            { tex = TEX.techRing, color = P.blue, scale = 0.82, alpha = 0.55, period = 26 },
        }, { tex = TEX.ringThin, color = P.blueHi, period = 3, count = 2, alpha = 0.2 })
        if not c.low then
            pillar(
                c,
                "Pillar",
                TEX.beamSoft,
                seq({ { 0, P.blueHi }, { 1, P.blue } }),
                2.2,
                3,
                0.72,
                c.H * 1.6,
                0.4
            )
        end
        -- lock glow (the wheel-lock on the door)
        local lp = partNamed(c, "LockCap")
        local lockPos = if lp
            then rel(c, lp) + Vector3.new(0, 0, -0.12)
            else Vector3.new(0, c.center.Y, -c.size.Z * 0.5)
        local lock = attach(c.mount, "Lock", lockPos, Vector3.new(0, 0, -1))
        emitter(lock, {
            Name = "LockGlow",
            Texture = TEX.glow,
            Color = seq({ { 0, P.blueHi }, { 1, P.blue } }),
            Size = nseq({ { 0, 1.3 }, { 0.5, 1.7 }, { 1, 1.3 } }),
            Transparency = nseq({ { 0, 1 }, { 0.3, 0.5 }, { 0.7, 0.5 }, { 1, 1 } }),
            Lifetime = NumberRange.new(1.2),
            Rate = 1.6,
            Speed = NumberRange.new(0),
            LockedToPart = true,
            ZOffset = 1,
        })
        local lockFlash = flashEmitter(c, lock, seq({ { 0, P.white }, { 1, P.blue } }), 2.6, 0.45)
        local lockRing = emitter(lock, {
            Name = "LockRing",
            Texture = TEX.ringThin,
            Color = seq({ { 0, P.blueHi }, { 1, P.blue } }),
            Size = nseq({ { 0, 0.4 }, { 1, 3.2 } }),
            Transparency = nseq({ { 0, 0 }, { 1, 1 } }),
            Lifetime = NumberRange.new(0.6),
            Rate = 0,
            Speed = NumberRange.new(0.01),
            Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
            LockedToPart = true,
            ZOffset = 1.2,
        })
        local light = lightAt(c, lock, P.blue, 9, 0.6)
        addPulse(c, 2.2, 0.3, 0.8, function()
            emit(lockFlash, 1, false)
            emit(lockRing, 1, false)
            lightPulse(light, 0.6, 2.6, 0.9)
        end)
        -- steam from the exhaust stacks
        local holes = find(c, { "ExhaustHole" }, 2)
        if #holes == 0 then
            holes = { Vector3.new(-c.size.X * 0.3, c.topY, c.size.Z * 0.4) }
        end
        local puffs: { ParticleEmitter } = {}
        for i, pos in holes do
            local at =
                attach(c.mount, "Steam" .. i, pos + Vector3.new(0, 0.1, 0), Vector3.new(0, 1, 0.15))
            local steamProps = {
                Name = "Steam",
                Texture = TEX.smoke,
                Color = seq({ { 0, P.steam }, { 1, C(190, 205, 220) } }),
                LightEmission = 0.1,
                LightInfluence = 0.5,
                Size = nseq({ { 0, 0.3 }, { 1, 1.8, 0.3 } }),
                Transparency = nseq({ { 0, 0.35 }, { 1, 1 } }),
                Lifetime = NumberRange.new(1.1, 1.6),
                Rate = 0,
                Speed = NumberRange.new(3, 5),
                SpreadAngle = Vector2.new(12, 12),
                Drag = 1.8,
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-40, 40),
                Acceleration = Vector3.new(0, 0.6, 0),
                ZOffset = 0,
            }
            table.insert(puffs, emitter(at, steamProps))
            local wisp = table.clone(steamProps)
            wisp.Name = "Wisp"
            wisp.Rate = 0.8 * c.k
            wisp.Speed = NumberRange.new(1, 1.6)
            wisp.Transparency = nseq({ { 0, 0.75 }, { 1, 1 } })
            emitter(at, wisp)
        end
        local which = 0
        addPulse(c, 2.9, 0.9, 1.6, function(low)
            which = which % #puffs + 1
            emit(puffs[which], 4, low)
        end)
        -- blue motes spiralling up
        helix(c, 3, c.footprint * 0.55, {
            Texture = TEX.glintSharp,
            Color = seq({ { 0, P.blueHi }, { 1, P.blue } }),
            Size = nseq({ { 0, 0 }, { 0.2, 0.28 }, { 1, 0 } }),
            Lifetime = NumberRange.new(1.8, 2.3),
            Rate = 1.4,
            Speed = NumberRange.new(1.4, 2),
            SpreadAngle = Vector2.new(8, 8),
            Rotation = NumberRange.new(0, 90),
        })
    end,
    burst = function(c)
        local at = attach(c.mount, "B", c.center + Vector3.new(0, 0.4, 0))
        emit(
            flashEmitter(c, at, seq({ { 0, P.white }, { 1, P.blue } }), c.footprint * 1.1),
            1,
            false
        )
        local s1 = shockEmitter(
            c,
            "BShock",
            TEX.ringThin,
            seq({ { 0, P.blueHi }, { 1, P.blue } }),
            c.footprint * 0.5,
            c.footprint * 2.3,
            0.6
        )
        emit(s1, 1, false)
        task.delay(0.12, function()
            emit(s1, 1, false)
        end)
        emit(
            emitter(at, {
                Texture = TEX.glintSharp,
                Color = seq({ { 0, P.blueHi }, { 1, P.blue } }),
                Size = nseq({ { 0, 0.3 }, { 0.15, 0.9, 0.3 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.6, 1.1),
                Rate = 0,
                Speed = NumberRange.new(12, 18),
                SpreadAngle = Vector2.new(180, 180),
                Drag = 4,
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-250, 250),
            }),
            18,
            c.low
        )
        local up = attach(
            c.mount,
            "BUp",
            Vector3.new(c.center.X, c.floorY + 0.4, c.center.Z),
            Vector3.yAxis
        )
        emit(
            emitter(up, {
                Texture = TEX.smoke,
                Color = seq({ { 0, P.steam }, { 1, C(190, 205, 220) } }),
                LightEmission = 0.1,
                LightInfluence = 0.5,
                Size = nseq({ { 0, 0.6 }, { 1, 2.6, 0.4 } }),
                Transparency = nseq({ { 0, 0.4 }, { 1, 1 } }),
                Lifetime = NumberRange.new(1, 1.4),
                Rate = 0,
                Speed = NumberRange.new(6, 9),
                SpreadAngle = Vector2.new(80, 80),
                Drag = 3,
                Rotation = NumberRange.new(0, 360),
                ZOffset = 0,
            }),
            8,
            c.low
        )
    end,
}

-- ---------- Nitro Engine (Epic, purple): exhaust flames + heat shimmer, nitro mist, rev pulse ring ----------
local function exhausts(c: Ctx): { { pos: Vector3, dir: Vector3 } }
    local out = {}
    for _, d in c.model:GetDescendants() do
        if d:IsA("BasePart") and (d.Name == "ZoomieGlow" or d.Name == "CollectorGlow") then
            local tip = d.Parent and d.Parent:FindFirstChild(string.gsub(d.Name, "Glow", "Tip"))
            local pos = rel(c, d)
            local dir = Vector3.yAxis
            if tip and tip:IsA("BasePart") then
                local v = d.Position - tip.Position
                if v.Magnitude > 0.02 then
                    dir = c.body.CFrame:VectorToObjectSpace(v.Unit)
                end
            end
            table.insert(out, { pos = pos, dir = dir })
        end
    end
    if #out > 4 then
        -- keep 4, spread evenly (zoomies + collectors)
        local kept = {}
        for i = 1, 4 do
            table.insert(kept, out[math.floor((i - 1) * #out / 4) + 1])
        end
        out = kept
    end
    if #out == 0 then
        out = {
            {
                pos = Vector3.new(-c.size.X * 0.4, c.topY - 0.8, -c.size.Z * 0.4),
                dir = Vector3.new(0, 1, -0.4),
            },
            {
                pos = Vector3.new(-c.size.X * 0.45, c.floorY + 0.7, c.size.Z * 0.45),
                dir = Vector3.zAxis,
            },
        }
    end
    return out
end

local NITRO_FLAME = seq({
    { 0, P.white },
    { 0.08, P.nitroCore },
    { 0.3, P.purple },
    { 0.7, P.magenta },
    { 1, C(60, 20, 120) },
})

Presets.NitroEngine = {
    tier = "Epic",
    spin = 0.7,
    build = function(c)
        emblem(c, 1.4, 2, {
            { tex = TEX.ringGlow, color = P.purple, scale = 0.95, alpha = 0.3, period = 0 },
            { tex = TEX.techRing, color = P.purple, scale = 0.84, alpha = 0.4, period = 9 },
            { tex = TEX.dashRing, color = P.magenta, scale = 0.62, alpha = 0.5, period = -5 },
        })
        local flames: { ParticleEmitter } = {}
        local sparks: { ParticleEmitter } = {}
        for i, ex in exhausts(c) do
            local at = attach(c.mount, "Exhaust" .. i, ex.pos + ex.dir * 0.08, ex.dir)
            table.insert(
                flames,
                emitter(at, {
                    Name = "Flame",
                    Texture = TEX.fire,
                    Color = NITRO_FLAME,
                    Size = nseq({ { 0, 0.42 }, { 0.4, 0.34 }, { 1, 0.05 } }),
                    Transparency = nseq({ { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } }),
                    Lifetime = NumberRange.new(0.22, 0.36),
                    Rate = 10 * c.k,
                    Speed = NumberRange.new(3.5, 5.5),
                    SpreadAngle = Vector2.new(9, 9),
                    Rotation = NumberRange.new(0, 360),
                    RotSpeed = NumberRange.new(-120, 120),
                    Drag = 1,
                    ZOffset = 1,
                })
            )
            table.insert(
                sparks,
                emitter(at, {
                    Name = "Backfire",
                    Texture = TEX.spark,
                    Color = seq({ { 0, P.white }, { 0.5, P.purpleHi }, { 1, P.magenta } }),
                    Size = nseq({ { 0, 0.22 }, { 1, 0.03 } }),
                    Squash = nseq({ { 0, -1 }, { 1, -0.5 } }),
                    Orientation = Enum.ParticleOrientation.VelocityParallel,
                    Lifetime = NumberRange.new(0.3, 0.5),
                    Rate = 0,
                    Speed = NumberRange.new(8, 12),
                    SpreadAngle = Vector2.new(22, 22),
                    Acceleration = Vector3.new(0, -12, 0),
                    Drag = 2,
                    ZOffset = 1.2,
                })
            )
            if i == 1 and not c.low then
                -- heat shimmer over the top pipe: wide faint warm haze rising
                emitter(at, {
                    Name = "HeatShimmer",
                    Texture = TEX.glow,
                    Color = seq({ { 0, C(255, 200, 240) }, { 1, P.purple } }),
                    LightEmission = 0.4,
                    Size = nseq({ { 0, 0.6 }, { 1, 2.2 } }),
                    Transparency = nseq({ { 0, 1 }, { 0.25, 0.86 }, { 1, 1 } }),
                    Lifetime = NumberRange.new(0.9, 1.2),
                    Rate = 3,
                    Speed = NumberRange.new(2, 3),
                    SpreadAngle = Vector2.new(10, 10),
                    Rotation = NumberRange.new(0, 360),
                    RotSpeed = NumberRange.new(-30, 30),
                    ZOffset = 0.8,
                })
            end
        end
        -- purple nitro mist rolling over the pad
        local mist = volPart(
            c,
            "MistVol",
            Vector3.new(c.center.X, c.floorY + 0.35, c.center.Z),
            Vector3.new(c.footprint * 1.05, 0.2, c.footprint * 1.05)
        )
        emitter(mist, {
            Name = "NitroMist",
            Texture = TEX.smoke,
            Color = seq({ { 0, P.purpleHi }, { 1, P.purple } }),
            LightEmission = 0.35,
            LightInfluence = 0.3,
            Size = nseq({ { 0, 1 }, { 1, 2.6 } }),
            Transparency = nseq({ { 0, 1 }, { 0.3, 0.72 }, { 1, 1 } }),
            Lifetime = NumberRange.new(2.2, 2.8),
            Rate = 2.4 * c.k,
            Speed = NumberRange.new(0.3, 0.7),
            SpreadAngle = Vector2.new(70, 70),
            Rotation = NumberRange.new(0, 360),
            RotSpeed = NumberRange.new(-15, 15),
            Shape = Enum.ParticleEmitterShape.Box,
            ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
            ZOffset = -0.5,
        })
        -- nitro bottle glow
        local np = partNamed(c, "NitroCore")
        if np then
            local at = attach(c.mount, "Bottle", rel(c, np))
            emitter(at, {
                Name = "BottleGlow",
                Texture = TEX.glow,
                Color = seq({ { 0, P.nitroCore }, { 1, P.purple } }),
                Size = nseq({ { 0, 1.4 }, { 1, 1.7 } }),
                Transparency = nseq({ { 0, 1 }, { 0.4, 0.6 }, { 1, 1 } }),
                Lifetime = NumberRange.new(1.3),
                Rate = 1.2,
                Speed = NumberRange.new(0),
                LockedToPart = true,
            })
        end
        -- violet sparks drifting up
        helix(c, 2, c.footprint * 0.55, {
            Texture = TEX.glintSharp,
            Color = seq({ { 0, P.purpleHi }, { 1, P.magenta } }),
            Size = nseq({ { 0, 0 }, { 0.2, 0.3 }, { 1, 0 } }),
            Lifetime = NumberRange.new(1.3, 1.7),
            Rate = 1.6,
            Speed = NumberRange.new(2, 3),
            SpreadAngle = Vector2.new(10, 10),
            Rotation = NumberRange.new(0, 90),
        })
        -- engine rev: flame surge + backfire sparks + shock ring + light spike
        local shock = shockEmitter(
            c,
            "RevShock",
            TEX.ringThin,
            seq({ { 0, P.purpleHi }, { 1, P.magenta } }),
            c.footprint * 0.5,
            c.footprint * 1.9,
            0.55
        )
        local core = attach(c.mount, "Core", c.center)
        local light = lightAt(c, core, P.purple, 12, 0.8)
        addPulse(c, 2.6, 0.5, 1.1, function(low)
            for i, f in flames do
                emit(f, 3, low)
                emit(sparks[i], 2, low)
                f.Rate = 22 * c.k
                task.delay(0.35, function()
                    if f.Parent then
                        f.Rate = 10 * c.k
                    end
                end)
            end
            emit(shock, 1, false)
            task.delay(0.1, function()
                emit(shock, 1, false)
            end)
            lightPulse(light, 0.8, 3.5, 0.6)
        end)
    end,
    burst = function(c)
        local at = attach(c.mount, "B", c.center + Vector3.new(0, 0.4, 0))
        emit(
            flashEmitter(c, at, seq({ { 0, P.white }, { 1, P.purple } }), c.footprint * 1.2),
            1,
            false
        )
        emit(
            shockEmitter(
                c,
                "BShock",
                TEX.spikyRing,
                seq({ { 0, P.purpleHi }, { 1, P.magenta } }),
                c.footprint * 0.5,
                c.footprint * 2.5,
                0.7
            ),
            1,
            false
        )
        local up = attach(
            c.mount,
            "BUp",
            Vector3.new(c.center.X, c.floorY + 0.4, c.center.Z),
            Vector3.yAxis
        )
        emit(
            emitter(up, {
                Texture = TEX.fire,
                Color = NITRO_FLAME,
                Size = nseq({ { 0, 1.2 }, { 1, 0.2 } }),
                Transparency = nseq({ { 0, 0 }, { 1, 1 } }),
                Lifetime = NumberRange.new(0.35, 0.6),
                Rate = 0,
                Speed = NumberRange.new(10, 16),
                SpreadAngle = Vector2.new(25, 25),
                Rotation = NumberRange.new(0, 360),
                Drag = 2,
            }),
            12,
            c.low
        )
        emit(
            emitter(at, {
                Texture = TEX.spark,
                Color = seq({ { 0, P.white }, { 0.5, P.purpleHi }, { 1, P.magenta } }),
                Size = nseq({ { 0, 0.35 }, { 1, 0.05 } }),
                Squash = nseq({ { 0, -1.2 }, { 1, -0.6 } }),
                Orientation = Enum.ParticleOrientation.VelocityParallel,
                Lifetime = NumberRange.new(0.4, 0.8),
                Rate = 0,
                Speed = NumberRange.new(14, 22),
                SpreadAngle = Vector2.new(180, 180),
                Drag = 3,
            }),
            18,
            c.low
        )
        emit(
            emitter(up, {
                Texture = TEX.smoke,
                Color = seq({ { 0, P.purpleHi }, { 1, P.purple } }),
                LightEmission = 0.35,
                Size = nseq({ { 0, 1 }, { 1, 3.2 } }),
                Transparency = nseq({ { 0, 0.55 }, { 1, 1 } }),
                Lifetime = NumberRange.new(1.2, 1.6),
                Rate = 0,
                Speed = NumberRange.new(6, 9),
                SpreadAngle = Vector2.new(85, 85),
                Drag = 3,
                Rotation = NumberRange.new(0, 360),
                ZOffset = -0.5,
            }),
            8,
            c.low
        )
    end,
}

-- shared "heartbeat" set for the top tiers: flash + radial burst + flat shock ring + light spike
local function heartbeatSet(
    c: Ctx,
    at: Attachment,
    burstTex: string,
    burstColor: ColorSequence,
    flashColor: ColorSequence,
    shockTex: string,
    shockColor: ColorSequence,
    n: number
)
    local burst = emitter(at, {
        Name = "BeatBurst",
        Texture = burstTex,
        Color = burstColor,
        Size = nseq({ { 0, 0.3 }, { 0.15, 1.1, 0.3 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.6, 1),
        Rate = 0,
        Speed = NumberRange.new(10, 16),
        SpreadAngle = Vector2.new(180, 180),
        Drag = 4,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-200, 200),
        ZOffset = 2,
    })
    local flash = flashEmitter(c, at, flashColor, c.footprint * 0.75)
    local shock = shockEmitter(
        c,
        "BeatShock",
        shockTex,
        shockColor,
        c.footprint * 0.5,
        c.footprint * 1.9,
        0.75
    )
    return function(low: boolean)
        emit(burst, n, low)
        emit(flash, 1, false)
        emit(shock, 1, false)
    end
end

-- ---------- Crystal Core (Legendary, gold): gem pillar, orbiting shards, sparkles, light beams, heartbeat ----------
Presets.CrystalCore = {
    tier = "Legendary",
    spin = 0.5,
    build = function(c)
        local cp = partNamed(c, "CrystalCore")
        local gem = if cp then rel(c, cp) else Vector3.new(c.center.X, c.topY - 1.4, c.center.Z)
        local gemAt = attach(c.mount, "Gem", gem)
        emblem(c, 1.45, 2.2, {
            { tex = TEX.ringGlow, color = P.gold, scale = 0.98, alpha = 0.25, period = 0 },
            { tex = TEX.mandala, color = P.gold, scale = 0.9, alpha = 0.25, period = 30 },
            { tex = TEX.sunRays, color = P.goldHi, scale = 0.62, alpha = 0.5, period = -16 },
        }, { tex = TEX.ringGlow, color = P.goldHi, period = 3, count = 2 })
        pillar(
            c,
            "Pillar",
            TEX.beamSoft,
            seq({ { 0, P.goldHi }, { 1, P.gold } }),
            2.6,
            3.6,
            0.55,
            c.H * 2.2,
            0.5
        )
        if not c.low then
            pillar(
                c,
                "PillarCore",
                TEX.beamSoft,
                seq({ { 0, P.white }, { 1, P.goldHi } }),
                0.9,
                1.4,
                0.5,
                c.H * 2.6,
                0.9
            )
            -- two gentle light beams slanting down onto the gem
            for i, side in { -1, 1 } do
                local a0 = attach(
                    c.mount,
                    "Ray" .. i .. "a",
                    gem + Vector3.new(side * c.footprint * 1.1, c.H * 1.6, c.footprint * 0.5)
                )
                local a1 = attach(c.mount, "Ray" .. i .. "b", gem)
                beam(a0, a1, {
                    Name = "LightRay",
                    LightEmission = 0.5,
                    Texture = TEX.streak,
                    Color = seq({ { 0, P.goldHi }, { 1, P.gold } }),
                    Width0 = 1.6,
                    Width1 = 0.6,
                    Transparency = nseq({ { 0, 1 }, { 0.35, 0.7 }, { 0.85, 0.6 }, { 1, 1 } }),
                    TextureSpeed = 0.3,
                    TextureLength = 8,
                })
            end
        end
        -- gem glow (breathing)
        emitter(gemAt, {
            Name = "GemGlow",
            Texture = TEX.glow,
            Color = seq({ { 0, P.goldHi }, { 1, P.amber } }),
            Size = nseq({ { 0, 2.4 }, { 0.5, 3 }, { 1, 2.4 } }),
            Transparency = nseq({ { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.55 }, { 1, 1 } }),
            Lifetime = NumberRange.new(1.6),
            Rate = 1.4,
            Speed = NumberRange.new(0),
            LockedToPart = true,
            ZOffset = -1,
        })
        -- golden sparkles around the gem + sparkle dust falling from it
        local sv =
            volPart(c, "SparkleVol", gem, Vector3.new(c.footprint * 0.8, 2.2, c.footprint * 0.8))
        emitter(sv, {
            Name = "Sparkles",
            Texture = TEX.glintSharp,
            Color = seq({ { 0, P.white }, { 0.4, P.goldHi }, { 1, P.gold } }),
            Size = nseq({ { 0, 0 }, { 0.3, 0.42 }, { 1, 0 } }),
            Lifetime = NumberRange.new(0.8, 1.3),
            Rate = 7 * c.k,
            Speed = NumberRange.new(0.2, 0.5),
            SpreadAngle = Vector2.new(180, 180),
            Rotation = NumberRange.new(0, 90),
            RotSpeed = NumberRange.new(-60, 60),
            Shape = Enum.ParticleEmitterShape.Box,
            ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
            ZOffset = 1,
        })
        emitter(gemAt, {
            Name = "GemDust",
            Texture = TEX.glow,
            Color = seq({ { 0, P.goldHi }, { 1, P.amber } }),
            Size = nseq({ { 0, 0.14 }, { 1, 0 } }),
            Lifetime = NumberRange.new(1.4, 1.8),
            Rate = 5 * c.k,
            Speed = NumberRange.new(0.6, 1.2),
            SpreadAngle = Vector2.new(180, 180),
            Acceleration = Vector3.new(0, -1.6, 0),
        })
        helix(c, 3, c.R, {
            Texture = TEX.glintSharp,
            Color = seq({ { 0, P.goldHi }, { 1, P.gold } }),
            Size = nseq({ { 0, 0 }, { 0.2, 0.35 }, { 1, 0 } }),
            Lifetime = NumberRange.new(1.8, 2.2),
            Rate = 2,
            Speed = NumberRange.new(1.8, 2.6),
            SpreadAngle = Vector2.new(8, 8),
            Rotation = NumberRange.new(0, 90),
        })
        -- orbiting crystal shards (Neon, glinting, trailing gold)
        local n = if c.low then 3 else 5
        for i = 1, n do
            local shard = Host.part("Shard")
            shard.Locked = false
            shard.Transparency = 0
            shard.Material = Enum.Material.Neon
            shard.Color = if i % 2 == 0 then P.amber else P.gold
            local s = 0.22 + (i % 3) * 0.05
            shard.Size = Vector3.new(s, s * 2.4, s)
            shard.Parent = c.folder
            local glint = attach(shard, "Glint", Vector3.zero)
            emitter(glint, {
                Name = "ShardGlint",
                Texture = TEX.glintSharp,
                Color = seq({ { 0, P.white }, { 1, P.goldHi } }),
                Size = nseq({ { 0, 0 }, { 0.3, 0.7 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.5),
                Rate = 0.8 * c.k,
                Speed = NumberRange.new(0),
                LockedToPart = true,
                ZOffset = 1,
            })
            if not c.low then
                local t0 = attach(shard, "TA", Vector3.new(0, s * 0.9, 0))
                local t1 = attach(shard, "TB", Vector3.new(0, -s * 0.9, 0))
                local tr = Instance.new("Trail")
                tr.Attachment0 = t0
                tr.Attachment1 = t1
                tr.Color = seq({ { 0, P.goldHi }, { 1, P.gold } })
                tr.Lifetime = 0.45
                tr.LightEmission = 1
                tr.LightInfluence = 0
                tr.FaceCamera = true
                tr.Transparency = nseq({ { 0, 0.35 }, { 1, 1 } })
                tr.WidthScale = nseq({ { 0, 1 }, { 1, 0.1 } })
                tr.Parent = shard
            end
            local a0 = (i - 1) / n * math.pi * 2
            local r = c.R * (0.95 + (i % 2) * 0.15)
            local h = gem.Y - 0.4 + (i % 3) * 0.45
            local tilt = CFrame.Angles(math.rad(25), 0, math.rad(35))
            addMover(c, shard, function(t)
                local a = a0 + t * 0.6
                return CFrame.new(gem.X, 0, gem.Z)
                    * CFrame.Angles(0, a, 0)
                    * CFrame.new(r, h + math.sin(t * 1.6 + a0 * 2) * 0.25, 0)
                    * CFrame.Angles(0, t * 1.8, 0)
                    * tilt
            end)
        end
        glowShell(c, seq({ { 0, P.goldHi }, { 1, P.gold } }), 0.9)
        local light = lightAt(c, gemAt, P.gold, 14, 1.2)
        local beat = heartbeatSet(
            c,
            gemAt,
            TEX.glint,
            seq({ { 0, P.white }, { 0.4, P.goldHi }, { 1, P.gold } }),
            seq({ { 0, P.white }, { 1, P.goldHi } }),
            TEX.spikyRing,
            seq({ { 0, P.goldHi }, { 1, P.gold } }),
            14
        )
        addPulse(c, 3, 0.3, 1.3, function(low)
            beat(low)
            lightPulse(light, 1.2, 4, 0.8)
        end)
    end,
    burst = function(c)
        local cp = partNamed(c, "CrystalCore")
        local at = attach(c.mount, "B", if cp then rel(c, cp) else c.center + Vector3.new(0, 1, 0))
        emit(
            flashEmitter(c, at, seq({ { 0, P.white }, { 1, P.goldHi } }), c.footprint * 1.6, 0.5),
            1,
            false
        )
        emit(
            shockEmitter(
                c,
                "BShock",
                TEX.spikyRing,
                seq({ { 0, P.goldHi }, { 1, P.gold } }),
                c.footprint * 0.5,
                c.footprint * 3,
                0.8
            ),
            1,
            false
        )
        emit(
            shockEmitter(
                c,
                "BShock2",
                TEX.ringGlow,
                seq({ { 0, P.white }, { 1, P.gold } }),
                c.footprint * 0.3,
                c.footprint * 2.2,
                0.6
            ),
            1,
            false
        )
        emit(
            emitter(at, {
                Texture = TEX.glint,
                Color = seq({ { 0, P.white }, { 0.4, P.goldHi }, { 1, P.gold } }),
                Size = nseq({ { 0, 0.4 }, { 0.15, 1.4, 0.4 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.7, 1.2),
                Rate = 0,
                Speed = NumberRange.new(14, 22),
                SpreadAngle = Vector2.new(180, 180),
                Drag = 4,
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-200, 200),
            }),
            24,
            c.low
        )
        -- sparkle fountain falling back
        local up = attach(c.mount, "BUp", at.Position, Vector3.yAxis)
        emit(
            emitter(up, {
                Texture = TEX.glintSharp,
                Color = seq({ { 0, P.goldHi }, { 1, P.gold } }),
                Size = nseq({ { 0, 0.5 }, { 1, 0 } }),
                Lifetime = NumberRange.new(1.2, 1.7),
                Rate = 0,
                Speed = NumberRange.new(14, 20),
                SpreadAngle = Vector2.new(22, 22),
                Acceleration = Vector3.new(0, -26, 0),
                Drag = 0.6,
                Rotation = NumberRange.new(0, 90),
            }),
            22,
            c.low
        )
    end,
}

-- ---------- Dragon Egg (Mythic, crimson + lava): embers, heat haze, crack pulse, ember ring, fire heartbeat ----------
local EMBER = seq({ { 0, P.lavaHi }, { 0.3, P.lava }, { 0.75, P.crimson }, { 1, P.blood } })
local FIRE = seq({ { 0, P.lavaHi }, { 0.25, P.lava }, { 0.65, P.crimson }, { 1, P.blood } })

Presets.DragonEgg = {
    tier = "Mythic",
    spin = 0.35,
    build = function(c)
        local eggC = Vector3.new(c.center.X, c.center.Y + c.size.Y * 0.08, c.center.Z)
        local eggAt = attach(c.mount, "Egg", eggC)
        emblem(c, 1.5, 2.4, {
            { tex = TEX.ringGlow, color = P.crimson, scale = 0.98, alpha = 0.15, period = 0 },
            { tex = TEX.spikyRing, color = P.lava, scale = 0.92, alpha = 0.35, period = 22 },
            { tex = TEX.sunRays, color = P.crimson, scale = 0.7, alpha = 0.45, period = -12 },
        }, { tex = TEX.ringGlow, color = P.lava, period = 2.4, count = 2 })
        pillar(
            c,
            "HeatPillar",
            TEX.beamSoft,
            seq({ { 0, P.lava }, { 1, P.crimson } }),
            2.8,
            4,
            0.55,
            c.H * 2.2,
            0.8
        )
        if not c.low then
            -- two spiral fire ribbons on the hub
            for i = 1, 2 do
                local a0 = (i - 1) * math.pi
                local a1 = a0 + math.rad(200)
                local p0 = CFrame.Angles(0, a0, 0) * Vector3.new(c.R, 0.3, 0)
                local p1 = CFrame.Angles(0, a1, 0) * Vector3.new(c.R * 0.55, c.H * 0.9, 0)
                local t0 = CFrame.Angles(0, a0, 0):VectorToWorldSpace(Vector3.new(0, 0.3, -1))
                local t1 = CFrame.Angles(0, a1, 0):VectorToWorldSpace(Vector3.new(0, 0.3, -1))
                local at0 = Instance.new("Attachment")
                at0.CFrame = CFrame.lookAt(p0, p0 + t0) * CFrame.Angles(0, math.rad(90), 0)
                at0.Parent = c.hub
                local at1 = Instance.new("Attachment")
                at1.CFrame = CFrame.lookAt(p1, p1 + t1) * CFrame.Angles(0, math.rad(90), 0)
                at1.Parent = c.hub
                beam(at0, at1, {
                    Name = "FireRibbon",
                    LightEmission = 0.5,
                    Texture = TEX.streak,
                    Color = seq({ { 0, P.lavaHi }, { 0.5, P.lava }, { 1, P.crimson } }),
                    Width0 = 0.9,
                    Width1 = 0.2,
                    CurveSize0 = c.R * 1.4,
                    CurveSize1 = c.R * 0.9,
                    Transparency = nseq({ { 0, 1 }, { 0.12, 0.1 }, { 0.75, 0.35 }, { 1, 1 } }),
                    TextureSpeed = 1.6,
                    TextureLength = 5,
                })
            end
        end
        -- lava embers rising from the nest (main layer)
        local ev = volPart(
            c,
            "EmberVol",
            Vector3.new(c.center.X, c.floorY + 0.6, c.center.Z),
            Vector3.new(c.footprint * 1.05, 0.4, c.footprint * 1.05)
        )
        emitter(ev, {
            Name = "Embers",
            Texture = TEX.glow,
            Color = EMBER,
            Size = nseq({ { 0, 0.2 }, { 0.6, 0.14 }, { 1, 0 } }),
            Lifetime = NumberRange.new(1.8, 2.6),
            Rate = 11 * c.k,
            Speed = NumberRange.new(2, 3.6),
            SpreadAngle = Vector2.new(22, 22),
            Acceleration = Vector3.new(0.6, 1.2, 0.3),
            Drag = 0.4,
            Shape = Enum.ParticleEmitterShape.Box,
            ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
            ZOffset = 1,
        })
        -- heat haze (big faint warm blobs)
        if not c.low then
            emitter(eggAt, {
                Name = "HeatHaze",
                Texture = TEX.glow,
                Color = seq({ { 0, P.lava }, { 1, P.crimson } }),
                LightEmission = 0.5,
                Size = nseq({ { 0, 2 }, { 1, 3.6 } }),
                Transparency = nseq({ { 0, 1 }, { 0.3, 0.86 }, { 1, 1 } }),
                Lifetime = NumberRange.new(1.4, 1.8),
                Rate = 2,
                Speed = NumberRange.new(1.5, 2.5),
                SpreadAngle = Vector2.new(15, 15),
                Rotation = NumberRange.new(0, 360),
                ZOffset = -2,
            })
        end
        -- glowing crack pulse (on the egg's lava cracks)
        local cracks = find(c, { "LavaCrack" }, if c.low then 3 else 5)
        local crackFlash: { ParticleEmitter } = {}
        for i, pos in cracks do
            local at = attach(c.mount, "Crack" .. i, pos)
            emitter(at, {
                Name = "CrackGlow",
                Texture = TEX.glow,
                Color = seq({ { 0, P.lavaHi }, { 1, P.lava } }),
                Size = nseq({ { 0, 0.9 }, { 0.5, 1.2 }, { 1, 0.9 } }),
                Transparency = nseq({ { 0, 1 }, { 0.4, 0.55 }, { 1, 1 } }),
                Lifetime = NumberRange.new(1.2),
                Rate = 0.9,
                Speed = NumberRange.new(0),
                LockedToPart = true,
                ZOffset = 0.8,
            })
            table.insert(
                crackFlash,
                emitter(at, {
                    Name = "CrackFlash",
                    Texture = TEX.glow,
                    Color = seq({ { 0, P.white }, { 0.3, P.lavaHi }, { 1, P.lava } }),
                    Size = nseq({ { 0, 0.6 }, { 0.25, 2.1 }, { 1, 0 } }),
                    Lifetime = NumberRange.new(0.6),
                    Rate = 0,
                    Speed = NumberRange.new(0),
                    LockedToPart = true,
                    ZOffset = 1,
                })
            )
        end
        -- small flames on the exhaust stacks
        if not c.low then
            for i, pos in find(c, { "StackFlame" }, 4) do
                local at =
                    attach(c.mount, "Stack" .. i, pos + Vector3.new(0, 0.1, 0), Vector3.yAxis)
                emitter(at, {
                    Name = "StackFire",
                    Texture = TEX.fire,
                    Color = FIRE,
                    Size = nseq({ { 0, 0.32 }, { 1, 0.05 } }),
                    Transparency = nseq({ { 0, 0.1 }, { 1, 1 } }),
                    Lifetime = NumberRange.new(0.25, 0.4),
                    Rate = 6,
                    Speed = NumberRange.new(2, 3),
                    SpreadAngle = Vector2.new(8, 8),
                    Rotation = NumberRange.new(0, 360),
                    ZOffset = 1,
                })
            end
        end
        -- ember ring: spouts on the rotating hub along the ground ring
        helix(c, 6, c.R * 1.05, {
            Texture = TEX.glow,
            Color = EMBER,
            Size = nseq({ { 0, 0.22 }, { 1, 0 } }),
            Lifetime = NumberRange.new(1, 1.4),
            Rate = 1.4,
            Speed = NumberRange.new(2.5, 3.5),
            SpreadAngle = Vector2.new(10, 10),
            Acceleration = Vector3.new(0, 1, 0),
        })
        glowShell(c, seq({ { 0, P.lava }, { 1, P.crimson } }), 0.84)
        local light = lightAt(c, eggAt, P.lava, 16, 1.4)
        -- fire-burst heartbeat: fire column + ember fountain + crack flash + spiky shock + double light thump
        local top = attach(
            c.mount,
            "EggTop",
            Vector3.new(c.center.X, c.topY - 0.3, c.center.Z),
            Vector3.yAxis
        )
        local column = emitter(top, {
            Name = "FireColumn",
            Texture = TEX.fire,
            Color = FIRE,
            Size = nseq({ { 0, 1.1 }, { 0.5, 0.8 }, { 1, 0.1 } }),
            Transparency = nseq({ { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } }),
            Lifetime = NumberRange.new(0.45, 0.7),
            Rate = 0,
            Speed = NumberRange.new(9, 14),
            SpreadAngle = Vector2.new(12, 12),
            Rotation = NumberRange.new(0, 360),
            RotSpeed = NumberRange.new(-150, 150),
            Drag = 1.5,
            ZOffset = 1.5,
        })
        local fountain = emitter(top, {
            Name = "EmberFountain",
            Texture = TEX.glow,
            Color = EMBER,
            Size = nseq({ { 0, 0.3 }, { 1, 0 } }),
            Lifetime = NumberRange.new(1.1, 1.6),
            Rate = 0,
            Speed = NumberRange.new(11, 16),
            SpreadAngle = Vector2.new(28, 28),
            Acceleration = Vector3.new(0, -24, 0),
            Drag = 0.5,
            ZOffset = 1,
        })
        local beat = heartbeatSet(
            c,
            eggAt,
            TEX.spark,
            EMBER,
            seq({ { 0, P.white }, { 1, P.lava } }),
            TEX.spikyRing,
            seq({ { 0, P.lavaHi }, { 0.5, P.lava }, { 1, P.crimson } }),
            10
        )
        addPulse(c, 3.4, 0.4, 1.4, function(low)
            for _, f in crackFlash do
                emit(f, 1, false)
            end
            lightPulse(light, 1.4, 3, 0.25)
            task.delay(0.22, function()
                beat(low)
                emit(column, 10, low)
                emit(fountain, 12, low)
                lightPulse(light, 1.4, 5.5, 0.9)
            end)
        end)
    end,
    burst = function(c)
        local at = attach(c.mount, "B", c.center + Vector3.new(0, 0.6, 0))
        local up = attach(
            c.mount,
            "BUp",
            Vector3.new(c.center.X, c.floorY + 0.5, c.center.Z),
            Vector3.yAxis
        )
        emit(
            flashEmitter(c, at, seq({ { 0, P.white }, { 1, P.lava } }), c.footprint * 1.8, 0.55),
            1,
            false
        )
        emit(
            shockEmitter(
                c,
                "BShock",
                TEX.spikyRing,
                seq({ { 0, P.lavaHi }, { 0.5, P.lava }, { 1, P.crimson } }),
                c.footprint * 0.5,
                c.footprint * 3.2,
                0.85
            ),
            1,
            false
        )
        emit(
            shockEmitter(
                c,
                "BShock2",
                TEX.ringGlow,
                seq({ { 0, P.lavaHi }, { 1, P.crimson } }),
                c.footprint * 0.3,
                c.footprint * 2.4,
                0.6
            ),
            1,
            false
        )
        emit(
            emitter(up, {
                Texture = TEX.fire,
                Color = FIRE,
                Size = nseq({ { 0, 1.8 }, { 1, 0.3 } }),
                Transparency = nseq({ { 0, 0 }, { 1, 1 } }),
                Lifetime = NumberRange.new(0.5, 0.8),
                Rate = 0,
                Speed = NumberRange.new(12, 20),
                SpreadAngle = Vector2.new(30, 30),
                Rotation = NumberRange.new(0, 360),
                Drag = 2,
            }),
            18,
            c.low
        )
        emit(
            emitter(at, {
                Texture = TEX.glow,
                Color = EMBER,
                Size = nseq({ { 0, 0.35 }, { 1, 0 } }),
                Lifetime = NumberRange.new(1, 1.8),
                Rate = 0,
                Speed = NumberRange.new(14, 24),
                SpreadAngle = Vector2.new(180, 180),
                Acceleration = Vector3.new(0, -14, 0),
                Drag = 1.5,
            }),
            30,
            c.low
        )
        emit(
            emitter(up, {
                Texture = TEX.smoke,
                Color = seq({ { 0, C(80, 40, 40) }, { 1, C(40, 30, 30) } }),
                LightEmission = 0,
                LightInfluence = 0.6,
                Size = nseq({ { 0, 1.2 }, { 1, 3.6 } }),
                Transparency = nseq({ { 0, 0.5 }, { 1, 1 } }),
                Lifetime = NumberRange.new(1.4, 2),
                Rate = 0,
                Speed = NumberRange.new(6, 9),
                SpreadAngle = Vector2.new(70, 70),
                Drag = 2.5,
                Rotation = NumberRange.new(0, 360),
                ZOffset = -1,
            }),
            8,
            c.low
        )
    end,
}

-- ---------- Golden Trophy (Robux, gold + emerald): confetti, sparkles, sweeping spotlights, star emblem ----------
local function confettiEmitters(_c: Ctx, at: Attachment, speed: NumberRange): { ParticleEmitter }
    local list = {}
    for _, spec in
        {
            { tex = TEX.star5, color = P.gold, size = 0.32 },
            { tex = TEX.hexagon, color = P.emerald, size = 0.26 },
            { tex = TEX.glintSharp, color = P.white, size = 0.34 },
        }
    do
        table.insert(
            list,
            emitter(at, {
                Name = "Confetti",
                Texture = spec.tex,
                Color = seq({ { 0, spec.color }, { 1, spec.color } }),
                LightEmission = 0.4,
                Brightness = 2,
                Size = nseq({ { 0, spec.size }, { 0.85, spec.size }, { 1, 0 } }),
                Squash = nseq({ { 0, 0.6 }, { 0.5, -0.6 }, { 1, 0.6 } }), -- flutter
                Lifetime = NumberRange.new(1.8, 2.4),
                Rate = 0,
                Speed = speed,
                SpreadAngle = Vector2.new(32, 32),
                Acceleration = Vector3.new(0, -10, 0),
                Drag = 2.2,
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-320, 320),
                ZOffset = 1,
            })
        )
    end
    return list
end

Presets.GoldenTrophy = {
    tier = "Robux",
    spin = 0.4,
    build = function(c)
        local gp = partNamed(c, "CrownGem")
        local crown = if gp then rel(c, gp) else Vector3.new(c.center.X, c.topY - 0.5, c.center.Z)
        local crownAt = attach(c.mount, "Crown", crown)
        emblem(c, 1.5, 2.3, {
            { tex = TEX.ringGlow, color = P.gold, scale = 0.98, alpha = 0.2, period = 0 },
            { tex = TEX.mandala, color = P.gold, scale = 0.9, alpha = 0.3, period = 26 },
            { tex = TEX.sunRays, color = P.emerald, scale = 0.6, alpha = 0.45, period = -14 },
        }, { tex = TEX.ringGlow, color = P.emeraldHi, period = 3.4, count = 2 }, {
            tex = TEX.star5,
            color = P.goldHi,
            n = 10,
            radius = 0.4,
            size = 0.085,
            period = -18,
        })
        -- sweeping stage spotlights: sources on the hub up high, target fixed on the cup
        local nSpot = if c.low then 1 else 2
        for i = 1, nSpot do
            local a = (i - 1) * math.pi + math.rad(30)
            local src = attach(
                c.hub,
                "Spot" .. i,
                CFrame.Angles(0, a, 0) * Vector3.new(c.footprint * 1.5, c.H * 2.4, 0)
            )
            local dst = attach(c.mount, "SpotT" .. i, crown + Vector3.new(0, -0.8, 0))
            beam(src, dst, {
                Name = "Spotlight",
                LightEmission = 0.55,
                Texture = TEX.beamSoft,
                Color = seq({ { 0, P.white }, { 1, P.goldHi } }),
                Width0 = 0.5,
                Width1 = 3.2,
                Transparency = nseq({ { 0, 0.55 }, { 0.7, 0.7 }, { 1, 1 } }),
                TextureSpeed = 0.2,
                TextureLength = 10,
                Segments = 6,
            })
        end
        pillar(
            c,
            "Pillar",
            TEX.beamSoft,
            seq({ { 0, P.emeraldHi }, { 1, P.emerald } }),
            2.2,
            3.2,
            0.7,
            c.H * 1.8,
            0.5
        )
        -- crown gem glow
        emitter(crownAt, {
            Name = "CrownGlow",
            Texture = TEX.glow,
            Color = seq({ { 0, P.emeraldHi }, { 1, P.emerald } }),
            Size = nseq({ { 0, 2 }, { 0.5, 2.5 }, { 1, 2 } }),
            Transparency = nseq({ { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.55 }, { 1, 1 } }),
            Lifetime = NumberRange.new(1.4),
            Rate = 1.4,
            Speed = NumberRange.new(0),
            LockedToPart = true,
            ZOffset = -0.5,
        })
        -- gold & emerald sparkles over the cup
        local sv = volPart(
            c,
            "SparkleVol",
            c.center + Vector3.new(0, c.size.Y * 0.15, 0),
            c.size * Vector3.new(1, 0.75, 1)
        )
        for _, col in { { P.goldHi, P.gold }, { P.emeraldHi, P.emerald } } do
            emitter(sv, {
                Name = "Sparkles",
                Texture = TEX.glintSharp,
                Color = seq({ { 0, P.white }, { 0.3, col[1] }, { 1, col[2] } }),
                Size = nseq({ { 0, 0 }, { 0.3, 0.45 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.8, 1.2),
                Rate = 4.5 * c.k,
                Speed = NumberRange.new(0.2, 0.5),
                SpreadAngle = Vector2.new(180, 180),
                Rotation = NumberRange.new(0, 90),
                Shape = Enum.ParticleEmitterShape.Box,
                ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
                ZOffset = 1,
            })
        end
        helix(c, 4, c.R, {
            Texture = TEX.star5,
            Color = seq({ { 0, P.goldHi }, { 1, P.gold } }),
            Size = nseq({ { 0, 0 }, { 0.2, 0.3 }, { 1, 0 } }),
            Lifetime = NumberRange.new(1.8, 2.2),
            Rate = 1.2,
            Speed = NumberRange.new(1.8, 2.4),
            SpreadAngle = Vector2.new(8, 8),
            RotSpeed = NumberRange.new(-90, 90),
        })
        glowShell(c, seq({ { 0, P.goldHi }, { 1, P.emerald } }), 0.86)
        local light = lightAt(c, crownAt, P.goldHi, 14, 1.2)
        -- confetti poppers either side of the cup + champion heartbeat
        local poppers: { { ParticleEmitter } } = {}
        for i, side in { -1, 1 } do
            local at = attach(
                c.mount,
                "Popper" .. i,
                crown + Vector3.new(side * 0.9, 0.2, 0),
                Vector3.new(side * 0.35, 1, 0)
            )
            table.insert(poppers, confettiEmitters(c, at, NumberRange.new(9, 13)))
        end
        local beat = heartbeatSet(
            c,
            crownAt,
            TEX.glint,
            seq({ { 0, P.white }, { 0.4, P.goldHi }, { 1, P.gold } }),
            seq({ { 0, P.white }, { 1, P.goldHi } }),
            TEX.spikyRing,
            seq({ { 0, P.goldHi }, { 1, P.emerald } }),
            10
        )
        addPulse(c, 3.4, 0.4, 1.2, function(low)
            beat(low)
            lightPulse(light, 1.2, 4.5, 0.8)
            for _, list in poppers do
                for _, e in list do
                    emit(e, 4, low)
                end
            end
        end)
    end,
    burst = function(c)
        local gp = partNamed(c, "CrownGem")
        local at = attach(c.mount, "B", if gp then rel(c, gp) else c.center + Vector3.new(0, 1, 0))
        local up = attach(c.mount, "BUp", at.Position, Vector3.yAxis)
        emit(
            flashEmitter(c, at, seq({ { 0, P.white }, { 1, P.goldHi } }), c.footprint * 1.8, 0.5),
            1,
            false
        )
        emit(
            shockEmitter(
                c,
                "BShock",
                TEX.spikyRing,
                seq({ { 0, P.goldHi }, { 1, P.emerald } }),
                c.footprint * 0.5,
                c.footprint * 3.2,
                0.85
            ),
            1,
            false
        )
        emit(
            shockEmitter(
                c,
                "BShock2",
                TEX.ringGlow,
                seq({ { 0, P.white }, { 1, P.gold } }),
                c.footprint * 0.3,
                c.footprint * 2.4,
                0.6
            ),
            1,
            false
        )
        for _, e in confettiEmitters(c, up, NumberRange.new(16, 24)) do
            e.SpreadAngle = Vector2.new(45, 45)
            emit(e, 14, c.low)
        end
        emit(
            emitter(at, {
                Texture = TEX.glint,
                Color = seq({ { 0, P.white }, { 0.4, P.goldHi }, { 1, P.gold } }),
                Size = nseq({ { 0, 0.4 }, { 0.15, 1.4, 0.4 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.7, 1.2),
                Rate = 0,
                Speed = NumberRange.new(14, 22),
                SpreadAngle = Vector2.new(180, 180),
                Drag = 4,
                Rotation = NumberRange.new(0, 360),
            }),
            18,
            c.low
        )
    end,
}

-- ===== core =====
local TIER_PRESET: { [string]: string } = {
    Common = "JunkCrate",
    Uncommon = "Toolbox",
    Rare = "GarageVault",
    Epic = "NitroEngine",
    Legendary = "CrystalCore",
    Mythic = "DragonEgg",
    Robux = "GoldenTrophy",
}

-- preset key: attribute CaseFx (override) → model name (Case_<Key>) → Tier attribute
function CaseFx.preset(model: Model): string?
    local forced = model:GetAttribute("CaseFx")
    if typeof(forced) == "string" and Presets[forced] then
        return forced
    end
    local name = string.gsub(model.Name, "^Case_", "")
    if Presets[name] then
        return name
    end
    local tier = model:GetAttribute("Tier")
    if typeof(tier) == "string" and TIER_PRESET[tier] then
        return TIER_PRESET[tier]
    end
    return nil
end

local function bodyOf(model: Model): BasePart?
    local b = model.PrimaryPart or model:FindFirstChild("Body")
    if b and b:IsA("BasePart") then
        return b
    end
    return model:FindFirstChildWhichIsA("BasePart", true)
end

local function makeCtx(model: Model, body: BasePart, st: State, spin: number): Ctx
    local cf, size = model:GetBoundingBox()
    local center = body.CFrame:PointToObjectSpace(cf.Position)
    local low = isLow()

    local mount = Host.part("CaseMount")
    mount.Anchored = false
    mount.Massless = true
    mount.Locked = false
    mount.CFrame = body.CFrame
    mount.Parent = st.folder
    weld(mount, body)

    local floorY = center.Y - size.Y / 2
    local hub = Host.part("CaseHub")
    hub.Locked = false
    hub.CFrame = body.CFrame * CFrame.new(center.X, floorY, center.Z)
    hub.Parent = st.folder
    local footprint = math.max(size.X, size.Z)
    local c: Ctx = {
        st = st,
        folder = st.folder,
        mount = mount,
        hub = hub,
        body = body,
        floorY = floorY,
        topY = center.Y + size.Y / 2,
        center = center,
        size = size,
        footprint = footprint,
        R = footprint * 0.6,
        H = size.Y,
        low = low,
        k = if low then 0.5 else 1,
        model = model,
    }
    local base = CFrame.new(center.X, floorY, center.Z)
    addMover(c, hub, function(t)
        return base * CFrame.Angles(0, t * spin, 0)
    end)
    return c
end

local function newState(
    model: Model,
    preset: string,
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
    folder:SetAttribute("Preset", preset)
    folder.Parent = parent
    return {
        model = model,
        preset = preset,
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
    }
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

local function stepCases(dt: number, clock: number, low: boolean, camPos: Vector3?)
    for _, st in states do
        if not st.animate then
            continue
        end
        if not st.body.Parent then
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
                p.nextAt = clock - p.nextAt -- first fire: stored as negative delay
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
        for _, c in root:GetChildren() do
            if c.Name == FX_NAME and c:IsA("Folder") then
                local t = c:FindFirstChild("Target")
                if t and t:IsA("ObjectValue") and t.Value == model then
                    table.insert(found, c)
                end
            end
        end
    end
    scan(model)
    scan(workspace:FindFirstChild("VfxLocal"))
    return found
end

function CaseFx.clear(model: Model)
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
        Mutations.removeTicker(CaseFx)
    end
end

function CaseFx.apply(model: Model, opts: { parent: Instance?, animate: boolean? }?): boolean
    CaseFx.clear(model)
    local preset = CaseFx.preset(model)
    local body = bodyOf(model)
    if not (preset and body) then
        warn(`[VFX] CaseFx.apply: no preset/body for {model:GetFullName()}`)
        return false
    end
    local o = opts or {}
    local animate = if o.animate ~= nil then o.animate else RunService:IsRunning()
    local def = Presets[preset]
    local st = newState(model, preset, o.parent or Host.folder(), body, animate)
    local c = makeCtx(model, body, st, def.spin)
    def.build(c)
    for _, d in st.folder:GetDescendants() do
        if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
            table.insert(st.toggles, d)
        end
    end
    -- first pulse delays are stored negative (see stepCases)
    for _, p in st.pulses do
        p.nextAt = -p.nextAt
    end
    place(st, 0)
    states[model] = st
    if animate then
        table.insert(
            st.conns,
            model.AncestryChanged:Connect(function(_, parent)
                if parent == nil then
                    CaseFx.clear(model)
                end
            end)
        )
        Mutations.addTicker(CaseFx, stepCases)
    end
    return true
end

-- One-shot "unpack complete" burst (timer finished). Works with or without apply(); if the case has its
-- ambient preset running, its heartbeat fires too, in sync with the burst.
function CaseFx.burst(model: Model)
    local preset = CaseFx.preset(model)
    local body = bodyOf(model)
    if not (preset and body) then
        return
    end
    local def = Presets[preset]
    local st = newState(model, preset, Host.folder(), body, false)
    st.folder.Name = "CaseBurst"
    local c = makeCtx(model, body, st, 0)
    local ok, err = pcall(def.burst, c)
    if not ok then
        warn(`[VFX] CaseFx.burst {preset}: {err}`)
    end
    Debris:AddItem(st.folder, 3.5)
    local live = states[model]
    if live and live.animate then
        local low = isLow()
        for _, p in live.pulses do
            task.spawn(p.fn, low)
        end
    end
end

-- Rough budget check: particles alive at steady state (Σ Rate × mean Lifetime) + one round of pulses.
function CaseFx.stats(model: Model): { [string]: any }?
    local st = states[model]
    if not st then
        return nil
    end
    local steady, emitters, beams, trails, lights = 0, 0, 0, 0, 0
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
    return {
        preset = st.preset,
        steady = math.floor(steady + 0.5),
        emitters = emitters,
        beams = beams,
        trails = trails,
        lights = lights,
        pulses = #st.pulses,
    }
end

-- Showcase Workspace._CaseLineup (7 cases). Edit: static frame saved in VfxLocal; Play client rebuilds animated.
function CaseFx.startShowcase(animate: boolean?)
    local lineup = workspace:FindFirstChild("_CaseLineup")
    if not lineup then
        return
    end
    local vl = workspace:FindFirstChild("VfxLocal")
    if vl then
        for _, f in vl:GetChildren() do
            if f.Name == FX_NAME then
                local t = f:FindFirstChild("Target")
                local m = t and (t :: ObjectValue).Value
                if not (m and m.Parent) then
                    f:Destroy() -- orphan from a replaced model
                end
            end
        end
    end
    for _, m in lineup:GetChildren() do
        if m:IsA("Model") and CaseFx.preset(m) then
            CaseFx.apply(
                m,
                { animate = if animate ~= nil then animate else RunService:IsRunning() }
            )
        end
    end
end

CaseFx.presets = Presets
return CaseFx
