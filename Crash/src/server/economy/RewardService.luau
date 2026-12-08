--!strict
-- Награды за заход (GDD 9.1–9.3, 10; contracts §12–13): монеты за глубину, удары, кости и детали
-- машины, зелье удачи, рекорд глубины, «Открыта зона». Кейсы в заходе не выпадают (только магазин).
-- Выдаёт только сервер.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local EconomyLogic = require(ReplicatedStorage.shared.logic.EconomyLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)
local Net = require(ServerScriptService.server.net.NetServer)
local SessionStore = require(ServerScriptService.server.player.SessionStore)

type Data = SessionStore.Data

export type RunReward = {
    coins: number,
    isRecord: boolean,
    luckPotion: boolean,
    hits: number,
    bestCombo: number,
}

local RewardService = {}

local rng = Random.new()
local MAX_POINTS_PER_HIT = 5 -- больше очков комбо за один удар не бывает (ломаемое = 3, помощник = 2)

function RewardService.finishRun(
    player: Player,
    data: Data,
    depth: number,
    flightTime: number,
    reportedHits: number,
    reportedBestCombo: number,
    breakCoins: number, -- кости + детали машины, уже проверены RunManager и уже × moneyMult
    moneyMult: number, -- v3: перерождение × Index
    stopZone: number, -- зона для денег (RunManager.payZone: по серверу, не глубже разрешённой)
    launchSpeed: number -- скорость вылета машины захода: полоса скорости зоны (speed bands 02.11)
): RunReward
    local R = Balance.Rewards
    local hits = EconomyLogic.clampHits(reportedHits, flightTime, R.MaxHitsPerSecond)
    local bestCombo = math.clamp(math.floor(reportedBestCombo), 0, hits * MAX_POINTS_PER_HIT)
    -- удары × комбо (глубина в runCoins не платится: её платит zoneCoins по зонам — калибровка v2)
    local coins = EconomyLogic.runCoins(
        0,
        hits,
        bestCombo,
        Balance.Combo.MultPerPoint,
        0,
        R.CoinsPerHit,
        moneyMult
    )
    local zoneCoins = EconomyLogic.zoneCoins(
        depth,
        Balance.Zones :: any,
        R.DepthPayPerZone,
        R.StopZoneBonus,
        stopZone
    )
    -- speed bands 02.11: деньги за зону × полоса скорости (Lv1 Good = 1, Lv10 / Perfect / мутация — больше)
    local bandMult = EconomyLogic.bandPayMult(Balance, launchSpeed, stopZone)
    coins += math.floor(zoneCoins * bandMult * moneyMult + 0.5)
    coins += math.max(0, math.floor(breakCoins))
    data.coins += coins

    local luckPotion = rng:NextNumber() < R.LuckPotionChance
    if luckPotion then
        data.luckUntil = math.max(data.luckUntil, os.time()) + R.LuckPotionMinutes * 60
    end

    local isRecord = depth > data.bestDepth
    if isRecord then
        data.bestDepth = depth
    end
    data.runsCompleted += 1
    Logger.info(
        "Reward",
        `{player.Name}: +${coins} (удары {hits}, комбо {bestCombo}, полоса ×{string.format(
            "%.2f",
            bandMult
        )}){if luckPotion then ", ЗЕЛЬЕ" else ""}`
    )
    SessionStore.sync(player)
    return {
        coins = coins,
        isRecord = isRecord,
        luckPotion = luckPotion,
        hits = hits,
        bestCombo = bestCombo,
    }
end

-- Тело (по позиции на сервере) прошло верх зоны впервые → «Открыта зона» + награда (GDD 5.1).
function RewardService.checkZones(player: Player, data: Data, depth: number)
    for _, z in MapRefs.zones() do
        local key = tostring(z.index)
        if depth >= z.top and not data.zonesUnlocked[key] then
            data.zonesUnlocked[key] = true
            local reward = Balance.Rewards.ZoneUnlockReward[z.index] or 0
            data.coins += reward
            Net.ZoneUnlocked.Fire(
                player,
                { zoneIndex = z.index, zoneName = z.name, zoneNameEn = z.nameEn, reward = reward }
            )
            Logger.info(
                "Reward",
                `{player.Name}: открыта зона {z.index} «{z.name}», +{reward}`
            )
            SessionStore.sync(player)
        end
    end
end

return RewardService
