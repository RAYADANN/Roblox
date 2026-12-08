--!strict
-- Сохранения через ProfileStore (сессионная блокировка, автосейв, ретраи — внутри ProfileStore).
-- Studio: отдельное хранилище «…_Studio», чтобы тесты не портили данные живой игры;
-- Workspace-атрибут DbgMockData = true → ProfileStore.Mock (ничего не сохраняется).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Logger = require(ReplicatedStorage.shared.util.Logger)
local PlayerData = require(script.Parent.PlayerData)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore) :: any

type Data = PlayerData.Data

local DataService = {}

local STORE_NAME = "PlayerData_v1"

local store: any = nil
local profiles: { [Player]: any } = {}
local loadedListeners: { (Player, Data) -> () } = {}
local releasingListeners: { (Player, Data) -> () } = {}

function DataService.get(player: Player): Data?
    local p = profiles[player]
    if p and p:IsActive() then
        return p.Data :: Data
    end
    return nil
end

-- Сам профиль ProfileStore (для ProcessReceipt: Save / OnAfterSave / LastSavedData). nil — не загружен.
function DataService.profile(player: Player): any
    local p = profiles[player]
    return if p and p:IsActive() then p else nil
end

function DataService.onLoaded(fn: (Player, Data) -> ())
    table.insert(loadedListeners, fn)
end

-- Перед сохранением при выходе (например, запомнить lastSeen).
function DataService.onReleasing(fn: (Player, Data) -> ())
    table.insert(releasingListeners, fn)
end

local function load(player: Player)
    local profile = store:StartSessionAsync(`{player.UserId}`, {
        Cancel = function()
            return player.Parent ~= Players
        end,
    })
    if profile == nil then
        if player.Parent == Players then
            player:Kick("Could not load your save — please rejoin")
        end
        return
    end
    profile:AddUserId(player.UserId)
    profile:Reconcile()
    PlayerData.migrate(profile.Data)
    profile.OnSessionEnd:Connect(function()
        profiles[player] = nil
        if player.Parent == Players then
            player:Kick("Your session is open on another server — please rejoin")
        end
    end)
    if player.Parent ~= Players then
        profile:EndSession()
        return
    end
    profiles[player] = profile
    Logger.info(
        "Data",
        `{player.Name}: сохранение загружено (v{profile.Data.version})`
    )
    for _, fn in loadedListeners do
        task.spawn(fn, player, profile.Data)
    end
end

local function release(player: Player)
    local p = profiles[player]
    if not p then
        return
    end
    for _, fn in releasingListeners do
        pcall(fn, player, p.Data)
    end
    profiles[player] = nil
    p:EndSession()
end

function DataService.start()
    local name = if RunService:IsStudio() then STORE_NAME .. "_Studio" else STORE_NAME
    store = ProfileStore.New(name, PlayerData.template())
    if RunService:IsStudio() and workspace:GetAttribute("DbgMockData") == true then
        store = store.Mock
        Logger.info(
            "Data",
            "Studio: ProfileStore.Mock — данные не сохраняются"
        )
    end
    Players.PlayerAdded:Connect(load)
    Players.PlayerRemoving:Connect(release)
    for _, p in Players:GetPlayers() do
        task.spawn(load, p)
    end
    game:BindToClose(function()
        for player in profiles do
            release(player)
        end
    end)
end

return DataService
