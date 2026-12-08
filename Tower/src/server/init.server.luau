--!strict
-- Boot: DI, managers, network. No game logic here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DevCommands = require(script.core.DevCommands)
local DojoManager = require(script.core.DojoManager)
local ElevatorManager = require(script.core.ElevatorManager)
local FightManager = require(script.core.FightManager)
local GameAnalytics = require(script.core.GameAnalytics)
local GuardianSpawner = require(script.world.GuardianSpawner)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local OnboardingManager = require(script.core.OnboardingManager)
local PlotManager = require(script.core.PlotManager)
local ProfileManager = require(script.core.ProfileManager)
local RateLimiter = require(script.util.RateLimiter)
local Zap = require(script.net.NetServer)
local buildHudPayload = require(ReplicatedStorage.shared.util.buildHudPayload)

Logger.setMinLevel(if RunService:IsStudio() then "debug" else "warn")

-- The map is built in Studio (docs/MAP_BRIEF.md, Bible 12.3); code only fills in data-driven content.
if not game:GetService("Workspace"):FindFirstChild("Map") then
    Logger.error(
        "server",
        "Workspace.Map is missing — open the Tower place with the blockout map"
    )
end
GuardianSpawner.spawnAll()

local profileManager = ProfileManager.new({})
local plotManager = PlotManager.new({})

local function sync(player: Player)
    local data = profileManager:get(player)
    if data then
        Zap.PlayerDataSync.Fire(player, buildHudPayload.fromPlayerData(data))
    end
end

local onboarding = OnboardingManager.new({ profileManager = profileManager, sync = sync })

local dojo = DojoManager.new({
    profileManager = profileManager,
    plotManager = plotManager,
    onboarding = onboarding,
    sync = sync,
    coinsTick = function(player, coins, gained)
        Zap.CoinsSync.Fire(player, { coins = coins, gained = gained })
    end,
})

local fights = FightManager.new({
    profileManager = profileManager,
    dojo = dojo,
    onboarding = onboarding,
    sync = sync,
    fireStart = function(player, payload)
        Zap.FightStart.Fire(player, payload)
    end,
    fireResult = function(player, payload)
        Zap.FightResult.Fire(player, payload)
    end,
})

local elevator = ElevatorManager.new({
    profileManager = profileManager,
    plotManager = plotManager,
    onboarding = onboarding,
    cancelFight = function(player)
        fights:cancel(player)
    end,
    sync = sync,
})

-- Every remote is rate limited (Bible 1.6). UltPress allows a burst for 5 rings in a 15 s fight.
local limits = {
    pick = RateLimiter.new(3, 5),
    elevator = RateLimiter.new(4, 2),
    challenge = RateLimiter.new(3, 2),
    ult = RateLimiter.new(8, 1),
    train = RateLimiter.new(10, 1),
    place = RateLimiter.new(6, 1),
    pedestal = RateLimiter.new(3, 1),
}
local LIMITED = { success = false, error = "rate_limited" }

Zap.PickStarter.SetCallback(function(player, fighterId)
    if not limits.pick:allow(player) then
        return LIMITED
    end
    return onboarding:pickStarter(player, fighterId)
end)

Zap.UseElevator.SetCallback(function(player, floor)
    if not limits.elevator:allow(player) then
        return LIMITED
    end
    return elevator:use(player, floor)
end)

Zap.ChallengeFloor.SetCallback(function(player, floor)
    if not limits.challenge:allow(player) then
        return LIMITED
    end
    return fights:challenge(player, floor)
end)

Zap.UltPress.SetCallback(function(player, fightId, slot)
    if not limits.ult:allow(player) then
        return { grade = nil }
    end
    return { grade = fights:ultPress(player, fightId, slot) }
end)

Zap.Train.SetCallback(function(player, source)
    if not limits.train:allow(player) then
        return LIMITED
    end
    return dojo:train(player, source)
end)

Zap.PlaceFighter.SetCallback(function(player, slot)
    if not limits.place:allow(player) then
        return LIMITED
    end
    return dojo:placeFighter(player, slot)
end)

Zap.BuyPedestal.SetCallback(function(player, slot)
    if not limits.pedestal:allow(player) then
        return LIMITED
    end
    return dojo:buyPedestal(player, slot)
end)

local function sendHome(player: Player)
    if
        plotManager:plotOf(player)
        and ElevatorManager.teleport(player, plotManager:spawnCFrame(player))
    then
        player:SetAttribute("CurrentFloor", 0)
    end
end

local function watchCharacter(player: Player)
    player.CharacterAdded:Connect(function(character)
        character:WaitForChild("HumanoidRootPart", 5)
        task.defer(sendHome, player)
    end)
end
Players.PlayerAdded:Connect(watchCharacter)
for _, player in Players:GetPlayers() do
    watchCharacter(player)
end

profileManager:onLoaded(function(player, data)
    plotManager:assign(player)
    plotManager:render(player, data)
    GameAnalytics.startSession(player, data.highestFloor, #data.fighters == 0)
    sync(player)
    sendHome(player)
end)

Players.PlayerRemoving:Connect(function(player)
    GameAnalytics.endSession(player)
    for _, limiter in limits do
        limiter:clear(player)
    end
end)

DevCommands.start({
    mutateCoins = function(player, delta)
        local ok = dojo:addCoins(player, delta, "Dev")
        if ok then
            sync(player)
        end
        return ok
    end,
})

plotManager:start()
dojo:start()
fights:start()
elevator:start()
profileManager:start()

Logger.info("server", "boot complete")
