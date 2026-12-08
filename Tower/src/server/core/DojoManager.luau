--!strict
-- Dojo economy (GDD 6.4, 6.5): training, pedestals, passive income while the owner is in game.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnalyticsEvents = require(ReplicatedStorage.shared.data.AnalyticsEvents)
local BalanceConfig = require(ReplicatedStorage.shared.data.BalanceConfig)
local EconomyLogic = require(ReplicatedStorage.shared.util.EconomyLogic)
local GameAnalytics = require(script.Parent.GameAnalytics)
local OnboardingManager = require(script.Parent.OnboardingManager)
local PlotManager = require(script.Parent.PlotManager)
local ProfileManager = require(script.Parent.ProfileManager)
local ReachValidator = require(script.Parent.Parent.util.ReachValidator)
local RosterLogic = require(ReplicatedStorage.shared.util.RosterLogic)

type Result = { success: boolean, error: string? }

export type Deps = {
    profileManager: ProfileManager.ProfileManager,
    plotManager: PlotManager.PlotManager,
    onboarding: OnboardingManager.OnboardingManager,
    sync: (player: Player) -> (),
    coinsTick: (player: Player, coins: number, gained: number) -> (),
}

local DojoManager = {}
DojoManager.__index = DojoManager

export type DojoManager = typeof(setmetatable(
    {} :: {
        _deps: Deps,
        _incomeBatch: { [Player]: number },
        _batchAt: { [Player]: number },
    },
    DojoManager
))

function DojoManager.new(deps: Deps): DojoManager
    return setmetatable({ _deps = deps, _incomeBatch = {}, _batchAt = {} }, DojoManager)
end

function DojoManager.addCoins(
    self: DojoManager,
    player: Player,
    amount: number,
    sourceName: string
): boolean
    local ok = self._deps.profileManager:mutate(player, function(d)
        d.coins += amount
    end)
    local data = self._deps.profileManager:get(player)
    if ok and data then
        GameAnalytics.coins(player, true, amount, data.coins, sourceName)
    end
    return ok
end

--- Training (GDD 6.5). `source` is informational: 1 = dummy in the dojo, 2 = HUD button.
function DojoManager.train(self: DojoManager, player: Player, _source: number): Result
    local pm = self._deps.profileManager
    local data = pm:get(player)
    if data == nil then
        return { success = false, error = "no_profile" }
    end
    local cost = EconomyLogic.trainCost(data.trainingLevel)
    if data.coins < cost then
        return { success = false, error = "no_coins" }
    end
    pm:mutate(player, function(d)
        d.coins -= cost
        d.trainingLevel += 1
    end)
    local after = pm:get(player)
    GameAnalytics.coins(
        player,
        false,
        cost,
        if after then after.coins else 0,
        AnalyticsEvents.COIN_SINKS.training
    )
    self._deps.onboarding:setFlag(player, "firstTraining")
    self._deps.sync(player)
    return { success = true }
end

function DojoManager._nearPedestal(self: DojoManager, player: Player, slot: number): boolean
    local pos = self._deps.plotManager:pedestalPos(player, slot)
    return pos ~= nil
        and ReachValidator.isWithin(player.Character, pos, BalanceConfig.DOJO_REACH_STUDS)
end

function DojoManager.buyPedestal(self: DojoManager, player: Player, slot: number): Result
    if not self:_nearPedestal(player, slot) then
        return { success = false, error = "too_far" }
    end
    local pm = self._deps.profileManager
    local data = pm:get(player)
    if data == nil then
        return { success = false, error = "no_profile" }
    end
    if slot ~= data.pedestalCount + 1 then
        return { success = false, error = "wrong_slot" }
    end
    local cost = EconomyLogic.pedestalCost(data.pedestalCount)
    if cost == nil then
        return { success = false, error = "max_pedestals" }
    end
    if data.coins < cost then
        return { success = false, error = "no_coins" }
    end
    pm:mutate(player, function(d)
        d.coins -= cost
        d.pedestalCount += 1
    end)
    local after = pm:get(player)
    GameAnalytics.coins(
        player,
        false,
        cost,
        if after then after.coins else 0,
        AnalyticsEvents.COIN_SINKS.pedestal
    )
    if after then
        self._deps.plotManager:render(player, after)
    end
    self._deps.sync(player)
    return { success = true }
end

function DojoManager.placeFighter(self: DojoManager, player: Player, slot: number): Result
    if not self:_nearPedestal(player, slot) then
        return { success = false, error = "too_far" }
    end
    local pm = self._deps.profileManager
    local data = pm:get(player)
    if data == nil then
        return { success = false, error = "no_profile" }
    end
    if slot < 1 or slot > data.pedestalCount then
        return { success = false, error = "locked" }
    end
    local current = data.pedestals[slot]
    local placed = false
    local ok = true
    pm:mutate(player, function(d)
        if current and current ~= 0 then
            ok = RosterLogic.clearSlot(d, slot)
        else
            ok = RosterLogic.placeBest(d, slot) ~= nil
            placed = ok
        end
    end)
    if not ok then
        return { success = false, error = "no_fighter" }
    end
    if placed then
        self._deps.onboarding:setFlag(player, "firstPlaced")
    end
    local after = pm:get(player)
    if after then
        self._deps.plotManager:render(player, after)
    end
    self._deps.sync(player)
    return { success = true }
end

function DojoManager._tick(self: DojoManager, player: Player)
    local data = self._deps.profileManager:get(player)
    if data == nil then
        return
    end
    local gained = RosterLogic.incomePerSec(data) * BalanceConfig.INCOME_TICK_SEC
    if gained <= 0 then
        return
    end
    self._deps.profileManager:mutate(player, function(d)
        d.coins += gained
    end)
    self._deps.coinsTick(player, data.coins, gained)

    -- Bible 8.2: income goes to analytics as one pack every INCOME_BATCH_SEC.
    self._incomeBatch[player] = (self._incomeBatch[player] or 0) + gained
    local now = os.clock()
    local at = self._batchAt[player]
    if at == nil then
        self._batchAt[player] = now
    elseif now - at >= AnalyticsEvents.INCOME_BATCH_SEC then
        GameAnalytics.coins(
            player,
            true,
            self._incomeBatch[player],
            data.coins,
            AnalyticsEvents.COIN_SOURCES.dojo
        )
        self._incomeBatch[player] = 0
        self._batchAt[player] = now
    end
end

function DojoManager.start(self: DojoManager)
    Players.PlayerRemoving:Connect(function(player)
        self._incomeBatch[player] = nil
        self._batchAt[player] = nil
    end)
    task.spawn(function()
        while true do
            task.wait(BalanceConfig.INCOME_TICK_SEC)
            for _, player in Players:GetPlayers() do
                self:_tick(player)
            end
        end
    end)
end

return DojoManager
