--!strict
-- Мировые события лобби (видят все клиенты):
--   rare_pull        — Legendary+ / Exclusive / любая Rainbow: небесный луч над гаражом того, кто вытянул
--                      (ядро + свечение + дымка, поднимающиеся кольца и искры, ударное кольцо у основания,
--                      свет) + блёстки, падающие с неба вокруг камеры по всему лобби. 7–10 с.
--   case_open_world  — открытие кейса в гараже (у PillarFX слота): столб света цвета редкости, вспышка,
--                      кольцо, фонтан искр, кусочки кейса. 2.5 с (long — 10 с).
--   Server x2 Cash   — пока workspace.ServerX2EndsAt > серверного времени и игрок в лобби: тёплый золотой
--                      оттенок (свой ColorCorrection) + редкие золотые пылинки и блики вокруг камеры.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Debris = require(script.Parent.Debris)
local Kit = require(script.Parent.Kit)
local Lights = require(script.Parent.Lights)

local TEX = Kit.TEX
local nseq = Kit.nseq
local cseq = Kit.cseq
local C = Kit.C

local WorldFx = {}

local function clientStore(): any
    local ok, m = pcall(function()
        return require(script.Parent.Parent.state.ClientStore) :: any
    end)
    return if ok then m else nil
end

local function inHub(): boolean
    local cs = clientStore()
    if not cs then
        return true
    end
    local ok, phase = pcall(function()
        return cs.get().phase
    end)
    return not ok or phase == nil or phase == "Hub"
end

local function garageTop(userId: number): Vector3?
    local p = Players:GetPlayerByUserId(userId)
    local gi = p and p:GetAttribute("GarageIndex")
    if typeof(gi) ~= "number" then
        return nil
    end
    local ok, MapRefs = pcall(function()
        return require(ReplicatedStorage.shared.world.MapRefs) :: any
    end)
    if not ok then
        return nil
    end
    local g = MapRefs.garage(gi)
    if not g then
        return nil
    end
    local cf, size = g:GetBoundingBox()
    return cf.Position + Vector3.new(0, size.Y / 2, 0)
end

---------------------------------------------------------------------------------------------------
-- Небесный луч (rare_pull)

local SKY_H = 700

