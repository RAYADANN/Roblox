--!strict
-- Lift (GDD 4.4): to any open floor or back home to the dojo. The 1.5 s ride is a client cutscene.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BalanceConfig = require(ReplicatedStorage.shared.data.BalanceConfig)
local FloorDatabase = require(ReplicatedStorage.shared.data.FloorDatabase)
local GameAnalytics = require(script.Parent.GameAnalytics)
local MapIndex = require(ReplicatedStorage.shared.world.MapIndex)
local OnboardingManager = require(script.Parent.OnboardingManager)
local PlotManager = require(script.Parent.PlotManager)
local ProfileManager = require(script.Parent.ProfileManager)

type Result = { success: boolean, error: string? }

export type Deps = {
    profileManager: ProfileManager.ProfileManager,
    plotManager: PlotManager.PlotManager,
    onboarding: OnboardingManager.OnboardingManager,
    cancelFight: (player: Player) -> (),
    sync: (player: Player) -> (),
}

local ElevatorManager = {}
ElevatorManager.__index = ElevatorManager

export type ElevatorManager = typeof(setmetatable(
    {} :: { _deps: Deps, _last: { [Player]: number } },
    ElevatorManager
))

function ElevatorManager.new(deps: Deps): ElevatorManager
    return setmetatable({ _deps = deps, _last = {} }, ElevatorManager)
end

--- Teleports the character; streams the target area in first (StreamingEnabled, Bible 1.7).
function ElevatorManager.teleport(player: Player, cf: CFrame?): boolean
    local character = player.Character
    if cf == nil or character == nil or character:FindFirstChild("HumanoidRootPart") == nil then
        return false
    end
    pcall(function()
        player:RequestStreamAroundAsync(cf.Position)
    end)
    character:PivotTo(cf)
    return true
end

function ElevatorManager.use(self: ElevatorManager, player: Player, floor: number): Result
    if typeof(floor) ~= "number" or floor ~= math.floor(floor) or floor < 0 then
        return { success = false, error = "invalid_floor" }
    end
    local now = os.clock()
    local last = self._last[player]
    if last and now - last < BalanceConfig.CHALLENGE_COOLDOWN_SEC then
        return { success = false, error = "cooldown" }
    end
    local data = self._deps.profileManager:get(player)
    if data == nil then
        return { success = false, error = "no_profile" }
    end
    if #data.fighters == 0 then
        return { success = false, error = "no_fighters" }
    end
    if floor > 0 then
        local open = math.min(data.highestFloor + 1, FloorDatabase.maxFloor())
        if floor > open then
            return { success = false, error = "locked" }
        end
    end
    self._last[player] = now
    self._deps.cancelFight(player)

    local cf = if floor == 0
        then self._deps.plotManager:spawnCFrame(player)
        else MapIndex.floorAnchor(floor, MapIndex.FLOOR_SPAWN)
    if not ElevatorManager.teleport(player, cf) then
        return { success = false, error = "no_character" }
    end
    player:SetAttribute("CurrentFloor", floor)
    if floor > 0 and self._deps.onboarding:setFlag(player, "firstFloorEntered") then
        self._deps.sync(player)
    end
    GameAnalytics.setFloor(player, math.max(floor, data.highestFloor))
    return { success = true }
end

function ElevatorManager.start(self: ElevatorManager)
    Players.PlayerRemoving:Connect(function(player)
        self._last[player] = nil
    end)
end

return ElevatorManager
