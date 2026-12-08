--!strict
-- Кейсы ядра v3 (GDD-core-v3 §8, contracts §25–§26): покупка за монеты (замок по перерождению),
-- Golden Trophy — Robux (заглушка), открытие со смешанными шансами + мутация + LUCKY bar (счётчик
-- на кейс в сохранении), CaseOpened для катсцены, RarePull на весь сервер, рекорд «rarest pull».

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local CaseLogic = require(ReplicatedStorage.shared.logic.CaseLogic)
local CutsceneService = require(ServerScriptService.server.world.CutsceneService)
local GarageDisplay = require(ServerScriptService.server.world.GarageDisplay)
local GarageService = require(script.Parent.GarageService)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Net = require(ServerScriptService.server.net.NetServer)
local SessionStore = require(ServerScriptService.server.player.SessionStore)

type Data = SessionStore.Data

local CaseService = {}

local rng = Random.new()
local notice = GarageService.notice

export type PullRecord = {
    userId: number,
    playerName: string,
    vehicleId: string,
    displayName: string,
    rarity: any,
    mutation: any,
    caseTier: any,
    chanceOneIn: number,
    at: number,
}
local rarest: PullRecord? = nil -- самый редкий выпад на этом сервере (по chanceOneIn)

function CaseService.rarestPull(): PullRecord?
    return rarest
end

-- Купить кейс. Golden Trophy — только Robux (в прототипе «недоступно», выдать — Studio-хук).
function CaseService.buyCase(player: Player, data: Data, caseId: string)
    local def = (Balance.Cases :: any)[caseId] :: Balance.CaseDef?
    if not def then
        return
    end
    if def.price <= 0 then
        notice(player, "notice.robux_unavailable", "error")
        return
    end
    if data.rebirths < def.rebirthRequired then
        notice(player, "notice.case_locked_rebirth", "error", def.rebirthRequired)
        return
    end
    if data.coins < def.price then
        notice(player, "notice.not_enough_coins", "error")
        return
    end
    data.coins -= def.price
    -- первый кейс в жизни — короткая распаковка (обучение, GDD-core-v3 §2)
    local first = data.casesBought == 0 and def.firstUnpackSeconds or nil
    data.casesBought += 1
    local where = GarageService.addCase(player, data, caseId, first)
    if where == "slot" then
        notice(player, "notice.case_bought", "success")
    end
    Logger.info(
        "Shop",
        `{player.Name}: куплен кейс {caseId} за {def.price} → {where}`
    )
end

-- Только Studio (DevHooks): выдать Golden Trophy без покупки.
function CaseService.grantRobuxCase(player: Player, data: Data): string
    data.casesBought += 1
    return GarageService.addCase(player, data, "GoldenTrophy")
end

local function announce(player: Player, r: CaseLogic.OpenResult)
    local A = Balance.Announce
    local rank = Balance.Rarity[r.rarity :: any].rank
    local def = Balance.Vehicles[r.vehicleId]
    local rec: PullRecord = {
        userId = player.UserId,
        playerName = player.DisplayName,
        vehicleId = r.vehicleId,
        displayName = if def then def.displayName else r.vehicleId,
        rarity = r.rarity,
        mutation = r.mutation,
        caseTier = r.caseId,
        chanceOneIn = r.chanceOneIn,
        at = os.time(),
    }
    if rank >= A.MinRarityRank or (A.RainbowAlways and r.mutation == "Rainbow") then
        Net.RarePull.FireAll({
            userId = rec.userId,
            playerName = rec.playerName,
            vehicleId = rec.vehicleId,
            displayName = rec.displayName,
            rarity = rec.rarity,
            mutation = rec.mutation,
            caseTier = rec.caseTier,
            chanceOneIn = rec.chanceOneIn,
        })
    end
    if not rarest or r.chanceOneIn > rarest.chanceOneIn then
        rarest = rec
        Net.RarestPull.FireAll(rec :: any)
    end
end

function CaseService.openCase(player: Player, data: Data, slot: number)
    local s = GarageService.caseSlot(data, slot)
    if not s then
        return
    end
    if os.time() < (s.readyAt or 0) then
        notice(player, "notice.case_unpacking", "error")
        return
    end
    local caseId = SessionStore.caseTier(s.tier)
    local def = (Balance.Cases :: any)[caseId]
    local luck = os.time() < data.luckUntil
    local r = CaseLogic.open(
        Balance :: any,
        caseId,
        data.luckyCounters[caseId] or 0,
        luck,
        function()
            return rng:NextNumber()
        end
    )
    if r.vehicleId == "" then
        Logger.error("Case", `нет машин редкости {r.rarity} (кейс {caseId})`)
        return
    end
    data.luckyCounters[caseId] = r.luckyCount
    local isNew = not data.discovered[r.vehicleId]
    local v = SessionStore.addVehicle(data, r.vehicleId, r.mutation)
    data.slots[slot] = { kind = "Vehicle", uid = v.uid } -- машина встаёт на место кейса и сразу капает $/с
    Logger.info(
        "Case",
        `{player.Name}: {caseId} → {r.vehicleId} {r.rarity} {r.mutation} (1 in {r.chanceOneIn}{if r.luckyTriggered
            then ", LUCKY"
            else ""}, счётчик {r.luckyCount}/{def.lucky.n})`
    )
    Net.CaseOpened.Fire(player, {
        uid = v.uid,
        slot = slot,
        vehicleId = r.vehicleId,
        rarity = r.rarity :: any,
        caseTier = caseId :: any,
        mutation = r.mutation :: any,
        isNew = isNew,
        ownedCount = math.min(SessionStore.ownedCount(data, r.vehicleId), 65535),
        chanceOneIn = r.chanceOneIn,
        upgraded = r.upgraded,
        luckyTriggered = r.luckyTriggered,
        luckyProgress = math.min(r.luckyCount, 65535),
        luckyN = def.lucky.n,
    })
    announce(player, r)
    -- катсцена: столб света и разлёт кейса у всех на месте гаража (до перестройки места)
    CutsceneService.onCaseOpened(player, slot, r.rarity, r.mutation, caseId)
    -- соседи видят разлёт кейса на подъёмнике, машина появляется после (данные уже обновлены)
    GarageDisplay.holdSlot(player, slot, Balance.Garage.CaseBurstSwapDelay, function()
        return SessionStore.get(player)
    end)
    GarageService.changed(player, data)
end

function CaseService.start()
    -- новый игрок видит текущий рекорд сервера
    Players.PlayerAdded:Connect(function(player)
        task.wait(2)
        if rarest and player.Parent == Players then
            Net.RarestPull.Fire(player, rarest :: any)
        end
    end)
end

return CaseService