local function buildSky(r: Kit.Rig)
    local a0 = Kit.att(r.root, "Base")
    local a1 = Kit.att(r.root, "Top", CFrame.new(0, SKY_H, 0))
    r.att.Base, r.att.Top = a0, a1
    r.beams.Core = Kit.beam(a0, a1, {
        Texture = TEX.beamSoft,
        TextureLength = 40,
        TextureSpeed = 1.5,
        Transparency = nseq({ { 0, 0 }, { 0.7, 0.1 }, { 1, 0.6 } }),
        Width0 = 4,
        Width1 = 6,
        Segments = 4,
        ZOffset = 0.5,
    })
    r.beams.Glow = Kit.beam(a0, a1, {
        Texture = TEX.beamSoft,
        TextureLength = 60,
        TextureSpeed = 0.8,
        Transparency = nseq({ { 0, 0.15 }, { 0.6, 0.3 }, { 1, 0.85 } }),
        Width0 = 16,
        Width1 = 26,
        Segments = 4,
    })
    r.beams.Haze = Kit.beam(a0, a1, {
        Texture = TEX.beamSoft,
        TextureLength = 80,
        TextureSpeed = -0.4,
        Transparency = nseq({ { 0, 0.6 }, { 0.5, 0.75 }, { 1, 0.95 } }),
        Width0 = 34,
        Width1 = 56,
        Segments = 4,
        LightEmission = 0.8,
        ZOffset = -0.5,
    })
    r.em.Rings = Kit.emitter(a0, {
        Texture = TEX.ringGlow,
        Size = nseq({ { 0, 10 }, { 0.2, 18 }, { 1, 26 } }),
        Transparency = nseq({ { 0, 1 }, { 0.08, 0.15 }, { 0.7, 0.4 }, { 1, 1 } }),
        Lifetime = NumberRange.new(3.5),
        Speed = NumberRange.new(55, 70),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2,
        ZOffset = 1,
    })
    r.em.Rise = Kit.emitter(a0, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 0 }, { 0.15, 2.2 }, { 1, 0.6 } }),
        Transparency = nseq({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(2.5, 4),
        Speed = NumberRange.new(30, 70),
        SpreadAngle = Vector2.new(9, 9),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-120, 120),
        Brightness = 2.5,
        ZOffset = 1.2,
    })
    r.em.Shock = Kit.emitter(a0, {
        Texture = TEX.ringGlow,
        Size = nseq({ { 0, 6 }, { 1, 90 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.4 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.9),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2,
        ZOffset = 1,
        LockedToPart = true,
    })
    r.em.Flash = Kit.emitter(a0, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 6 }, { 0.2, 46 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.5),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        Brightness = 3,
        ZOffset = 3,
        LockedToPart = true,
    })
    r.em.Fountain = Kit.emitter(a0, {
        Texture = TEX.star5,
        Size = nseq({ { 0, 1.8 }, { 1, 0.3 } }),
        Transparency = nseq({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(1.4, 2.2),
        Speed = NumberRange.new(40, 80),
        SpreadAngle = Vector2.new(35, 35),
        Drag = 0.6,
        Acceleration = Vector3.new(0, -40, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-200, 200),
        Brightness = 2,
        ZOffset = 1.5,
    })
    local l = Instance.new("PointLight")
    l.Range = 45
    l.Brightness = 0
    l.Shadows = false
    l.Enabled = false
    l.Parent = a0
    r.lights.Base = l
end

-- Блёстки с неба вокруг камеры (видно в любой точке лобби, частиц мало).
local function buildRain(r: Kit.Rig)
    -- форма Box работает, только когда эмиттер на детали (не на вложении): эмиттеры на корне рига
    local a = r.root
    r.em.Rain = Kit.emitter(a, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 0.9 }, { 0.5, 1.3 }, { 1, 0.5 } }),
        Transparency = nseq({ { 0, 1 }, { 0.1, 0.1 }, { 0.85, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(6, 8),
        Speed = NumberRange.new(7, 12),
        EmissionDirection = Enum.NormalId.Bottom,
        Shape = Enum.ParticleEmitterShape.Box,
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
        Acceleration = Vector3.new(0, -1.5, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-90, 90),
        Brightness = 2,
        LightEmission = 1,
        ZOffset = 0.5,
    })
    r.em.Confetti = Kit.emitter(a, {
        Texture = TEX.star5,
        Size = nseq({ { 0, 0.7 }, { 1, 0.5 } }),
        Transparency = nseq({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0.1 }, { 1, 1 } }),
        Lifetime = NumberRange.new(6, 8),
        Speed = NumberRange.new(6, 10),
        EmissionDirection = Enum.NormalId.Bottom,
        Shape = Enum.ParticleEmitterShape.Box,
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
        Acceleration = Vector3.new(0, -1, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-200, 200),
        Squash = nseq({ { 0, 0 }, { 0.25, 0.6 }, { 0.5, 0 }, { 0.75, -0.6 }, { 1, 0 } }),
        Brightness = 1.6,
        LightEmission = 0.6,
        LightInfluence = 0.3,
        ZOffset = 0.4,
    })
end

local function rarityDuration(rarity: string, rainbow: boolean): number
    if rainbow then
        return 10
    end
    return if rarity == "Legendary" then 7 else 9
end

local function rainAroundCamera(tint: Kit.Tint, duration: number)
    if not inHub() then
        return
    end
    local r = Kit.rig("Rain", 1, buildRain)
    local low = Kit.low()
    local box = Vector3.new(170, 1, 170)
    r.root.Size = box
    r.em.Rain.Color = if tint.rainbow then Kit.RAINBOW else tint.hot
    r.em.Confetti.Color = if tint.rainbow
        then Kit.RAINBOW
        else cseq({ { 0, tint.color }, { 1, tint.color:Lerp(Color3.new(1, 1, 1), 0.4) } })
    r.em.Rain.Rate = if low then 10 else 26
    r.em.Confetti.Rate = if low then 4 else 10
    r.em.Rain.Enabled = true
    r.em.Confetti.Enabled = true
    local token = r.token
    local t = 0
    Kit.every(function(dt: number): boolean
        if not Kit.owns(r, token) then
            return false
        end
        t += dt
        local cam = workspace.CurrentCamera
        if cam then
            r.root.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 45, 0))
        end
        if t > duration - 2 then
            r.em.Rain.Enabled = false
            r.em.Confetti.Enabled = false
        end
        return t < duration + 8
    end)
    Kit.release(r, duration + 8)
end

