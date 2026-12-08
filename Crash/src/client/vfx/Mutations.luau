--!strict
-- Мутации машин «Crash» (GDD 6.3): Gold / Neon / Rainbow. Зона VFX-агента (contracts §16).
-- API:
--   Mutations.apply(model, "Gold" | "Neon" | "Rainbow", opts?)  -- перекрас + эффекты + плашка над машиной
--   Mutations.clear(model)                                       -- вернуть исходный вид
--   Mutations.get(model) -> string?                              -- текущая мутация (атрибут Mutation на модели)
--   opts = { parent: Instance?, animate: boolean?, label: boolean? }
--     parent  — куда класть эффекты (по умолчанию Workspace.VfxLocal; внутрь модели НЕ кладём,
--               т.к. CarWreck/LaunchSequence обходят GetDescendants машины)
--     animate — пульсы/анимация радуги (по умолчанию = RunService:IsRunning(); в Edit — статичный кадр)
-- Перекрас — по ролям деталей. Роль берётся из тега CollectionService
-- (Primary / Secondary / Accent / Trim / Glow / Dark / MutationSkip), иначе определяется по цвету/материалу
-- (правила — docs/reports/vfx-mutations.md). Исходный цвет/материал хранится в атрибутах детали
-- (_MutC/_MutM/_MutR), поэтому apply идемпотентен, а clear работает и после сохранения плейса.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Host = require(script.Parent.Host)
local Quality = require(script.Parent.Quality)

export type Kind = "Gold" | "Neon" | "Rainbow"
type Role = "Primary" | "Secondary" | "Accent" | "Trim" | "Glow" | "Dark" | "Skip"
type Orbiter = {
    part: BasePart,
    angle: number,
    radius: number,
    height: number,
    bob: number,
    selfSpin: number,
    tilt: CFrame,
}
type Anim = {
    anchor: BasePart?,
    rel: CFrame,
    hub: BasePart,
    spin: number,
    objects: { Orbiter },
    pulseEvery: number,
    nextPulse: number,
    bursts: { { e: ParticleEmitter, n: number } },
    light: PointLight?,
    lightBase: number,
    lightPeak: number,
    arcs: { Beam },
    arcBase: { number },
    nextArc: number,
    toggles: { Instance },
    active: boolean,
    acc: number,
}
type State = {
    kind: Kind,
    fx: Folder,
    tweens: { Tween },
    rainbow: { { part: BasePart, phase: number, role: Role } }?,
    gradients: { UIGradient },
    conns: { RBXScriptConnection },
    anim: Anim?,
}

local Mutations = {}

local FX_NAME = "MutationFX"
local ROLE_TAGS: { Role } = { "Primary", "Secondary", "Accent", "Trim", "Glow", "Dark" }
local states: { [Model]: State } = {}

local C = Color3.fromRGB
local function seq(points: { { number } | any }): ColorSequence
    local kps = {}
    for _, p in points do
        table.insert(kps, ColorSequenceKeypoint.new(p[1], p[2]))
    end
    return ColorSequence.new(kps)
