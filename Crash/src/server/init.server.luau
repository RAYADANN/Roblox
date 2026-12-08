--!strict
-- Boot сервера: группы коллизий, сохранения, гараж, кейсы, касса/перерождение, заход. Без игровой логики.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CaseService = require(script.economy.CaseService)
local CharacterSetup = require(script.player.CharacterSetup)
local CollisionGroups = require(ReplicatedStorage.shared.world.CollisionGroups)
local CutsceneService = require(script.world.CutsceneService)
local DataService = require(script.data.DataService)
local DevHooks = require(script.dev.DevHooks)
local EconomyRouter = require(script.economy.EconomyRouter)
local GarageAssign = require(script.player.GarageAssign)
local GarageDisplay = require(script.world.GarageDisplay)
local GarageService = require(script.economy.GarageService)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MonetService = require(script.monet.MonetService)
local Net = require(script.net.NetServer)
local Previews = require(script.world.Previews)
local ProgressService = require(script.economy.ProgressService)
local RunManager = require(script.run.RunManager)
local SessionStore = require(script.player.SessionStore)
local ShopService = require(script.economy.ShopService)
local TunnelPhysics = require(script.world.TunnelPhysics)
local VehicleSpawner = require(script.run.VehicleSpawner)

Logger.setMinLevel(if RunService:IsStudio() then "debug" else "warn")

CollisionGroups.setup()
VehicleSpawner.runsFolder()

TunnelPhysics.apply()
RunManager.start()
ShopService.start(RunManager.isInRun)
CaseService.start()
ProgressService.start()
MonetService.start() -- монетизация, Daily, подарки, настройки (ProcessReceipt — до загрузки игроков)
Previews.start()
CutsceneService.start() -- катсцена «Crash-test»: реквизит клиенту, открытие в мире, флаги «видел»

local function hookDied(player: Player, character: Model)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if humanoid and humanoid:IsA("Humanoid") then
        humanoid.Died:Connect(function()
            RunManager.onCharacterDied(player)
        end)
    end
end

Players.PlayerAdded:Connect(function(player)
    GarageAssign.assign(player)
    CharacterSetup.watch(player, { spawnCFrame = GarageAssign.spawnCFrame })
    player.CharacterAdded:Connect(function(c)
        hookDied(player, c)
    end)
end)
for _, p in Players:GetPlayers() do
    GarageAssign.assign(p)
    CharacterSetup.watch(p, { spawnCFrame = GarageAssign.spawnCFrame })
    if p.Character then
        task.spawn(hookDied, p, p.Character)
    end
end

-- Гараж и состояние — когда сохранение загружено (после назначения гаража).
DataService.onLoaded(function(player, data)
    -- Страховка: гараж должен быть назначен до показа (табличка, спавн, модели на местах).
    if typeof(player:GetAttribute("GarageIndex")) ~= "number" then
        GarageAssign.assign(player)
    end
    local GarageLogic = require(ReplicatedStorage.shared.logic.GarageLogic)
    GarageLogic.drainQueue(data :: any, os.time(), GarageService.unpackFor(data))
    ProgressService.onLoaded(player, data) -- офлайн-доход в кассу (v3)
    MonetService.onLoaded(player, data) -- x2 Cash с остатка, подарки за время, пассы у Roblox
    GarageDisplay.refresh(player, data)
    SessionStore.sync(player)
end)
DataService.onReleasing(ProgressService.onReleasing) -- сначала касса (с бустами)…
DataService.onReleasing(MonetService.onReleasing) -- …потом x2 Cash замирает
DataService.start()

Players.PlayerRemoving:Connect(function(player)
    GarageDisplay.clear(player)
    GarageAssign.release(player)
end)

Net.SelectVehicle.SetCallback(function(player, uid)
    local data = SessionStore.get(player)
    if not data or RunManager.isInRun(player) or not SessionStore.vehicle(data, uid) then
        return
    end
    data.selectedUid = uid
    SessionStore.sync(player)
end)

Net.EconomyAction.SetCallback(function(player, msg)
    if RunManager.isInRun(player) then
        return
    end
    -- Только Studio: ранг ворот для проверки зон (slot = ранг 1..8, 0/нет — снять).
    if RunService:IsStudio() and msg.action == "devRank" then
        local data = SessionStore.get(player)
        if data then
            SessionStore.setDevRank(player, data, msg.slot)
            Logger.info(
                "Dev",
                `{player.Name}: ранг ворот = {tostring(msg.slot)} (0 — свой, только Studio)`
            )
            SessionStore.sync(player)
        end
        return
    end
    -- Только Studio: отладка для Даниила и тестера.
    if RunService:IsStudio() and (msg.action == "devGrantAll" or msg.action == "devCoins") then
        local data = SessionStore.get(player)
        if data then
            SessionStore.settleRegister(data, player)
            if msg.action == "devGrantAll" then
                local added = SessionStore.grantAllVehicles(data)
                Logger.info(
                    "Dev",
                    `{player.Name}: выданы все машины (+{added}, только Studio)`
                )
            else
                data.coins += 10000
                Logger.info("Dev", `{player.Name}: +$10000 (только Studio)`)
            end
            GarageService.changed(player, data)
        end
        return
    end
    EconomyRouter.handle(player, msg.action, msg.uid, msg.slot)
end)

-- Магазины (contracts §13): кейс за монеты, продажа машины, недельный магазин (заглушка).
local function economyData(player: Player): SessionStore.Data?
    if RunManager.isInRun(player) then
        return nil
    end
    return SessionStore.get(player)
end
Net.BuyCase.SetCallback(function(player, caseId)
    if economyData(player) then
        EconomyRouter.handle(player, "buyCase", caseId, nil)
    end
end)
Net.SellVehicle.SetCallback(function(player, uid)
    if economyData(player) then
        EconomyRouter.handle(player, "sellVehicle", uid, nil)
    end
end)
Net.BuyWeekly.SetCallback(function(player, index)
    local data = economyData(player)
    if data then
        GarageService.buyWeekly(player, data, index, false)
    end
end)

DevHooks.start({
    getData = SessionStore.get,
    handle = EconomyRouter.handle,
    grantRobuxCase = CaseService.grantRobuxCase,
    grantWeekly = function(player: Player, data: SessionStore.Data, index: number)
        GarageService.buyWeekly(player, data, index, true)
    end,
    changed = GarageService.changed,
    addCase = GarageService.addCase,
    startRun = RunManager.debugStart,
    grantAll = SessionStore.grantAllVehicles,
    shop = MonetService.handle,
    setRank = function(player: Player, data: SessionStore.Data, rank: number?)
        SessionStore.setDevRank(player, data, rank)
        SessionStore.sync(player)
    end,
})

Logger.info("server", "boot complete")