local function skyBeam(base: Vector3, tint: Kit.Tint, duration: number)
    local r = Kit.rig("SkyBeam", 3, buildSky)
    r.root.CFrame = CFrame.new(base)
    local hot = if tint.rainbow then Kit.RAINBOW else tint.hot
    local core = if tint.rainbow
        then Kit.RAINBOW
        else cseq({
            { 0, Color3.new(1, 1, 1) },
            { 1, tint.color:Lerp(Color3.new(1, 1, 1), 0.5) },
        })
    r.beams.Core.Color = core
    r.beams.Glow.Color = if tint.rainbow then Kit.RAINBOW else ColorSequence.new(tint.color)
    r.beams.Haze.Color = if tint.rainbow
        then Kit.RAINBOW
        else ColorSequence.new(tint.color:Lerp(Color3.new(1, 1, 1), 0.3))
    for _, n in { "Rings", "Rise", "Shock", "Flash", "Fountain" } do
        r.em[n].Color = hot
    end
    local low = Kit.low()
    local W = { Core = { 4, 6 }, Glow = { 16, 26 }, Haze = { 34, 56 } }
    for key, b in r.beams do
        b.Enabled = not (low and key == "Haze")
        b.Width0 = 0
        b.Width1 = 0
    end
    r.em.Rings.Rate = if low then 1 else 2.2
    r.em.Rings.Enabled = true
    r.em.Rise.Rate = if low then 8 else 20
    r.em.Rise.Enabled = true
    Kit.emit(r.em.Flash, 1)
    Kit.emit(r.em.Shock, 1)
    Kit.emit(r.em.Fountain, 30, 0.7)
    task.delay(0.12, function()
        if r.em.Shock.Parent then
            r.em.Shock:Emit(1)
        end
    end)
    local light = r.lights.Base
    light.Color = tint.color
    light.Enabled = not low
    local token = r.token
    local t = 0
    Kit.every(function(dt: number): boolean
        if not Kit.owns(r, token) then
            return false
        end
        t += dt
        -- раскрытие 0.35 с (рывок с перебором), дыхание, угасание 1.5 с
        local open = if t < 0.35
            then Kit.ease(t / 0.35) * 1.25
            else 1 + 0.25 * math.max(0, 1 - (t - 0.35) / 0.3)
        local close = math.clamp((duration - t) / 1.5, 0, 1)
        local breathe = 1 + math.sin(t * 3.2) * 0.06
        local k = open * close * breathe
        for key, w in W do
            local b = r.beams[key]
            b.Width0 = w[1] * k
            b.Width1 = w[2] * k
        end
        light.Brightness = 3 * close
        if t > duration - 1.5 then
            r.em.Rings.Enabled = false
            r.em.Rise.Enabled = false
        end
        return t < duration
    end)
    Kit.release(r, duration + 4)
end

local function lastPullUserId(rarity: string?): number?
    local cs = clientStore()
    if not cs then
        return nil
    end
    local ok, pulls = pcall(function()
        return cs.get().rarePulls
    end)
    if not ok or typeof(pulls) ~= "table" then
        return nil
    end
    for i = #pulls, 1, -1 do
        local p = pulls[i]
        if rarity == nil or p.rarity == rarity then
            return p.userId
        end
    end
    return nil
end

function WorldFx.rarePull(data: { [string]: any })
    local rarity = if typeof(data.rarity) == "string" then data.rarity else "Legendary"
    local mutation = if typeof(data.mutation) == "string" then data.mutation else nil
    local tint = Kit.tint(rarity, if mutation == "Rainbow" then "Rainbow" else nil)
    local duration = rarityDuration(rarity, tint.rainbow)
    -- StateBridge кладёт объявление в ClientStore сразу после Feedback: читаем на следующем кадре
    task.defer(function()
        local uid = Kit.num(data.userId, 0)
        if uid == 0 then
            uid = lastPullUserId(rarity) or 0
        end
        local base = if uid ~= 0 then garageTop(uid) else nil
        if base then
            skyBeam(base, tint, duration)
        end
        rainAroundCamera(tint, duration)
    end)
end

---------------------------------------------------------------------------------------------------
-- case_open_world

