--!strict
-- Сцена «Crash-test»: ссылки на бокс строителя (Workspace.Map.CrashTestBox, builder-crashtest-box.md),
-- клоны реквизита 3D (ReplicatedStorage.CutsceneProps — копия ServerStorage.CutsceneProps,
-- 3d-cutscene-props.md), превью кейса/машины (client/state/Previews). Всё локально у клиента.
-- Каждое изменение мира регистрируется в Cleanup — один вызов возвращает всё как было.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Config)
local Previews = require(script.Parent.Parent.state.Previews)

local Stage = {}

-- ===== уборка: стек функций отката =====
export type Cleanup = { fns: { () -> () } }

function Stage.newCleanup(): Cleanup
    return { fns = {} }
end

function Stage.defer(c: Cleanup, fn: () -> ())
    table.insert(c.fns, fn)
end

function Stage.own(c: Cleanup, inst: Instance): Instance
    table.insert(c.fns, function()
        inst:Destroy()
    end)
    return inst
end

function Stage.flush(c: Cleanup)
    local fns = c.fns
    c.fns = {}
    for i = #fns, 1, -1 do
        local fn = fns[i]
        local ok, err = pcall(function()
            fn()
        end)
        if not ok then
            warn(`[Cutscene] cleanup: {err}`)
        end
    end
end

-- ===== ссылки =====
export type Refs = {
    box: Model,
    origin: BasePart,
    att: { [string]: Attachment },
    cams: { [string]: BasePart },
    lamps: { BasePart },
    upgradeLamp: BasePart?,
    scoreboards: { SurfaceGui },
    caseStand: BasePart?,
    wall: Model?,
    props: Folder,
}

local function folderLocal(): Folder
    local f = workspace:FindFirstChild("CutsceneLocal")
    if f and f:IsA("Folder") then
        return f
    end
    local nf = Instance.new("Folder")
    nf.Name = "CutsceneLocal"
    nf.Parent = workspace
    return nf
end
Stage.folder = folderLocal :: () -> Folder

-- nil — бокса или реквизита нет (катсцена уйдёт в короткую версию в мире).
function Stage.refs(): Refs?
    local map = workspace:FindFirstChild("Map")
    local box = map and map:FindFirstChild("CrashTestBox")
    local props = ReplicatedStorage:FindFirstChild("CutsceneProps")
    if not box or not box:IsA("Model") or not props or not props:IsA("Folder") then
        return nil
    end
    local origin = box:FindFirstChild("Origin")
    local rig = box:FindFirstChild("CameraRig")
    local gantry = box:FindFirstChild("RarityGantry")
    if not origin or not origin:IsA("BasePart") or not rig or not gantry then
        return nil
    end
    local att: { [string]: Attachment } = {}
    for _, a in origin:GetChildren() do
        if a:IsA("Attachment") then
            att[a.Name] = a
        end
    end
    local caseStand = box:FindFirstChild("CaseStand", true)
    local anchor = caseStand and caseStand:FindFirstChild("CaseAnchor")
    if anchor and anchor:IsA("Attachment") then
        att.CaseAnchor = anchor
    end
    if not (att.SledStart and att.ImpactPoint and att.RevealSpot and att.CaseAnchor) then
        return nil
    end
    local cams: { [string]: BasePart } = {}
    for _, c in rig:GetChildren() do
        if c:IsA("BasePart") then
            cams[c.Name] = c
        end
    end
    local lamps: { BasePart } = {}
    local lampFolder = gantry:FindFirstChild("Lamps")
    for i = 1, 6 do
        local l = lampFolder and lampFolder:FindFirstChild(`RarityLamp_{i}`)
        if l and l:IsA("BasePart") then
            lamps[i] = l
        end
    end
    local up = lampFolder and lampFolder:FindFirstChild("UpgradeLamp")
    local boards: { SurfaceGui } = {}
    for _, d in box:GetDescendants() do
        if d:IsA("SurfaceGui") and (d.Name == "ScoreGui" or d.Name == "ScoreGuiRear") then
            table.insert(boards, d)
        end
    end
    local wall = box:FindFirstChild("MythicWall")
    return {
        box = box,
        origin = origin,
        att = att,
        cams = cams,
        lamps = lamps,
        upgradeLamp = if up and up:IsA("BasePart") then up else nil,
        scoreboards = boards,
        caseStand = if caseStand and caseStand:IsA("BasePart") then caseStand else nil,
        wall = if wall and wall:IsA("Model") then wall else nil,
        props = props,
    }
