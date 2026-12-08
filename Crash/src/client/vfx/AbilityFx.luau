--!strict
-- Способности машин (coder-abilities.md §7, contracts §32). Всё локально у владельца, в пулах ригов.
--   ability_ready                — блик-звезда на теле (цвет редкости), кольцо, искорки.
--   ability_couch_rocket_start   — поджиг: вспышка, огненный шар, кольцо дыма, искры; затем 3 с пламя из
--                                  ракеты и бустеров дивана + дымный шлейф + след + мерцающий свет.
--   ability_couch_rocket_end     — тяга выключена: два «чиха» пламенем, дым редеет.
--   ability_couch_rocket_hit     — катапульта: «хлоп» (кольцо, звезда, полосы по направлению, клочья набивки).
--   ability_second_chance_start  — из пола (под телом) поднимается щупальце Кракена, обвивает торс, брызги
--                                  чернил из пола.
--   ability_second_chance_hit    — щупальце хлещет по направлению броска и уходит в пол; «вжух» (полосы +
--                                  след на теле), чернильный всплеск.
--   ability_water_cannon_start   — струя от брандспойта пожарной машины (или из-за тела, если машина далеко) в
--                                  торс: 3 луча с дугой, туман у сопла, брызги/туман/кольца в точке удара.
--   ability_water_cannon_hit     — большой всплеск. _end — струя сужается и гаснет.

local Players = game:GetService("Players")

local Debris = require(script.Parent.Debris)
local Follow = require(script.Parent.Follow)
local Kit = require(script.Parent.Kit)
local Lights = require(script.Parent.Lights)

local TEX = Kit.TEX
local nseq = Kit.nseq
local cseq = Kit.cseq
local C = Kit.C

local AbilityFx = {}

local rng = Random.new()

local function torso(data: { [string]: any }): BasePart?
    local t = data.target
    if typeof(t) == "Instance" and t:IsA("BasePart") and t.Parent then
        return t
    end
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

local function model(v: any): Model?
    return if typeof(v) == "Instance" and v:IsA("Model") and v.Parent then v else nil
end

local function bodyOf(m: Model): BasePart?
    local b = m:FindFirstChild("Body")
    if b and b:IsA("BasePart") then
        return b
    end
    return m.PrimaryPart
end

---------------------------------------------------------------------------------------------------
-- ability_ready