local function buildPillar(r: Kit.Rig)
    local a0 = Kit.att(r.root, "Base")
    local a1 = Kit.att(r.root, "Top", CFrame.new(0, 60, 0))
    r.att.Base, r.att.Top = a0, a1
    r.beams.Core = Kit.beam(a0, a1, {
        Texture = TEX.beamSoft,
        TextureLength = 12,
        TextureSpeed = 2,
        Transparency = nseq({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }),
        Width0 = 2.2,
        Width1 = 3,
        Segments = 4,
        ZOffset = 0.3,
    })
    r.beams.Glow = Kit.beam(a0, a1, {
        Texture = TEX.beamSoft,
        TextureLength = 20,
        TextureSpeed = 1,
        Transparency = nseq({ { 0, 0.25 }, { 0.6, 0.45 }, { 1, 1 } }),
        Width0 = 7,
        Width1 = 10,
        Segments = 4,
    })
    r.em.Flash = Kit.emitter(a0, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 2 }, { 0.2, 14 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.35),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        Brightness = 3,
        ZOffset = 3,
        LockedToPart = true,
    })
    r.em.Ring = Kit.emitter(a0, {
        Texture = TEX.ringGlow,
        Size = nseq({ { 0, 2 }, { 1, 22 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.35 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.55),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2,
        ZOffset = 1,
        LockedToPart = true,
    })
    r.em.Fountain = Kit.emitter(a0, {
        Texture = TEX.spark,
        Size = nseq({ { 0, 1.1 }, { 1, 0.2 } }),
        Transparency = nseq({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.8, 1.3),
        Speed = NumberRange.new(20, 40),
        SpreadAngle = Vector2.new(30, 30),
        Drag = 0.8,
        Acceleration = Vector3.new(0, -45, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-200, 200),
        Brightness = 2,
        ZOffset = 1.5,
    })
    r.em.Rise = Kit.emitter(a0, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 0 }, { 0.2, 1 }, { 1, 0.3 } }),
        Transparency = nseq({ { 0, 0 }, { 1, 1 } }),
        Lifetime = NumberRange.new(1.2, 2),
        Speed = NumberRange.new(10, 22),
        SpreadAngle = Vector2.new(12, 12),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-120, 120),
        Brightness = 2,
        ZOffset = 1.2,
    })
end

export type PillarOpts = {
    duration: number,
    height: number,
    width: number?,
    strength: number?,
    light: boolean?,
    chunks: boolean?,
}

-- Столб света + вспышка, кольцо, фонтан, восходящие блики (общий для case_open_world и cs_pillar).
function WorldFx.pillar(pos: Vector3, tint: Kit.Tint, o: PillarOpts)
    local duration = o.duration
    local s = math.clamp(o.strength or 1, 0.4, 1.5)
    local wk = o.width or 1
    local r = Kit.rig("CasePillar", 4, buildPillar)
    r.root.CFrame = CFrame.new(pos)
    r.att.Top.Position = Vector3.new(0, o.height, 0)
    local hot = if tint.rainbow then Kit.RAINBOW else tint.hot
    r.beams.Core.Color = if tint.rainbow
        then Kit.RAINBOW
        else cseq({
            { 0, Color3.new(1, 1, 1) },
            { 1, tint.color:Lerp(Color3.new(1, 1, 1), 0.4) },
        })
    r.beams.Glow.Color = if tint.rainbow then Kit.RAINBOW else ColorSequence.new(tint.color)
    for _, n in { "Flash", "Ring", "Fountain", "Rise" } do
        r.em[n].Color = hot
    end
    local W = { Core = { 2.2 * wk, 3 * wk }, Glow = { 7 * wk, 10 * wk } }
    for _, b in r.beams do
        b.Enabled = true
        b.Width0 = 0
        b.Width1 = 0
    end
    Kit.emit(r.em.Flash, 1)
    Kit.emit(r.em.Ring, 1)
    Kit.emit(r.em.Fountain, math.floor(14 + 16 * s), 0.7)
    r.em.Rise.Rate = 6 + 10 * s
    r.em.Rise.Enabled = true
    if o.chunks ~= false then
        -- кусочки кейса разлетаются
        Debris.spawn(pos + Vector3.new(0, 1, 0), Vector3.yAxis, {
            count = math.floor(4 + 6 * s),
            size = Vector3.new(0.6, 0.6, 0.6),
            color = tint.color,
            color2 = C(240, 240, 240),
            material = Enum.Material.SmoothPlastic,
            speed = NumberRange.new(16, 32),
            spread = 55,
            gravity = 70,
            life = NumberRange.new(0.8, 1.3),
        })
    end
    if o.light ~= false then
        Lights.flash(pos + Vector3.new(0, 3, 0), tint.color, 4 * s + 1, 26, 0.6)
    end
    local token = r.token
    local t = 0
    Kit.every(function(dt: number): boolean
        if not Kit.owns(r, token) then
            return false
        end
        t += dt
        local open = if t < 0.25
            then Kit.ease(t / 0.25) * 1.3
            else 1 + 0.3 * math.max(0, 1 - (t - 0.25) / 0.3)
        local close = math.clamp((duration - t) / 0.8, 0, 1)
        local k = open * close * (0.7 + 0.3 * s)
        for key, w in W do
            local b = r.beams[key]
            b.Width0 = w[1] * k
            b.Width1 = w[2] * k
        end
        if t > duration - 0.8 then
            r.em.Rise.Enabled = false
        end
        return t < duration
    end)
    Kit.release(r, duration + 2.5)
end

