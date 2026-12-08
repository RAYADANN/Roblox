--!strict
-- AnalyticsService wrapper. Every call is pcall'd: analytics never breaks the game (Bible 8.4).
-- Events and fields come only from shared/data/AnalyticsEvents.

local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnalyticsEvents = require(ReplicatedStorage.shared.data.AnalyticsEvents)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local GameAnalytics = {}

local _sessionStart: { [Player]: number } = {}
local _context: { [Player]: { floor: number, newPlayer: boolean } } = {}

local function safe(name: string, fn: () -> ())
    local ok, err = pcall(fn)
    if not ok then
        Logger.debug("GameAnalytics", `{name}: {err}`)
    end
end

function GameAnalytics.startSession(player: Player, floor: number, newPlayer: boolean)
    _sessionStart[player] = os.clock()
    _context[player] = { floor = floor, newPlayer = newPlayer }
end

function GameAnalytics.endSession(player: Player)
    _sessionStart[player] = nil
    _context[player] = nil
end

function GameAnalytics.setFloor(player: Player, floor: number)
    local ctx = _context[player]
    if ctx then
        ctx.floor = floor
    end
end

function GameAnalytics.sessionMinute(player: Player): number
    local start = _sessionStart[player]
    return if start then math.floor((os.clock() - start) / 60) else 0
end

-- Roblox allows three custom fields; the standard set (Bible 8.2) takes all three on context events.
local function fields(player: Player): { [string]: any }
    local ctx = _context[player]
    return {
        [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = `{AnalyticsEvents.FIELD_SESSION_MINUTE}_{GameAnalytics.sessionMinute(
            player
        )}`,
        [Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = `{AnalyticsEvents.FIELD_FLOOR}_{if ctx
            then ctx.floor
            else 0}`,
        [Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = `{AnalyticsEvents.FIELD_NEW_PLAYER}_{if ctx
                and ctx.newPlayer
            then 1
            else 0}`,
    }
end

function GameAnalytics.onboardingStep(player: Player, flag: string)
    local entry = AnalyticsEvents.ONBOARDING_STEPS[flag]
    if entry == nil then
        return
    end
    safe("onboarding", function()
        AnalyticsService:LogOnboardingFunnelStepEvent(player, entry.step, entry.name)
    end)
end

function GameAnalytics.fightEnded(
    player: Player,
    floor: number,
    win: boolean,
    percent: number,
    grades: string
)
    safe("fight", function()
        AnalyticsService:LogProgressionEvent(
            player,
            "Tower",
            if win
                then Enum.AnalyticsProgressionType.Complete
                else Enum.AnalyticsProgressionType.Fail,
            floor,
            `Floor{floor}`,
            {
                [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = `pct_{math.floor(
                    percent * 100
                )}`,
                [Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = grades,
                [Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = "solo",
            }
        )
    end)
end

function GameAnalytics.floorFirstClear(player: Player, floor: number)
    safe("firstClear", function()
        AnalyticsService:LogCustomEvent(
            player,
            AnalyticsEvents.FLOOR_FIRST_CLEAR,
            floor,
            fields(player)
        )
    end)
end

function GameAnalytics.coins(
    player: Player,
    source: boolean,
    amount: number,
    balance: number,
    transaction: string
)
    if amount <= 0 then
        return
    end
    safe("economy", function()
        AnalyticsService:LogEconomyEvent(
            player,
            if source
                then Enum.AnalyticsEconomyFlowType.Source
                else Enum.AnalyticsEconomyFlowType.Sink,
            AnalyticsEvents.CURRENCY,
            math.floor(amount + 0.5),
            math.floor(balance + 0.5),
            Enum.AnalyticsEconomyTransactionType.Gameplay.Name,
            transaction
        )
    end)
end

function GameAnalytics.recruit(
    player: Player,
    fighterId: string,
    rarity: string,
    mutation: string,
    floor: number,
    sourceName: string
)
    safe("recruit", function()
        AnalyticsService:LogCustomEvent(player, AnalyticsEvents.RECRUIT, floor, {
            [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = `{rarity}_{mutation}`,
            [Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = fighterId,
            [Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = sourceName,
        })
    end)
end

return GameAnalytics
