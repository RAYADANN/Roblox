--!strict
-- Общий набор для событийных эффектов (ворота, способности, мир): текстуры, цвета редкостей, сборка
-- эмиттеров и лучей, пулы ригов и деталей, общий тикер и «летящие куски». Всё живёт в Workspace.VfxLocal,
-- риги переиспользуются (в простое запаркованы далеко внизу, эмиттеры выключены) — ничего не течёт.

local RunService = game:GetService("RunService")

local Host = require(script.Parent.Host)
local Quality = require(script.Parent.Quality)

local Kit = {}

local function rid(n: number): string
    return "rbxassetid://" .. tostring(n)
end

-- Те же id, что у CaseFx/Mutations (Creator Store «Alex's VFX Texture Pack Expansion», уже проверены PreloadAsync).
Kit.TEX = {
    ringGlow = rid(1266170131),
    ringThin = rid(12363857500),
    spikyRing = rid(15268142082),
    hexagon = rid(3113323162),
    glint = rid(14198353638),
    glintSharp = rid(11815755770),
    star5 = rid(12362732821),
    beamSoft = rid(15270335786),
    streak = rid(14191603094),
    glow = rid(867619398),
    sunRays = rid(12363853508),
    fire = "rbxasset://textures/particles/fire_main.dds",
    smoke = "rbxasset://textures/particles/smoke_main.dds",
    spark = "rbxasset://textures/particles/sparkles_main.dds",
    soft = "rbxasset://textures/particles/explosion01_implosion_main.dds",
}

local C = Color3.fromRGB
Kit.C = C

-- Цвета редкостей = Tokens UI / катсцена (cutscene/Config.Colors).
Kit.Rarity = {
    Common = Color3.fromHex("B8BEC6"),
    Uncommon = Color3.fromHex("7BE04A"),
    Rare = Color3.fromHex("3FA9FF"),
    Epic = Color3.fromHex("B04BFF"),
    Legendary = Color3.fromHex("FFC21A"),
    Mythic = Color3.fromHex("FF3B3B"),
    Exclusive = Color3.fromHex("18D49A"),
    Secret = Color3.fromHex("FFFFFF"),
} :: { [string]: Color3 }

-- Ранг ворот → редкость (GateRank N = редкость N; 7 — Gold Mythic, 8 — Rainbow Mythic).
Kit.RankRarity = {
    "Common",
    "Uncommon",
    "Rare",
    "Epic",
    "Legendary",
    "Mythic",
    "Mythic",
    "Mythic",
} :: { string }

function Kit.nseq(points: { any }): NumberSequence
    local kps = {}
    for _, p in points do
        table.insert(kps, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
    end
    return NumberSequence.new(kps)
end

function Kit.cseq(points: { any }): ColorSequence
    local kps = {}
    for _, p in points do
        table.insert(kps, ColorSequenceKeypoint.new(p[1], p[2]))
    end
    return ColorSequence.new(kps)
end

local function lerpC(a: Color3, b: Color3, t: number): Color3
    return a:Lerp(b, t)
end

-- Ядро почти белое → насыщенный цвет → тёмный край.
function Kit.hot(c: Color3): ColorSequence
    return Kit.cseq({
        { 0, lerpC(c, Color3.new(1, 1, 1), 0.75) },
        { 0.25, lerpC(c, Color3.new(1, 1, 1), 0.2) },
        { 1, lerpC(c, Color3.new(0, 0, 0), 0.25) },
    })
end

function Kit.flat(c: Color3): ColorSequence
    return ColorSequence.new(c)
end

Kit.RAINBOW = Kit.cseq({
    { 0, C(255, 70, 70) },
    { 0.17, C(255, 160, 40) },
    { 0.33, C(255, 236, 60) },
    { 0.5, C(90, 230, 90) },
    { 0.67, C(60, 200, 255) },
    { 0.83, C(110, 90, 255) },
    { 1, C(240, 80, 220) },
})

export type Tint = { color: Color3, seq: ColorSequence, hot: ColorSequence, rainbow: boolean }

-- Цвет события по редкости/мутации. Rainbow (мутация или ворота 8) — радуга за жизнь частицы.
function Kit.tint(rarity: string?, mutation: string?): Tint
    local c = Kit.Rarity[rarity or ""] or Kit.Rarity.Rare
    if mutation == "Rainbow" or rarity == "Rainbow" then
        return { color = C(255, 236, 120), seq = Kit.RAINBOW, hot = Kit.RAINBOW, rainbow = true }
    end
    if mutation == "Gold" then
        c = Kit.Rarity.Legendary
    end
    return { color = c, seq = Kit.flat(c), hot = Kit.hot(c), rainbow = false }
end

function Kit.tintColor(c: Color3): Tint
    return { color = c, seq = Kit.flat(c), hot = Kit.hot(c), rainbow = false }
end

function Kit.low(): boolean
    local ok, tier = pcall(Quality.tier)
    return ok and tier == "Low"
end

-- Сколько частиц выпустить с учётом качества и мягкого лимита (важные события — priority 1).
function Kit.n(count: number, priority: number?): number
    return Quality.count(count, priority or 1)
end

function Kit.emit(e: ParticleEmitter?, count: number, priority: number?)
    if e and e.Parent then
        local n = Kit.n(count, priority)
        if n > 0 then
            e:Emit(n)
        end
    end
end

function Kit.emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
    local e = Instance.new("ParticleEmitter")
    e.Enabled = false
    e.Rate = 0
    e.LightInfluence = 0
    e.LightEmission = 1
    e.Brightness = 1.5
    e.ZOffset = 0.5
    e.EmissionDirection = Enum.NormalId.Top
    for k, v in props do
        (e :: any)[k] = v
    end
    e.Parent = parent
    return e
end

function Kit.att(parent: Instance, name: string, cf: CFrame?): Attachment
    local a = Instance.new("Attachment")
    a.Name = name
    if cf then
        a.CFrame = cf
    end
    a.Parent = parent
    return a
end

function Kit.beam(a0: Attachment, a1: Attachment, props: { [string]: any }): Beam
    local b = Instance.new("Beam")
    b.Attachment0 = a0
    b.Attachment1 = a1
    b.LightEmission = 1
    b.LightInfluence = 0
    b.FaceCamera = true
    b.Segments = 10
    b.Enabled = false
    b.TextureMode = Enum.TextureMode.Wrap
    for k, v in props do
        (b :: any)[k] = v
    end
    b.Parent = a0.Parent
    return b
end

-- CFrame в pos, ось Y (направление выброса) вдоль dir.
Kit.alignY = Host.alignY

---------------------------------------------------------------------------------------------------
-- Общий тикер: одна связь RenderStepped на все событийные эффекты. fn(dt) → false = снять.

local jobs: { (number) -> boolean } = {}
local conn: RBXScriptConnection? = nil

-- Только для проверки в Studio (замедленные кадры для скриншотов): множитель времени событийных эффектов.
Kit.timeScale = 1

local function tick(rawDt: number)
    local dt = rawDt * Kit.timeScale
    local i = 1
    while i <= #jobs do
        local ok, keep = pcall(jobs[i], dt)
        if not ok then
            warn(`[VFX] job: {keep}`)
        end
        if ok and keep then
            i += 1
        else
            table.remove(jobs, i)
        end
    end
    if #jobs == 0 and conn then
        conn:Disconnect()
        conn = nil
    end
end

function Kit.every(fn: (number) -> boolean)
    table.insert(jobs, fn)
    if not conn then
        conn = RunService.RenderStepped:Connect(tick)
    end
end

function Kit.jobs(): number
    return #jobs
end

---------------------------------------------------------------------------------------------------
-- Пул ригов. Риг = невидимая якорная деталь + всё, что на ней собрал build. Свободный риг запаркован.

export type Rig = {
    kind: string,
    root: Part,
    em: { [string]: ParticleEmitter },
    beams: { [string]: Beam },
    att: { [string]: Attachment },
    parts: { [string]: BasePart },
    lights: { [string]: Light },
    busyUntil: number,
    token: number,
    state: { [string]: any },
}

local PARK = CFrame.new(0, -4500, 0)
local pools: { [string]: { Rig } } = {}

local function park(r: Rig)
    for _, e in r.em do
        e.Enabled = false
        e.Rate = 0
    end
    for _, b in r.beams do
        b.Enabled = false
    end
    for _, l in r.lights do
        l.Enabled = false
    end
    for _, p in r.parts do
        p.Transparency = 1
    end
    for _, d in r.root:GetChildren() do
        if d:IsA("Trail") then
            d.Enabled = false
        end
    end
    r.root.CFrame = PARK
    r.state = {}
end

-- Взять риг вида kind (max копий; если все заняты — забираем тот, что освободится раньше всех).
function Kit.rig(kind: string, max: number, build: (Rig) -> ()): Rig
    local list = pools[kind]
    if not list then
        list = {}
        pools[kind] = list
    end
    local now = os.clock()
    local pick: Rig? = nil
    for _, r in list do
        if r.root.Parent and r.busyUntil <= now then
            pick = r
            break
        end
    end
    if not pick and #list < max then
        local root = Host.part("Vfx_" .. kind)
        root.CFrame = PARK
        local r: Rig = {
            kind = kind,
            root = root,
            em = {},
            beams = {},
            att = {},
            parts = {},
            lights = {},
            busyUntil = 0,
            token = 0,
            state = {},
        }
        build(r)
        root.Parent = Host.folder()
        table.insert(list, r)
        pick = r
    end
    if not pick then
        local best = list[1]
        for _, r in list do
            if r.busyUntil < best.busyUntil then
                best = r
            end
        end
        park(best)
        pick = best
    end
    local r = pick :: Rig
    r.token += 1
    r.state = {}
    r.busyUntil = now + 30 -- до явного release
    return r
end

-- Отпустить риг через delay с (частицы доживают). Повторный take отменяет старый release (token).
function Kit.release(r: Rig, delay: number)
    local token = r.token
    r.busyUntil = os.clock() + delay
    task.delay(delay, function()
        if r.token == token then
            park(r)
        end
    end)
end

-- Жив ли ещё этот захват рига (не забран другим событием).
function Kit.owns(r: Rig, token: number): boolean
    return r.token == token
end

function Kit.stats(): { [string]: number }
    local out = {}
    for kind, list in pools do
        out[kind] = #list
    end
    return out
end

---------------------------------------------------------------------------------------------------
-- Летящие куски: копии настоящих деталей (осколки ворот, замок) или свои детали (щупальце не тут).
-- Детали из пула, движение считаем сами (без физики), BulkMoveTo, растворение и уменьшение в конце.

local freeParts: { Part } = {}
local MAX_FREE = 140

function Kit.takePart(): Part
    local p = table.remove(freeParts)
    if not p then
        p = Host.part("VfxPiece")
    end
    p.Transparency = 1
    p.Parent = Host.folder()
    return p :: Part
end

function Kit.givePart(p: Part)
    p.Transparency = 1
    p.CFrame = PARK
    if #freeParts < MAX_FREE then
        table.insert(freeParts, p)
    else
        p:Destroy()
    end
end

-- Копия вида детали src в деталь из пула (только Part; MeshPart/Union — Clone).
function Kit.copyLook(src: BasePart, transparency: number): BasePart
    if src:IsA("Part") then
        local p = Kit.takePart()
        p.Shape = src.Shape
        p.Size = src.Size
        p.Color = src.Color
        p.Material = src.Material
        p.Reflectance = src.Reflectance
        p.TopSurface = Enum.SurfaceType.Smooth
        p.BottomSurface = Enum.SurfaceType.Smooth
        p.CFrame = src.CFrame
        p.Transparency = transparency
        return p
    end
    local c = src:Clone()
    for _, d in c:GetChildren() do
        if not d:IsA("DataModelMesh") and not d:IsA("SurfaceAppearance") then
            d:Destroy()
        end
    end
    c.Anchored = true
    c.CanCollide = false
    c.CanTouch = false
    c.CanQuery = false
    c.CastShadow = false
    c.Transparency = transparency
    c.Parent = Host.folder()
    return c
end

export type Piece = {
    parts: { BasePart },
    offsets: { CFrame },
    sizes: { Vector3 },
    trans: { number },
    cf: CFrame,
    vel: Vector3,
    spin: Vector3, -- рад/с
    gravity: number,
    drag: number,
    life: number,
    fadeFrom: number, -- доля жизни, с которой растворяется
    shrink: number, -- итоговый масштаб
    t: number,
    pose: ((i: number, t: number) -> CFrame)?, -- доп. смещение части (дужка замка)
}

local pieces: { Piece } = {}
local moveParts: { BasePart } = {}
local moveCFs: { CFrame } = {}

local function finish(pc: Piece)
    for _, p in pc.parts do
        if p:IsA("Part") and p.Name == "VfxPiece" then
            Kit.givePart(p)
        else
            p:Destroy()
        end
    end
end

local function stepPieces(dt: number): boolean
    table.clear(moveParts)
    table.clear(moveCFs)
    local i = 1
    while i <= #pieces do
        local pc = pieces[i]
        pc.t += dt
        local k = pc.t / pc.life
        if k >= 1 then
            finish(pc)
            pieces[i] = pieces[#pieces]
            pieces[#pieces] = nil
            continue
        end
        pc.vel = pc.vel * math.max(0, 1 - pc.drag * dt) - Vector3.new(0, pc.gravity * dt, 0)
        local rot = pc.spin * dt
        pc.cf = (pc.cf + pc.vel * dt) * CFrame.Angles(rot.X, rot.Y, rot.Z)
        local fade = if k > pc.fadeFrom then (k - pc.fadeFrom) / (1 - pc.fadeFrom) else 0
        local scale = 1 + (pc.shrink - 1) * fade * fade
        for j, p in pc.parts do
            local off = pc.offsets[j]
            if pc.pose then
                off = off * pc.pose(j, pc.t)
            end
            if scale ~= 1 then
                off = off - off.Position + off.Position * scale
                p.Size = pc.sizes[j] * scale
            end
            table.insert(moveParts, p)
            table.insert(moveCFs, pc.cf * off)
            p.Transparency = pc.trans[j] + (1 - pc.trans[j]) * fade
        end
        i += 1
    end
    if #moveParts > 0 then
        workspace:BulkMoveTo(moveParts, moveCFs, Enum.BulkMoveMode.FireCFrameChanged)
    end
    return #pieces > 0
end

-- Запустить кусок: parts (уже видимые, в мире) двигаются как одно тело вокруг cf.
function Kit.fling(parts: { BasePart }, cf: CFrame, spec: { [string]: any }): Piece
    local offsets, sizes, trans = {}, {}, {}
    for _, p in parts do
        table.insert(offsets, cf:ToObjectSpace(p.CFrame))
        table.insert(sizes, p.Size)
        table.insert(trans, p.Transparency)
    end
    local pc: Piece = {
        parts = parts,
        offsets = offsets,
        sizes = sizes,
        trans = trans,
        cf = cf,
        vel = spec.vel or Vector3.zero,
        spin = spec.spin or Vector3.zero,
        gravity = spec.gravity or 60,
        drag = spec.drag or 0.6,
        life = spec.life or 1.2,
        fadeFrom = spec.fadeFrom or 0.55,
        shrink = spec.shrink or 0.4,
        t = 0,
        pose = spec.pose,
    }
    local first = #pieces == 0
    table.insert(pieces, pc)
    if first then
        Kit.every(stepPieces)
    end
    return pc
end

function Kit.pieceCount(): number
    return #pieces
end

---------------------------------------------------------------------------------------------------
-- Мелочи

function Kit.ease(t: number): number -- out-cubic
    local x = math.clamp(t, 0, 1)
    return 1 - (1 - x) ^ 3
end

function Kit.easeInOut(t: number): number
    local x = math.clamp(t, 0, 1)
    return x * x * (3 - 2 * x)
end

local mapParams = RaycastParams.new()
mapParams.FilterType = Enum.RaycastFilterType.Include

-- Пол под точкой (карта). nil — нет пола в пределах depth.
function Kit.floorBelow(pos: Vector3, depth: number): RaycastResult?
    local map = workspace:FindFirstChild("Map")
    if not map then
        return nil
    end
    mapParams.FilterDescendantsInstances = { map }
    return workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -depth, 0), mapParams)
end

function Kit.vec(v: any): Vector3?
    return if typeof(v) == "Vector3" and v == v then v else nil
end

function Kit.num(v: any, default: number): number
    return if typeof(v) == "number" and v == v then v else default
end

return Kit