end
local function nseq(points: { { number } }): NumberSequence
    local kps = {}
    for _, p in points do
        table.insert(kps, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
    end
    return NumberSequence.new(kps)
end

-- ===== палитры мутаций =====
local PAL = {
    Gold = {
        deep = C(186, 112, 10),
        bright = C(255, 192, 44),
        pale = C(255, 222, 120),
        accent = C(255, 246, 214),
        trim = C(122, 74, 22),
        glow = C(255, 230, 130),
        light = C(255, 196, 80),
        tagTop = C(255, 248, 190),
        tagBottom = C(255, 170, 20),
        tagStroke = C(92, 46, 0),
    },
    Neon = {
        deep = C(40, 8, 92),
        bright = C(108, 26, 196),
        pale = C(0, 236, 255), -- светлые плитки → Neon-голубой
        accent = C(255, 60, 190),
        trim = C(26, 22, 46),
        glow = C(0, 236, 255),
        glowDim = C(0, 90, 150),
        light = C(0, 220, 255),
        light2 = C(255, 50, 200),
        tagTop = C(120, 255, 255),
        tagBottom = C(255, 70, 220),
        tagStroke = C(24, 8, 60),
    },
    Rainbow = {
        tagStroke = C(50, 20, 90),
    },
}

local RAINBOW_SEQ = seq({
    { 0, C(255, 70, 70) },
    { 0.17, C(255, 170, 40) },
    { 0.33, C(255, 240, 60) },
    { 0.5, C(70, 230, 90) },
    { 0.67, C(50, 190, 255) },
    { 0.83, C(140, 80, 255) },
    { 1, C(255, 80, 200) },
})

-- ===== роли деталей =====
local function lum(c: Color3): number
    return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
end

local function origColor(p: BasePart): Color3
    local c = p:GetAttribute("_MutC")
    return if typeof(c) == "Color3" then c else p.Color
end

local function origMaterial(p: BasePart): Enum.Material
    local m = p:GetAttribute("_MutM")
    if typeof(m) == "string" then
        local ok, e = pcall(function()
            return (Enum.Material :: any)[m]
        end)
        if ok and e then
            return e
        end
    end
    return p.Material
end

local function roleOf(p: BasePart): Role
    if CollectionService:HasTag(p, "MutationSkip") or p:GetAttribute("MutationSkip") then
        return "Skip"
    end
    for _, t in ROLE_TAGS do
        if CollectionService:HasTag(p, t) then
            return t
        end
    end
    local name = p.Name
    if name == "RiderPoint" or p.Transparency >= 0.9 then
        return "Skip"
    end
    -- шины/протектор не трогаем никогда
    if
        name:find("^Debris_Wheel")
        or name:find("^Tread")
        or name:find("Tire")
        or name:find("Tyre")
    then
        return "Dark"
    end
    local mat = origMaterial(p)
    if mat == Enum.Material.Glass then
        return "Skip"
    end
    if mat == Enum.Material.Neon then
        return "Glow"
    end
    local c = origColor(p)
    local h, s, v = c:ToHSV()
    local l = lum(c)
    if l < 0.13 or (s < 0.35 and l < 0.22) then
        return "Dark" -- рама, шины, чёрные детали
    end
    if s >= 0.35 then
        -- золотые акценты (диски, болты, кончики рогов) — отдельная роль
        if h >= 0.1 and h <= 0.17 and s > 0.6 and v > 0.55 then
            return "Accent"
        end
        return "Primary"
    end
    if
        mat == Enum.Material.Metal
        or mat == Enum.Material.DiamondPlate
        or mat == Enum.Material.Foil
    then
        return "Trim" -- хром/металл
    end
    if l > 0.7 then
        return "Secondary" -- крем, белые полосы, кость
    end
    return "Trim"
end

-- ===== перекрас =====
local function remember(p: BasePart)
    if p:GetAttribute("_MutC") == nil then
        p:SetAttribute("_MutC", p.Color)
        p:SetAttribute("_MutM", p.Material.Name)
        p:SetAttribute("_MutR", p.Reflectance)
    end
end

local function restore(p: BasePart)
    local c = p:GetAttribute("_MutC")
    if typeof(c) ~= "Color3" then
        return
    end
    p.Color = c
    p.Material = origMaterial(p)
    local r = p:GetAttribute("_MutR")
    p.Reflectance = if typeof(r) == "number" then r else 0
    p:SetAttribute("_MutC", nil)
    p:SetAttribute("_MutM", nil)
    p:SetAttribute("_MutR", nil)
end

local function set(p: BasePart, color: Color3, mat: Enum.Material?, refl: number?)
    remember(p)
    p.Color = color
    if mat then
        p.Material = mat
    end
    p.Reflectance = refl or 0
end

type Classified = { part: BasePart, role: Role }

local function classify(model: Model): ({ Classified }, number, number)
    local list: { Classified } = {}
    local lo, hi = math.huge, -math.huge
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            local r = roleOf(d)
            if r ~= "Skip" and r ~= "Dark" then
                table.insert(list, { part = d, role = r })
                if r == "Primary" then
                    local l = lum(origColor(d))
                    lo = math.min(lo, l)
                    hi = math.max(hi, l)
                end
            end
        end
    end
    return list, lo, hi
end

-- 0..1: насколько светлая исходная плитка среди основных (сохраняет «шахматку» и объём)
local function shade(p: BasePart, lo: number, hi: number): number
    if hi - lo < 0.02 then
        return 0.6
    end
    return math.clamp((lum(origColor(p)) - lo) / (hi - lo), 0, 1)
end

local function recolorGold(list: { Classified }, lo: number, hi: number)
    local P = PAL.Gold
    for _, it in list do
        local p, r = it.part, it.role
        if r == "Primary" then
            set(p, P.deep:Lerp(P.bright, 0.3 + 0.7 * shade(p, lo, hi)), Enum.Material.Foil, 0.18)
        elseif r == "Secondary" then
            set(p, P.pale, Enum.Material.Foil, 0.1)
        elseif r == "Accent" then
            set(p, P.accent, Enum.Material.Foil, 0.2)
        elseif r == "Trim" then
            set(p, P.trim, Enum.Material.Metal, 0.05)
        elseif r == "Glow" then
            set(p, P.glow, Enum.Material.Neon, 0)
        end
    end
end

local function recolorNeon(list: { Classified }, lo: number, hi: number): { BasePart }
    local P = PAL.Neon
    local strips: { BasePart } = {}
    for _, it in list do
        local p, r = it.part, it.role
        if r == "Primary" then
            set(
                p,
                P.deep:Lerp(P.bright, 0.2 + 0.8 * shade(p, lo, hi)),
                Enum.Material.SmoothPlastic,
                0.08
            )
        elseif r == "Secondary" or r == "Glow" then
            set(p, P.glow, Enum.Material.Neon, 0)
            table.insert(strips, p)
        elseif r == "Accent" then
            set(p, P.accent, Enum.Material.Neon, 0)
        elseif r == "Trim" then
            set(p, P.trim, Enum.Material.SmoothPlastic, 0.1)
        end
    end
    return strips
end

local function rainbowColor(role: Role, hue: number): Color3
    if role == "Secondary" then
        return Color3.fromHSV(hue, 0.28, 1)
    elseif role == "Glow" or role == "Accent" then
        return Color3.fromHSV((hue + 0.5) % 1, 0.55, 1)
    end
    return Color3.fromHSV(hue, 0.78, 1)
end

local function recolorRainbow(
    model: Model,
    list: { Classified }
): { { part: BasePart, phase: number, role: Role } }
    local pivot, size = model:GetBoundingBox()
    local parts = {}
    for _, it in list do
        local p, r = it.part, it.role
        if r ~= "Trim" then
            local lp = pivot:PointToObjectSpace(p.Position)
            -- диагональная радуга: перёд → зад + снизу → вверх
            local phase = (lp.Z / math.max(size.Z, 1)) * 0.75 + (lp.Y / math.max(size.Y, 1)) * 0.3
            local mat = if r == "Glow" or r == "Accent"
                then Enum.Material.Neon
                else Enum.Material.SmoothPlastic
            set(p, rainbowColor(r, phase % 1), mat, 0.04)
            table.insert(parts, { part = p, phase = phase, role = r })
        end
    end
    return parts
end

-- ===== effects (v2: layered standalone compositions) =====
-- Each mutation = 5 layers: GROUND (rotating emblem SurfaceGui + scan/pulse rings), VERTICAL (light pillar,
-- rays / spiral ribbons / lightning ring as Beams), ORBIT (objects circling the car on a hub moved by the shared
-- loop), PARTICLES (helix motes from orbiters, glints, heartbeat burst every few seconds), ATMOSPHERE (glow shell
-- behind the car, 1–2 lights). Budget per car (High): <= ~110 particles alive, <= 7 Beams, <= 2 lights.
-- Textures: free Creator Store images (from "Alex's VFX Texture Pack Expansion", asset 15527901599);
-- ids are listed in docs/reports/vfx-mutations.md (v2).

local function rid(n: number): string
    return "rbxassetid://" .. tostring(n)
end

local TEX = {
    mandala = rid(12403097047), -- ornate mandala circle (GOLD emblem)
    mandalaB = rid(12402928708), -- lace mandala ring (RAINBOW emblem)
    mandalaC = rid(12403108556), -- fine mandala (RAINBOW inner)
    sunRays = rid(12363853508), -- radial sunburst lines (GOLD inner)
    techRing = rid(9563595028), -- crosshair tech ring (NEON emblem)
    dashRing = rid(9563796105), -- segmented ring (NEON inner)
    hexagon = rid(3113323162), -- hexagon (NEON motes)
    ringThin = rid(12363857500), -- crisp thin ring (scan pulse)
    ringGlow = rid(1266170131), -- soft glowing ring (pulse)
    glint = rid(14198353638), -- big 4-point glint with glow
    glintSharp = rid(11815755770), -- sharp 4-point star
    star5 = rid(12362732821), -- solid 5-point star
    heart = rid(9563941378), -- heart
    spikyRing = rid(15268142082), -- spiky burst ring (heartbeat shock)
    beamSoft = rid(15270335786), -- soft light band (pillars)
    streak = rid(14191603094), -- light streak (ribbons / rays)
    lightning = rid(1277447946), -- lightning bolt strip (NEON arcs)
    chevrons = rid(14051022203), -- chevron strip (NEON side beams)
    grid = rid(1277456789), -- grid (NEON pillar scanlines)
    glow = rid(867619398), -- soft glow ball
}

local function fxPart(name: string, cf: CFrame, size: Vector3): Part
    local p = Host.part(name)
    p.Anchored = false
    p.Massless = true
    p.Locked = false
    p.CFrame = cf
    p.Size = size
    return p
end

local function weld(a: BasePart, b: BasePart)
    local w = Instance.new("WeldConstraint")
    w.Part0 = a
    w.Part1 = b
    w.Parent = a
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

local function attach(parent: Instance, name: string, pos: Vector3, axis: Vector3?): Attachment
    local a = Instance.new("Attachment")
    a.Name = name
    if axis and axis.Magnitude > 1e-4 then
        local x = axis.Unit
        local up = if math.abs(x.Y) < 0.95 then Vector3.yAxis else Vector3.xAxis
        a.CFrame = CFrame.fromMatrix(pos, x, x:Cross(up).Unit:Cross(x).Unit)
    else
        a.Position = pos
    end
    a.Parent = parent
    return a
end

local function beam(a0: Attachment, a1: Attachment, props: { [string]: any }): Beam
    local b = Instance.new("Beam")
    b.Attachment0 = a0
    b.Attachment1 = a1
    b.LightEmission = 1
    b.LightInfluence = 0
    b.FaceCamera = true
    b.Segments = 14
    b.TextureMode = Enum.TextureMode.Wrap
    for k, v in props do
        (b :: any)[k] = v
    end
    b.Parent = a0.Parent
    return b
end

local function lightsAllowed(): boolean
    local ok, tier = pcall(Quality.tier)
    return not (ok and tier == "Low")
end

local function isLow(): boolean
    local ok, tier = pcall(Quality.tier)
    return ok and tier == "Low"
end

-- point on the orbit circle (same convention as the hub rotation: CFrame.Angles(0, a, 0) * (r, h, 0))
local function orbitPos(a: number, r: number, h: number): Vector3
    return CFrame.Angles(0, a, 0) * Vector3.new(r, h, 0)
end
-- direction of increasing angle on that circle
local function orbitTangent(a: number): Vector3
    return CFrame.Angles(0, a, 0):VectorToWorldSpace(Vector3.new(0, 0, -1))
end

-- ===== GROUND: flat emblem on a SurfaceGui (crisp, emissive, rotated by engine tweens — no Lua per frame) =====
type Emblem = { gui: SurfaceGui, layers: { ImageLabel } }

local function emblem(
    floor: BasePart,
    footprint: number,
    tweens: { Tween },
    animate: boolean,
    layers: {
        {
            tex: string,
            color: Color3,
            scale: number,
            alpha: number,
            period: number,
        }
    },
    pulse: { tex: string, color: Color3, period: number, count: number }?
): Emblem
    local size = footprint * 1.45
    local disk =
        fxPart("MutEmblem", floor.CFrame * CFrame.new(0, -0.02, 0), Vector3.new(size, 0.05, size))
    disk.Parent = floor.Parent
    weld(disk, floor)

    local gui = Instance.new("SurfaceGui")
    gui.Name = "Emblem"
    gui.Face = Enum.NormalId.Top
    gui.LightInfluence = 0
    gui.Brightness = 2.2
    gui.CanvasSize = Vector2.new(512, 512)
    gui.ClipsDescendants = false
    gui.AlwaysOnTop = false
    gui.ResetOnSpawn = false
    gui.Adornee = disk
    local out: { ImageLabel } = {}

    local function img(tex: string, color: Color3, scale: number, alpha: number): ImageLabel
        local i = Instance.new("ImageLabel")
        i.BackgroundTransparency = 1
        i.AnchorPoint = Vector2.new(0.5, 0.5)
        i.Position = UDim2.fromScale(0.5, 0.5)
        i.Size = UDim2.fromScale(scale, scale)
        i.Image = tex
        i.ImageColor3 = color
        i.ImageTransparency = alpha
        i.Parent = gui
        return i
    end

    for idx, l in layers do
        local i = img(l.tex, l.color, l.scale, l.alpha)
        i.Name = "Layer" .. idx
        i.ZIndex = idx
        table.insert(out, i)
        if animate and l.period ~= 0 then
            local dir = if l.period > 0 then 360 else -360
            local tw = TweenService:Create(
                i,
                TweenInfo.new(
                    math.abs(l.period),
                    Enum.EasingStyle.Linear,
                    Enum.EasingDirection.In,
                    -1
                ),
                { Rotation = dir }
            )
            tw:Play()
            table.insert(tweens, tw)
        end
    end

    -- scan / pulse rings travelling outwards (staggered, looping)
    if pulse then
        for k = 1, pulse.count do
            local r = img(pulse.tex, pulse.color, 0.25, 0)
            r.Name = "Pulse" .. k
            r.ZIndex = #layers + k
            if animate then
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
                    { Size = UDim2.fromScale(1.05, 1.05), ImageTransparency = 1 }
                )
                tw:Play()
                table.insert(tweens, tw)
            else
                r.Size = UDim2.fromScale(0.45 + 0.25 * k, 0.45 + 0.25 * k)
                r.ImageTransparency = 0.3 + 0.2 * k
            end
        end
    end
    gui.Parent = disk
    return { gui = gui, layers = out }
