--!strict
-- Катсцена открытия кейса «Crash-test» (contracts §33, coder-cutscene.md §2). Всё внутри CrashTestBox,
-- у владельца. Свет: не больше 2 своих вспышек за раз (удар и показ машины не пересекаются).
--   cs_launch       — сани зажигаются: вспышка у сопла, огненный шар, кольцо; затем пламя из NozzleFX /
--                     BoosterFX_* (на санях, едет с ними) + дымный шлейф + след; фитиль у Common искрит.
--   cs_ladder_step  — пламя перекрашивается в stepRarity, всплеск тяги, звезда и кольцо у лампы.
--   cs_upgrade      — «UPGRADE!»: кольца энергии вокруг саней, звезда, фонтан блёсток, пламя в новый цвет.
--   cs_impact       — удар в SparkFX: белое ядро, ударное кольцо поперёк удара, рваное кольцо, искры назад
--                     и вверх, обломки, пыль у SmokeFX, блёстки цвета редкости; пламя саней гаснет.
--   cs_wall_break   — стена (WallBreakFX): пыль, каменная крошка, искры, кольцо, блики редкости.
--   cs_pillar       — столб света у LightPillarFX (как case_open_world, выше и дольше).
--   cs_drive_out    — машина выезжает из дыма: дым расходится в стороны, пыль по полу.
--   cs_reveal       — показ: лучи за машиной, звезда, кольцо по полу, фонтан искр, свет редкости.
--   cs_confetti     — Legendary+: конфетти и серпантин-звёзды из ConfettiFX вниз.
--   cs_mutation     — мутация (Gold / Neon / Rainbow): кольца поднимаются по машине, звёзды, вспышка.

local Debris = require(script.Parent.Debris)
local Impacts = require(script.Parent.Impacts)
local Kit = require(script.Parent.Kit)
local Lights = require(script.Parent.Lights)
local WorldFx = require(script.Parent.WorldFx)

local TEX = Kit.TEX
local nseq = Kit.nseq
local cseq = Kit.cseq
local C = Kit.C

local CutsceneFx = {}

local function str(v: any, d: string): string
    return if typeof(v) == "string" and v ~= "" then v else d
end

local function tintOf(data: { [string]: any }, key: string?): Kit.Tint
    local rarity = str(data[key or "rarity"], "Common")
    return Kit.tint(rarity, if data.mutation == "Rainbow" and key == nil then "Rainbow" else nil)
end

local function flameSeq(c: Color3): ColorSequence
    return cseq({
        { 0, C(255, 255, 240) },
        { 0.18, c:Lerp(C(255, 255, 255), 0.35) },
        { 0.5, c:Lerp(C(255, 120, 30), 0.35) },
        { 1, c:Lerp(C(60, 20, 10), 0.6) },
    })
end

---------------------------------------------------------------------------------------------------
-- Сани: пламя живёт на вложениях саней (клон катсцены, удаляется вместе с ней)

type Sled = {
    model: Model,
    flames: { ParticleEmitter },
    cores: { ParticleEmitter },
    smoke: { ParticleEmitter },
    main: Attachment?,
    trail: Trail?,
}
local sled: Sled? = nil

local function findSled(): Model?
    local f = workspace:FindFirstChild("CutsceneLocal")
    if not f then
        return nil
    end
    for _, m in f:GetChildren() do
        if m:IsA("Model") and m.Name:find("RocketSled") then
            return m
        end
    end
    for _, d in f:GetDescendants() do
        if d:IsA("Attachment") and d.Name == "NozzleFX" then
            return d:FindFirstAncestorOfClass("Model")
        end
    end
    return nil
end

local function nozzleAtts(m: Model): { Attachment }
    local out = {}
    for _, d in m:GetDescendants() do
        if d:IsA("Attachment") and (d.Name == "NozzleFX" or d.Name:sub(1, 10) == "BoosterFX_") then
            if d.Name == "NozzleFX" then
                table.insert(out, 1, d)
            else
                table.insert(out, d)
            end
        end
    end
    return out
end

local function setSledColor(s: Sled, c: Color3)
    local seq = flameSeq(c)
    for _, e in s.flames do
        e.Color = seq
    end
    for _, e in s.cores do
        e.Color = cseq({ { 0, C(255, 255, 255) }, { 1, c:Lerp(C(255, 255, 255), 0.5) } })
    end
    if s.trail then
        s.trail.Color =
            cseq({ { 0, c:Lerp(C(255, 255, 255), 0.5) }, { 0.4, c }, { 1, C(150, 145, 140) } })
    end