local function buildReady(r: Kit.Rig)
    local a = Kit.att(r.root, "A")
    r.att.A = a
    r.em.Glint = Kit.emitter(a, {
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 0 }, { 0.3, 6 }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0 }, { 1, 0.2 } }),
        Lifetime = NumberRange.new(0.5),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 45),
        RotSpeed = NumberRange.new(160, 200),
        Brightness = 3,
        ZOffset = 3,
        LockedToPart = true,
    })
    r.em.Ring = Kit.emitter(a, {
        Texture = TEX.ringThin,
        Size = nseq({ { 0, 1 }, { 1, 8 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.4),
        Speed = NumberRange.new(0),
        Brightness = 2,
        ZOffset = 2,
        LockedToPart = true,
    })
    r.em.Bits = Kit.emitter(a, {
        Texture = TEX.spark,
        Size = nseq({ { 0, 0.8 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.35, 0.6),
        Speed = NumberRange.new(8, 16),
        SpreadAngle = Vector2.new(180, 180),
        Drag = 4,
        Brightness = 2,
        ZOffset = 2,
    })
end

function AbilityFx.ready(data: { [string]: any })
    local t = torso(data)
    if not t then
        return
    end
    local tint = Kit.tint(if typeof(data.rarity) == "string" then data.rarity else "Epic")
    local r = Kit.rig("AbilityReady", 1, buildReady)
    r.root.CFrame = CFrame.new(t.Position)
    r.em.Glint.Color = tint.hot
    r.em.Ring.Color = tint.hot
    r.em.Bits.Color = tint.hot
    Kit.emit(r.em.Glint, 1)
    Kit.emit(r.em.Ring, 1)
    Kit.emit(r.em.Bits, 10, 0.6)
    local token = r.token
    local life = 0
    Kit.every(function(dt: number): boolean
        life += dt
        if not Kit.owns(r, token) or life > 0.6 or not t.Parent then
            return false
        end
        r.root.CFrame = CFrame.new(t.Position)
        return true
    end)
    Kit.release(r, 0.7)
end

---------------------------------------------------------------------------------------------------
-- Couch Rocket

local FLAME = cseq({
    { 0, C(255, 255, 235) },
    { 0.15, C(255, 220, 90) },
    { 0.45, C(255, 120, 30) },
    { 1, C(170, 40, 20) },
})
local SMOKE = cseq({ { 0, C(235, 230, 220) }, { 0.5, C(170, 165, 160) }, { 1, C(110, 105, 100) } })

local function buildNozzle(r: Kit.Rig, key: string, main: boolean)
    local a = Kit.att(r.root, key)
    r.att[key] = a
    r.em[key .. "Flame"] = Kit.emitter(a, {
        Texture = TEX.fire,
        Color = FLAME,
        Size = nseq({
            { 0, if main then 2.4 else 1.6 },
            { 0.5, if main then 1.6 else 1.1 },
            { 1, 0.2 },
        }),
        Transparency = nseq({ { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.16, 0.3),
        Speed = NumberRange.new(26, 44),
        SpreadAngle = Vector2.new(9, 9),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-180, 180),
        LightEmission = 0.75,
        Brightness = 2,
        ZOffset = 1,
    })
    r.em[key .. "Core"] = Kit.emitter(a, {
        Texture = TEX.soft,
        Color = cseq({ { 0, C(255, 255, 255) }, { 1, C(255, 200, 120) } }),
        Size = nseq({ { 0, if main then 1.8 else 1.2 }, { 1, 0.4 } }),
        Transparency = nseq({ { 0, 0.1 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.08, 0.12),
        Speed = NumberRange.new(4, 8),
        Brightness = 3,
        ZOffset = 1.5,
        LockedToPart = true,
    })
    r.em[key .. "Smoke"] = Kit.emitter(a, {
        Texture = TEX.smoke,
        Color = SMOKE,
        Size = nseq({ { 0, 1.6 }, { 0.4, 4.5 }, { 1, 8 } }),
        Transparency = nseq({ { 0, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }),
        Lifetime = NumberRange.new(1.3, 2.1),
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
    if main then
        r.em.Sparks = Kit.emitter(a, {
            Texture = TEX.spark,
            Color = cseq({ { 0, C(255, 250, 200) }, { 1, C(255, 120, 30) } }),
            Size = nseq({ { 0, 0.5 }, { 1, 0.1 } }),
            Lifetime = NumberRange.new(0.25, 0.5),
            Speed = NumberRange.new(20, 40),
            SpreadAngle = Vector2.new(25, 25),
            Drag = 2,
            Acceleration = Vector3.new(0, -40, 0),
            Brightness = 2,
            ZOffset = 1.2,
        })
        r.em.Fireball = Kit.emitter(a, {
            Texture = TEX.fire,
            Color = FLAME,
            Size = nseq({ { 0, 3 }, { 0.3, 7 }, { 1, 2 } }),
            Transparency = nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
            Lifetime = NumberRange.new(0.3, 0.5),
            Speed = NumberRange.new(8, 22),
            SpreadAngle = Vector2.new(60, 60),
            Drag = 4,
            Rotation = NumberRange.new(0, 360),
            RotSpeed = NumberRange.new(-120, 120),
            LightEmission = 0.7,
            Brightness = 2,
            ZOffset = 1.4,
        })
        r.em.Puff = Kit.emitter(a, {
            Texture = TEX.smoke,
            Color = SMOKE,
            Size = nseq({ { 0, 3 }, { 1, 10 } }),
            Transparency = nseq({ { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } }),
            Lifetime = NumberRange.new(0.9, 1.5),
            Speed = NumberRange.new(10, 26),
            SpreadAngle = Vector2.new(80, 80),
            Drag = 3,
            Rotation = NumberRange.new(0, 360),
            RotSpeed = NumberRange.new(-60, 60),
            LightEmission = 0,
            LightInfluence = 0.6,
            Brightness = 1,
            ZOffset = -0.4,
        })
        r.em.IgniteRing = Kit.emitter(a, {
            Texture = TEX.ringGlow,
            Color = cseq({ { 0, C(255, 240, 200) }, { 1, C(255, 130, 40) } }),
            Size = nseq({ { 0, 1.5 }, { 1, 16 } }),
            Transparency = nseq({ { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }),
            Lifetime = NumberRange.new(0.4),
            Speed = NumberRange.new(0.01),
            Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
            Brightness = 2.5,
            ZOffset = 2,
            LockedToPart = true,
        })
        local t0 = Kit.att(r.root, "TrailA")
        local t1 = Kit.att(r.root, "TrailB")
        r.att.TrailA, r.att.TrailB = t0, t1
        local tr = Instance.new("Trail")
        tr.Attachment0 = t0
        tr.Attachment1 = t1
        tr.Color =
            cseq({ { 0, C(255, 230, 140) }, { 0.3, C(255, 140, 50) }, { 1, C(140, 130, 125) } })
        tr.Transparency = nseq({ { 0, 0.15 }, { 1, 1 } })
        tr.WidthScale = nseq({ { 0, 1 }, { 1, 0.2 } })
        tr.Lifetime = 0.45
        tr.LightEmission = 0.6
        tr.LightInfluence = 0
        tr.FaceCamera = true
        tr.MinLength = 0.05
        tr.Enabled = false
        tr.Parent = r.root
        local l = Instance.new("PointLight")
        l.Color = C(255, 150, 60)
        l.Range = 18
        l.Brightness = 0
        l.Shadows = false
        l.Enabled = false
        l.Parent = a
        r.lights.Fire = l
    end
end

local function buildRocket(r: Kit.Rig)
    buildNozzle(r, "N1", true)
    buildNozzle(r, "N2", false)
    buildNozzle(r, "N3", false)
end

local couch: { rig: Kit.Rig, token: number, stopAt: number, ended: boolean }? = nil

local function nozzlesOf(m: Model, body: BasePart): { CFrame }
    local pivot = m:GetPivot()
    local back = -pivot.LookVector
    local out: { CFrame } = {}
    local main = m:FindFirstChild("NozzleGlow", true)
    if main and main:IsA("BasePart") then
        table.insert(out, body.CFrame:ToObjectSpace(Kit.alignY(main.Position + back * 0.4, back)))
    end
    for _, d in m:GetDescendants() do
        if #out >= 3 then
            break
        end
        if d:IsA("BasePart") and d.Name == "BoosterFlame" then
            table.insert(out, body.CFrame:ToObjectSpace(Kit.alignY(d.Position + back * 0.3, back)))
        end
    end
    if #out == 0 then
        local cf, size = m:GetBoundingBox()
        local p = cf.Position + back * (size.Z * 0.5) + Vector3.new(0, size.Y * 0.1, 0)
        table.insert(out, body.CFrame:ToObjectSpace(Kit.alignY(p, back)))
    end
    return out
end

local function setThrust(r: Kit.Rig, k: number, smoke: number)
    local low = Kit.low()
    local q = if low then 0.5 else 1
    for i, key in { "N1", "N2", "N3" } do
        local on = r.state["n" .. i] == true
        local main = i == 1
        local f = r.em[key .. "Flame"]
        f.Rate = if on then (if main then 70 else 40) * k * q else 0
        f.Enabled = on and k > 0
        local c = r.em[key .. "Core"]
        c.Rate = if on then 30 * k * q else 0
        c.Enabled = on and k > 0
        local s = r.em[key .. "Smoke"]
        s.Rate = if on then (if main then 22 else 10) * smoke * q else 0
        s.Enabled = on and smoke > 0
    end
    r.em.Sparks.Rate = 18 * k * q
    r.em.Sparks.Enabled = k > 0
end

function AbilityFx.couchStart(data: { [string]: any })
    local m = model(data.source)
    local body = m and bodyOf(m)
    if not (m and body) then
        return
    end
    local r = Kit.rig("CouchRocket", 1, buildRocket)
    local cfs = nozzlesOf(m, body)
    r.root.CFrame = body.CFrame
    for i, key in { "N1", "N2", "N3" } do
        local cf = cfs[i]
        r.state["n" .. i] = cf ~= nil
        if cf then
            r.att[key].CFrame = cf
        end
    end
    local main = cfs[1]
    r.att.TrailA.CFrame = main * CFrame.new(0.9, 0, 0)
    r.att.TrailB.CFrame = main * CFrame.new(-0.9, 0, 0)
    -- поджиг: вспышка, огненный шар, кольцо, клуб дыма, искры, свет
    Kit.emit(r.em.IgniteRing, 1)
    Kit.emit(r.em.Fireball, 10)
    Kit.emit(r.em.Puff, 12, 0.6)
    Kit.emit(r.em.Sparks, 22, 0.6)
    Lights.flash(body.CFrame:PointToWorldSpace(main.Position), C(255, 160, 60), 6, 30, 0.45)
    setThrust(r, 1.3, 1.3)
    local token = r.token
    task.delay(0.25, function()
        if Kit.owns(r, token) and couch and not couch.ended then
            setThrust(r, 1, 1)
        end
    end)
    local trail = r.root:FindFirstChildOfClass("Trail")
    if trail then
        trail.Enabled = true
    end
    local light = r.lights.Fire
    light.Enabled = not Kit.low()
    local duration = Kit.num(data.duration, 3)
    local st = { rig = r, token = token, stopAt = os.clock() + duration + 1.5, ended = false }
    couch = st
    local t = 0
    Kit.every(function(dt: number): boolean
        t += dt
        if not Kit.owns(r, token) then
            return false
        end
        if not body.Parent or os.clock() > st.stopAt then
            if not st.ended then
                AbilityFx.couchEnd({})
            end
            return false
        end
        r.root.CFrame = body.CFrame
        if not st.ended then
            light.Brightness = 2.2 + math.sin(t * 37) * 0.6 + math.sin(t * 23) * 0.4
        else
            light.Brightness = math.max(0, light.Brightness - dt * 8)
        end
        -- держим следование ещё немного после конца (дым и след доживают на диване)
        return true
    end)
end

function AbilityFx.couchEnd(_data: { [string]: any })
    local st = couch
    if not st or st.ended or not Kit.owns(st.rig, st.token) then
        return
    end
    st.ended = true
    local r = st.rig
    -- «чих» пламенем: тяга падает с двумя хлопками
    setThrust(r, 0.25, 0.8)
    Kit.emit(r.em.Fireball, 4)
    Kit.emit(r.em.Puff, 5, 0.5)
    task.delay(0.15, function()
        if Kit.owns(r, st.token) then
            Kit.emit(r.em.Fireball, 3)
            Kit.emit(r.em.Sparks, 8, 0.5)
            setThrust(r, 0, 0.4)
        end
    end)
    task.delay(0.6, function()
        if Kit.owns(r, st.token) then
            setThrust(r, 0, 0)
            local trail = r.root:FindFirstChildOfClass("Trail")
            if trail then
                trail.Enabled = false
            end
        end
    end)
    st.stopAt = os.clock() + 2.2
    Kit.release(r, 2.4)
end

-- Катапульта с дивана: «хлоп».
local function buildPop(r: Kit.Rig)
    local a = Kit.att(r.root, "A")
    r.att.A = a
    r.em.Ring = Kit.emitter(a, {
        Texture = TEX.ringGlow,
        Color = cseq({ { 0, C(255, 255, 255) }, { 1, C(255, 220, 140) } }),
        Size = nseq({ { 0, 1.5 }, { 1, 14 } }),
        Transparency = nseq({ { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.3),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2.5,
        ZOffset = 2,
        LockedToPart = true,
    })
    r.em.Star = Kit.emitter(a, {
        Texture = TEX.glintSharp,
        Color = cseq({ { 0, C(255, 255, 255) }, { 1, C(255, 210, 120) } }),
        Size = nseq({ { 0, 2 }, { 0.2, 10 }, { 1, 0 } }),
        Lifetime = NumberRange.new(0.22),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        Brightness = 3,
        ZOffset = 3,
        LockedToPart = true,
    })
    r.em.Streak = Kit.emitter(a, {
        Texture = TEX.streak,
        Color = cseq({ { 0, C(255, 255, 255) }, { 1, C(255, 230, 170) } }),
        Size = nseq({ { 0, 0.6 }, { 1, 0.1 } }),
        Squash = nseq({ { 0, 2.5 }, { 1, 1.5 } }),
        Transparency = nseq({ { 0, 0.1 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.2, 0.35),
        Speed = NumberRange.new(50, 90),
        SpreadAngle = Vector2.new(20, 20),
        Drag = 3,
        Orientation = Enum.ParticleOrientation.VelocityParallel,
        Brightness = 2,
        ZOffset = 1.5,
    })
    r.em.Puff = Kit.emitter(a, {
        Texture = TEX.smoke,
        Color = cseq({ { 0, C(250, 245, 235) }, { 1, C(190, 180, 170) } }),
        Size = nseq({ { 0, 2 }, { 1, 7 } }),
        Transparency = nseq({ { 0, 0.35 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.5, 0.8),
        Speed = NumberRange.new(6, 16),
        SpreadAngle = Vector2.new(180, 180),
        Drag = 4,
        LightEmission = 0,
        LightInfluence = 0.6,
        Brightness = 1,
        ZOffset = 0,
    })
end

function AbilityFx.couchHit(data: { [string]: any })
    local t = torso(data)
    local pos = Kit.vec(data.position) or (t and t.Position)
    if not pos then
        return
    end
    local dir = Kit.vec(data.direction) or Vector3.yAxis
    dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.yAxis
    local r = Kit.rig("Pop", 2, buildPop)
    r.root.CFrame = CFrame.new(pos)
    r.att.A.WorldCFrame = Kit.alignY(pos, dir)
    Kit.emit(r.em.Ring, 1)
    Kit.emit(r.em.Star, 1)
    Kit.emit(r.em.Streak, 10, 0.6)
    Kit.emit(r.em.Puff, 6, 0.5)
    -- клочья набивки дивана
    Debris.spawn(pos - dir * 1.5, dir, {
        count = 7,
        size = Vector3.new(0.5, 0.35, 0.5),
        color = C(245, 236, 215),
        color2 = C(210, 60, 60),
        material = Enum.Material.Fabric,
        shape = "Block",
        speed = NumberRange.new(14, 30),
        spread = 75,
        gravity = 40,
        drag = 2,
        life = NumberRange.new(0.6, 1.1),
    })
    Kit.release(r, 1)
end

---------------------------------------------------------------------------------------------------
-- Second Chance: щупальце Кракена

local SEG = 12
local TENT = C(20, 95, 115) -- цвет щупалец Kraken Car (145f73)
local TENT_TIP = C(52, 168, 170)
local CUP = C(255, 170, 170)
local INK = C(38, 18, 60)

local function buildTentacle(r: Kit.Rig)
    for i = 1, SEG do
        local k = (i - 1) / (SEG - 1)
        local seg = Instance.new("Part")
        seg.Name = "Seg" .. i
        seg.Shape = Enum.PartType.Cylinder
        seg.Anchored = true
        seg.CanCollide = false
        seg.CanQuery = false
        seg.CanTouch = false
        seg.CastShadow = false
        seg.Material = Enum.Material.SmoothPlastic
        seg.Color = TENT:Lerp(TENT_TIP, k)
        seg.Transparency = 1
        seg.Parent = r.root
        r.parts["Seg" .. i] = seg
        local j = Instance.new("Part")
        j.Name = "Joint" .. i
        j.Shape = Enum.PartType.Ball
        j.Anchored = true
        j.CanCollide = false
        j.CanQuery = false
        j.CanTouch = false
        j.CastShadow = false
        j.Material = Enum.Material.SmoothPlastic
        j.Color = seg.Color
        j.Transparency = 1
        j.Parent = r.root
        r.parts["Joint" .. i] = j
        if i % 2 == 0 and i < SEG then
            local cup = Instance.new("Part")
            cup.Name = "Cup" .. i
            cup.Shape = Enum.PartType.Cylinder
            cup.Anchored = true
            cup.CanCollide = false
            cup.CanQuery = false
            cup.CanTouch = false
            cup.CastShadow = false
            cup.Material = Enum.Material.SmoothPlastic
            cup.Color = CUP
            cup.Transparency = 1
            cup.Parent = r.root
            r.parts["Cup" .. i] = cup
        end
    end
    local base = Kit.att(r.root, "Base")
    local hit = Kit.att(r.root, "Hit")
    r.att.Base, r.att.Hit = base, hit
    local inkBlob = {
        Texture = TEX.smoke,
        Color = cseq({ { 0, C(70, 40, 110) }, { 1, INK } }),
        Size = nseq({ { 0, 2.5 }, { 1, 8 } }),
        Transparency = nseq({ { 0, 0.15 }, { 0.6, 0.45 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.8, 1.3),
        Speed = NumberRange.new(4, 14),
        SpreadAngle = Vector2.new(70, 70),
        Drag = 3,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-60, 60),
        LightEmission = 0,
        LightInfluence = 0.5,
        Brightness = 1,
        ZOffset = 0,
    }
    local inkDrop = {
        Texture = TEX.soft,
        Color = cseq({ { 0, C(110, 70, 170) }, { 1, INK } }),
        Size = nseq({ { 0, 0.7 }, { 1, 0.35 } }),
        Squash = nseq({ { 0, 1.3 }, { 1, 0.6 } }),
        Transparency = nseq({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.45, 0.8),
        Speed = NumberRange.new(18, 38),
        SpreadAngle = Vector2.new(40, 40),
        Drag = 1,
        Acceleration = Vector3.new(0, -80, 0),
        Orientation = Enum.ParticleOrientation.VelocityParallel,
        LightEmission = 0,
        LightInfluence = 0.4,
        Brightness = 1.2,
        ZOffset = 0.5,
    }
    r.em.BaseInk = Kit.emitter(base, inkBlob)
    r.em.BaseDrop = Kit.emitter(base, inkDrop)
    r.em.BaseRing = Kit.emitter(base, {
        Texture = TEX.ringThin,
        Color = cseq({ { 0, C(120, 230, 230) }, { 1, TENT } }),
        Size = nseq({ { 0, 2 }, { 1, 16 } }),
        Transparency = nseq({ { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.5),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2,
        ZOffset = 0.3,
        LockedToPart = true,
    })
    r.em.HitInk = Kit.emitter(hit, inkBlob)
    r.em.HitDrop = Kit.emitter(hit, inkDrop)
    r.em.Whoosh = Kit.emitter(hit, {
        Texture = TEX.streak,
        Color = cseq({ { 0, C(230, 255, 255) }, { 1, C(120, 220, 230) } }),
        Size = nseq({ { 0, 0.9 }, { 1, 0.2 } }),
        Squash = nseq({ { 0, 3 }, { 1, 2 } }),
        Transparency = nseq({ { 0, 0.1 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.25, 0.4),
        Speed = NumberRange.new(60, 110),
        SpreadAngle = Vector2.new(12, 12),
        Drag = 2,
        Orientation = Enum.ParticleOrientation.VelocityParallel,
        Brightness = 2,
        ZOffset = 1.5,
    })
end

type Tentacle = {
    rig: Kit.Rig,
    token: number,
    base: Vector3,
    t: number,
    phase: string, -- "rise" | "hold" | "whip"
    whipT: number,
    dir: Vector3,
    body: BasePart,
    lastBody: Vector3,
    side: Vector3,
}

local tentacle: Tentacle? = nil

local function bez(a: Vector3, b: Vector3, c: Vector3, s: number): Vector3
    local u = 1 - s
    return a * u * u + b * 2 * u * s + c * s * s
end

-- Точки щупальца на этот кадр.
local function points(tn: Tentacle): { Vector3 }
    local pts: { Vector3 } = {}
    local target = tn.lastBody
    local base = tn.base
    local up = Vector3.yAxis
    if tn.phase == "rise" or tn.phase == "hold" then
        local e = if tn.phase == "rise" then Kit.ease(tn.t / 0.18) else 1
        local toBody = target - base
        local approach = target - (if toBody.Magnitude > 0.1 then toBody.Unit else up) * 2.2
        local ctrl = base + up * (toBody.Y * 0.4 + 4) + tn.side * 3.5
        local wrapStart = math.floor(SEG * 0.62)
        local spin = tn.t * 5
        local axisA = tn.side
        local axisB = axisA:Cross(up).Unit
        local reachPt = bez(base, ctrl, approach, e)
        for i = 1, SEG do
            local p: Vector3
            if i <= wrapStart then
                p = bez(base, ctrl, approach, (i - 1) / (wrapStart - 1) * e)
            else
                -- обвивка: спираль вокруг торса (во время подъёма собрана в кончике)
                local w = (i - wrapStart) / (SEG - wrapStart)
                local ang = w * math.pi * 2.2 + spin
                local coil = target
                    + (axisA * math.cos(ang) + axisB * math.sin(ang)) * 1.7
                    + up * (w * 2 - 1.2)
                p = reachPt:Lerp(coil, e * e)
            end
            table.insert(pts, p)
        end
    else
        -- хлыст: щупальце тянется по броску и уходит в пол
        local k = math.clamp(tn.whipT / 0.45, 0, 1)
        local tipOut = target + tn.dir * (6 * (1 - k))
        local sink = base - up * (10 * Kit.easeInOut(k))
        local ctrl = base + up * (8 * (1 - k)) + tn.dir * (5 * (1 - k)) + tn.side * 2
        for i = 1, SEG do
            local s = (i - 1) / (SEG - 1)
            local tip = tipOut:Lerp(sink, Kit.easeInOut(k))
            table.insert(pts, bez(base, ctrl, tip, s * (1 - k * 0.7)))
        end
    end
    return pts
end

local function radius(i: number): number
    local s = (i - 1) / (SEG - 1)
    return 1.35 * (1 - s) + 0.35 * s
end

local function drawTentacle(tn: Tentacle, vis: number)
    local r = tn.rig
    local pts = points(tn)
    local parts, cfs = {}, {}
    for i = 1, SEG do
        local a = pts[i]
        local b = pts[math.min(i + 1, SEG)]
        if i == SEG then
            b = a + (a - pts[i - 1])
        end
        local d = b - a
        local len = math.max(d.Magnitude, 0.2)
        local rad = radius(i)
        local seg = r.parts["Seg" .. i]
        seg.Size = Vector3.new(len + 0.1, rad * 2, rad * 2)
        local look = if d.Magnitude > 0.01 then d.Unit else Vector3.yAxis
        -- цилиндр: ось X вдоль сегмента
        local ref = if math.abs(look.Y) < 0.95 then Vector3.yAxis else Vector3.xAxis
        local yv = look:Cross(ref).Unit
        local zv = look:Cross(yv).Unit
        local cf = CFrame.fromMatrix((a + b) / 2, look, yv, zv)
        table.insert(parts, seg)
        table.insert(cfs, cf)
        seg.Transparency = vis
        local j = r.parts["Joint" .. i]
        j.Size = Vector3.one * rad * 2
        table.insert(parts, j)
        table.insert(cfs, CFrame.new(a))
        j.Transparency = vis
        local cup = r.parts["Cup" .. i]
        if cup then
            cup.Size = Vector3.new(0.2, rad * 0.9, rad * 0.9)
            -- присоска на «внутренней» стороне (к телу)
            table.insert(parts, cup)
            table.insert(cfs, cf * CFrame.new(0, 0, -rad * 0.95) * CFrame.Angles(0, math.pi / 2, 0))
            cup.Transparency = vis
        end
    end
    workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

function AbilityFx.krakenStart(data: { [string]: any })
    local t = torso(data)
    if not t then
        return
    end
    local floor = Kit.floorBelow(t.Position, 60)
    local base = if floor then floor.Position else t.Position - Vector3.new(0, 9, 0)
    -- щупальце выходит из пола чуть сбоку/позади тела (не прямо под камерой)
    local vel = t.AssemblyLinearVelocity
    local flat = Vector3.new(vel.X, 0, vel.Z)
    local back = if flat.Magnitude > 0.5 then -flat.Unit else Vector3.new(0, 0, 1)
    local side = back:Cross(Vector3.yAxis)
    if side.Magnitude < 0.1 then
        side = Vector3.xAxis
    end
    side = side.Unit * (if rng:NextNumber() < 0.5 then 1 else -1)
    base += side * 3 + back * 2.5
    local r = Kit.rig("Tentacle", 1, buildTentacle)
    r.root.CFrame = CFrame.new(base)
    r.att.Base.WorldCFrame = Kit.alignY(base + Vector3.new(0, 0.2, 0), Vector3.yAxis)
    local tn: Tentacle = {
        rig = r,
        token = r.token,
        base = base,
        t = 0,
        phase = "rise",
        whipT = 0,
        dir = Vector3.new(0, 0.35, -1).Unit,
        body = t,
        lastBody = t.Position,
        side = side,
    }
    tentacle = tn
    -- из пола: кольцо, клубы и брызги чернил
    Kit.emit(r.em.BaseRing, 1)
    Kit.emit(r.em.BaseInk, 8, 0.6)
    Kit.emit(r.em.BaseDrop, 16, 0.6)
    task.delay(0.1, function()
        if Kit.owns(r, tn.token) then
            Kit.emit(r.em.BaseRing, 1)
        end
    end)
    drawTentacle(tn, 0)
    Kit.every(function(dt: number): boolean
        if not Kit.owns(r, tn.token) then
            return false
        end
        tn.t += dt
        if tn.body.Parent and tn.phase ~= "whip" then
            tn.lastBody = tn.body.Position
        end
        if tn.phase == "rise" and tn.t >= 0.18 then
            tn.phase = "hold"
        end
        -- страховка: бросок так и не пришёл
        if tn.phase ~= "whip" and tn.t > 1.2 then
            tn.phase = "whip"
            tn.whipT = 0
        end
        local vis = 0
        if tn.phase == "whip" then
            tn.whipT += dt
            if tn.whipT >= 0.5 then
                for _, p in r.parts do
                    p.Transparency = 1
                end
                return false
            end
            vis = math.clamp((tn.whipT - 0.3) / 0.2, 0, 1)
        end
        drawTentacle(tn, vis)
        return true
    end)
    Kit.release(r, 2.2)
end

function AbilityFx.krakenHit(data: { [string]: any })
    local t = torso(data)
    local pos = Kit.vec(data.position) or (t and t.Position)
    if not pos then
        return
    end
    local dir = Kit.vec(data.direction) or Vector3.new(0, 0.35, -1)
    dir = dir.Unit
    local tn = tentacle
    local r: Kit.Rig
    if tn and Kit.owns(tn.rig, tn.token) then
        r = tn.rig
        if tn.phase ~= "whip" then
            tn.phase = "whip"
            tn.whipT = 0
            tn.dir = dir
            tn.lastBody = pos
        end
    else
        r = Kit.rig("Tentacle", 1, buildTentacle)
        Kit.release(r, 1.5)
    end
    r.att.Hit.WorldCFrame = Kit.alignY(pos, dir)
    Kit.emit(r.em.Whoosh, 12, 0.7)
    Kit.emit(r.em.HitInk, 6, 0.5)
    r.att.Hit.WorldCFrame = Kit.alignY(pos, -dir + Vector3.new(0, 0.6, 0))
    Kit.emit(r.em.HitDrop, 14, 0.5)
    -- «вжух»: короткий след на торсе
    if t then
        Follow.attach(t, CFrame.identity, 0.55, {}, {
            color = cseq({ { 0, C(220, 255, 255) }, { 1, C(90, 200, 215) } }),
            width = 2.2,
            lifetime = 0.3,
            lightEmission = 0.6,
        })
    end
end

function AbilityFx.krakenEnd(_data: { [string]: any })
    -- щупальце уходит само (фаза whip); ничего не держим
end

---------------------------------------------------------------------------------------------------
-- Water Cannon

local WATER = C(63, 169, 255)

local function buildWater(r: Kit.Rig)
    local a0 = Kit.att(r.root, "From")
    local a1 = Kit.att(r.root, "To")
    r.att.From, r.att.To = a0, a1
    r.beams.Core = Kit.beam(a0, a1, {
        Texture = TEX.streak,
        TextureLength = 6,
        TextureSpeed = 4,
        Color = cseq({ { 0, C(255, 255, 255) }, { 1, C(200, 240, 255) } }),
        Transparency = nseq({ { 0, 0.05 }, { 1, 0.15 } }),
        Width0 = 1.1,
        Width1 = 0.9,
        LightEmission = 0.7,
        ZOffset = 0.2,
    })
    r.beams.Body = Kit.beam(a0, a1, {
        Texture = TEX.beamSoft,
        TextureLength = 10,
        TextureSpeed = 2.5,
        Color = cseq({ { 0, C(170, 225, 255) }, { 1, WATER } }),
        Transparency = nseq({ { 0, 0.3 }, { 1, 0.4 } }),
        Width0 = 2.2,
        Width1 = 2.8,
        LightEmission = 0.4,
        LightInfluence = 0.3,
    })
    r.beams.Spray = Kit.beam(a0, a1, {
        Texture = TEX.beamSoft,
        TextureLength = 14,
        TextureSpeed = -1.5,
        Color = cseq({ { 0, C(220, 245, 255) }, { 1, C(170, 220, 255) } }),
        Transparency = nseq({ { 0, 0.85 }, { 0.5, 0.7 }, { 1, 0.75 } }),
        Width0 = 2,
        Width1 = 5,
        LightEmission = 0.2,
        LightInfluence = 0.5,
        ZOffset = -0.2,
    })
    local muzzle = Kit.att(r.root, "Muzzle")
    local hit = Kit.att(r.root, "HitFx")
    r.att.Muzzle, r.att.HitFx = muzzle, hit
    r.em.Muzzle = Kit.emitter(muzzle, {
        Texture = TEX.smoke,
        Color = cseq({ { 0, C(240, 250, 255) }, { 1, C(190, 225, 255) } }),
        Size = nseq({ { 0, 0.8 }, { 1, 4 } }),
        Transparency = nseq({ { 0, 0.45 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.3, 0.5),
        Speed = NumberRange.new(10, 22),
        SpreadAngle = Vector2.new(18, 18),
        Drag = 3,
        LightEmission = 0.2,
        LightInfluence = 0.5,
        Brightness = 1,
    })
    r.em.Drops = Kit.emitter(hit, {
        Texture = TEX.soft,
        Color = cseq({ { 0, C(240, 252, 255) }, { 1, C(120, 200, 255) } }),
        Size = nseq({ { 0, 0.5 }, { 1, 0.25 } }),
        Squash = nseq({ { 0, 1.4 }, { 1, 0.6 } }),
        Transparency = nseq({ { 0, 0.05 }, { 0.8, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.3, 0.6),
        Speed = NumberRange.new(18, 40),
        SpreadAngle = Vector2.new(65, 65),
        Drag = 1,
        Acceleration = Vector3.new(0, -80, 0),
        Orientation = Enum.ParticleOrientation.VelocityParallel,
        LightEmission = 0.35,
        LightInfluence = 0.4,
        Brightness = 1.5,
        ZOffset = 1,
    })
    r.em.Mist = Kit.emitter(hit, {
        Texture = TEX.smoke,
        Color = cseq({ { 0, C(250, 253, 255) }, { 1, C(200, 230, 255) } }),
        Size = nseq({ { 0, 2.5 }, { 1, 9 } }),
        Transparency = nseq({ { 0, 0.55 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.6, 0.9),
        Speed = NumberRange.new(4, 12),
        SpreadAngle = Vector2.new(80, 80),
        Drag = 3,
        LightEmission = 0.15,
        LightInfluence = 0.5,
        Brightness = 1,
        ZOffset = 0,
    })
    r.em.Splash = Kit.emitter(hit, {
        Texture = TEX.ringThin,
        Color = cseq({ { 0, C(255, 255, 255) }, { 1, C(140, 210, 255) } }),
        Size = nseq({ { 0, 1 }, { 1, 7 } }),
        Transparency = nseq({ { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.3),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2,
        ZOffset = 1.2,
        LockedToPart = true,
    })
    local l = Instance.new("PointLight")
    l.Color = C(140, 210, 255)
    l.Range = 14
    l.Brightness = 0
    l.Shadows = false
    l.Enabled = false
    l.Parent = hit
    r.lights.Hit = l
end

local water: { rig: Kit.Rig, token: number, stopAt: number, ending: number? }? = nil

local function nozzleOf(m: Model?, target: Vector3): BasePart?
    if not m then
        return nil
    end
    local n = m:FindFirstChild("NozzleTip", true) or m:FindFirstChild("Nozzle", true)
    if n and n:IsA("BasePart") and (n.Position - target).Magnitude < 160 then
        return n
    end
    return nil
end

function AbilityFx.waterStart(data: { [string]: any })
    local t = torso(data)
    if not t then
        return
    end
    local src = model(data.source)
    local r = Kit.rig("WaterCannon", 1, buildWater)
    local token = r.token
    local duration = Kit.num(data.duration, 0.8)
    local st =
        { rig = r, token = token, stopAt = os.clock() + duration + 0.6, ending = nil :: number? }
    water = st
    r.root.CFrame = CFrame.new(t.Position)
    for _, b in r.beams do
        b.Enabled = true
    end
    local low = Kit.low()
    local q = if low then 0.5 else 1
    r.em.Muzzle.Rate = 26 * q
    r.em.Muzzle.Enabled = true
    r.em.Drops.Rate = 70 * q
    r.em.Drops.Enabled = true
    r.em.Mist.Rate = 16 * q
    r.em.Mist.Enabled = true
    r.lights.Hit.Enabled = not low
    r.lights.Hit.Brightness = 1.6
    local ringT = 0
    local fade = 1
    local W = { Core = { 1.1, 0.9 }, Body = { 2.2, 2.8 }, Spray = { 2, 5 } }
    Kit.every(function(dt: number): boolean
        if not Kit.owns(r, token) then
            return false
        end
        if not t.Parent or os.clock() > st.stopAt then
            if not st.ending then
                AbilityFx.waterEnd({})
            end
        end
        local target = t.Position
        local vel = t.AssemblyLinearVelocity
        local vdir = if vel.Magnitude > 2 then vel.Unit else Vector3.new(0, 0, -1)
        local nozzle = nozzleOf(src, target)
        local from = if nozzle then nozzle.Position else target - vdir * 26 + Vector3.new(0, 7, 0)
        local d = target - from
        local dist = math.max(d.Magnitude, 1)
        local dir = d.Unit
        local up = Vector3.yAxis
        r.root.CFrame = CFrame.new(from)
        -- дуга струи: ось X вложений задаёт касательные кривой луча
        local out = (dir + up * 0.22).Unit
        local into = (dir - up * 0.15).Unit
        r.att.From.WorldCFrame = CFrame.lookAt(from, from + out) * CFrame.Angles(0, math.pi / 2, 0)
        r.att.To.WorldCFrame = CFrame.lookAt(target, target + into)
            * CFrame.Angles(0, math.pi / 2, 0)
        for _, b in r.beams do
            b.CurveSize0 = dist * 0.22
            b.CurveSize1 = -dist * 0.18
        end
        r.att.Muzzle.WorldCFrame = Kit.alignY(from, out)
        r.att.HitFx.WorldCFrame = Kit.alignY(target - dir * 0.8, -dir + up * 0.4)
        if st.ending then
            fade = math.max(0, 1 - (os.clock() - st.ending) / 0.25)
            for key, w in W do
                local b = r.beams[key]
                b.Width0 = w[1] * fade
                b.Width1 = w[2] * fade
            end
            if fade <= 0 then
                for _, b in r.beams do
                    b.Enabled = false
                end
                return false
            end
        else
            -- лёгкая «пульсация» напора
            local p = 1 + math.sin(os.clock() * 30) * 0.08
            for key, w in W do
                local b = r.beams[key]
                b.Width0 = w[1] * p
                b.Width1 = w[2] * p
            end
            ringT += dt
            if ringT > 0.14 then
                ringT = 0
                Kit.emit(r.em.Splash, 1, 0.5)
            end
        end
        return true
    end)
end

function AbilityFx.waterHit(data: { [string]: any })
    local st = water
    if not st or not Kit.owns(st.rig, st.token) then
        return
    end
    local r = st.rig
    Kit.emit(r.em.Drops, 28, 0.7)
    Kit.emit(r.em.Mist, 6, 0.5)
    Kit.emit(r.em.Splash, 1)
    local t = torso(data)
    if t then
        Lights.flash(t.Position, C(150, 215, 255), 3, 20, 0.3)
    end
end

function AbilityFx.waterEnd(_data: { [string]: any })
    local st = water
    if not st or st.ending or not Kit.owns(st.rig, st.token) then
        return
    end
    st.ending = os.clock()
    local r = st.rig
    r.em.Muzzle.Rate = 0
    r.em.Drops.Rate = 0
    r.em.Mist.Rate = 0
    Kit.emit(r.em.Drops, 10, 0.5)
    Kit.emit(r.em.Mist, 4, 0.5)
    r.lights.Hit.Enabled = false
    Kit.release(r, 1.2)
end

return AbilityFx