end

local function loopTween(
    list: { Tween },
    inst: Instance,
    time: number,
    goal: { [string]: any },
    style: Enum.EasingStyle?
)
    local tw = TweenService:Create(
        inst,
        TweenInfo.new(time, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        goal
    )
    tw:Play()
    table.insert(list, tw)
end

local function label(
    parent: BasePart,
    text: string,
    height: number,
    top: Color3?,
    bottom: Color3?,
    stroke: Color3
): (BillboardGui, UIGradient)
    local bb = Instance.new("BillboardGui")
    bb.Name = "MutationTag"
    bb.Size = UDim2.fromScale(7, 2) -- в studs: растёт/уменьшается с расстоянием, как SAP-надписи в мире
    bb.StudsOffset = Vector3.new(0, height / 2 + 2.2, 0)
    bb.LightInfluence = 0
    bb.MaxDistance = 160
    bb.ResetOnSpawn = false
    bb.Adornee = parent

    local font = Font.fromEnum(Enum.Font.LuckiestGuy)
    -- «толщина» буквы: тёмная копия со сдвигом вниз (3D-объём как у SAP-букв)
    local shadow = Instance.new("TextLabel")
    shadow.Name = "Depth"
    shadow.BackgroundTransparency = 1
    shadow.Size = UDim2.fromScale(1, 1)
    shadow.Position = UDim2.fromScale(0, 0.07)
    shadow.FontFace = font
    shadow.TextScaled = true
    shadow.Text = text
    shadow.TextColor3 = stroke
    local s1 = Instance.new("UIStroke")
    s1.Thickness = 3
    s1.Color = stroke
    s1.Parent = shadow
    shadow.Parent = bb

    local t = Instance.new("TextLabel")
    t.Name = "Text"
    t.BackgroundTransparency = 1
    t.Size = UDim2.fromScale(1, 1)
    t.FontFace = font
    t.TextScaled = true
    t.Text = text
    t.TextColor3 = Color3.new(1, 1, 1)
    local s2 = Instance.new("UIStroke")
    s2.Thickness = 3
    s2.Color = stroke
    s2.Parent = t
    local g = Instance.new("UIGradient")
    g.Rotation = 90
    if top and bottom then
        g.Color = seq({ { 0, top }, { 0.45, top }, { 0.55, bottom }, { 1, bottom } })
    else
        g.Color = RAINBOW_SEQ
        g.Rotation = 0
    end
    g.Parent = t
    t.Parent = bb
    bb.Parent = parent
    return bb, g
end

-- ===== shared animation loop: orbit hubs, heartbeat pulses, arc flicker, rainbow recolor =====
local loopConn: RBXScriptConnection? = nil
local clock = 0
local rainbowAcc = 0
local HUE_SPEED = 0.18 -- rainbow revolutions per second
local CULL_DIST = 320 -- beyond this the whole effect is switched off
local NEAR_DIST = 140 -- closer: orbit updated every frame, farther: 20 Hz

local function placeAnim(a: Anim, t: number)
    local base = if a.anchor and a.anchor.Parent then a.anchor.CFrame * a.rel else a.rel
    local parts: { BasePart } = { a.hub }
    local cfs: { CFrame } = { base * CFrame.Angles(0, t * a.spin, 0) }
    for _, o in a.objects do
        local ang = o.angle + t * a.spin
        local y = o.height + math.sin(t * 1.7 + o.angle * 2) * o.bob
        table.insert(parts, o.part)
        table.insert(
            cfs,
            base
                * CFrame.Angles(0, ang, 0)
                * CFrame.new(o.radius, y, 0)
                * CFrame.Angles(0, t * o.selfSpin, 0)
                * o.tilt
        )
    end
    workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

local function setActive(a: Anim, on: boolean)
    for _, inst in a.toggles do
        if inst.Parent then
            (inst :: any).Enabled = on
        end
    end
end

local function firePulse(a: Anim, low: boolean)
    for _, b in a.bursts do
        if b.e.Parent then
            b.e:Emit(if low then math.max(1, math.floor(b.n / 2)) else b.n)
        end
    end
    local l = a.light
    if l and l.Parent then
        l.Brightness = a.lightPeak
        TweenService:Create(
            l,
            TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Brightness = a.lightBase }
        ):Play()
    end
end

local ARC_ON = nseq({ { 0, 0.05 }, { 0.5, 0 }, { 1, 0.05 } })
local ARC_OFF = nseq({ { 0, 1 }, { 1, 1 } })
local function flickerArcs(a: Anim)
    for i, b in a.arcs do
        local base = a.arcBase[i]
        b.CurveSize0 = base * (0.55 + math.random() * 0.9)
        b.CurveSize1 = base * (0.55 + math.random() * 0.9)
        local w = 0.5 + math.random() * 0.9
        b.Width0 = w
        b.Width1 = w * (0.6 + math.random() * 0.6)
        b.Transparency = if math.random() < 0.15 then ARC_OFF else ARC_ON
    end
end

-- external tickers (CaseFx etc.) ride the same Heartbeat connection: fn(dt, clock, low, camPos)
local tickers: { [any]: (number, number, boolean, Vector3?) -> () } = {}