end

local function setSledRate(s: Sled, k: number)
    local q = if Kit.low() then 0.5 else 1
    for i, e in s.flames do
        e.Rate = (if i == 1 then 80 else 45) * k * q
        e.Enabled = k > 0
    end
    for _, e in s.cores do
        e.Rate = 30 * k * q
        e.Enabled = k > 0
    end
    for i, e in s.smoke do
        e.Rate = (if i == 1 then 26 else 12) * math.min(k, 1.2) * q
        e.Enabled = k > 0
    end
end

local function buildSled(m: Model, tint: Kit.Tint): Sled?
    local atts = nozzleAtts(m)
    if #atts == 0 then
        return nil
    end
    local s: Sled = { model = m, flames = {}, cores = {}, smoke = {}, main = atts[1], trail = nil }
    for i, a in atts do
        local main = i == 1
        table.insert(
            s.flames,
            Kit.emitter(a, {
                Name = "VfxFlame",
                Texture = TEX.fire,
                Size = nseq({
                    { 0, if main then 2.6 else 1.7 },
                    { 0.5, if main then 1.7 else 1.1 },
                    { 1, 0.2 },
                }),
                Transparency = nseq({ { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } }),
                Lifetime = NumberRange.new(0.16, 0.3),
                Speed = NumberRange.new(26, 44),
                SpreadAngle = Vector2.new(8, 8),
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-180, 180),
                LightEmission = 0.8,
                Brightness = 2,
                ZOffset = 1,
            })
        )
        table.insert(
            s.cores,
            Kit.emitter(a, {
                Name = "VfxCore",
                Texture = TEX.soft,
                Size = nseq({ { 0, if main then 2 else 1.3 }, { 1, 0.4 } }),
                Transparency = nseq({ { 0, 0.1 }, { 1, 1 } }),
                Lifetime = NumberRange.new(0.08, 0.12),
                Speed = NumberRange.new(3, 6),
                Brightness = 3,
                ZOffset = 1.5,
                LockedToPart = true,
            })
        )
        table.insert(
            s.smoke,
            Kit.emitter(a, {
                Name = "VfxSmoke",
                Texture = TEX.smoke,
                Color = cseq({
                    { 0, C(235, 230, 222) },
                    { 0.5, C(175, 170, 165) },
                    { 1, C(120, 115, 110) },
                }),
                Size = nseq({ { 0, 1.4 }, { 0.4, 4 }, { 1, 7.5 } }),
                Transparency = nseq({ { 0, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }),
                Lifetime = NumberRange.new(1.2, 2),
                Speed = NumberRange.new(4, 9),
                SpreadAngle = Vector2.new(14, 14),
                Drag = 1.6,
                Acceleration = Vector3.new(0, 2.5, 0),
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-50, 50),
                LightEmission = 0,
                LightInfluence = 0.6,
                Brightness = 1,
                ZOffset = -0.5,
            })
        )
    end
    local main = atts[1]
    local host = main.Parent
    if host and host:IsA("BasePart") then
        local t0 = Kit.att(host, "VfxTrailA", main.CFrame * CFrame.new(0.8, 0, 0))
        local t1 = Kit.att(host, "VfxTrailB", main.CFrame * CFrame.new(-0.8, 0, 0))
        local tr = Instance.new("Trail")
        tr.Name = "VfxTrail"
        tr.Attachment0 = t0
        tr.Attachment1 = t1
        tr.Transparency = nseq({ { 0, 0.15 }, { 1, 1 } })
        tr.WidthScale = nseq({ { 0, 1 }, { 1, 0.2 } })
        tr.Lifetime = 0.4
        tr.LightEmission = 0.6
        tr.LightInfluence = 0
        tr.FaceCamera = true
        tr.MinLength = 0.05
        tr.Parent = host
        s.trail = tr
    end
    -- фитиль Common искрит
    for _, d in m:GetDescendants() do
        if d:IsA("Attachment") and d.Name == "FuseFX" then
            local fuse = Kit.emitter(d, {
                Name = "VfxFuse",
                Texture = TEX.spark,
                Color = cseq({ { 0, C(255, 250, 210) }, { 1, C(255, 140, 40) } }),
                Size = nseq({ { 0, 0.5 }, { 1, 0 } }),
                Lifetime = NumberRange.new(0.2, 0.4),
                Speed = NumberRange.new(6, 14),
                SpreadAngle = Vector2.new(50, 50),
                Acceleration = Vector3.new(0, -30, 0),
                Brightness = 2,
            })
            fuse.Rate = 30
            fuse.Enabled = true
        end
    end
    setSledColor(s, tint.color)
    return s
