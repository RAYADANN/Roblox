--!strict
-- Касса гаража, офлайн-доход и перерождение (GDD-core-v3 §7, §10.2; balance-v3 §1.6).
-- Доход не тикает каждую секунду: касса = cashRegister + доход × (сейчас − registerAt), пересчёт
-- (SessionStore.settleRegister) перед любым изменением дохода. Клиент считает живую сумму так же.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local GarageService = require(script.Parent.GarageService)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)
local MonetLogic = require(ReplicatedStorage.shared.logic.MonetLogic)
local Monetization = require(ReplicatedStorage.shared.config.Monetization)
local ProgressLogic = require(ReplicatedStorage.shared.logic.ProgressLogic)
local SessionStore = require(ServerScriptService.server.player.SessionStore)

type Data = SessionStore.Data

local B = Balance :: any
local ProgressService = {}
local notice = GarageService.notice

-- Сохранение загружено: офлайн-доход (25 %, до 8 ч; пасс 2x Offline — 50 %, до 12 ч) в кассу,
-- отсчёт кассы — с этого момента. Временные x2 на офлайн не действуют (пасс 2x Cash и VIP — да).
function ProgressService.onLoaded(player: Player, data: Data)
    local now = os.time()
    if data.lastSeen > 0 and now > data.lastSeen then
        data.registerAt = now
        local rate, maxSeconds = MonetLogic.offlineParams(Monetization, B, data.shop.passes)
        local earned = ProgressLogic.offlineEarnings(
            B,
            SessionStore.baseIncomePerSec(data),
            now - data.lastSeen,
            rate,
            maxSeconds
        )
        if earned > 0 then
            data.cashRegister += earned
            notice(player, "notice.offline_income", "success", earned)
            Logger.info(
                "Income",
                `{player.Name}: офлайн {now - data.lastSeen} с → +{earned} в кассу`
            )
        end
    else
        data.registerAt = now
    end
end

-- Выход: касса досчитана, время выхода — для офлайн-дохода.
function ProgressService.onReleasing(player: Player, data: Data)
    SessionStore.settleRegister(data, player)
    data.lastSeen = os.time()
end

-- quiet — автосбор (пасс Auto Collect): без сообщения игроку.
function ProgressService.collect(player: Player, data: Data, quiet: boolean?)
    SessionStore.settleRegister(data, player)
    local amount = math.floor(data.cashRegister)
    if amount <= 0 then
        return
    end
    data.cashRegister -= amount
    data.coins += amount
    if not quiet then
        notice(player, "notice.cash_collected", "success", amount)
    end
    SessionStore.sync(player)
end

-- Перерождение: тратит цену, обнуляет деньги, кассу и уровни прокачки. Сохраняет машины, слоты,
-- Index, рекорды, LUCKY-счётчики, Robux-покупки (GDD-core-v3 §10.2).
function ProgressService.rebirth(player: Player, data: Data)
    local reached = data.zonesUnlocked[tostring(Balance.Rebirth.RequireZone)] == true
    local err = ProgressLogic.rebirthError(B, data.rebirths, data.coins, reached)
    if err then
        notice(player, err, "error", ProgressLogic.rebirthCost(B, data.rebirths))
        return
    end
    SessionStore.settleRegister(data, player)
    data.rebirths += 1
    if data.shop.rebirth1At <= 0 then
        data.shop.rebirth1At = os.time() -- окно Pro Pack (72 ч)
    end
    data.coins = 0
    data.cashRegister = 0
    for _, v in data.vehicles do
        v.level = 1
    end
    notice(player, "notice.rebirth_done", "success", data.rebirths)
    Logger.info("Rebirth", `{player.Name}: перерождение {data.rebirths}`)
    GarageService.changed(player, data)
end

-- Куда повесить prompt «Collect»: Garage_N.CashRegister (Part или Model с PrimaryPart) → его
-- Attachment PromptAnchor, иначе сама деталь; кассы нет — подиум Showcase (старые гаражи).
local function promptHost(garage: Instance): Instance?
    local register = garage:FindFirstChild("CashRegister")
    if register then
        local anchor = register:FindFirstChild("PromptAnchor")
        if anchor and anchor:IsA("Attachment") then
            return anchor
        end
        if register:IsA("BasePart") then
            return register
        end
        if register:IsA("Model") and register.PrimaryPart then
            return register.PrimaryPart
        end
        Logger.warn("Income", `{garage.Name}.CashRegister без PromptAnchor и PrimaryPart`)
    end
    local showcase = garage:FindFirstChild("Showcase")
    return if showcase and showcase:IsA("BasePart") then showcase else nil
end

-- Касса у входа в каждый гараж (Map.Garages.Garage_N.CashRegister, временно Showcase): собирает только хозяин.
function ProgressService.start()
    local map = MapRefs.map()
    local garages = map and map:FindFirstChild("Garages")
    local count = 0
    local list: { Instance } = if garages then garages:GetChildren() else {}
    for _, g in list do
        local index = g:GetAttribute("GarageIndex")
        local host = promptHost(g)
        if typeof(index) == "number" and host then
            local prompt = Instance.new("ProximityPrompt")
            prompt.Name = "CollectPrompt"
            prompt.ActionText = "Collect"
            prompt.ObjectText = "Cash"
            prompt.KeyboardKeyCode = Enum.KeyCode.E
            prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
            prompt.HoldDuration = 0
            prompt.MaxActivationDistance = 10
            prompt.RequiresLineOfSight = false
            prompt.Parent = host
            prompt.Triggered:Connect(function(player)
                local data = SessionStore.get(player)
                if
                    data
                    and player:GetAttribute("GarageIndex") == index
                    and player.Parent == Players
                then
                    ProgressService.collect(player, data)
                end
            end)
            count += 1
        end
    end
    Logger.info("Income", `касс гаража: {count}`)
end

return ProgressService
