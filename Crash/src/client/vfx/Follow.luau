--!strict
-- «Ведомые» эффекты: невидимая деталь каждый кадр ставится на цель (оторванная деталь машины, моторный
-- отсек, тело) и несёт Trail + постоянные эмиттеры. Чужие инстансы не трогаем — ничего в них не добавляем.

local RunService = game:GetService("RunService")

local Emitters = require(script.Parent.Emitters)
local Host = require(script.Parent.Host)

export type LoopSpec = {
    preset: string, -- имя пресета Emitters (форма частиц)
    rate: number,
    scale: number?,
    color: ColorSequence?,
    speed: number?,
}

export type TrailSpec = {
    color: ColorSequence,
    width: number,
    lifetime: number,
    lightEmission: number?,
    transparency: NumberSequence?,
}

export type Handle = {
    stop: (self: Handle, fade: number?) -> (),
    setRate: (self: Handle, k: number) -> (),
    alive: (self: Handle) -> boolean,
}

type Follower = {
    part: Part,
    target: BasePart,
    offset: CFrame,
    untilT: number,
    emitters: { { em: ParticleEmitter, rate: number } },
    trail: Trail?,
    dead: boolean,
    stopping: number?,
}

local Follow = {}

local followers: { Follower } = {}
local conn: RBXScriptConnection? = nil

local function release(f: Follower)
    f.dead = true
    for _, e in f.emitters do
        e.em.Enabled = false
    end
    if f.trail then
        f.trail.Enabled = false
    end
    -- даём хвосту и частицам дожить, потом удаляем
    task.delay(2.5, function()
        f.part:Destroy()
    end)
end

local function step(_dt: number)
    local now = os.clock()
    local i = 1
    while i <= #followers do
        local f = followers[i]
        local gone = f.target.Parent == nil or now >= f.untilT
        if gone and not f.dead then
            release(f)
        end
        if f.dead then
            followers[i] = followers[#followers]
            followers[#followers] = nil
            continue
        end
        f.part.CFrame = f.target.CFrame * f.offset
        i += 1
    end
    if #followers == 0 and conn then
        conn:Disconnect()
        conn = nil
    end
end

function Follow.count(): number
    return #followers
end

function Follow.attach(
    target: BasePart,
    offset: CFrame,
    duration: number,
    loops: { LoopSpec },
    trail: TrailSpec?
): Handle
    local part = Host.part("VfxFollow")
    part.CFrame = target.CFrame * offset
    local f: Follower = {
        part = part,
        target = target,
        offset = offset,
        untilT = os.clock() + duration,
        emitters = {},
        trail = nil,
        dead = false,
        stopping = nil,
    }
    for _, l in loops do
        local preset = Emitters.Presets[l.preset]
        local em = Instance.new("ParticleEmitter")
        em.Texture = preset.texture
        em.Lifetime = preset.lifetime
        local sm = l.speed or 1
        em.Speed = NumberRange.new(preset.speed.Min * sm, preset.speed.Max * sm)
        local k = l.scale or 1
        local pts = {}
        for _, p in preset.size do
            table.insert(pts, { p[1], p[2] * k })
        end
        em.Size = Emitters.seq(pts)
        em.Transparency = preset.transparency
        em.Color = l.color or preset.color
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
        em.EmissionDirection = Enum.NormalId.Top
        em.ZOffset = preset.zOffset or 0
        em.Rate = l.rate
        em.Parent = part
        table.insert(f.emitters, { em = em, rate = l.rate })
    end
    if trail then
        local a0 = Instance.new("Attachment")
        a0.Position = Vector3.new(0, trail.width / 2, 0)
        a0.Parent = part
        local a1 = Instance.new("Attachment")
        a1.Position = Vector3.new(0, -trail.width / 2, 0)
        a1.Parent = part
        local t = Instance.new("Trail")
        t.Attachment0 = a0
        t.Attachment1 = a1
        t.Color = trail.color
        t.Lifetime = trail.lifetime
        t.LightEmission = trail.lightEmission or 0
        t.LightInfluence = 0.3
        t.FaceCamera = true
        t.MinLength = 0.05
        t.WidthScale = Emitters.seq({ { 0, 1 }, { 1, 0 } }) -- сужается к хвосту
        t.Transparency = trail.transparency or Emitters.seq({ { 0, 0.1 }, { 1, 1 } })
        t.Texture = ""
        t.Parent = part
        f.trail = t
    end
    part.Parent = Host.folder()
    table.insert(followers, f)
    if not conn then
        conn = RunService.RenderStepped:Connect(step)
    end

    local handle = {}
    function handle.stop(_self: Handle, fade: number?)
        f.untilT = math.min(f.untilT, os.clock() + (fade or 0))
    end
    function handle.setRate(_self: Handle, k: number)
        for _, e in f.emitters do
            e.em.Rate = e.rate * k
        end
    end
    function handle.alive(_self: Handle): boolean
        return not f.dead
    end
    return (handle :: any) :: Handle
end

return Follow