end

-- Риг всплесков у сопла/лампы/саней (общий для launch/step/upgrade)
local function buildBurst(r: Kit.Rig)
    local a = Kit.att(r.root, "A")
    r.att.A = a
    r.em.Fireball = Kit.emitter(a, {
        Texture = TEX.fire,
        Size = nseq({ { 0, 2.5 }, { 0.3, 6 }, { 1, 1.5 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.3, 0.5),
        Speed = NumberRange.new(8, 20),
        SpreadAngle = Vector2.new(55, 55),
        Drag = 4,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-120, 120),
        LightEmission = 0.7,
        Brightness = 2,
        ZOffset = 1.4,
    })
    r.em.Puff = Kit.emitter(a, {
        Texture = TEX.smoke,
        Color = cseq({ { 0, C(235, 230, 222) }, { 1, C(140, 135, 130) } }),
        Size = nseq({ { 0, 2.5 }, { 1, 9 } }),
        Transparency = nseq({ { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.9, 1.4),
        Speed = NumberRange.new(8, 22),
        SpreadAngle = Vector2.new(80, 80),
        Drag = 3,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-60, 60),
        LightEmission = 0,
        LightInfluence = 0.6,
        Brightness = 1,
        ZOffset = -0.3,
    })
    r.em.Ring = Kit.emitter(a, {
        Texture = TEX.ringGlow,
        Size = nseq({ { 0, 1.5 }, { 1, 14 } }),
        Transparency = nseq({ { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.4),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2.5,
        ZOffset = 2,
        LockedToPart = true,
    })
    r.em.Star = Kit.emitter(a, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 2 }, { 0.2, 9 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.3),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        Brightness = 3,
        ZOffset = 3,
        LockedToPart = true,
    })
    r.em.Sparks = Kit.emitter(a, {
        Texture = TEX.spark,
        Size = nseq({ { 0, 0.7 }, { 1, 0.1 } }),
        Transparency = nseq({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.5, 1),
        Speed = NumberRange.new(14, 34),
        SpreadAngle = Vector2.new(180, 180),
        Drag = 2,
        Acceleration = Vector3.new(0, -25, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-260, 260),
        Brightness = 2,
        ZOffset = 1.5,
    })
    r.em.Rise = Kit.emitter(a, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 0 }, { 0.2, 1.4 }, { 1, 0.3 } }),
        Transparency = nseq({ { 0, 0 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.8, 1.4),
        Speed = NumberRange.new(10, 24),
        SpreadAngle = Vector2.new(25, 25),
        Drag = 1,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-150, 150),
        Brightness = 2.5,
        ZOffset = 1.6,
    })
end

local function burst(at: CFrame, color: ColorSequence): Kit.Rig
    local r = Kit.rig("CsBurst", 4, buildBurst)
    r.root.CFrame = CFrame.new(at.Position)
    r.att.A.WorldCFrame = at
    r.em.Ring.Color = color
    r.em.Star.Color = color
    r.em.Sparks.Color = color
    r.em.Rise.Color = color
    r.em.Fireball.Color = flameSeq(C(255, 160, 50))
    Kit.release(r, 2)
    return r
end

function CutsceneFx.launch(data: { [string]: any })
    local tint = tintOf(data)
    local m = findSled()
    if not m then
        return
    end
    -- старое пламя (повтор катсцены на том же клоне) не дублируем
    for _, d in m:GetDescendants() do
        if d.Name:sub(1, 3) == "Vfx" then
            d:Destroy()
        end
    end
    local s = buildSled(m, tint)
    sled = s
    if not s or not s.main then
        return
    end
    local main = s.main
    -- поджиг
    local r = burst(main.WorldCFrame, tint.hot)
    Kit.emit(r.em.Ring, 1)
    Kit.emit(r.em.Fireball, 10)
    Kit.emit(r.em.Puff, 12, 0.6)
    Kit.emit(r.em.Sparks, 18, 0.6)
    setSledRate(s, 1.4)
    task.delay(0.3, function()
        if sled == s then
            setSledRate(s, 1)
        end
    end)