local function step(dt: number)
    clock += dt
    rainbowAcc += dt
    local low = isLow()
    local doRainbow = rainbowAcc >= (if low then 1 / 6 else 1 / 12)
    if doRainbow then
        rainbowAcc = 0
    end
    local cam = workspace.CurrentCamera
    local camPos = cam and cam.CFrame.Position
    local any = false
    for model, st in states do
        any = true
        local dist = 0
        if camPos and model.Parent then
            dist = (model:GetPivot().Position - camPos).Magnitude
        end
        local a = st.anim
        if a then
            local on = dist < CULL_DIST
            if on ~= a.active then
                a.active = on
                setActive(a, on)
            end
            if on then
                a.acc += dt
                local interval = if low or dist > NEAR_DIST then 1 / 20 else 0
                if a.acc >= interval then
                    a.acc = 0
                    placeAnim(a, clock)
                end
                if clock >= a.nextPulse then
                    a.nextPulse = clock + a.pulseEvery
                    firePulse(a, low)
                end
                if #a.arcs > 0 and clock >= a.nextArc then
                    a.nextArc = clock + (if low then 0.12 else 0.07)
                    flickerArcs(a)
                end
            end
        end
        if doRainbow and st.rainbow then
            local t = clock * HUE_SPEED
            for _, g in st.gradients do
                g.Offset = Vector2.new((t * 2) % 2 - 1, 0)
            end
            if dist < 220 then
                for _, it in st.rainbow do
                    it.part.Color = rainbowColor(it.role, (it.phase - t) % 1)
                end
            end
        end
    end
    for _, fn in tickers do
        any = true
        local ok, err = pcall(fn, dt, clock, low, camPos)
        if not ok then
            warn(`[VFX] ticker: {err}`)
        end
    end
    if not any and loopConn then
        loopConn:Disconnect()
        loopConn = nil
    end
end

local function ensureLoop()
    if not loopConn then
        loopConn = RunService.Heartbeat:Connect(step)
    end
end

-- ===== composition builders =====
type Ctx = {
    folder: Folder,
    floor: BasePart,
    body: BasePart,
    hub: BasePart,
    ground: Attachment,
    size: Vector3,
    footprint: number,
    R: number,
    H: number,
    low: boolean,
    k: number, -- particle rate multiplier (Low = 0.5)
    anim: Anim,
    tweens: { Tween },
    animate: boolean,
}

local function pillar(
    c: Ctx,
    name: string,
    tex: string,
    color: ColorSequence,
    w0: number,
    w1: number,
    alpha0: number,
    speed: number,
    offset: Vector3?,
    top: Vector3?
): Beam
    local o = offset or Vector3.zero
    local a0 = attach(c.floor, name .. "0", o)
    local a1 = attach(c.floor, name .. "1", top or (o + Vector3.new(0, c.H, 0)))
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

-- spiral ribbons on the rotating hub (each sweeps ~200° while rising)
local function ribbons(c: Ctx, n: number, tex: string, color: ColorSequence, width: number)
    for i = 1, n do
        local a0 = (i - 1) * math.pi * 2 / n
        local a1 = a0 + math.rad(200)
        local p0 = orbitPos(a0, c.R * 1.0, 0.3)
        local p1 = orbitPos(a1, c.R * 0.6, c.H * 0.8)
        local t0 = orbitTangent(a0) + Vector3.new(0, 0.3, 0)
        local t1 = orbitTangent(a1) + Vector3.new(0, 0.3, 0)
        local at0 = attach(c.hub, "Rib" .. i .. "a", p0, t0)
        local at1 = attach(c.hub, "Rib" .. i .. "b", p1, t1)
        beam(at0, at1, {
            Name = "Ribbon" .. i,
            LightEmission = 0.35,
            Texture = tex,
            Color = color,
            Width0 = width,
            Width1 = width * 0.2,
            CurveSize0 = c.R * 1.5,
            CurveSize1 = c.R * 1.0,
            Transparency = nseq({ { 0, 1 }, { 0.12, 0.05 }, { 0.75, 0.3 }, { 1, 1 } }),
            TextureSpeed = 1.4,
            TextureLength = 5,
        })
    end
end

-- helix motes: emitters on hub attachments (not locked) → rising spiral as the hub turns
local function helix(c: Ctx, n: number, phase: number, props: { [string]: any })
    for i = 1, n do
        local a = phase + (i - 1) * math.pi * 2 / n
        local at = attach(c.hub, "Helix" .. i, orbitPos(a, c.R * 0.92, 0.35))
        local p = table.clone(props)
        p.Name = "Helix"
        p.Rate = (props.Rate or 5) * c.k
        emitter(at, p)
    end
end

local function glowShell(c: Ctx, color: ColorSequence)
    if c.low then
        return
    end
    emitter(c.body, {
        Name = "GlowShell",
        Texture = TEX.glow,
        Color = color,
        Size = nseq({ { 0, c.footprint * 1.2 }, { 1, c.footprint * 1.3 } }),
        Transparency = nseq({ { 0, 1 }, { 0.3, 0.86 }, { 0.7, 0.86 }, { 1, 1 } }),
        Lifetime = NumberRange.new(2),
        Rate = 1.2,
        Speed = NumberRange.new(0),
        LockedToPart = true,
        ZOffset = -6,
        Shape = Enum.ParticleEmitterShape.Box,
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
    })
end