function WorldFx.caseOpenWorld(data: { [string]: any })
    local pos = Kit.vec(data.position)
    if not pos then
        return
    end
    local rarity = if typeof(data.rarity) == "string" then data.rarity else "Common"
    local tint = Kit.tint(rarity, if data.mutation == "Rainbow" then "Rainbow" else nil)
    local long = data.long == true
    WorldFx.pillar(pos, tint, {
        duration = if long then 10 else 2.5,
        height = if long then 120 else 60,
        strength = Kit.num(data.strength, 0.6),
    })
end

---------------------------------------------------------------------------------------------------
-- Server x2: золотое небо в лобби

local GOLD = C(255, 205, 90)
local cc: ColorCorrectionEffect? = nil
local skyOn = false
local motes: Kit.Rig? = nil

local function buildMotes(r: Kit.Rig)
    local a = r.root -- Box — на детали
    r.em.Dust = Kit.emitter(a, {
        Texture = TEX.soft,
        Color = cseq({ { 0, C(255, 240, 190) }, { 1, GOLD } }),
        Size = nseq({ { 0, 0 }, { 0.2, 0.35 }, { 0.8, 0.3 }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0.2 }, { 1, 0.5 } }),
        Lifetime = NumberRange.new(5, 7),
        Speed = NumberRange.new(0.4, 1.6),
        SpreadAngle = Vector2.new(180, 180),
        Shape = Enum.ParticleEmitterShape.Box,
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
        Acceleration = Vector3.new(0, 0.4, 0),
        Brightness = 2,
        LightEmission = 1,
        ZOffset = 0,
    })
    r.em.Glint = Kit.emitter(a, {
        Texture = TEX.glintSharp,
        Color = cseq({ { 0, C(255, 250, 220) }, { 1, GOLD } }),
        Size = nseq({ { 0, 0 }, { 0.5, 1.1 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.9, 1.4),
        Speed = NumberRange.new(0.2, 0.6),
        Shape = Enum.ParticleEmitterShape.Box,
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
        Rotation = NumberRange.new(0, 90),
        RotSpeed = NumberRange.new(-60, 60),
        Brightness = 2.5,
        ZOffset = 0.2,
    })
end

local function setSky(on: boolean)
    if on == skyOn then
        return
    end
    skyOn = on
    local info = TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
    if on then
        local e = cc
        if not (e and e.Parent) then
            local ne = Instance.new("ColorCorrectionEffect")
            ne.Name = "VfxGoldenSky"
            ne.TintColor = Color3.new(1, 1, 1)
            ne.Parent = Lighting
            e = ne
            cc = ne
        end
        TweenService:Create(e :: ColorCorrectionEffect, info, {
            TintColor = C(255, 241, 214),
            Brightness = 0.02,
            Saturation = 0.08,
        }):Play()
        local r = Kit.rig("GoldMotes", 1, buildMotes)
        motes = r
        r.root.Size = Vector3.new(110, 40, 110)
        local low = Kit.low()
        r.em.Dust.Rate = if low then 6 else 14
        r.em.Dust.Enabled = true
        r.em.Glint.Rate = if low then 1.5 else 4
        r.em.Glint.Enabled = true
        local token = r.token
        Kit.every(function(_dt: number): boolean
            if not Kit.owns(r, token) or not skyOn then
                return false
            end
            local cam = workspace.CurrentCamera
            if cam then
                r.root.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 4, 0))
            end
            return true
        end)
    else
        local e = cc
        if e and e.Parent then
            TweenService:Create(e, info, {
                TintColor = Color3.new(1, 1, 1),
                Brightness = 0,
                Saturation = 0,
            }):Play()
        end
        local r = motes
        motes = nil
        if r then
            r.em.Dust.Enabled = false
            r.em.Glint.Enabled = false
            Kit.release(r, 7)
        end
    end
end

local function skyWanted(): boolean
    local ends = workspace:GetAttribute("ServerX2EndsAt")
    if typeof(ends) ~= "number" or ends <= 0 then
        return false
    end
    return ends > workspace:GetServerTimeNow() and inHub()
end

local skyStarted = false
function WorldFx.startGoldenSky()
    if skyStarted then
        return
    end
    skyStarted = true
    workspace:GetAttributeChangedSignal("ServerX2EndsAt"):Connect(function()
        setSky(skyWanted())
    end)
    task.spawn(function()
        while true do
            local ok, err = pcall(function()
                setSky(skyWanted())
            end)
            if not ok then
                warn(`[VFX] golden sky: {err}`)
            end
            task.wait(1)
        end
    end)
end

function WorldFx.goldenSkyOn(): boolean
    return skyOn
end

return WorldFx
