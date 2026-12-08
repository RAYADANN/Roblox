--!strict
-- ProfileStore wrapper. Source of truth for coins / upgrades / progress.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] Packages missing")
local Trove = require(Packages.Trove)

local PlayerData = require(ReplicatedStorage.shared.types.PlayerData)

local ServerPackages = ServerScriptService:WaitForChild("ServerPackages", 10)
assert(ServerPackages, "[Collapse] ServerPackages missing — wally install")
local ProfileStore = require(ServerPackages.ProfileStore)

export type Profile = {
    Data: PlayerData.PlayerData,
    AddUserId: (self: Profile, userId: number) -> (),
    Reconcile: (self: Profile) -> (),
    EndSession: (self: Profile) -> (),
    OnSessionEnd: { Connect: (self: any, fn: () -> ()) -> RBXScriptConnection },
}

export type ProfileManager = {
    start: (self: ProfileManager) -> (),
    destroy: (self: ProfileManager) -> (),
    getData: (self: ProfileManager, player: Player) -> PlayerData.PlayerData?,
    onReady: (self: ProfileManager, fn: (Player, PlayerData.PlayerData) -> ()) -> (),
}

local STORE_NAME = "CollapsePlayer_v1"

local function deepClone(value: any): any
    if typeof(value) ~= "table" then
        return value
    end
    local out = {}
    for k, v in value do
        out[k] = deepClone(v)
    end
    return out
end

local ProfileManager = {}
ProfileManager.__index = ProfileManager

function ProfileManager.new(): ProfileManager
    local self = setmetatable({
        _trove = Trove.new(),
        _store = ProfileStore.New(STORE_NAME, deepClone(PlayerData.TEMPLATE)),
        _profiles = {} :: { [Player]: Profile },
        _readyFns = {} :: { (Player, PlayerData.PlayerData) -> () },
    }, ProfileManager) :: any
    return self :: ProfileManager
end

function ProfileManager:onReady(fn: (Player, PlayerData.PlayerData) -> ())
    table.insert(self._readyFns, fn)
end

function ProfileManager:getData(player: Player): PlayerData.PlayerData?
    local profile = self._profiles[player]
    if profile then
        return profile.Data
    end
    return nil
end

function ProfileManager:_fireReady(player: Player, data: PlayerData.PlayerData)
    for _, fn in self._readyFns do
        task.spawn(fn, player, data)
    end
end

function ProfileManager:_load(player: Player)
    local profile = self._store:StartSessionAsync(`{player.UserId}`, {
        Cancel = function()
            return player.Parent ~= Players
        end,
    })
    if profile == nil then
        player:Kick("Profile load failed — rejoin")
        return
    end
    profile:AddUserId(player.UserId)
    profile:Reconcile()
    profile.OnSessionEnd:Connect(function()
        self._profiles[player] = nil
        if player.Parent == Players then
            player:Kick("Profile session ended — rejoin")
        end
    end)
    if player.Parent ~= Players then
        profile:EndSession()
        return
    end
    self._profiles[player] = profile
    self:_fireReady(player, profile.Data)
end

function ProfileManager:start()
    self._trove:Connect(Players.PlayerAdded, function(player)
        task.spawn(function()
            self:_load(player)
        end)
    end)
    self._trove:Connect(Players.PlayerRemoving, function(player)
        local profile = self._profiles[player]
        if profile then
            profile:EndSession()
            self._profiles[player] = nil
        end
    end)
    for _, player in Players:GetPlayers() do
        task.spawn(function()
            self:_load(player)
        end)
    end
    game:BindToClose(function()
        for player, profile in self._profiles do
            profile:EndSession()
            self._profiles[player] = nil
        end
    end)
end

function ProfileManager:destroy()
    self._trove:Destroy()
    for player, profile in self._profiles do
        profile:EndSession()
        self._profiles[player] = nil
    end
end

return ProfileManager
