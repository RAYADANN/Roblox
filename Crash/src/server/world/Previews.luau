--!strict
-- Модели для превью в UI (Index, катсцена кейса, магазин): облегчённые копии ServerStorage.Vehicles /
-- ServerStorage.Cases в ReplicatedStorage.VehiclePreviews.<VehicleId> и CasePreviews.<CaseId>.
-- Без скриптов, сварок, света и частиц; все детали закреплены и не участвуют в физике/лучах.
-- Только для ViewportFrame: клиент клонирует (client/state/Previews), в Workspace их не ставить.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)

local Previews = {}

local STRIP = {
    "BaseScript",
    "ModuleScript",
    "JointInstance", -- Weld, Motor6D…
    "WeldConstraint",
    "Constraint",
    "Light",
    "ParticleEmitter",
    "Beam",
    "Trail",
    "Fire",
    "Smoke",
    "Sparkles",
    "Sound",
    "ProximityPrompt",
    "ClickDetector",
    "BillboardGui",
    "Attachment",
}

local function strip(model: Model)
    for _, d in model:GetDescendants() do
        if d.Parent == nil then
            continue
        end
        local remove = false
        for _, class in STRIP do
            if d:IsA(class) then
                remove = true
                break
            end
        end
        if remove then
            d:Destroy()
        elseif d:IsA("BasePart") then
            d.Anchored = true
            d.CanCollide = false
            d.CanTouch = false
            d.CanQuery = false
            d.Massless = true
        end
    end
end

local function build(sourceName: string, targetName: string): number
    local source = ServerStorage:FindFirstChild(sourceName)
    if not source then
        Logger.warn("Previews", `нет ServerStorage.{sourceName}`)
        return 0
    end
    local old = ReplicatedStorage:FindFirstChild(targetName)
    if old then
        old:Destroy()
    end
    -- собираем вне DataModel и ставим одним Parent (одна репликация)
    local folder = Instance.new("Folder")
    folder.Name = targetName
    local n = 0
    for _, m in source:GetChildren() do
        if m:IsA("Model") then
            local copy = m:Clone()
            strip(copy)
            copy.Parent = folder
            n += 1
        end
    end
    folder.Parent = ReplicatedStorage
    return n
end

function Previews.start()
    local v = build("Vehicles", "VehiclePreviews")
    local c = build("Cases", "CasePreviews")
    Logger.info("Previews", `превью: машин {v}, кейсов {c}`)
end

return Previews
