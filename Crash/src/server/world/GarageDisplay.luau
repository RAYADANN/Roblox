--!strict
-- Показ содержимого гаража в мире (GDD 8): машины на местах (масштаб по уровню, мутация),
-- кейсы по уровню (Case_<Tier>) в мастерской, самая редкая машина на витрине. Модели — в Workspace.GarageContent
-- (рабочая папка кодера), карта строителя не меняется. Перестраивается только изменившееся место.
-- Для UI на моделях атрибуты: OwnerUserId, SlotIndex, Kind ("Vehicle"|"Case"), VehicleUid, Tier (= CaseId), CaseId, CaseFx
-- (уровень кейса, contracts §13), ReadyAt (os.time, когда кейс готов).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local GarageLogic = require(ReplicatedStorage.shared.logic.GarageLogic)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)
local ModelKit = require(ServerScriptService.server.world.ModelKit)
local PlayerData = require(ServerScriptService.server.data.PlayerData)

type Data = PlayerData.Data

local GarageDisplay = {}

local FOLDER = "GarageContent"
local RARITY_RANK = {
    Common = 1,
    Uncommon = 2,
    Rare = 3,
    Epic = 4,
    Legendary = 5,
    Exclusive = 5.5,
    Mythic = 6,
    Secret = 7,
}

local signatures: { [Player]: { [string]: string } } = {}

local function root(): Folder
    local f = workspace:FindFirstChild(FOLDER)
    if f and f:IsA("Folder") then
        return f
    end
    local nf = Instance.new("Folder")
    nf.Name = FOLDER
    nf.Parent = workspace
    return nf
end

local function garageFolder(garageIndex: number): Folder
    local name = `Garage_{garageIndex}`
    local r = root()
    local f = r:FindFirstChild(name)
    if f and f:IsA("Folder") then
        return f
    end
    local nf = Instance.new("Folder")
    nf.Name = name
    nf.Parent = r
    return nf
end

local function findVehicle(data: Data, uid: string?): PlayerData.VehicleData?
    for _, v in data.vehicles do
        if v.uid == uid then
            return v
        end
    end
    return nil
end

local function buildVehicle(v: PlayerData.VehicleData, on: BasePart): Model?
    local m = ModelKit.cloneVehicle(v.vehicleId, v.level)
    if not m then
        return nil
    end
    ModelKit.applyMutation(m, v.mutation)
    ModelKit.makeDisplay(m)
    ModelKit.placeOn(m, on)
    m:SetAttribute("Kind", "Vehicle")
    m:SetAttribute("VehicleUid", v.uid)
    return m
end

local function buildSlot(data: Data, slotIndex: number, on: BasePart): Model?
    local s = data.slots[slotIndex]
    if not GarageLogic.isOpen(data :: any, slotIndex) or not s then
        return nil
    end
    if s.kind == "Vehicle" then
        local v = findVehicle(data, s.uid)
        return if v then buildVehicle(v, on) else nil
    elseif s.kind == "Case" then
        local m = ModelKit.cloneCase(s.tier or "Common")
        if not m then
            return nil
        end
        ModelKit.makeDisplay(m)
        -- Решение Даниила (вариант 3): пока кейс распаковывается — «мини-мастерская» на месте, кейс на подъёмнике.
        local workshop = ModelKit.cloneWorkshop(on)
        local display: Model
        if workshop then
            local lift = workshop:FindFirstChild("Lift", true)
            ModelKit.placeOn(m, if lift and lift:IsA("BasePart") then lift else on)
            m.Name = "Case"
            m.Parent = workshop
            display = workshop
        else
            ModelKit.placeOn(m, on) -- шаблона мастерской ещё нет — просто кейс на месте
            display = m
        end
        display:SetAttribute("Kind", "Case")
        -- v3: Tier = CaseId (JunkCrate…GoldenTrophy); CaseId и CaseFx — для UI и VFX (CaseFx.preset)
        display:SetAttribute("Tier", s.tier or "JunkCrate")
        display:SetAttribute("CaseId", s.tier or "JunkCrate")
        display:SetAttribute("CaseFx", s.tier or "JunkCrate")
        display:SetAttribute("ReadyAt", s.readyAt or 0)
        return display
    end
    return nil
