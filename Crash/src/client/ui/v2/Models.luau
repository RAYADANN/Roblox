--!strict
-- Preview models for ViewportFrames (Index, reveal, Case Shop, Shop), through the coder's
-- helper `client/state/Previews` (ReplicatedStorage.VehiclePreviews / CasePreviews, a fresh
-- clone per call; may wait up to 5 s, so call from useEffect / task.spawn only).
-- Edit-mode preview (no server): falls back to ServerStorage.Vehicles / ServerStorage.Cases,
-- which only Studio Edit can read. Never used in Play.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Models = {}

local helper: any = nil
local function getHelper(): any
    if helper then
        return helper
    end
    local root: Instance? = nil
    local lp = Players.LocalPlayer
    if lp then
        local ps = lp:FindFirstChildOfClass("PlayerScripts")
        root = ps and ps:FindFirstChild("client")
    end
    if not root then
        root = StarterPlayer.StarterPlayerScripts:FindFirstChild("client")
    end
    local mod = root
        and root:FindFirstChild("state")
        and (root :: any).state:FindFirstChild("Previews")
    if mod then
        local ok, h = pcall(require, mod)
        if ok then
            helper = h
        end
    end
    return helper
end

local function editFallback(folder: string, id: string): Model?
    if RunService:IsRunning() then
        return nil
    end
    local ok, m = pcall(function()
        local f = ServerStorage:FindFirstChild(folder)
        local src = f and f:FindFirstChild(id, true)
        return if src and src:IsA("Model") then src:Clone() else nil
    end)
    return if ok then m else nil
end

local function strip(m: Model): Model
    for _, d in m:GetDescendants() do
        if
            d:IsA("BaseScript")
            or d:IsA("ParticleEmitter")
            or d:IsA("Beam")
            or d:IsA("Trail")
            or d:IsA("Light")
            or d:IsA("BillboardGui")
            or d:IsA("ProximityPrompt")
            or d:IsA("Sound")
        then
            d:Destroy()
        end
    end
    return m
end

function Models.vehicle(vehicleId: string): Model?
    local m: Model? = nil
    if RunService:IsRunning() then
        local h = getHelper()
        m = h and h.vehicle(vehicleId)
    else
        m = editFallback("Vehicles", vehicleId)
    end
    return m and strip(m)
end

function Models.case(caseId: string): Model?
    local m: Model? = nil
    if RunService:IsRunning() then
        local h = getHelper()
        m = h and h.case(caseId)
    else
        m = editFallback("Cases", caseId)
    end
    return m and strip(m)
end

return Models
