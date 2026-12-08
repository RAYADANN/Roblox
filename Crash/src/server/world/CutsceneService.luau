--!strict
-- Сервер для катсцены «Crash-test» (contracts §25; клиент — src/client/cutscene):
-- 1) реквизит ServerStorage.CutsceneProps → ReplicatedStorage.CutsceneProps (клиент клонирует локально);
-- 2) открытие в мире: CutsceneNet.CaseOpenWorld всем — { userId, slot, rarity, mutation, caseId, position }
--    (position — PillarFX на подъёмнике мастерской места, иначе центр места);
-- 3) флаги «видел полную версию» (§2.5) в сохранении: data.cutsceneSeen { [key] = true },
--    ключи "case:<CaseId>" и "rarity:<Legendary|Mythic|Exclusive|Secret>"; клиенту — атрибут игрока CsSeen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local DataService = require(ServerScriptService.server.data.DataService)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)

local CutsceneService = {}

local FIRST_FULL = { Legendary = true, Mythic = true, Exclusive = true, Secret = true }
local MAX_KEYS = 32

local worldEvent: RemoteEvent? = nil

local function seenTable(data: any): { [string]: boolean }
    if typeof(data.cutsceneSeen) ~= "table" then
        data.cutsceneSeen = {}
    end
    return data.cutsceneSeen
end

local function publish(player: Player, data: any)
    local keys = {}
    for k, v in seenTable(data) do
        if v == true then
            table.insert(keys, k)
        end
    end
    table.sort(keys)
    player:SetAttribute("CsSeen", table.concat(keys, ","))
end

local function validKey(key: any): boolean
    if typeof(key) ~= "string" or #key > 40 then
        return false
    end
    local caseId = string.match(key, "^case:(%w+)$")
    if caseId then
        return (Balance.Cases :: any)[caseId] ~= nil
    end
    local rarity = string.match(key, "^rarity:(%w+)$")
    return rarity ~= nil and FIRST_FULL[rarity] == true
end

local function copyProps()
    local src = ServerStorage:FindFirstChild("CutsceneProps")
    if not src then
        Logger.warn(
            "Cutscene",
            "нет ServerStorage.CutsceneProps — катсцена уйдёт в короткую версию"
        )
        return
    end
    local old = ReplicatedStorage:FindFirstChild("CutsceneProps")
    if old then
        old:Destroy()
    end
    local copy = src:Clone()
    copy.Parent = ReplicatedStorage
end

-- Где у места гаража верх подъёмника мастерской (PillarFX), иначе центр места.
local function slotPosition(player: Player, slot: number): Vector3?
    local gi = player:GetAttribute("GarageIndex")
    if typeof(gi) ~= "number" then
        return nil
    end
    local content = workspace:FindFirstChild("GarageContent")
    local garage = content and content:FindFirstChild(`Garage_{gi}`)
    local model = garage and garage:FindFirstChild(`Slot_{slot}`)
    local pillar = model and model:FindFirstChild("PillarFX", true)
    if pillar and pillar:IsA("Attachment") then
        return pillar.WorldPosition
    end
    local part = MapRefs.garageSlot(gi, slot)
    return if part then part.Position + Vector3.new(0, part.Size.Y / 2, 0) else nil
end

-- Вызывать из CaseService.openCase ДО GarageService.changed (мастерская ещё на месте).
function CutsceneService.onCaseOpened(
    player: Player,
    slot: number,
    rarity: string,
    mutation: string,
    caseId: string
)
    local pos = slotPosition(player, slot)
    if not worldEvent or not pos then
        return
    end
    worldEvent:FireAllClients({
        userId = player.UserId,
        slot = slot,
        rarity = rarity,
        mutation = mutation,
        caseId = caseId,
        position = pos,
    })
end

function CutsceneService.start()
    copyProps()
    local folder = Instance.new("Folder")
    folder.Name = "CutsceneNet"
    local world = Instance.new("RemoteEvent")
    world.Name = "CaseOpenWorld"
    world.Parent = folder
    worldEvent = world
    local mark = Instance.new("RemoteEvent")
    mark.Name = "MarkSeen"
    mark.Parent = folder
    folder.Parent = ReplicatedStorage

    mark.OnServerEvent:Connect(function(player, keys)
        local data = DataService.get(player)
        if not data or typeof(keys) ~= "table" then
            return
        end
        local seen = seenTable(data)
        local count = 0
        for _ in seen do
            count += 1
        end
        local changed = false
        for i, key in keys do
            if i > 4 or count >= MAX_KEYS then
                break
            end
            if validKey(key) and not seen[key] then
                seen[key] = true
                count += 1
                changed = true
            end
        end
        if changed then
            publish(player, data)
        end
    end)

    DataService.onLoaded(function(player, data)
        publish(player, data)
    end)
    for _, p in Players:GetPlayers() do
        local d = DataService.get(p)
        if d then
            publish(p, d)
        end
    end
end

return CutsceneService
