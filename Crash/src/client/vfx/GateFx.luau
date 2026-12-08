--!strict
-- Ворота редкости (builder-gates.md, вариант A «Force Field»): gate_break и gate_block.
-- Ворота локальные у каждого клиента: ObstacleReactor/CouchRocket прячут Visual (Transparency = 1) и
-- возвращают его в restore() после итогов. VFX настоящие детали не трогает (кроме короткой тряски замка
-- при отскоке — с точным возвратом): осколки — копии Shard_r_c/Glint/Lattice/Crack из пула, замок — копия.
--
-- gate_break (крупное событие, ~1.4 с): вспышка-ядро + звезда → кольцо ударной волны в плоскости поля и
--   второе тонкое → настоящие осколки летят вперёд и в стороны от точки пролёта (крутятся, растворяются) →
--   стеклянные блики, гексы поля, стеклянная пыль, оседающие блёстки → замок: дужка выскакивает, замок
--   улетает кувырком; звёзды «щелчка» → свет и экранная волна цвета редкости. Ворота 8 — радуга.
-- gate_block (среднее, ~0.5 с): рябь поля (3 кольца) и гекс-вспышка в точке удара, искры назад по
--   отскоку, красная вспышка «нельзя» у замка, тряска замка с красной подсветкой корпуса.

local CollectionService = game:GetService("CollectionService")

local Impacts = require(script.Parent.Impacts)
local Kit = require(script.Parent.Kit)
local Lights = require(script.Parent.Lights)
local Screen = require(script.Parent.Screen)

local TEX = Kit.TEX
local nseq = Kit.nseq
local C = Kit.C

local GateFx = {}

type Gate = {
    part: BasePart,
    rank: number,
    tint: Kit.Tint,
    trans: { [BasePart]: number },
    visual: { BasePart },
    padlock: { BasePart },
    padCF: { [BasePart]: CFrame },
    padColor: { [BasePart]: Color3 },
    shaking: number?,
}

local gates: { [BasePart]: Gate } = {}
local DENY = C(255, 50, 50)

local function gateTint(part: BasePart, rank: number, shards: { BasePart }): Kit.Tint
    local req = part:GetAttribute("RequiredRarity")
    if rank >= 8 or (typeof(req) == "string" and req:upper():find("RAINBOW")) then
        return Kit.tint(nil, "Rainbow")
    end
    if rank == 7 then
        return Kit.tint("Legendary") -- Gold Mythic: золото
    end
    -- цвет стекла строителя (= Tokens.Rarity), иначе по рангу
    local s = shards[1]
    if s then
        return Kit.tintColor(s.Color)
    end
    return Kit.tint(Kit.RankRarity[rank] or "Rare")
end

local function learn(part: BasePart): Gate
    local known = gates[part]
    if known then
        return known
    end
    local rank = Kit.num(part:GetAttribute("GateRank"), 2)
    local trans: { [BasePart]: number } = {}
    local visual, padlock, shards = {}, {}, {}
    local padCF: { [BasePart]: CFrame } = {}
    local padColor: { [BasePart]: Color3 } = {}
    local vis = part:FindFirstChild("Visual")
    if vis then
        local pad = vis:FindFirstChild("Padlock", true)
        for _, d in vis:GetDescendants() do
            if d:IsA("BasePart") then
                -- если ворота уже разбиты в момент первого знакомства — берём типовые значения стекла
                local t = d.Transparency
                if t >= 0.99 then
                    t = if d.Name:sub(1, 6) == "Shard_" then 0.45 else 0.15
                end
                trans[d] = t
                if pad and d:IsDescendantOf(pad) then
                    table.insert(padlock, d)
                    padCF[d] = d.CFrame
                    padColor[d] = d.Color
                else
                    table.insert(visual, d)
                    if d.Name:sub(1, 6) == "Shard_" then
                        table.insert(shards, d)
                    end
                end
            end
        end
    end
    local g: Gate = {
        part = part,
        rank = rank,
        tint = gateTint(part, rank, shards),
        trans = trans,
        visual = visual,
        padlock = padlock,
        padCF = padCF,
        padColor = padColor,
        shaking = nil,
    }
    gates[part] = g
    return g
end

local function allGates(): { BasePart }
    local out = {}
    local map = workspace:FindFirstChild("Map")
    local tunnel = map and map:FindFirstChild("Tunnel")
    if tunnel then
        for _, z in tunnel:GetChildren() do
            local g = z:FindFirstChild("RarityGate")
            if g and g:IsA("BasePart") then
                table.insert(out, g)
            end
        end
    end
    for _, g in CollectionService:GetTagged("RarityGate") do
        if g:IsA("BasePart") and not table.find(out, g) then
            table.insert(out, g)
        end
    end
    return out