end

-- ===== геометрия моделей =====
-- Нижний центр габарита в пространстве пивота (модели реквизита/превью выровнены по осям пивота).
local function bottomLocal(model: Model): (Vector3, Vector3)
    local bb, size = model:GetBoundingBox()
    local rel = model:GetPivot():ToObjectSpace(bb)
    return rel.Position - Vector3.new(0, size.Y / 2, 0), size
end

-- Поставить модель нижним центром габарита в cf (повёрнутую как cf).
function Stage.placeBottom(model: Model, cf: CFrame)
    local b = bottomLocal(model)
    model:PivotTo(cf * CFrame.new(-b))
end

-- CFrame пивота, при котором нижний центр модели окажется в cf.
function Stage.pivotForBottom(model: Model, cf: CFrame): CFrame
    local b = bottomLocal(model)
    return cf * CFrame.new(-b)
end

-- Расстояние от нижнего центра до переднего (−Z) края.
function Stage.frontReach(model: Model): number
    local b, size = bottomLocal(model)
    return size.Z / 2 - b.Z
end

function Stage.center(model: Model): Vector3
    local bb = model:GetBoundingBox()
    return bb.Position
end

local function partsOf(model: Instance): { BasePart }
    local list = {}
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            table.insert(list, d)
        end
    end
    return list
end
Stage.partsOf = partsOf

-- ===== свет и табло бокса =====
function Stage.saveBoxLook(c: Cleanup, r: Refs)
    local saved: { [BasePart]: Color3 } = {}
    for _, l in r.lamps do
        saved[l] = l.Color
    end
    if r.upgradeLamp then
        saved[r.upgradeLamp] = r.upgradeLamp.Color
    end
    local texts: { [Instance]: { string | number } } = {}
    for _, g in r.scoreboards do
        for _, t in g:GetDescendants() do
            if t:IsA("TextLabel") then
                texts[t] = { t.Text, t.TextTransparency }
            elseif t:IsA("UIStroke") then
                texts[t] = { "", t.Transparency }
            end
        end
    end
    Stage.defer(c, function()
        for p, col in saved do
            p.Color = col
        end
        for t, v in texts do
            if t:IsA("TextLabel") then
                t.Text = v[1] :: string
                t.TextTransparency = v[2] :: number
            elseif t:IsA("UIStroke") then
                t.Transparency = v[2] :: number
            end
        end
    end)
end

function Stage.setLamp(r: Refs, i: number, color: Color3?)
    local l = r.lamps[i]
    if l then
        l.Color = color or Config.LampOff
    end
end

function Stage.lampsOff(r: Refs)
    for i = 1, 6 do
        Stage.setLamp(r, i, nil)
    end
    if r.upgradeLamp then
        r.upgradeLamp.Color = Config.LampOff
    end
end

function Stage.setUpgradeLamp(r: Refs, color: Color3?)
    if r.upgradeLamp then
        r.upgradeLamp.Color = color or Config.LampOff
    end
end