end

function CutsceneFx.ladderStep(data: { [string]: any })
    local tint = tintOf(data, "stepRarity")
    local step = Kit.num(data.step, 1)
    local s = sled
    if s and s.model.Parent then
        setSledColor(s, tint.color)
        setSledRate(s, 1 + step * 0.12)
        if s.main then
            for _, e in s.flames do
                e:Emit(Kit.n(4, 0.5))
            end
        end
    end
    local pos = Kit.vec(data.position)
    if pos then
        local r = burst(Kit.alignY(pos, Vector3.zAxis), tint.hot)
        Kit.emit(r.em.Star, 1)
        Kit.emit(r.em.Ring, 1)
        Kit.emit(r.em.Sparks, 6 + step, 0.5)
    end
end

function CutsceneFx.upgrade(data: { [string]: any })
    local tint = tintOf(data)
    local pos = Kit.vec(data.position)
    local s = sled
    if s and s.model.Parent then
        setSledColor(s, tint.color)
        setSledRate(s, 1.8)
        if not pos then
            pos = s.model:GetPivot().Position
        end
    end
    if not pos then
        return
    end
    local r = burst(Kit.alignY(pos + Vector3.new(0, 1.5, 0), Vector3.yAxis), tint.hot)
    Kit.emit(r.em.Star, 1)
    Kit.emit(r.em.Ring, 1)
    task.delay(0.08, function()
        Kit.emit(r.em.Ring, 1)
    end)
    task.delay(0.16, function()
        Kit.emit(r.em.Ring, 1)
    end)
    Kit.emit(r.em.Rise, 22, 0.7)
    Kit.emit(r.em.Sparks, 16, 0.6)
end

---------------------------------------------------------------------------------------------------
-- Удар / стена

