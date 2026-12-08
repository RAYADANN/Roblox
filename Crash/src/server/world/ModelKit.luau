--!strict
-- Общие операции с моделями машин и кейсов: клон, масштаб по уровню, постановка на деталь,
-- временный вид мутаций (финальные материалы — после выбора стиля).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local LaunchMath = require(ReplicatedStorage.shared.logic.LaunchMath)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local ModelKit = {}

local GOLD = Color3.fromRGB(255, 196, 46)

function ModelKit.cloneVehicle(vehicleId: string, level: number): Model?
    local folder = ServerStorage:FindFirstChild("Vehicles")
    local template = folder and folder:FindFirstChild(vehicleId)
    if not template or not template:IsA("Model") or not template.PrimaryPart then
        Logger.warn("Model", `нет ServerStorage.Vehicles.{vehicleId} с PrimaryPart`)
        return nil
    end
    local model = template:Clone()
    local scale = LaunchMath.levelScale(level, Balance.Upgrade.MaxLevel, Balance.Upgrade.MaxScale)
    if math.abs(scale - 1) > 1e-3 then
        model:ScaleTo(scale)
    end
    return model
end

-- Модель кейса (v3): ServerStorage.Cases.<CaseId> (атрибут CaseId). Нет — Case_<CaseId>, затем
-- JunkCrate / старый Case_Common (временно, чтобы гараж не оставался пустым).
function ModelKit.cloneCase(tier: string): Model?
    local folder = ServerStorage:FindFirstChild("Cases")
    local template = folder
        and (
            folder:FindFirstChild(tier)
            or folder:FindFirstChild(`Case_{tier}`)
            or folder:FindFirstChild("JunkCrate")
            or folder:FindFirstChild("Case_Common")
        )
    if not template or not template:IsA("Model") then
        Logger.warn("Model", `нет ServerStorage.Cases.Case_{tier}`)
        return nil
    end
    return template:Clone()
end

local function parts(model: Model): { BasePart }
    local list = {}
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            table.insert(list, d)
        end
    end
    return list
end

-- ВРЕМЕННЫЙ вид мутаций (GDD 6.3 «материал и свечение»): Gold — золотой металл, Neon — неон,
-- Rainbow — детали раскрашены по радуге. Невидимые детали (RiderPoint) не трогаем.
function ModelKit.applyMutation(model: Model, mutation: string)
    if mutation == "None" then
        return
    end
    for i, p in parts(model) do
        if p.Transparency < 1 then
            if mutation == "Gold" then
                p.Color = GOLD
                p.Material = Enum.Material.Metal
            elseif mutation == "Neon" then
                p.Material = Enum.Material.Neon
            elseif mutation == "Rainbow" then
                p.Color = Color3.fromHSV((i * 0.13) % 1, 0.8, 1)
                p.Material = Enum.Material.SmoothPlastic
            end
        end
    end
end

-- Поставить модель на верх детали: PrimaryPart смотрит по LookVector детали, низ модели на верхе.
function ModelKit.placeOn(model: Model, part: BasePart, groundY: number?)
    local primary = model.PrimaryPart
    local inPivot = if primary
        then model:GetPivot():ToObjectSpace(primary.CFrame)
        else CFrame.identity
    model:PivotTo(part.CFrame * inPivot:Inverse())
    local bbCf, bbSize = model:GetBoundingBox()
    local bottom = bbCf.Position.Y - bbSize.Y / 2
    local top = groundY or (part.Position.Y + part.Size.Y / 2)
    model:PivotTo(model:GetPivot() + Vector3.new(0, top - bottom + 0.05, 0))
end

-- Мастерская для кейса (contracts §11): клон ServerStorage.GarageProps.CaseWorkshop, выровненный по
-- месту: CFrame детали Footprint = CFrame места. Кейс ставится на верх Lift, таймер UI — Attachment TimerAnchor.
function ModelKit.cloneWorkshop(slot: BasePart): Model?
    local props = ServerStorage:FindFirstChild("GarageProps")
    local template = props and props:FindFirstChild("CaseWorkshop")
    if not template or not template:IsA("Model") then
        return nil
    end
    local m = template:Clone()
    local footprint = m:FindFirstChild("Footprint", true)
    if footprint and footprint:IsA("BasePart") then
        -- Footprint строителя совпадает с местом по CFrame (builder-case-variants.md, вариант 3)
        m:PivotTo(slot.CFrame * footprint.CFrame:ToObjectSpace(m:GetPivot()))
    else
        Logger.warn("Model", "CaseWorkshop без Footprint — ставлю по пивоту")
        m:PivotTo(slot.CFrame * CFrame.new(0, slot.Size.Y / 2, 0))
    end
    for _, d in m:GetDescendants() do
        if d:IsA("BasePart") then
            d.Anchored = true
        end
    end
    return m
end

-- Модель только для показа: закреплена, не мешает ходить, не ловит лучи и касания.
function ModelKit.makeDisplay(model: Model)
    for _, p in parts(model) do
        p.Anchored = true
        p.CanCollide = false
        p.CanTouch = false
        p.CanQuery = false
    end
end

return ModelKit