-- Табло: номер «#N» и надпись UPGRADE! (тогда Title/Number прячутся).
function Stage.scoreboard(r: Refs, number: number, upgrade: boolean)
    for _, g in r.scoreboards do
        local title = g:FindFirstChild("Title", true)
        local num = g:FindFirstChild("Number", true)
        local up = g:FindFirstChild("Upgrade", true)
        if num and num:IsA("TextLabel") then
            num.Text = string.format("#%03d", number)
            num.TextTransparency = if upgrade and up then 1 else 0
        end
        if title and title:IsA("TextLabel") then
            title.TextTransparency = if upgrade and up then 1 else 0
        end
        if up and up:IsA("TextLabel") then
            up.TextTransparency = if upgrade then 0 else 1
            local stroke = up:FindFirstChildWhichIsA("UIStroke")
            if stroke then
                stroke.Transparency = if upgrade then 0 else 1
            end
        end
    end
end

-- Скрыть деталь бокса только у себя (LocalTransparencyModifier + без коллизий), с откатом.
function Stage.hideLocal(c: Cleanup, part: BasePart)
    local cc = part.CanCollide
    part.LocalTransparencyModifier = 1
    part.CanCollide = false
    Stage.defer(c, function()
        part.LocalTransparencyModifier = 0
        part.CanCollide = cc
    end)
end

-- ===== реквизит =====
function Stage.cloneProp(c: Cleanup, r: Refs, name: string): Model?
    local src = r.props:FindFirstChild(name)
    if not src or not src:IsA("Model") then
        warn(`[Cutscene] нет реквизита {name}`)
        return nil
    end
    local m = src:Clone()
    if m.PrimaryPart then
        m.PrimaryPart.Anchored = true
    end
    m.Parent = folderLocal()
    Stage.own(c, m)
    return m
end

-- Неоновые детали редкости на санях/таране (RarityLamp, NozzleGlow, BoosterGlow).
function Stage.tint(model: Instance, color: Color3)
    for _, p in model:GetDescendants() do
        if
            p:IsA("BasePart")
            and (p.Name == "RarityLamp" or p.Name == "NozzleGlow" or p.Name == "BoosterGlow")
        then
            p.Color = color
        end
    end
end

-- Подмодель (UpgradeBoosters, Tarp): показать/спрятать.
function Stage.setVisible(model: Instance, visible: boolean)
    for _, p in partsOf(model) do
        if visible then
            local t = p:GetAttribute("_CsT")
            if typeof(t) == "number" then
                p.Transparency = t
            end
        else
            if p:GetAttribute("_CsT") == nil then
                p:SetAttribute("_CsT", p.Transparency)
            end
            p.Transparency = 1
        end
    end
end

-- Манекен: посадить (якорь HRP, каждый кадр едет за DummySeat) и рэгдолл по рецепту 3D.
function Stage.seatDummy(dummy: Model, sledBody: BasePart)
    local seat = sledBody:FindFirstChild("DummySeat")
    if seat and seat:IsA("Attachment") then
        dummy:PivotTo(seat.WorldCFrame)
    end
end

-- ===== кейс: превью на CaseAnchor и разлом по BreakChunk =====
function Stage.placeCase(c: Cleanup, r: Refs, caseId: string): Model?
    local m = Previews.case(caseId, 2)
    if not m then
        return nil
    end
    Stage.placeBottom(m, r.att.CaseAnchor.WorldCFrame)
    m.Parent = folderLocal()
    Stage.own(c, m)
    return m
end

-- ===== машина: превью + силуэт (Highlight) =====
function Stage.vehicle(c: Cleanup, vehicleId: string): Model?
    local m = Previews.vehicle(vehicleId, 2)
    if not m then
        return nil
    end
    m.Parent = folderLocal()
    Stage.own(c, m)
    return m
end

function Stage.silhouette(model: Model, rim: Color3): Highlight
    local h = Instance.new("Highlight")
    h.Name = "CsSilhouette"
    h.FillColor = Color3.new(0, 0, 0)
    h.FillTransparency = 0
    h.OutlineColor = rim
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.Occluded
    h.Adornee = model
    h.Parent = model
    return h
end

function Stage.fill(h: Highlight, time: number)
    TweenService:Create(h, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        FillTransparency = 1,
        OutlineTransparency = 1,
    }):Play()
end

return Stage