end

-- Запомнить прозрачность всех ворот заранее (до первой поломки). Вызывается при старте клиента.
function GateFx.prime()
    for _, g in allGates() do
        learn(g)
    end
end

local function findGate(data: { [string]: any }): Gate?
    local at = Kit.vec(data.center) or Kit.vec(data.position)
    if not at then
        return nil
    end
    local best, bestD = nil, 140
    for _, g in allGates() do
        local d = (g.Position - at).Magnitude
        if d < bestD then
            best, bestD = g, d
        end
    end
    return if best then learn(best) else nil
end

local function attPos(g: Gate, name: string): Vector3
    local a = g.part:FindFirstChild(name)
    if a and a:IsA("Attachment") then
        return a.WorldPosition
    end
    return g.part.Position
end

-- Точка на плоскости (через anchor, нормаль n), ближайшая к pos, в пределах полотна.
local function onPlane(pos: Vector3, anchor: Vector3, n: Vector3, g: Gate): Vector3
    local p = pos - n * (pos - anchor):Dot(n)
    local half = g.part.Size * 0.5
    local local_ = g.part.CFrame:PointToObjectSpace(p)
    local_ = Vector3.new(
        math.clamp(local_.X, -half.X + 6, half.X - 6),
        math.clamp(local_.Y, -half.Y + 6, half.Y - 6),
        local_.Z
    )
    return g.part.CFrame:PointToWorldSpace(local_)
end

---------------------------------------------------------------------------------------------------
-- Риг вспышек ворот (общий для break/block): эмиттеры на 2 вложениях — «плоскость» (ось Y = нормаль
-- поля, кольца лежат в плоскости) и «вперёд» (ось Y = направление выброса).

