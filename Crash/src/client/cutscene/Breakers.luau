--!strict
-- Физика и плейсхолдеры катсцены: рэгдолл манекена, разлом кейса по BreakChunk, обломки,
-- пролом MythicWall (локальная копия), облако дыма и столб света (пока у VFX нет cs_* / case_open_world).

local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Config)
local Stage = require(script.Parent.Stage)

local Breakers = {}

local partsOf = Stage.partsOf
local function folderLocal(): Folder
    return Stage.folder()
end

function Breakers.ragdoll(dummy: Model, velocity: Vector3): { BasePart }
    local joints = dummy:FindFirstChild("RagdollJoints")
    if joints then
        for _, j in joints:GetChildren() do
            if j:IsA("WeldConstraint") and j.Name ~= "RigWeld_Root" then
                j.Enabled = false
            elseif j:IsA("BallSocketConstraint") then
                j.Enabled = true
            end
        end
    end
    local limbs = {}
    for _, p in dummy:GetChildren() do
        if p:IsA("BasePart") and not p.Massless then
            p.CanCollide = true
            table.insert(limbs, p)
        end
    end
    local hrp = dummy.PrimaryPart
    if hrp then
        hrp.Anchored = false
    end
    local rng = Random.new()
    for _, p in limbs do
        p.AssemblyLinearVelocity = velocity
            + Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(0, 10), rng:NextNumber(-6, 6))
        p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), 0)
    end
    return limbs
end

-- Превью без сварок: свариваем детали чанка к его корню и отпускаем корни. Возвращает корни.
function Breakers.breakCase(case: Model, push: Vector3, speed: number): { BasePart }
    local center = Stage.center(case)
    local roots: { [any]: BasePart } = {}
    local list = {}
    for _, p in partsOf(case) do
        local k = p:GetAttribute("BreakChunk") or "Body"
        local root = roots[k]
        if root then
            local w = Instance.new("WeldConstraint")
            w.Part0 = root
            w.Part1 = p
            w.Parent = p
        else
            roots[k] = p
            table.insert(list, p)
        end
    end
    local rng = Random.new()
    for _, p in partsOf(case) do
        p.Anchored = false
    end
    for _, root in list do
        root.Massless = false
        root.CanCollide = true
        local out = root.Position - center
        out = if out.Magnitude > 0.01 then out.Unit else Vector3.yAxis
        root.AssemblyLinearVelocity = out * speed + push + Vector3.new(0, rng:NextNumber(14, 26), 0)
        root.AssemblyAngularVelocity =
            Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(-10, 10), rng:NextNumber(-10, 10))
    end
    return list
end

-- Обломки-кирпичики (CaseDebris_Generic), Tintable — цветом редкости.
function Breakers.debris(
    c: Stage.Cleanup,
    r: Stage.Refs,
    at: Vector3,
    color: Color3,
    push: Vector3
): { BasePart }
    local m = Stage.cloneProp(c, r, "CaseDebris_Generic")
    if not m then
        return {}
    end
    m:PivotTo(CFrame.new(at))
    local rng = Random.new()
    local list = {}
    for _, p in m:GetChildren() do
        if p:IsA("BasePart") and p ~= m.PrimaryPart then
            if p:GetAttribute("Tintable") == true then
                p.Color = color
            end
            p.Anchored = false
            p.CanCollide = true
            local out = p.Position - at
            out = if out.Magnitude > 0.01 then out.Unit else Vector3.yAxis
            p.AssemblyLinearVelocity = out * rng:NextNumber(25, 45)
                + push
                + Vector3.new(0, rng:NextNumber(10, 30), 0)
            p.AssemblyAngularVelocity =
                Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-12, 12), 0)
            table.insert(list, p)
        end
    end
    return list
end

-- ===== стена Mythic: локальная копия ломается, оригинал спрятан; откат — копию в мусор =====
function Breakers.breakWall(c: Stage.Cleanup, r: Stage.Refs, push: Vector3): { BasePart }
    local wall = r.wall
    if not wall then
        return {}
    end
    local copy = (wall :: Model):Clone()
    copy.Parent = folderLocal()
    Stage.own(c, copy)
    for _, p in partsOf(wall) do
        Stage.hideLocal(c, p)
    end
    local rng = Random.new()
    local list = {}
    for _, p in partsOf(copy) do
        p.Anchored = false
        p.CanCollide = p:GetAttribute("Layer") ~= "Strap"
        p.AssemblyLinearVelocity = push * rng:NextNumber(0.6, 1.2)
            + Vector3.new(rng:NextNumber(-14, 14), rng:NextNumber(4, 22), 0)
        p.AssemblyAngularVelocity =
            Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-6, 6), rng:NextNumber(-6, 6))
        table.insert(list, p)
    end
    return list
end

-- ===== плейсхолдеры VFX (пока у VFX-агента нет cs_*): облако дыма и столб света =====
function Breakers.puff(c: Stage.Cleanup, at: Vector3, color: Color3, size: number, life: number)
    if not Config.WorldPlaceholder then
        return
    end
    local rng = Random.new()
    for _ = 1, 9 do
        local p = Instance.new("Part")
        p.Shape = Enum.PartType.Ball
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.CastShadow = false
        p.Material = Enum.Material.SmoothPlastic
        p.Color = color:Lerp(Color3.new(0.85, 0.85, 0.9), 0.45)
        p.Transparency = 0.25
        local s = size * rng:NextNumber(0.35, 0.6)
        p.Size = Vector3.one * s
        local off = Vector3.new(
            rng:NextNumber(-1, 1),
            rng:NextNumber(0, 0.8),
            rng:NextNumber(-1, 1)
        ) * size * 0.45
        p.Position = at + off
        p.Parent = folderLocal()
        Stage.own(c, p)
        TweenService:Create(
            p,
            TweenInfo.new(
                life * rng:NextNumber(0.8, 1.1),
                Enum.EasingStyle.Quad,
                Enum.EasingDirection.Out
            ),
            {
                Size = Vector3.one * s * 2.2,
                Transparency = 1,
                Position = p.Position + off * 0.8 + Vector3.new(0, size * 0.3, 0),
            }
        ):Play()
    end
end

function Breakers.pillar(
    parentCleanup: Stage.Cleanup?,
    at: Vector3,
    color: Color3,
    life: number,
    width: number?
): Part?
    if not Config.WorldPlaceholder then
        return nil
    end
    local w = width or 6
    local p = Instance.new("Part")
    p.Name = "CsPillar"
    p.Shape = Enum.PartType.Cylinder
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Material = Enum.Material.Neon
    p.Color = color
    p.Transparency = 0.35
    local h = 140
    p.Size = Vector3.new(h, 0.2, 0.2)
    p.CFrame = CFrame.new(at + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
    p.Parent = folderLocal()
    if parentCleanup then
        Stage.own(parentCleanup, p)
    end
    TweenService:Create(p, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = Vector3.new(h, w, w),
    }):Play()
    task.delay(math.max(0.3, life - 0.6), function()
        if p.Parent then
            TweenService
                :Create(
                    p,
                    TweenInfo.new(0.6),
                    { Transparency = 1, Size = Vector3.new(h, 0.2, 0.2) }
                )
                :Play()
        end
    end)
    task.delay(life + 0.1, function()
        if p.Parent then
            p:Destroy()
        end
    end)
    return p
end

return Breakers