local function buildImpact(r: Kit.Rig)
    local a = Kit.att(r.root, "A") -- ось Y = против удара (назад к камере/саням)
    local floor = Kit.att(r.root, "Floor")
    r.att.A, r.att.Floor = a, floor
    r.em.Core = Kit.emitter(a, {
        Texture = TEX.soft,
        Color = cseq({ { 0, C(255, 255, 255) }, { 1, C(255, 230, 190) } }),
        Size = nseq({ { 0, 4 }, { 0.25, 14 }, { 1, 16 } }),
        Transparency = nseq({ { 0, 0 }, { 0.5, 0.45 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.16),
        Speed = NumberRange.new(0),
        Brightness = 3,
        ZOffset = 3,
        LockedToPart = true,
    })
    r.em.Star = Kit.emitter(a, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 3 }, { 0.2, 18 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.25),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        Brightness = 3,
        ZOffset = 4,
        LockedToPart = true,
    })
    r.em.Shock = Kit.emitter(a, {
        Texture = TEX.ringGlow,
        Color = cseq({ { 0, C(255, 255, 255) }, { 1, C(255, 220, 170) } }),
        Size = nseq({ { 0, 2 }, { 1, 26 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.35 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.45),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2.5,
        ZOffset = 2,
        LockedToPart = true,
    })
    r.em.Spiky = Kit.emitter(a, {
        Texture = TEX.spikyRing,
        Size = nseq({ { 0, 2 }, { 1, 15 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.32),
        Speed = NumberRange.new(0.01),
        Rotation = NumberRange.new(0, 360),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2,
        ZOffset = 2.2,
        LockedToPart = true,
    })
    r.em.Glints = Kit.emitter(a, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 1.3 }, { 1, 0.2 } }),
        Transparency = nseq({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.5, 1),
        Speed = NumberRange.new(20, 50),
        SpreadAngle = Vector2.new(70, 70),
        Drag = 2.5,
        Acceleration = Vector3.new(0, -25, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-300, 300),
        Brightness = 2,
        ZOffset = 1.6,
    })
    r.em.Dust = Kit.emitter(floor, {
        Texture = TEX.smoke,
        Color = cseq({ { 0, C(220, 214, 205) }, { 1, C(150, 142, 132) } }),
        Size = nseq({ { 0, 3 }, { 0.4, 7 }, { 1, 12 } }),
        Transparency = nseq({ { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } }),
        Lifetime = NumberRange.new(1.2, 2),
        Speed = NumberRange.new(10, 26),
        SpreadAngle = Vector2.new(80, 25),
        Drag = 2.5,
        Acceleration = Vector3.new(0, 1.5, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-40, 40),
        LightEmission = 0,
        LightInfluence = 0.7,
        Brightness = 1,
        ZOffset = -0.5,
    })
    r.em.FloorRing = Kit.emitter(floor, {
        Texture = TEX.ringGlow,
        Color = cseq({ { 0, C(240, 235, 225) }, { 1, C(200, 190, 175) } }),
        Size = nseq({ { 0, 3 }, { 1, 24 } }),
        Transparency = nseq({ { 0, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.6),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        LightEmission = 0.3,
        Brightness = 1,
        ZOffset = 0.2,
        LockedToPart = true,
    })
end

function CutsceneFx.impact(data: { [string]: any })
    local pos = Kit.vec(data.position)
    if not pos then
        return
    end
    local tint = tintOf(data)
    local s = math.clamp(Kit.num(data.strength, 1), 0.75, 1.5)
    local dir = Kit.vec(data.direction) or Vector3.new(0, 0, -1)
    dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, -1)
    local back = -dir
    -- пламя саней гаснет, последний клуб дыма
    local sl = sled
    if sl and sl.model.Parent then
        setSledRate(sl, 0)
        for _, e in sl.smoke do
            e:Emit(Kit.n(4, 0.5))
        end
        if sl.trail then
            sl.trail.Enabled = false
        end
    end
    sled = nil
    local r = Kit.rig("CsImpact", 2, buildImpact)
    r.root.CFrame = CFrame.new(pos)
    r.att.A.WorldCFrame = Kit.alignY(pos + back * 0.5, back)
    local floorHit = Kit.floorBelow(pos, 12)
    local floorPos = if floorHit then floorHit.Position else pos - Vector3.new(0, 2.5, 0)
    r.att.Floor.WorldCFrame = Kit.alignY(floorPos + Vector3.new(0, 0.2, 0), Vector3.yAxis)
    r.em.Star.Color = tint.hot
    r.em.Spiky.Color = tint.hot
    r.em.Glints.Color = tint.hot
    Kit.emit(r.em.Core, 1)
    Kit.emit(r.em.Star, 1)
    Kit.emit(r.em.Shock, 1)
    Kit.emit(r.em.Spiky, 1)
    task.delay(0.06, function()
        Kit.emit(r.em.Shock, 1)
    end)
    Kit.emit(r.em.Glints, math.floor(18 * s), 0.7)
    Kit.emit(r.em.FloorRing, 1)
    -- пыль у SmokeFX (≈ у пола перед стеной)
    Kit.emit(r.em.Dust, math.floor(10 * s), 0.6)
    Impacts.sparks(pos, (back + Vector3.new(0, 0.7, 0)).Unit, math.floor(16 * s), s, tint.color)
    Debris.spawn(pos, (back + Vector3.new(0, 0.9, 0)).Unit, {
        count = math.floor(8 * s),
        size = Vector3.new(0.5, 0.5, 0.5),
        color = C(70, 70, 76),
        color2 = tint.color,
        material = Enum.Material.SmoothPlastic,
        speed = NumberRange.new(18, 40),
        spread = 60,
        gravity = 80,
        life = NumberRange.new(0.9, 1.5),
    })
    Lights.flash(pos + back * 3, C(255, 240, 220), 6, 30, 0.35)
    Kit.release(r, 2.5)
end

function CutsceneFx.wallBreak(data: { [string]: any })
    local pos = Kit.vec(data.position)
    if not pos then
        return
    end
    local tint = tintOf(data)
    local r = Kit.rig("CsImpact", 2, buildImpact)
    r.root.CFrame = CFrame.new(pos)
    local fwd = Vector3.new(0, 0, -1)
    r.att.A.WorldCFrame = Kit.alignY(pos, fwd)
    local floorHit = Kit.floorBelow(pos, 16)
    local floorPos = if floorHit then floorHit.Position else pos - Vector3.new(0, 6, 0)
    r.att.Floor.WorldCFrame = Kit.alignY(floorPos + Vector3.new(0, 0.2, 0), Vector3.yAxis)
    r.em.Star.Color = tint.hot
    r.em.Spiky.Color = tint.hot
    r.em.Glints.Color = tint.hot
    Kit.emit(r.em.Star, 1)
    Kit.emit(r.em.Shock, 1)
    Kit.emit(r.em.Spiky, 1)
    Kit.emit(r.em.Glints, 22, 0.7)
    Kit.emit(r.em.Dust, 14, 0.6)
    Kit.emit(r.em.FloorRing, 1)
    Debris.spawn(pos, (fwd + Vector3.new(0, 0.5, 0)).Unit, {
        count = 12,
        size = Vector3.new(0.9, 0.7, 0.9),
        color = C(120, 116, 112),
        color2 = C(80, 76, 72),
        material = Enum.Material.Slate,
        speed = NumberRange.new(20, 45),
        spread = 55,
        gravity = 90,
        life = NumberRange.new(1, 1.6),
    })
    Impacts.sparks(pos, (fwd + Vector3.new(0, 0.6, 0)).Unit, 12, 1.2, tint.color)
    Kit.release(r, 2.5)
end

function CutsceneFx.pillar(data: { [string]: any })
    local pos = Kit.vec(data.position)
    if not pos then
        return
    end
    WorldFx.pillar(pos, tintOf(data), {
        duration = if data.long == true then 9 else 6,
        height = 140,
        width = 1.6,
        strength = Kit.num(data.strength, 1),
        light = false,
    })
end

---------------------------------------------------------------------------------------------------
-- Выезд и показ

local function buildReveal(r: Kit.Rig)
    local a = Kit.att(r.root, "A") -- центр машины, Y вверх
    local floor = Kit.att(r.root, "Floor")
    r.att.A, r.att.Floor = a, floor
    r.em.Rays = Kit.emitter(a, {
        Texture = TEX.sunRays,
        Size = nseq({ { 0, 6 }, { 0.15, 26 }, { 0.8, 28 }, { 1, 22 } }),
        Transparency = nseq({ { 0, 1 }, { 0.12, 0.35 }, { 0.75, 0.5 }, { 1, 1 } }),
        Lifetime = NumberRange.new(2.4),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(14, 22),
        Brightness = 1.6,
        ZOffset = -6, -- за машиной
        LockedToPart = true,
    })
    r.em.Star = Kit.emitter(a, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 3 }, { 0.2, 16 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.4),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        Brightness = 3,
        ZOffset = 4,
        LockedToPart = true,
    })
    r.em.Fountain = Kit.emitter(a, {
        Texture = TEX.star5,
        Size = nseq({ { 0, 1.1 }, { 1, 0.2 } }),
        Transparency = nseq({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(1, 1.6),
        Speed = NumberRange.new(16, 34),
        SpreadAngle = Vector2.new(40, 40),
        Drag = 0.8,
        Acceleration = Vector3.new(0, -30, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-200, 200),
        Brightness = 2,
        ZOffset = 1.5,
    })
    r.em.FloorRing = Kit.emitter(floor, {
        Texture = TEX.ringGlow,
        Size = nseq({ { 0, 3 }, { 1, 26 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.35 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.6),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2,
        ZOffset = 0.3,
        LockedToPart = true,
    })
    r.em.Rings = Kit.emitter(floor, {
        Texture = TEX.ringThin,
        Size = nseq({ { 0, 9 }, { 1, 7 } }),
        Transparency = nseq({ { 0, 1 }, { 0.15, 0.1 }, { 0.7, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.9),
        Speed = NumberRange.new(7, 9),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2.5,
        ZOffset = 1,
    })
    r.em.Sparkle =
        Kit.emitter(r.root, { -- форма Sphere работает только на детали

            Texture = TEX.glintSharp,
            Size = nseq({ { 0, 0 }, { 0.3, 1.2 }, { 1, 0 } }),
            Lifetime = NumberRange.new(0.6, 1),
            Speed = NumberRange.new(1, 3),
            SpreadAngle = Vector2.new(180, 180),
            Shape = Enum.ParticleEmitterShape.Sphere,
            ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
            Rotation = NumberRange.new(0, 90),
            Brightness = 3,
            ZOffset = 2,
        })
    -- дым расходится
    local side = {
        Texture = TEX.smoke,
        Color = cseq({ { 0, C(225, 220, 214) }, { 1, C(160, 152, 145) } }),
        Size = nseq({ { 0, 4 }, { 1, 10 } }),
        Transparency = nseq({ { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } }),
        Lifetime = NumberRange.new(1, 1.6),
        Speed = NumberRange.new(14, 26),
        SpreadAngle = Vector2.new(20, 35),
        Drag = 2.5,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-50, 50),
        LightEmission = 0,
        LightInfluence = 0.7,
        Brightness = 1,
        ZOffset = -0.5,
    }
    local l = Kit.att(r.root, "Left")
    local rr = Kit.att(r.root, "Right")
    r.att.Left, r.att.Right = l, rr
    r.em.SmokeL = Kit.emitter(l, side)
    r.em.SmokeR = Kit.emitter(rr, side)
end

function CutsceneFx.driveOut(data: { [string]: any })
    local pos = Kit.vec(data.position)
    if not pos then
        return
    end
    local r = Kit.rig("CsReveal", 2, buildReveal)
    r.root.CFrame = CFrame.new(pos)
    local floorHit = Kit.floorBelow(pos + Vector3.new(0, 2, 0), 10)
    local fp = if floorHit then floorHit.Position else pos
    -- дым расходится в стороны от пути машины (выезд вдоль Z)
    r.att.Left.WorldCFrame = Kit.alignY(fp + Vector3.new(-1.5, 2, 0), Vector3.new(-1, 0.15, 0))
    r.att.Right.WorldCFrame = Kit.alignY(fp + Vector3.new(1.5, 2, 0), Vector3.new(1, 0.15, 0))
    Kit.emit(r.em.SmokeL, 9, 0.6)
    Kit.emit(r.em.SmokeR, 9, 0.6)
    Kit.release(r, 2)
end

function CutsceneFx.reveal(data: { [string]: any })
    local pos = Kit.vec(data.position)
    local v = data.source
    local center = pos
    local height = 4
    if typeof(v) == "Instance" and v:IsA("Model") and v.Parent then
        local cf, size = v:GetBoundingBox()
        center = cf.Position
        height = size.Y
    end
    if not center then
        return
    end
    local tint = tintOf(data)
    local fast = data.fast == true
    local s = math.clamp(Kit.num(data.strength, 1), 0.6, 1.5)
    local r = Kit.rig("CsReveal", 2, buildReveal)
    r.root.CFrame = CFrame.new(center)
    r.att.A.WorldCFrame = CFrame.new(center)
    local floorHit = Kit.floorBelow(center, height + 6)
    local fp = if floorHit then floorHit.Position else center - Vector3.new(0, height / 2, 0)
    r.att.Floor.WorldCFrame = Kit.alignY(fp + Vector3.new(0, 0.15, 0), Vector3.yAxis)
    local hot = if tint.rainbow then Kit.RAINBOW else tint.hot
    for _, n in { "Rays", "Star", "Fountain", "FloorRing", "Rings", "Sparkle" } do
        r.em[n].Color = hot
    end
    r.em.Rays.Color = if tint.rainbow
        then Kit.RAINBOW
        else ColorSequence.new(tint.color:Lerp(Color3.new(1, 1, 1), 0.25))
    r.root.Size = Vector3.new(height * 1.4, height, height * 1.4)
    Kit.emit(r.em.Star, 1)
    Kit.emit(r.em.FloorRing, 1)
    if not fast then
        Kit.emit(r.em.Rays, 1)
        Kit.emit(r.em.Fountain, math.floor(14 + 14 * s), 0.7)
        for i = 0, 2 do
            task.delay(0.12 * i, function()
                Kit.emit(r.em.Rings, 1, 0.6)
            end)
        end
        Kit.emit(r.em.Sparkle, math.floor(8 + 8 * s), 0.6)
    else
        Kit.emit(r.em.Fountain, 10, 0.6)
    end
    Lights.flash(center + Vector3.new(0, height, 4), tint.color, 3 + 2 * s, 24, 0.8)
    Kit.release(r, 3)
end

---------------------------------------------------------------------------------------------------
-- Конфетти, мутация

local CONFETTI = cseq({
    { 0, C(255, 214, 60) },
    { 0.2, C(255, 90, 120) },
    { 0.4, C(80, 200, 255) },
    { 0.6, C(130, 230, 90) },
    { 0.8, C(190, 110, 255) },
    { 1, C(255, 255, 255) },
})

local function buildConfetti(r: Kit.Rig)
    local a = Kit.att(r.root, "A")
    r.att.A = a
    local base = {
        Size = nseq({ { 0, 0.55 }, { 1, 0.45 } }),
        Transparency = nseq({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
        Lifetime = NumberRange.new(2.2, 3.4),
        Speed = NumberRange.new(14, 30),
        SpreadAngle = Vector2.new(70, 70),
        Drag = 1.6,
        Acceleration = Vector3.new(0, -9, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-300, 300),
        Squash = nseq({
            { 0, 0 },
            { 0.2, 0.7 },
            { 0.4, -0.7 },
            { 0.6, 0.7 },
            { 0.8, -0.7 },
            { 1, 0 },
        }),
        LightEmission = 0.4,
        LightInfluence = 0.4,
        Brightness = 1.6,
        ZOffset = 1,
    }
    r.em.Hex = Kit.emitter(a, base)
    r.em.Hex.Texture = TEX.hexagon
    r.em.Star = Kit.emitter(a, base)
    r.em.Star.Texture = TEX.star5
    r.em.Glitter = Kit.emitter(a, {
        Texture = TEX.spark,
        Size = nseq({ { 0, 0.6 }, { 1, 0.2 } }),
        Lifetime = NumberRange.new(1.2, 2),
        Speed = NumberRange.new(10, 26),
        SpreadAngle = Vector2.new(80, 80),
        Drag = 1.5,
        Acceleration = Vector3.new(0, -12, 0),
        Brightness = 2.5,
        ZOffset = 1.2,
    })
end

function CutsceneFx.confetti(data: { [string]: any })
    local pos = Kit.vec(data.position)
    if not pos then
        return
    end
    local tint = tintOf(data)
    local r = Kit.rig("CsConfetti", 1, buildConfetti)
    r.root.CFrame = CFrame.new(pos)
    r.att.A.WorldCFrame = Kit.alignY(pos, Vector3.new(0, -1, 0))
    r.em.Hex.Color = CONFETTI
    r.em.Star.Color = if tint.rainbow
        then Kit.RAINBOW
        else cseq({ { 0, tint.color }, { 1, C(255, 240, 200) } })
    r.em.Glitter.Color = if tint.rainbow then Kit.RAINBOW else tint.hot
    -- два залпа
    Kit.emit(r.em.Hex, 30, 0.7)
    Kit.emit(r.em.Star, 20, 0.7)
    Kit.emit(r.em.Glitter, 20, 0.5)
    task.delay(0.35, function()
        Kit.emit(r.em.Hex, 18, 0.6)
        Kit.emit(r.em.Star, 12, 0.6)
    end)
    Kit.release(r, 4.5)
end

local MUT = {
    Gold = { C(255, 210, 70), C(255, 250, 210) },
    Neon = { C(60, 230, 255), C(255, 60, 200) },
} :: { [string]: { Color3 } }

function CutsceneFx.mutation(data: { [string]: any })
    local v = data.source
    local center = Kit.vec(data.position)
    local height = 4
    if typeof(v) == "Instance" and v:IsA("Model") and v.Parent then
        local cf, size = v:GetBoundingBox()
        center = cf.Position
        height = size.Y
    end
    if not center then
        return
    end
    local mut = str(data.mutation, "Gold")
    local seq: ColorSequence
    if mut == "Rainbow" then
        seq = Kit.RAINBOW
    else
        local pair = MUT[mut] or MUT.Gold
        seq = cseq({ { 0, pair[2] }, { 0.5, pair[1] }, { 1, pair[1] } })
    end
    local r = Kit.rig("CsReveal", 2, buildReveal)
    r.root.CFrame = CFrame.new(center)
    r.att.A.WorldCFrame = CFrame.new(center)
    local floorHit = Kit.floorBelow(center, height + 6)
    local fp = if floorHit then floorHit.Position else center - Vector3.new(0, height / 2, 0)
    r.att.Floor.WorldCFrame = Kit.alignY(fp + Vector3.new(0, 0.15, 0), Vector3.yAxis)
    for _, n in { "Star", "Fountain", "FloorRing", "Rings", "Sparkle" } do
        r.em[n].Color = seq
    end
    r.root.Size = Vector3.new(height * 1.4, height, height * 1.4)
    Kit.emit(r.em.Star, 1)
    Kit.emit(r.em.FloorRing, 1)
    for i = 0, 4 do
        task.delay(0.1 * i, function()
            Kit.emit(r.em.Rings, 1, 0.6)
        end)
    end
    Kit.emit(r.em.Sparkle, 18, 0.6)
    Kit.emit(r.em.Fountain, 20, 0.6)
    Kit.release(r, 3)
end

return CutsceneFx