local function buildGateRig(r: Kit.Rig)
    local plane = Kit.att(r.root, "Plane")
    local fwd = Kit.att(r.root, "Fwd")
    local lock = Kit.att(r.root, "Lock")
    r.att.Plane, r.att.Fwd, r.att.Lock = plane, fwd, lock
    r.em.Core = Kit.emitter(fwd, {
        Name = "Core",
        Texture = TEX.soft,
        Size = nseq({ { 0, 6 }, { 0.25, 22 }, { 1, 26 } }),
        Transparency = nseq({ { 0, 0.05 }, { 0.5, 0.45 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.18),
        Speed = NumberRange.new(0),
        Brightness = 3,
        ZOffset = 3,
        LockedToPart = true,
    })
    r.em.Star = Kit.emitter(fwd, {
        Name = "Star",
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 4 }, { 0.2, 30 }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0 }, { 1, 0.3 } }),
        Lifetime = NumberRange.new(0.24),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 90),
        Brightness = 3,
        ZOffset = 4,
        LockedToPart = true,
    })
    r.em.Ring = Kit.emitter(plane, {
        Name = "Ring",
        Texture = TEX.ringGlow,
        Size = nseq({ { 0, 6 }, { 1, 74 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.35 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.5),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2.5,
        ZOffset = 1,
        LockedToPart = true,
    })
    r.em.Ring2 = Kit.emitter(plane, {
        Name = "Ring2",
        Texture = TEX.ringThin,
        Size = nseq({ { 0, 3 }, { 1, 52 } }),
        Transparency = nseq({ { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.36),
        Speed = NumberRange.new(0.01),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 3,
        ZOffset = 1.2,
        LockedToPart = true,
    })
    r.em.Spiky = Kit.emitter(plane, {
        Name = "Spiky",
        Texture = TEX.spikyRing,
        Size = nseq({ { 0, 2 }, { 1, 16 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.3),
        Speed = NumberRange.new(0.01),
        Rotation = NumberRange.new(0, 360),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Brightness = 2,
        ZOffset = 1.4,
        LockedToPart = true,
    })
    r.em.Hex = Kit.emitter(fwd, {
        Name = "Hex",
        Texture = TEX.hexagon,
        Size = nseq({ { 0, 2.6 }, { 0.7, 2 }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.45, 0.8),
        Speed = NumberRange.new(25, 70),
        SpreadAngle = Vector2.new(75, 75),
        Drag = 3,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-260, 260),
        Brightness = 2,
        ZOffset = 1.5,
    })
    r.em.Glass = Kit.emitter(fwd, {
        Name = "Glass",
        Texture = TEX.glintSharp,
        Size = nseq({ { 0, 1.5 }, { 1, 0.3 } }),
        Transparency = nseq({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.5, 1.0),
        Speed = NumberRange.new(40, 110),
        SpreadAngle = Vector2.new(60, 60),
        Drag = 2.2,
        Acceleration = Vector3.new(0, -30, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-400, 400),
        Brightness = 2,
        ZOffset = 1.6,
    })
    r.em.Dust = Kit.emitter(fwd, {
        Name = "Dust",
        Texture = TEX.smoke,
        Size = nseq({ { 0, 5 }, { 1, 14 } }),
        Transparency = nseq({ { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.8, 1.4),
        Speed = NumberRange.new(6, 22),
        SpreadAngle = Vector2.new(70, 70),
        Drag = 2,
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-40, 40),
        LightEmission = 0.25,
        LightInfluence = 0.4,
        Brightness = 1,
        ZOffset = 0,
    })
    r.em.Glitter = Kit.emitter(plane, {
        Name = "Glitter",
        Texture = TEX.spark,
        Size = nseq({ { 0, 0.9 }, { 1, 0.2 } }),
        Transparency = nseq({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
        Lifetime = NumberRange.new(1.1, 1.8),
        Speed = NumberRange.new(5, 26),
        SpreadAngle = Vector2.new(180, 180),
        Drag = 1.2,
        Acceleration = Vector3.new(0, -14, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-200, 200),
        Brightness = 2,
        ZOffset = 1,
    })
    r.em.Unlock = Kit.emitter(lock, {
        Name = "Unlock",
        Texture = TEX.star5,
        Size = nseq({ { 0, 1.6 }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0 }, { 1, 0.2 } }),
        Lifetime = NumberRange.new(0.4, 0.75),
        Speed = NumberRange.new(14, 34),
        SpreadAngle = Vector2.new(180, 180),
        Drag = 3,
        Acceleration = Vector3.new(0, -20, 0),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-300, 300),
        Brightness = 2,
        ZOffset = 2,
    })
    r.em.Deny = Kit.emitter(lock, {
        Name = "Deny",
        Texture = TEX.spikyRing,
        Size = nseq({ { 0, 2 }, { 1, 13 } }),
        Transparency = nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
        Lifetime = NumberRange.new(0.32),
        Speed = NumberRange.new(0.01),
        Rotation = NumberRange.new(0, 360),
        Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
        Color = ColorSequence.new(DENY),
        Brightness = 2.5,
        ZOffset = 2.5,
        LockedToPart = true,
    })
    r.em.LockFlash = Kit.emitter(lock, {
        Name = "LockFlash",
        Texture = TEX.glint,
        Size = nseq({ { 0, 2 }, { 0.25, 12 }, { 1, 0 } }),
        Transparency = nseq({ { 0, 0 }, { 1, 0.4 } }),
        Lifetime = NumberRange.new(0.3),
        Speed = NumberRange.new(0),
        Rotation = NumberRange.new(0, 45),
        Brightness = 3,
        ZOffset = 3,
        LockedToPart = true,
    })
end

local function color(r: Kit.Rig, names: { string }, seq: ColorSequence)
    for _, n in names do
        r.em[n].Color = seq
    end
end

---------------------------------------------------------------------------------------------------
-- gate_break

local rng = Random.new()

local function flingShards(g: Gate, contact: Vector3, n: Vector3, fwd: Vector3, s: number)
    local low = Kit.low()
    for _, src in g.visual do
        local name = src.Name
        local isShard = name:sub(1, 6) == "Shard_"
        if low and not isShard then
            continue
        end
        local t0 = g.trans[src] or 0.45
        -- длинные неоновые планки решётки/трещины: короче и тоньше, иначе читаются как белые «росчерки»
        local thin = not isShard and (name:find("Lattice") ~= nil or name:find("Crack") ~= nil)
        local copy = Kit.copyLook(src, t0)
        local rel = src.Position - contact
        local radial = rel - n * rel:Dot(n)
        local dist = radial.Magnitude
        local out = if dist > 0.1 then radial.Unit else Vector3.yAxis
        local k = math.clamp(1 - dist / 85, 0.3, 1)
        local vel = fwd * rng:NextNumber(30, 75) * k * s
            + out * rng:NextNumber(22, 50) * (0.6 + k)
            + Vector3.new(0, rng:NextNumber(4, 16), 0)
        Kit.fling({ copy }, src.CFrame, {
            vel = vel,
            spin = Vector3.new(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9)),
            gravity = 55,
            drag = 0.9,
            life = if thin
                then rng:NextNumber(0.25, 0.4)
                else rng:NextNumber(1.0, 1.6) * (if isShard then 1 else 0.7),
            fadeFrom = if thin then 0.1 else 0.45,
            shrink = if thin then 0.15 else 0.35,
        })
    end
end

local function flingPadlock(g: Gate, fwd: Vector3, r: Kit.Rig)
    if #g.padlock == 0 then
        return
    end
    local copies: { BasePart } = {}
    local sum = Vector3.zero
    local shackle: { [number]: boolean } = {}
    for i, src in g.padlock do
        local cf = g.padCF[src] or src.CFrame
        local copy = Kit.copyLook(src, g.trans[src] or 0)
        copy.CFrame = cf
        copy.Color = g.padColor[src] or src.Color
        table.insert(copies, copy)
        sum += cf.Position
        if src.Name:find("Shackle") then
            shackle[i] = true
        end
    end
    local center = sum / #copies
    r.att.Lock.WorldPosition = center
    Kit.emit(r.em.Unlock, 16)
    Kit.emit(r.em.LockFlash, 1)
    local side = Vector3.new(rng:NextNumber(-1, 1), 0, 0)
    Kit.fling(copies, CFrame.new(center), {
        vel = fwd * 42 + Vector3.new(0, 34, 0) + side * 14,
        spin = Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(-2, 2), rng:NextNumber(5, 8)),
        gravity = 75,
        drag = 0.4,
        life = 1.6,
        fadeFrom = 0.6,
        shrink = 0.5,
        -- дужка выскакивает вверх за 0.12 с (замок «открылся») и остаётся открытой
        pose = function(i: number, t: number): CFrame
            if not shackle[i] then
                return CFrame.identity
            end
            local e = Kit.ease(t / 0.12)
            return CFrame.new(0, 1.3 * e, 0)
        end,
    })
end

function GateFx.breakGate(data: { [string]: any })
    local g = findGate(data)
    if not g then
        return
    end
    local n = g.part.CFrame.LookVector -- по течению (поле → следующая зона)
    local vel = Kit.vec(data.velocity)
    local fwd = if vel and vel.Magnitude > 1 and vel.Unit:Dot(n) > 0.2 then vel.Unit else n
    local s = math.clamp(Kit.num(data.strength, 1), 0.7, 1.4)
    local panel = attPos(g, "BreakFX")
    local contact = onPlane(Kit.vec(data.position) or panel, panel, n, g)
    local tint = g.tint

    local r = Kit.rig("Gate", 2, buildGateRig)
    r.root.CFrame = CFrame.new(contact)
    r.att.Plane.WorldCFrame = Kit.alignY(contact, n)
    r.att.Fwd.WorldCFrame = Kit.alignY(contact, fwd)
    color(r, { "Ring", "Spiky", "Hex", "Glitter" }, if tint.rainbow then Kit.RAINBOW else tint.hot)
    color(r, { "Core", "Star", "Glass" }, if tint.rainbow then Kit.RAINBOW else tint.hot)
    r.em.Dust.Color = Kit.cseq({
        { 0, tint.color:Lerp(Color3.new(1, 1, 1), 0.6) },
        { 1, tint.color:Lerp(Color3.new(1, 1, 1), 0.3) },
    })
    r.em.Unlock.Color = Kit.cseq({ { 0, C(255, 250, 220) }, { 1, C(255, 200, 60) } })
    r.em.LockFlash.Color = Kit.flat(C(255, 245, 210))

    -- 1. удар: ядро + звезда + свет + экранная волна
    r.em.Core.Size = nseq({ { 0, 6 }, { 0.25, 22 }, { 1, 26 } })
    Kit.emit(r.em.Core, 1)
    Kit.emit(r.em.Star, 1)
    Lights.flash(contact, tint.color, 8, 80, 0.55)
    Screen.wave(tint.color, 10, 0.35)
    -- 2. форма: два кольца в плоскости поля + рваное кольцо
    Kit.emit(r.em.Ring, 1)
    Kit.emit(r.em.Spiky, 1)
    task.delay(0.05, function()
        Kit.emit(r.em.Ring2, 1)
    end)
    -- 3. вторичные: настоящие осколки, гексы поля, стеклянные блики
    flingShards(g, contact, n, fwd, s)
    Kit.emit(r.em.Hex, math.floor(14 * s))
    Kit.emit(r.em.Glass, math.floor(36 * s), 0.8)
    -- замок открывается и улетает
    flingPadlock(g, fwd, r)
    -- 4. остаток: стеклянная пыль, блёстки оседают
    Kit.emit(r.em.Dust, 8, 0.5)
    Kit.emit(r.em.Glitter, 26, 0.6)
    Kit.release(r, 2)
end

---------------------------------------------------------------------------------------------------
-- gate_block

local function shakePadlock(g: Gate)
    if #g.padlock == 0 then
        return
    end
    local DUR = 0.5
    local was = g.shaking
    g.shaking = os.clock() + DUR
    if was and was > os.clock() then
        return -- уже трясётся: продлили
    end
    local center = Vector3.zero
    for _, p in g.padlock do
        center += (g.padCF[p] or p.CFrame).Position
    end
    center /= #g.padlock
    local axis = g.part.CFrame.LookVector
    local body: { BasePart } = {}
    for _, p in g.padlock do
        if p.Name == "LockBody" or p.Name == "LockOutline" then
            table.insert(body, p)
            p.Color = p.Color:Lerp(DENY, 0.75)
        end
    end
    local t = 0
    Kit.every(function(dt: number): boolean
        t += dt
        local untilT = g.shaking or 0
        local left = untilT - os.clock()
        local done = left <= 0 or g.part.Parent == nil
        local parts, cfs = {}, {}
        local amp = if done then 0 else math.clamp(left / DUR, 0, 1)
        local ang = math.sin(t * 48) * 0.22 * amp
        local dx = math.sin(t * 61) * 0.35 * amp
        local rot = CFrame.new(center) * CFrame.fromAxisAngle(axis, ang) * CFrame.new(-center)
        for _, p in g.padlock do
            local base = g.padCF[p]
            if base and p.Parent then
                table.insert(parts, p)
                table.insert(cfs, (rot * base) + Vector3.new(dx, 0, 0))
            end
        end
        for _, p in body do
            local c0 = g.padColor[p]
            if c0 then
                p.Color = if done then c0 else c0:Lerp(DENY, 0.75 * amp)
            end
        end
        if #parts > 0 then
            workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
        end
        if done then
            g.shaking = nil
            return false
        end
        return true
    end)
end

function GateFx.block(data: { [string]: any })
    local g = findGate(data)
    if not g then
        return
    end
    local n = g.part.CFrame.LookVector
    local field = attPos(g, "BlockFX")
    local contact = onPlane(Kit.vec(data.position) or field, field, n, g)
    local back = Kit.vec(data.normal) or -n
    if back:Dot(n) > 0 then
        back = -back
    end
    local s = math.clamp(Kit.num(data.strength, 1), 0.6, 1.4)
    local tint = g.tint

    local r = Kit.rig("Gate", 2, buildGateRig)
    r.root.CFrame = CFrame.new(contact)
    r.att.Plane.WorldCFrame = Kit.alignY(contact - n * 0.3, -n)
    r.att.Fwd.WorldCFrame = Kit.alignY(contact - n * 0.3, back)
    local field3 = if tint.rainbow then Kit.RAINBOW else tint.hot
    r.em.Ring2.Color = field3
    r.em.Hex.Color = Kit.cseq({ { 0, tint.color:Lerp(Color3.new(1, 1, 1), 0.5) }, { 1, DENY } })
    r.em.Core.Color = Kit.cseq({ { 0, C(255, 220, 220) }, { 1, DENY } })

    -- рябь поля: 3 кольца с шагом 0.07 с (силовое поле «пружинит»)
    for i = 0, 2 do
        task.delay(i * 0.07, function()
            if r.em.Ring2.Parent then
                r.em.Ring2:Emit(1)
            end
        end)
    end
    Kit.emit(r.em.Hex, math.floor(6 * s))
    -- вспышка в точке удара (меньше, чем у пролома)
    r.em.Core.Size = nseq({ { 0, 3 }, { 0.25, 11 }, { 1, 13 } })
    Kit.emit(r.em.Core, 1)
    -- искры отлетают назад по отскоку
    Impacts.sparks(contact - n * 0.5, back, math.floor(12 * s), s, tint.color)
    -- «нельзя»: красная вспышка и рваное кольцо у замка + тряска замка
    local lockPos = attPos(g, "BreakFX")
    if #g.padlock > 0 then
        local sum = Vector3.zero
        for _, p in g.padlock do
            sum += (g.padCF[p] or p.CFrame).Position
        end
        lockPos = sum / #g.padlock
    end
    r.att.Lock.WorldCFrame = Kit.alignY(lockPos - n * 1.5, -n)
    r.em.LockFlash.Color = Kit.cseq({ { 0, C(255, 200, 200) }, { 1, DENY } })
    Kit.emit(r.em.LockFlash, 1)
    Kit.emit(r.em.Deny, 1)
    Lights.flash(lockPos - n * 4, DENY, 4, 28, 0.4)
    shakePadlock(g)
    Kit.release(r, 1.2)
end

return GateFx
