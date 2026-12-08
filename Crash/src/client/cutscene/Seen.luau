--!strict
-- «Уже видел полную версию» (§2.5): первое открытие каждого кейса и первая машина Legendary+ показываются
-- целиком один раз. Источник правды — сохранение (сервер, server/world/CutsceneService): атрибут игрока
-- CsSeen = "case:JunkCrate,rarity:Legendary,…". Клиент помечает ключи через RemoteEvent MarkSeen
-- и сразу помнит их локально (до ответа сервера).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Seen = {}

local localKeys: { [string]: boolean } = {}
local remote: RemoteEvent? = nil

local function fromAttribute(): { [string]: boolean }
    local s = Players.LocalPlayer:GetAttribute("CsSeen")
    local set = {}
    if typeof(s) == "string" then
        for key in string.gmatch(s, "[^,]+") do
            set[key] = true
        end
    end
    return set
end

function Seen.start()
    task.spawn(function()
        local net = ReplicatedStorage:WaitForChild("CutsceneNet", 30)
        local r = net and net:FindFirstChild("MarkSeen")
        if r and r:IsA("RemoteEvent") then
            remote = r
        end
    end)
end

-- Атрибут ещё не пришёл (сохранение не загружено) — считаем «не видел»: лучше показать полностью.
function Seen.has(key: string): boolean
    return localKeys[key] == true or fromAttribute()[key] == true
end

function Seen.mark(keys: { string })
    local fresh = {}
    for _, k in keys do
        if not Seen.has(k) then
            table.insert(fresh, k)
        end
        localKeys[k] = true
    end
    if #fresh > 0 and remote then
        remote:FireServer(fresh)
    end
end

function Seen.caseKey(caseId: string): string
    return "case:" .. caseId
end

function Seen.rarityKey(rarity: string): string
    return "rarity:" .. rarity
end

return Seen