end

local function signature(data: Data, slotIndex: number): string
    local s = data.slots[slotIndex]
    if not GarageLogic.isOpen(data :: any, slotIndex) or not s or s.kind == "Empty" then
        return "-"
    end
    if s.kind == "Case" then
        return `C{s.tier}{s.readyAt}`
    end
    local v = findVehicle(data, s.uid)
    return if v then `V{v.uid}{v.level}{v.mutation}` else "-"
end

local function rarest(data: Data): PlayerData.VehicleData?
    local best, bestScore = nil, -1
    for _, v in data.vehicles do
        local def = Balance.Vehicles[v.vehicleId]
        local score = (if def then RARITY_RANK[def.rarity] or 0 else 0) * 100 + v.level
        if score > bestScore then
            best, bestScore = v, score
        end
    end
    return best
end

local function replace(
    folder: Folder,
    name: string,
    model: Model?,
    owner: Player,
    slotIndex: number?
)
    local old = folder:FindFirstChild(name)
    if old then
        old:Destroy()
    end
    if model then
        model.Name = name
        model:SetAttribute("OwnerUserId", owner.UserId)
        if slotIndex then
            model:SetAttribute("SlotIndex", slotIndex)
        end
        model.Parent = folder
    end
end

-- Места, чья картинка временно «заморожена» (кейс разлетается на подъёмнике): player → slot → до какого os.clock().
local holds: { [Player]: { [number]: number } } = {}

local function held(player: Player, slotIndex: number): boolean
    local h = holds[player]
    local untilT = h and h[slotIndex]
    return untilT ~= nil and os.clock() < untilT
end

local function anyHeld(player: Player): boolean
    local h = holds[player]
    if h then
        for _, untilT in h do
            if os.clock() < untilT then
                return true
            end
        end
    end
    return false
end

-- Задержать смену модели на месте slotIndex на secs (кейс → машина после разлёта кейса).
-- Данные и состояние меняются сразу; по окончании — refresh с актуальными данными из getData().
function GarageDisplay.holdSlot(
    player: Player,
    slotIndex: number,
    secs: number,
    getData: () -> Data?
)
    local h = holds[player] or {}
    holds[player] = h
    local untilT = os.clock() + secs
    h[slotIndex] = untilT
    task.delay(secs, function()
        if holds[player] ~= h or h[slotIndex] ~= untilT then
            return -- игрок вышел или место задержали заново
        end
        h[slotIndex] = nil
        local data = if player.Parent then getData() else nil
        if data then
            GarageDisplay.refresh(player, data)
        end
    end)
end

function GarageDisplay.refresh(player: Player, data: Data)
    local garageIndex = player:GetAttribute("GarageIndex")
    if typeof(garageIndex) ~= "number" then
        return
    end
    local sig: { [string]: string } = signatures[player] or {}
    signatures[player] = sig
    local folder = garageFolder(garageIndex)
    -- места 13–14 (VIP-пристройка) — если строитель их ещё не поставил, модели просто нет
    for i = 1, math.max(#data.slots, Balance.Garage.TotalSlots) do
        local key = `Slot_{i}`
        local new = signature(data, i)
        if sig[key] ~= new and not held(player, i) then
            sig[key] = new
            local slotPart = MapRefs.garageSlot(garageIndex, i)
            local model = if slotPart then buildSlot(data, i, slotPart) else nil
            replace(folder, key, model, player, i)
        end
    end
    local best = rarest(data)
    local showSig = if best then `{best.uid}{best.level}{best.mutation}` else "-"
    if sig["Showcase"] ~= showSig and not anyHeld(player) then
        sig["Showcase"] = showSig
        local podium = MapRefs.garagePart(garageIndex, "Showcase")
        local model = if best and podium then buildVehicle(best, podium) else nil
        replace(folder, "Showcase", model, player, nil)
    end
end

function GarageDisplay.clear(player: Player)
    local garageIndex = player:GetAttribute("GarageIndex")
    signatures[player] = nil
    holds[player] = nil
    if typeof(garageIndex) == "number" then
        local f = root():FindFirstChild(`Garage_{garageIndex}`)
        if f then
            f:ClearAllChildren()
        end
    end
end

return GarageDisplay
