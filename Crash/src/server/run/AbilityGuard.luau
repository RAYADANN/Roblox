--!strict
-- Сервер: проверка заявок способностей (GDD-core-v3 §6, клиенту не верим). Физику способности считает клиент
-- (тело его), сервер проверяет правила AbilityLogic: та ли способность у машины захода, остались ли
-- использования, не раньше minFlight, разделение (Couch Rocket — до него), условие (Second Chance — тело
-- по сэмплам сервера почти стоит). Ложная заявка → итог захода не глубже, чем тело было в момент заявки
-- (+ DepthMargin): способность не может «докинуть» глубину. Ворота/reachZone режет RunManager как раньше.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityLogic = require(ReplicatedStorage.shared.logic.AbilityLogic)
local Balance = require(ReplicatedStorage.shared.config.Balance)
local FlightTracker = require(script.Parent.FlightTracker)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local AbilityGuard = {}

local SPEED_WINDOW = 0.3 -- с: окно сэмплов скорости для условия Second Chance

-- Поля захода, которые читает/пишет проверка (подмножество RunManager.Run).
export type RunPart = {
    id: number,
    phase: string,
    separated: boolean,
    launchAt: number?,
    tracker: FlightTracker.Tracker,
    ability: AbilityLogic.State?,
    abilityCap: number?, -- после ложной заявки: глубина итога не больше
    abilityUses: number, -- принятые заявки (лог/итог)
}

function AbilityGuard.stateFor(vehicleId: string): AbilityLogic.State?
    local def = AbilityLogic.forVehicle(Balance, vehicleId)
    return if def then AbilityLogic.new(def :: any) else nil
end

-- Насколько отложить запасное разделение сервером (Couch Rocket держит игрока на диване).
function AbilityGuard.separationDelay(run: RunPart): number
    return AbilityLogic.separationDelay(if run.ability then run.ability.def else nil)
end

function AbilityGuard.onUse(player: Player, run: RunPart, claim: string)
    if run.phase ~= "Flying" then
        return
    end
    local now = os.clock()
    local ok, why = AbilityLogic.serverValidate(run.ability, {
        claimId = claim,
        flightTime = now - (run.launchAt or now),
        separated = run.separated,
        recentMaxSpeed = FlightTracker.maxSpeed(run.tracker, player, SPEED_WINDOW),
    }, now)
    if ok then
        run.abilityUses += 1
        Logger.info("Ability", `{player.Name}: {claim} принята (заход {run.id})`)
        return
    end
    -- ложная заявка: глубина итога — не дальше, чем тело сейчас по серверу
    local cap = run.tracker.depth + Balance.Validation.DepthMargin
    run.abilityCap = math.min(run.abilityCap or math.huge, cap)
    Logger.warn(
        "Ability",
        `{player.Name}: заявка {claim} отклонена ({why}), глубина итога ≤ {math.floor(
            cap
        )}`
    )
end

return AbilityGuard
