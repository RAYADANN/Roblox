--!strict
-- Server-authoritative Speed Power. Factor from profile treadmill (+ optional ×2).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local PlayerDataMod = require(ReplicatedStorage.shared.types.PlayerData)
local SpeedConfig = require(ReplicatedStorage.shared.data.SpeedConfig)
local SpeedLogic = require(ReplicatedStorage.shared.util.SpeedLogic)
local TreadmillBuyLogic = require(ReplicatedStorage.shared.util.TreadmillBuyLogic)
local Zap = require(script.Parent.Parent.net.NetServer)

type PlayerData = PlayerDataMod.PlayerData

export type Deps = {
    getData: ((Player) -> PlayerData?)?,
}

export type SpeedManager = {
    start: (self: SpeedManager) -> (),
    stop: (self: SpeedManager) -> (),
    getPower: (self: SpeedManager, player: Player) -> number,
    getWalkSpeed: (self: SpeedManager, player: Player) -> number,
    setPower: (self: SpeedManager, player: Player, power: number) -> (),
    addPower: (self: SpeedManager, player: Player, amount: number) -> number,
}

type PlayerSpeed = {
    power: number,
    lastTrainAt: number,
}

local SpeedManager = {}
SpeedManager.__index = SpeedManager

function SpeedManager.new(deps: Deps?): SpeedManager
    local self = setmetatable({
        _trove = nil :: any,
        _byPlayer = {} :: { [Player]: PlayerSpeed },
        _getData = if deps then deps.getData else nil,
    }, SpeedManager)
    return self :: any
end

local function computeWalk(power: number): number
    return SpeedLogic.walkSpeedFromPower(
        power,
        SpeedConfig.MinWalkSpeed,
        SpeedConfig.MaxWalkSpeed,
        SpeedConfig.PowerHalfLife
    )
end

function SpeedManager:_ensure(player: Player): PlayerSpeed
    local row = self._byPlayer[player]
    if not row then
        local power = 0
        if self._getData then
            local data = self._getData(player)
            if data then
                power = math.max(0, data.speedPower or 0)
            end
        end
        row = { power = power, lastTrainAt = 0 }
        self._byPlayer[player] = row
    end
    return row
end

function SpeedManager:_persist(player: Player, power: number)
    if self._getData then
        local data = self._getData(player)
        if data then
            data.speedPower = power
        end
    end
end

function SpeedManager:_trainFactor(player: Player): number
    local level = 1
    local double = false
    if self._getData then
        local data = self._getData(player)
        if data then
            level = TreadmillBuyLogic.clampLevel(data.treadmillLevel or 1)
            double = data.ownsSpeedDouble == true
        end
    else
        local attr = player:GetAttribute("TreadmillLevel")
        if typeof(attr) == "number" then
            level = TreadmillBuyLogic.clampLevel(attr)
        end
        double = player:GetAttribute("OwnsSpeedDouble") == true
    end
    local factor = TreadmillBuyLogic.factorForLevel(level)
    if double then
        factor *= 2
    end
    return math.clamp(factor, SpeedConfig.MinTrainingFactor, SpeedConfig.MaxTrainingFactor)
end

function SpeedManager:_publish(player: Player, gain: number?)
    local row = self:_ensure(player)
    local walk = computeWalk(row.power)
    local granted = math.max(0, gain or 0)
    player:SetAttribute("SpeedPower", row.power)
    player:SetAttribute("WalkSpeed", walk)
    Zap.SpeedSync.Fire(player, {
        speedPower = row.power,
        walkSpeed = walk,
        gain = granted,
    })
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.WalkSpeed = walk
    end
end

function SpeedManager:getPower(player: Player): number
    return self:_ensure(player).power
end

function SpeedManager:getWalkSpeed(player: Player): number
    return computeWalk(self:_ensure(player).power)
end

function SpeedManager:setPower(player: Player, power: number)
    local row = self:_ensure(player)
    row.power = math.max(0, power)
    self:_persist(player, row.power)
    self:_publish(player, 0)
end

function SpeedManager:addPower(player: Player, amount: number): number
    local row = self:_ensure(player)
    local gain = math.max(0, amount)
    row.power = SpeedLogic.addPower(row.power, gain)
    self:_persist(player, row.power)
    self:_publish(player, gain)
    return row.power
end

function SpeedManager:_train(player: Player, _clientFactor: number)
    local row = self:_ensure(player)
    local now = os.clock()
    if now - row.lastTrainAt < SpeedConfig.MinSecondsBetweenTicks then
        return
    end
    row.lastTrainAt = now
    local factor = self:_trainFactor(player)
    local gain = SpeedLogic.powerGainForTick(factor, SpeedConfig.BasePowerPerTick)
    row.power = SpeedLogic.addPower(row.power, gain)
    self:_persist(player, row.power)
    self:_publish(player, gain)
end

function SpeedManager:start()
    if self._trove then
        self._trove:Destroy()
    end
    self._trove = Trove.new()

    Zap.TreadmillTrain.SetCallback(function(player: Player, payload)
        self:_train(player, payload.factor)
    end)

    local function hook(player: Player)
        self:_ensure(player)
        self:_publish(player)
        self._trove:Connect(player.CharacterAdded, function()
            task.defer(function()
                if player.Parent then
                    self:_publish(player)
                end
            end)
        end)
    end

    self._trove:Connect(Players.PlayerAdded, hook)
    self._trove:Connect(Players.PlayerRemoving, function(player)
        self._byPlayer[player] = nil
    end)
    for _, player in Players:GetPlayers() do
        hook(player)
    end
end

function SpeedManager:stop()
    if self._trove then
        self._trove:Destroy()
        self._trove = nil
    end
    table.clear(self._byPlayer)
end

return SpeedManager