-- heartbeat set: radial burst + white flash + flat shock ring on the floor
local function heartbeat(
    c: Ctx,
    burstTex: string,
    burstColor: ColorSequence,
    flashColor: ColorSequence,
    shockTex: string,
    shockColor: ColorSequence
)
    local center = attach(c.body, "PulseCenter", Vector3.zero)
    local burst = emitter(center, {
        Name = "PulseBurst",
        Texture = burstTex,
        Color = burstColor,
        Size = nseq({ { 0, 0.4 }, { 0.15, 1.3, 0.4 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.6, 1.1),
        Rate = 0,
        Speed = NumberRange.new(12, 20),
        SpreadAngle = Vector2.new(180, 180),
        Drag = 4,
        RotSpeed = NumberRange.new(-200, 200),
        Rotation = NumberRange.new(0, 360),
        ZOffset = 2,
    })
    local flash = emitter(center, {
        Name = "PulseFlash",
        Texture = TEX.glint,
        Color = flashColor,
        Size = nseq({ { 0, 2 }, { 0.2, c.footprint * 0.9 }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0 }, { 1, 0.3 } }),
        Lifetime = NumberRange.new(0.35),
        Rate = 0,
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 45),
        LockedToPart = true,
        ZOffset = 3,
    })
    local shock = emitter(c.ground, {
        Name = "PulseShock",
        Texture = shockTex,
        Color = shockColor,
        Size = nseq({ { 0, c.footprint * 0.5 }, { 1, c.footprint * 2.1 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.75),
        Rate = 0,
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        EmissionDirection = Enum.NormalId.Top,
        LockedToPart = true,
        ZOffset = 0.2,
    })
    table.insert(c.anim.bursts, { e = burst, n = 14 })
    table.insert(c.anim.bursts, { e = flash, n = 1 })
    table.insert(c.anim.bursts, { e = shock, n = 1 })
end

local function pointLight(
    c: Ctx,
    color: Color3,
    range: number,
    base: number,
    peak: number
): PointLight?
    if not lightsAllowed() then
        return nil
    end
    local pl = Instance.new("PointLight")
    pl.Color = color
    pl.Range = range
    pl.Brightness = base
    pl.Shadows = false
    pl.Parent = c.body
    c.anim.light = pl
    c.anim.lightBase = base
    c.anim.lightPeak = peak
    return pl
end

local function orbiterPart(
    c: Ctx,
    name: string,
    angle: number,
    height: number,
    bob: number,
    selfSpin: number,
    tilt: CFrame?
): Part
    local p = Host.part(name)
    p.Locked = false
    p.Transparency = 0
    p.Parent = c.folder
    table.insert(c.anim.objects, {
        part = p,
        angle = angle,
        radius = c.R,
        height = height,
        bob = bob,
        selfSpin = selfSpin,
        tilt = tilt or CFrame.identity,
    })
    return p
end

local function trail(
    part: BasePart,
    half: number,
    color: ColorSequence,
    life: number,
    alpha: number
)
    local t0 = attach(part, "TrailA", Vector3.new(0, half, 0))
    local t1 = attach(part, "TrailB", Vector3.new(0, -half, 0))
    local t = Instance.new("Trail")
    t.Name = "OrbitTrail"
    t.Attachment0 = t0
    t.Attachment1 = t1
    t.Color = color
    t.Lifetime = life
    t.LightEmission = 1
    t.LightInfluence = 0
    t.FaceCamera = true
    t.Transparency = nseq({ { 0, alpha }, { 1, 1 } })
    t.WidthScale = nseq({ { 0, 1 }, { 1, 0.1 } })
    t.Parent = part
end

-- ---------- GOLD: royal sun, spinning coins, warm sunbeams ----------
local function buildGold(c: Ctx)
    local P = PAL.Gold
    local warm = seq({ { 0, C(255, 250, 215) }, { 0.5, C(255, 214, 90) }, { 1, C(255, 160, 30) } })
    emblem(c.floor, c.footprint, c.tweens, c.animate, {
        { tex = TEX.glow, color = C(255, 140, 20), scale = 1.0, alpha = 0.7, period = 0 },
        { tex = TEX.mandala, color = C(255, 184, 40), scale = 1.0, alpha = 0, period = 28 },
        { tex = TEX.sunRays, color = C(255, 238, 170), scale = 0.66, alpha = 0.1, period = -14 },
    }, { tex = TEX.ringGlow, color = C(255, 222, 130), period = 2.4, count = 2 })

    -- VERTICAL: soft golden pillar + two slanted sunbeams + two spiral ribbons
    pillar(
        c,
        "Pillar",
        TEX.beamSoft,
        seq({ { 0, C(255, 220, 120) }, { 1, C(255, 150, 20) } }),
        c.footprint * 0.75,
        c.footprint * 0.3,
        0.8,
        0.5
    )
    if not c.low then
        local fx = c.footprint
        pillar(
            c,
            "SunbeamL",
            TEX.streak,
            warm,
            2.6,
            0.5,
            0.55,
            1.1,
            Vector3.new(-fx * 0.2, 0, 0),
            Vector3.new(-fx * 0.75, c.H * 1.05, 0)
        )
        pillar(
            c,
            "SunbeamR",
            TEX.streak,
            warm,
            2.6,
            0.5,
            0.55,
            1.1,
            Vector3.new(fx * 0.2, 0, 0),
            Vector3.new(fx * 0.75, c.H * 1.05, 0)
        )
        ribbons(c, 2, TEX.streak, seq({ { 0, C(255, 250, 225) }, { 1, C(255, 186, 40) } }), 1.1)
    end

    -- ORBIT: gold coins flipping as they circle (two heights)
    local n = if c.low then 3 else 6
    for i = 1, n do
        local h = if i % 2 == 0 then c.size.Y * 0.8 else c.size.Y * 0.4
        local coin = orbiterPart(c, "Coin" .. i, (i - 1) * math.pi * 2 / n, h, 0.35, 3.2)
        coin.Shape = Enum.PartType.Cylinder
        coin.Size = Vector3.new(0.28, 1.6, 1.6)
        coin.Material = Enum.Material.Foil
        coin.Color = C(255, 196, 48)
        coin.Reflectance = 0.25
        local face = Host.part("CoinFace")
        face.Locked = false
        face.Anchored = false
        face.Massless = true
        face.Transparency = 0
        face.Shape = Enum.PartType.Cylinder
        face.Size = Vector3.new(0.3, 1.05, 1.05)
        face.Material = Enum.Material.Neon
        face.Color = C(255, 226, 120)
        face.CFrame = coin.CFrame
        face.Parent = coin
        weld(face, coin)
        emitter(coin, {
            Name = "CoinGlint",
            Texture = TEX.glint,
            Color = seq({ { 0, C(255, 255, 240) }, { 1, C(255, 220, 120) } }),
            Size = nseq({ { 0, 0 }, { 0.3, 2.0 }, { 1, 0 } }),
            Lifetime = NumberRange.new(0.35),
            Rate = 1.4 * c.k,
            Speed = NumberRange.new(0),
            Rotation = NumberRange.new(0, 90),
            LockedToPart = true,
            ZOffset = 1.5,
        })
        if not c.low then
            trail(coin, 0.45, seq({ { 0, C(255, 236, 150) }, { 1, C(255, 150, 20) } }), 0.32, 0.35)
        end
    end

    -- PARTICLES
    helix(c, 3, math.pi / 3, {
        Texture = TEX.glintSharp,
        Color = seq({ { 0, C(255, 255, 235) }, { 0.5, C(255, 220, 110) }, { 1, C(255, 160, 30) } }),
        Size = nseq({ { 0, 0 }, { 0.15, 0.6, 0.25 }, { 1, 0 } }),
        Lifetime = NumberRange.new(1.5, 2.1),
        Rate = 5,
        Speed = NumberRange.new(3, 5),
        Acceleration = Vector3.new(0, 1.5, 0),
        Drag = 0.6,
        RotSpeed = NumberRange.new(-180, 180),
        EmissionDirection = Enum.NormalId.Top,
        SpreadAngle = Vector2.new(8, 8),
    })
    emitter(c.floor, {
        Name = "Glitter",
        Texture = TEX.glow,
        Color = seq({ { 0, C(255, 244, 190) }, { 1, P.bright } }),
        Size = nseq({ { 0, 0 }, { 0.2, 0.3, 0.1 }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0.1 }, { 1, 0.5 } }),
        Lifetime = NumberRange.new(1.2, 2),
        Rate = 9 * c.k,
        Speed = NumberRange.new(1.5, 3),
        Drag = 0.8,
        EmissionDirection = Enum.NormalId.Top,
        SpreadAngle = Vector2.new(10, 10),
    })
    emitter(c.body, {
        Name = "Glints",
        Texture = TEX.glint,
        Color = seq({ { 0, C(255, 255, 240) }, { 0.5, C(255, 236, 150) }, { 1, P.bright } }),
        Size = nseq({ { 0, 0 }, { 0.25, 2.0, 0.6 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.5, 0.8),
        Rate = 5 * c.k,
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        RotSpeed = NumberRange.new(-60, 60),
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
        LockedToPart = true,
        ZOffset = 1.5,
    })
    -- heartbeat: glint burst + flash + shock, plus a fountain of gold sparks that falls back
    heartbeat(
        c,
        TEX.glintSharp,
        warm,
        seq({ { 0, C(255, 255, 240) }, { 1, C(255, 214, 90) } }),
        TEX.spikyRing,
        seq({ { 0, C(255, 248, 200) }, { 1, C(255, 170, 30) } })
    )
    local fountain = emitter(attach(c.body, "Fountain", Vector3.new(0, c.size.Y * 0.3, 0)), {
        Name = "PulseFountain",
        Texture = TEX.glint,
        Color = warm,
        Size = nseq({ { 0, 1.1 }, { 1, 0.2 } }),
        Lifetime = NumberRange.new(1, 1.4),
        Rate = 0,
        Speed = NumberRange.new(16, 22),
        SpreadAngle = Vector2.new(28, 28),
        Acceleration = Vector3.new(0, -30, 0),
        RotSpeed = NumberRange.new(-180, 180),
        EmissionDirection = Enum.NormalId.Top,
        ZOffset = 1,
    })
    table.insert(c.anim.bursts, { e = fountain, n = 10 })

    -- ATMOSPHERE
    glowShell(c, seq({ { 0, C(255, 200, 80) }, { 1, C(255, 150, 30) } }))
    pointLight(c, P.light, 16, 1.4, 4)
    c.anim.pulseEvery = 3.4
end

-- ---------- NEON: cyberpunk reactor, scan rings, lightning ring, electric orbs ----------
local function buildNeon(c: Ctx)
    local P = PAL.Neon
    local cyanMag = seq({ { 0, P.glow }, { 0.5, C(140, 80, 255) }, { 1, P.light2 } })
    emblem(c.floor, c.footprint, c.tweens, c.animate, {
        { tex = TEX.glow, color = C(110, 30, 255), scale = 1.0, alpha = 0.45, period = 0 },
        { tex = TEX.techRing, color = P.glow, scale = 1.0, alpha = 0, period = 18 },
        { tex = TEX.dashRing, color = P.light2, scale = 0.72, alpha = 0, period = -8 },
        { tex = TEX.hexagon, color = C(150, 255, 255), scale = 0.38, alpha = 0.25, period = 30 },
    }, { tex = TEX.ringThin, color = P.glow, period = 1.4, count = 3 })

    -- VERTICAL: scanline grid pillar + two chevron rails
    pillar(
        c,
        "Pillar",
        TEX.grid,
        seq({ { 0, P.glow }, { 1, P.light2 } }),
        c.footprint * 0.75,
        c.footprint * 0.45,
        0.45,
        1.0
    )
    if not c.low then
        local fx = c.footprint
        pillar(
            c,
            "RailL",
            TEX.chevrons,
            seq({ { 0, P.light2 }, { 1, P.glow } }),
            1.0,
            1.6,
            0.25,
            2.4,
            Vector3.new(-fx * 0.45, c.H * 0.75, 0), -- flipped: chevrons point up
            Vector3.new(-fx * 0.45, 0, 0)
        )
        pillar(
            c,
            "RailR",
            TEX.chevrons,
            seq({ { 0, P.light2 }, { 1, P.glow } }),
            1.0,
            1.6,
            0.25,
            2.4,
            Vector3.new(fx * 0.45, c.H * 0.75, 0), -- flipped: chevrons point up
            Vector3.new(fx * 0.45, 0, 0)
        )
    end

    -- ORBIT: three electric orbs joined by a flickering lightning ring
    local orbs: { Part } = {}
    for i = 1, 3 do
        local col = if i == 2 then P.light2 else P.glow
        local orb = orbiterPart(c, "Orb" .. i, (i - 1) * math.pi * 2 / 3, c.size.Y * 0.55, 0.25, 0)
        orb.Shape = Enum.PartType.Ball
        orb.Size = Vector3.new(0.9, 0.9, 0.9)
        orb.Material = Enum.Material.Neon
        orb.Color = col
        emitter(orb, {
            Name = "OrbGlow",
            Texture = TEX.glow,
            Color = seq({ { 0, col }, { 1, col } }),
            Size = nseq({ { 0, 1.9 }, { 0.5, 2.3 }, { 1, 1.9 } }),
            Transparency = nseq({ { 0, 1 }, { 0.25, 0.55 }, { 0.75, 0.55 }, { 1, 1 } }),
            Lifetime = NumberRange.new(0.6),
            Rate = 3.4,
            Speed = NumberRange.new(0),
            LockedToPart = true,
            ZOffset = 0.5,
        })
        emitter(orb, {
            Name = "OrbCrackle",
            Texture = TEX.glintSharp,
            Color = seq({ { 0, C(255, 255, 255) }, { 1, col } }),
            Size = nseq({ { 0, 0.7 }, { 1, 0 } }),
            Lifetime = NumberRange.new(0.15, 0.3),
            Rate = 10 * c.k,
            Speed = NumberRange.new(4, 9),
            SpreadAngle = Vector2.new(180, 180),
            Drag = 5,
            Rotation = NumberRange.new(0, 360),
            ZOffset = 1,
        })
        if not c.low then
            trail(orb, 0.3, seq({ { 0, C(220, 255, 255) }, { 1, col } }), 0.35, 0.2)
        end
        table.insert(orbs, orb)
    end
    for i = 1, 3 do
        local a = orbs[i]
        local b = orbs[i % 3 + 1]
        local a0 = attach(a, "ArcOut", Vector3.zero, Vector3.new(0, 0, -1))
        local a1 = attach(b, "ArcIn" .. i, Vector3.zero, Vector3.new(0, 0, -1))
        local arc = beam(a0, a1, {
            Name = "Arc" .. i,
            Texture = TEX.lightning,
            Color = seq({ { 0, C(230, 255, 255) }, { 0.5, P.glow }, { 1, C(255, 160, 240) } }),
            Width0 = 1,
            Width1 = 1,
            TextureLength = 4,
            TextureSpeed = 3,
            Segments = 16,
            Transparency = ARC_ON,
        })
        table.insert(c.anim.arcs, arc)
        table.insert(c.anim.arcBase, c.R * 0.77)
        arc.CurveSize0 = c.R * 0.77
        arc.CurveSize1 = c.R * 0.77
    end

    -- PARTICLES
    helix(c, 3, math.pi / 3, {
        Texture = TEX.hexagon,
        Color = cyanMag,
        Size = nseq({ { 0, 0 }, { 0.15, 0.45, 0.15 }, { 1, 0 } }),
        Lifetime = NumberRange.new(1.3, 1.8),
        Rate = 6,
        Speed = NumberRange.new(3.5, 5.5),
        Drag = 1,
        RotSpeed = NumberRange.new(-120, 120),
        EmissionDirection = Enum.NormalId.Top,
        SpreadAngle = Vector2.new(6, 6),
    })
    emitter(c.floor, {
        Name = "Pixels",
        Texture = TEX.glow,
        Color = cyanMag,
        Size = nseq({ { 0, 0 }, { 0.15, 0.32, 0.1 }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0.1 }, { 1, 0.5 } }),
        Lifetime = NumberRange.new(1.1, 1.6),
        Rate = 9 * c.k,
        Speed = NumberRange.new(2.5, 4.5),
        Drag = 1.5,
        EmissionDirection = Enum.NormalId.Top,
        SpreadAngle = Vector2.new(12, 12),
    })
    emitter(c.body, {
        Name = "Sparks",
        Texture = TEX.glintSharp,
        Color = seq({ { 0, C(220, 255, 255) }, { 0.4, P.glow }, { 1, P.light2 } }),
        Size = nseq({ { 0, 0.8 }, { 1, 0 } }),
        Squash = nseq({ { 0, -1.2 }, { 1, -0.6 } }),
        Lifetime = NumberRange.new(0.2, 0.4),
        Rate = 16 * c.k,
        Speed = NumberRange.new(6, 11),
        SpreadAngle = Vector2.new(180, 180),
        Drag = 6,
        Orientation = Enum.ParticleOrientation.VelocityParallel,
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
        ZOffset = 1,
    })
    emitter(c.body, {
        Name = "Zaps",
        Texture = TEX.glintSharp,
        Color = seq({ { 0, C(255, 255, 255) }, { 1, P.light2 } }),
        Size = nseq({ { 0, 2.6 }, { 1, 0.4 } }),
        Lifetime = NumberRange.new(0.12, 0.18),
        Rate = 3 * c.k,
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 360),
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
        LockedToPart = true,
        ZOffset = 1.2,
    })
    heartbeat(
        c,
        TEX.glintSharp,
        cyanMag,
        seq({ { 0, C(240, 255, 255) }, { 1, P.glow } }),
        TEX.ringThin,
        seq({ { 0, P.glow }, { 1, P.light2 } })
    )
    for _, b in c.anim.bursts do
        if b.e.Name == "PulseBurst" then
            b.e.Orientation = Enum.ParticleOrientation.VelocityParallel
            b.e.Squash = nseq({ { 0, -0.8 }, { 1, -0.4 } })
            b.e.Size = nseq({ { 0, 0.3 }, { 0.15, 0.9, 0.3 }, { 1, 0 } })
            b.e.RotSpeed = NumberRange.new(0)
            b.e.Rotation = NumberRange.new(0)
            b.n = 12
        end
    end

    -- ATMOSPHERE
    glowShell(c, seq({ { 0, C(90, 40, 255) }, { 1, C(255, 40, 200) } }))
    if lightsAllowed() then
        local spot = Instance.new("SpotLight")
        spot.Face = Enum.NormalId.Bottom
        spot.Angle = 150
        spot.Range = 12
        spot.Brightness = 3
        spot.Color = P.light
        spot.Shadows = false
        spot.Parent = c.floor
        if c.animate then
            loopTween(c.tweens, spot, 0.7, { Brightness = 1.2 })
        end
    end
    pointLight(c, P.light2, 14, 1, 3.5)
    c.anim.pulseEvery = 2.8
end

-- ---------- RAINBOW: prism magic, rainbow ribbons, orbiting stars & hearts ----------
local function buildRainbow(c: Ctx, size: Vector3)
    local e = emblem(c.floor, c.footprint, c.tweens, c.animate, {
        { tex = TEX.glow, color = C(255, 210, 255), scale = 1.0, alpha = 0.5, period = 0 },
        { tex = TEX.mandalaB, color = C(255, 255, 255), scale = 1.0, alpha = 0, period = 30 },
        { tex = TEX.mandalaC, color = C(255, 255, 255), scale = 0.62, alpha = 0, period = -16 },
    }, { tex = TEX.ringGlow, color = C(255, 235, 255), period = 2.4, count = 2 })
    -- prism: rainbow gradients on the emblem, slowly turning
    for i = 2, 3 do
        local g = Instance.new("UIGradient")
        g.Color = RAINBOW_SEQ
        g.Rotation = 0
        g.Parent = e.layers[i]
        if c.animate then
            local tw = TweenService:Create(
                g,
                TweenInfo.new(
                    if i == 2 then 6 else 4,
                    Enum.EasingStyle.Linear,
                    Enum.EasingDirection.In,
                    -1
                ),
                { Rotation = 360 }
            )
            tw:Play()
            table.insert(c.tweens, tw)
        end
    end

    -- VERTICAL: soft white prism pillar + four rainbow ribbons spiralling up
    pillar(
        c,
        "Pillar",
        TEX.beamSoft,
        seq({ { 0, C(255, 255, 255) }, { 1, C(255, 200, 255) } }),
        c.footprint * 0.75,
        c.footprint * 0.3,
        0.8,
        0.6
    )
    ribbons(c, if c.low then 2 else 4, TEX.streak, RAINBOW_SEQ, 1.6)

    -- ORBIT: five stars / hearts in rainbow hues, each with a ribbon trail and falling sparkles
    for i = 1, 5 do
        local hue = (i - 1) / 5
        local col = Color3.fromHSV(hue, 0.8, 1)
        local a = (i - 1) * math.pi * 2 / 5
        local h = if i % 2 == 0 then size.Y * 0.85 else size.Y * 0.45
        local at = attach(c.hub, "Orbiter" .. i, orbitPos(a, c.R, h))
        emitter(at, {
            Name = "OrbitIcon",
            LightEmission = 0.35,
            Brightness = 1.2,
            Texture = if i % 2 == 0 then TEX.heart else TEX.star5,
            Color = seq({ { 0, Color3.fromHSV(hue, 0.6, 1) }, { 1, col } }),
            Size = nseq({ { 0, 1.5 }, { 0.5, 1.9 }, { 1, 1.5 } }),
            Transparency = nseq({ { 0, 1 }, { 0.2, 0 }, { 0.8, 0 }, { 1, 1 } }),
            Lifetime = NumberRange.new(1),
            Rate = 2,
            Speed = NumberRange.new(0),
            LockedToPart = true,
            ZOffset = 1.5,
        })
        emitter(at, {
            Name = "OrbitSparkle",
            Texture = TEX.glintSharp,
            Color = seq({ { 0, C(255, 255, 255) }, { 1, col } }),
            Size = nseq({ { 0, 0.6 }, { 1, 0 } }),
            Lifetime = NumberRange.new(0.7, 1.1),
            Rate = 4 * c.k,
            Speed = NumberRange.new(0.5, 1.5),
            Acceleration = Vector3.new(0, 1.5, 0),
            SpreadAngle = Vector2.new(180, 180),
            RotSpeed = NumberRange.new(-180, 180),
            ZOffset = 1,
        })
        if not c.low then
            local t0 = attach(c.hub, "OrbTrailA" .. i, orbitPos(a, c.R, h + 0.4))
            local t1 = attach(c.hub, "OrbTrailB" .. i, orbitPos(a, c.R, h - 0.4))
            local t = Instance.new("Trail")
            t.Name = "OrbitTrail"
            t.Attachment0 = t0
            t.Attachment1 = t1
            t.Color = seq({ { 0, col }, { 1, Color3.fromHSV((hue + 0.15) % 1, 0.6, 1) } })
            t.Lifetime = 0.45
            t.LightEmission = 1
            t.LightInfluence = 0
            t.FaceCamera = true
            t.Transparency = nseq({ { 0, 0.25 }, { 1, 1 } })
            t.WidthScale = nseq({ { 0, 1 }, { 1, 0.1 } })
            t.Parent = c.hub
        end
    end

    -- PARTICLES
    emitter(c.body, {
        Name = "Stars",
        Texture = TEX.star5,
        Color = RAINBOW_SEQ,
        Size = nseq({ { 0, 0 }, { 0.2, 0.9, 0.3 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.8, 1.2),
        Rate = 8 * c.k,
        Speed = NumberRange.new(0.5, 1.5),
        Rotation = NumberRange.new(-20, 20),
        RotSpeed = NumberRange.new(-90, 90),
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
        ZOffset = 1,
    })
    emitter(c.body, {
        Name = "Glints",
        Texture = TEX.glint,
        Color = seq({ { 0, C(255, 255, 255) }, { 1, C(255, 220, 255) } }),
        Size = nseq({ { 0, 0 }, { 0.25, 1.8, 0.5 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.5, 0.8),
        Rate = 4 * c.k,
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
        LockedToPart = true,
        ZOffset = 1.5,
    })
    -- moving rainbow trail (only visible while driving)
    local a0 = attach(c.body, "TrailTop", Vector3.new(0, size.Y * 0.15, size.Z * 0.45))
    local a1 = attach(c.body, "TrailBottom", Vector3.new(0, -size.Y * 0.3, size.Z * 0.45))
    local tr = Instance.new("Trail")
    tr.Attachment0 = a0
    tr.Attachment1 = a1
    tr.Color = RAINBOW_SEQ
    tr.Lifetime = 0.5
    tr.MinLength = 0.2
    tr.LightEmission = 0.6
    tr.LightInfluence = 0
    tr.FaceCamera = true
    tr.Transparency = nseq({ { 0, 0.15 }, { 1, 1 } })
    tr.WidthScale = nseq({ { 0, 1 }, { 1, 0.2 } })
    tr.Parent = c.body
    heartbeat(
        c,
        TEX.star5,
        RAINBOW_SEQ,
        seq({ { 0, C(255, 255, 255) }, { 1, C(255, 220, 255) } }),
        TEX.spikyRing,
        RAINBOW_SEQ
    )
    local hearts = emitter(attach(c.body, "Hearts", Vector3.new(0, size.Y * 0.2, 0)), {
        Name = "PulseHearts",
        Texture = TEX.heart,
        Color = seq({ { 0, C(255, 120, 200) }, { 0.5, C(255, 170, 230) }, { 1, C(200, 150, 255) } }),
        Size = nseq({ { 0, 0.3 }, { 0.2, 1.2, 0.3 }, { 1, 0 } }),
        Lifetime = NumberRange.new(1, 1.5),
        Rate = 0,
        Speed = NumberRange.new(6, 10),
        SpreadAngle = Vector2.new(50, 50),
        Drag = 2,
        Acceleration = Vector3.new(0, 3, 0),
        EmissionDirection = Enum.NormalId.Top,
        ZOffset = 1.5,
    })
    table.insert(c.anim.bursts, { e = hearts, n = 7 })

    -- ATMOSPHERE
    glowShell(
        c,
        seq({ { 0, C(255, 190, 240) }, { 0.5, C(190, 200, 255) }, { 1, C(255, 230, 180) } })
    )
    pointLight(c, C(255, 225, 255), 15, 1.3, 3.5)
    c.anim.pulseEvery = 3.1
end

-- ===== build =====
local function buildFx(model: Model, kind: Kind, parent: Instance, animate: boolean): State
    local pivot, size = model:GetBoundingBox()
    local anchorPart = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
    local low = isLow()

    local folder = Instance.new("Folder")
    folder.Name = FX_NAME
    local target = Instance.new("ObjectValue")
    target.Name = "Target"
    target.Value = model
    target.Parent = folder

    local bodyVol = fxPart("MutBody", pivot, size * Vector3.new(0.85, 0.7, 0.85))
    bodyVol.Parent = folder
    local floorCf = pivot * CFrame.new(0, -size.Y / 2 + 0.15, 0)
    local floor = fxPart("MutFloor", floorCf, Vector3.new(size.X * 0.9, 0.2, size.Z * 0.9))
    floor.Parent = folder
    local ground = Instance.new("Attachment")
    ground.Name = "Ground"
    ground.Parent = floor
    if anchorPart then
        weld(bodyVol, anchorPart)
        weld(floor, anchorPart)
    end
    local footprint = math.max(size.X, size.Z)

    -- rotating hub (anchored, moved by the shared loop; carries orbit attachments and ribbons)
    local hub = Host.part("MutHub")
    hub.Locked = false
    hub.CFrame = floorCf
    hub.Parent = folder

    local anim: Anim = {
        anchor = anchorPart,
        rel = if anchorPart then anchorPart.CFrame:ToObjectSpace(floorCf) else floorCf,
        hub = hub,
        spin = 0.55,
        objects = {},
        pulseEvery = 3.2,
        nextPulse = clock + 1 + math.random() * 0.6,
        bursts = {},
        light = nil,
        lightBase = 0,
        lightPeak = 0,
        arcs = {},
        arcBase = {},
        nextArc = 0,
        toggles = {},
        active = true,
        acc = 0,
    }
    local st: State = {
        kind = kind,
        fx = folder,
        tweens = {},
        rainbow = nil,
        gradients = {},
        conns = {},
        anim = anim,
    }
    local c: Ctx = {
        folder = folder,
        floor = floor,
        body = bodyVol,
        hub = hub,
        ground = ground,
        size = size,
        footprint = footprint,
        R = footprint * 0.55,
        H = size.Y * 2.4,
        low = low,
        k = if low then 0.5 else 1,
        anim = anim,
        tweens = st.tweens,
        animate = animate,
    }

    if kind == "Gold" then
        local P = PAL.Gold
        buildGold(c)
        local bb, g = label(bodyVol, "GOLD", size.Y * 0.7, P.tagTop, P.tagBottom, P.tagStroke)
        table.insert(st.gradients, g)
        if animate then
            loopTween(
                st.tweens,
                bb,
                1.4,
                { StudsOffset = bb.StudsOffset + Vector3.new(0, 0.35, 0) }
            )
        end
    elseif kind == "Neon" then
        local P = PAL.Neon
        buildNeon(c)
        local bb, g = label(bodyVol, "NEON", size.Y * 0.7, P.tagTop, P.tagBottom, P.tagStroke)
        table.insert(st.gradients, g)
        if animate then
            loopTween(
                st.tweens,
                bb,
                1.4,
                { StudsOffset = bb.StudsOffset + Vector3.new(0, 0.35, 0) }
            )
        end
    else
        buildRainbow(c, size)
        local bb, g = label(bodyVol, "RAINBOW", size.Y * 0.7, nil, nil, PAL.Rainbow.tagStroke)
        table.insert(st.gradients, g)
        if animate then
            loopTween(
                st.tweens,
                bb,
                1.4,
                { StudsOffset = bb.StudsOffset + Vector3.new(0, 0.35, 0) }
            )
        end
    end

    for _, d in folder:GetDescendants() do
        if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
            table.insert(anim.toggles, d)
        end
    end
    folder.Parent = parent
    placeAnim(anim, 0)
    if not animate then
        -- static frame (Edit): show the lightning ring at rest
        for i, b in anim.arcs do
            b.CurveSize0 = anim.arcBase[i]
            b.CurveSize1 = anim.arcBase[i]
        end
    end
    return st
end

-- ===== public API =====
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

function Mutations.clear(model: Model)
    local st = states[model]
    if st then
        for _, tw in st.tweens do
            tw:Cancel()
        end
        for _, c in st.conns do
            c:Disconnect()
        end
        states[model] = nil
    end
    for _, f in findFx(model) do
        f:Destroy()
    end
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            restore(d)
        end
    end
    model:SetAttribute("Mutation", nil)
end

function Mutations.get(model: Model): string?
    local m = model:GetAttribute("Mutation")
    return if typeof(m) == "string" then m else nil
end

function Mutations.apply(
    model: Model,
    kind: Kind,
    opts: { parent: Instance?, animate: boolean?, label: boolean? }?
)
    assert(
        kind == "Gold" or kind == "Neon" or kind == "Rainbow",
        "Mutations.apply: kind must be Gold/Neon/Rainbow"
    )
    Mutations.clear(model)
    local o = opts or {}
    local animate = if o.animate ~= nil then o.animate else RunService:IsRunning()
    local parent = o.parent or Host.folder()

    local list, lo, hi = classify(model)
    local strips: { BasePart }? = nil
    local rainbowParts = nil
    if kind == "Gold" then
        recolorGold(list, lo, hi)
    elseif kind == "Neon" then
        strips = recolorNeon(list, lo, hi)
    else
        rainbowParts = recolorRainbow(model, list)
    end

    local st = buildFx(model, kind, parent, animate)
    if o.label == false then
        local tag = st.fx:FindFirstChild("MutationTag", true)
        if tag then
            tag:Destroy()
        end
    end
    if animate then
        if strips then
            -- neon strip pulse (engine tweens, not Lua per frame); at most 48 tweens
            for i, p in strips do
                if i > 48 then
                    break
                end
                loopTween(st.tweens, p, 0.8, { Color = PAL.Neon.glowDim })
            end
        end
        if rainbowParts then
            st.rainbow = rainbowParts
        end
        -- vehicle removed (end of run) → clean up effects
        table.insert(
            st.conns,
            model.AncestryChanged:Connect(function(_, newParent)
                if newParent == nil then
                    Mutations.clear(model)
                end
            end)
        )
    else
        st.anim = nil -- static frame: no loop work
    end
    states[model] = st
    if animate then
        ensureLoop()
    end
    model:SetAttribute("Mutation", kind)
end

-- Shared throttled loop for other VFX modules (CaseFx): one Heartbeat connection for everything.
function Mutations.addTicker(key: any, fn: (number, number, boolean, Vector3?) -> ())
    tickers[key] = fn
    ensureLoop()
end

function Mutations.removeTicker(key: any)
    tickers[key] = nil
end

-- Showcase Workspace._VehicleStyleVariants: models carry attribute ShowcaseMutation = Gold/Neon/Rainbow.
-- In Play the client rebuilds them animated (in Edit they are saved as a static frame).
function Mutations.startShowcase()
    local f = workspace:FindFirstChild("_VehicleStyleVariants")
    if not f then
        return
    end
    for _, m in f:GetChildren() do
        local kind = m:GetAttribute("ShowcaseMutation")
        if m:IsA("Model") and (kind == "Gold" or kind == "Neon" or kind == "Rainbow") then
            Mutations.apply(m, kind :: Kind, { parent = m, animate = true })
        end
    end
end

return Mutations
