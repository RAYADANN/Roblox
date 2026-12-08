--!strict
-- FTUE flags (GDD 7, Bible 5.3): the server sets each flag; the client only reads the step.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FighterDatabase = require(ReplicatedStorage.shared.data.FighterDatabase)
local GameAnalytics = require(script.Parent.GameAnalytics)
local ProfileManager = require(script.Parent.ProfileManager)
local RosterLogic = require(ReplicatedStorage.shared.util.RosterLogic)

type Result = { success: boolean, error: string? }

export type Deps = {
    profileManager: ProfileManager.ProfileManager,
    sync: (player: Player) -> (),
}

local OnboardingManager = {}
OnboardingManager.__index = OnboardingManager

export type OnboardingManager = typeof(setmetatable({} :: { _deps: Deps }, OnboardingManager))

function OnboardingManager.new(deps: Deps): OnboardingManager
    return setmetatable({ _deps = deps }, OnboardingManager)
end

--- Sets a flag once; returns true the first time. Logs the funnel step.
function OnboardingManager.setFlag(self: OnboardingManager, player: Player, flag: string): boolean
    local data = self._deps.profileManager:get(player)
    if data == nil or data.onboarding[flag] then
        return false
    end
    self._deps.profileManager:mutate(player, function(d)
        d.onboarding[flag] = true
    end)
    GameAnalytics.onboardingStep(player, flag)
    return true
end

function OnboardingManager.hasPicked(self: OnboardingManager, player: Player): boolean
    local data = self._deps.profileManager:get(player)
    return data ~= nil and #data.fighters > 0
end

function OnboardingManager.pickStarter(
    self: OnboardingManager,
    player: Player,
    fighterId: string
): Result
    if typeof(fighterId) ~= "string" then
        return { success = false, error = "invalid_id" }
    end
    local def = FighterDatabase.get(fighterId)
    if def == nil or not def.starter then
        return { success = false, error = "not_a_starter" }
    end
    local data = self._deps.profileManager:get(player)
    if data == nil then
        return { success = false, error = "no_profile" }
    end
    if #data.fighters > 0 then
        return { success = false, error = "already_picked" }
    end
    self._deps.profileManager:mutate(player, function(d)
        RosterLogic.addFighter(d, fighterId, 1, "normal", true)
    end)
    self:setFlag(player, "starterPicked")
    self._deps.sync(player)
    return { success = true }
end

return OnboardingManager
