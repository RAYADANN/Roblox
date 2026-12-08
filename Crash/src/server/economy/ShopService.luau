--!strict
-- Магазины хаба (contracts §13): витрина кейсов (Hub.CaseShop.Pedestal_<Tier>, RobuxPedestal) и
-- еженедельный магазин (Hub.WeeklyShop.Pedestal_W1..W3). На подставках — витринные модели
-- (Workspace.ShopDisplay, рабочая папка кодера) и ProximityPrompt покупки. Решает GarageService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local EconomyRouter = require(script.Parent.EconomyRouter)
local GarageService = require(script.Parent.GarageService)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MapRefs = require(ReplicatedStorage.shared.world.MapRefs)
local ModelKit = require(ServerScriptService.server.world.ModelKit)
local SessionStore = require(ServerScriptService.server.player.SessionStore)
local ShopLogic = require(ReplicatedStorage.shared.logic.ShopLogic)

local ShopService = {}

local WEEK_CHECK = 60 -- с: как часто проверять смену недели

local folder: Folder
local weeklyModels: { Model } = {}
local weeklyPrompts: { [number]: ProximityPrompt } = {}
local isInRun: (Player) -> boolean = function(_player: Player)
    return false
end

local function makePrompt(parent: BasePart, action: string, object: string): ProximityPrompt
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "ShopPrompt"
    prompt.ActionText = action
    prompt.ObjectText = object
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    prompt.HoldDuration = 0.3
    prompt.MaxActivationDistance = 10
    prompt.RequiresLineOfSight = false
    prompt.Parent = parent
    return prompt
end

local function withData(player: Player, fn: (SessionStore.Data) -> ())
    local data = SessionStore.get(player)
    if data and not isInRun(player) and player.Parent == Players then
        fn(data)
    end
end

-- v3: подставка кейса — атрибут CaseId (JunkCrate…GoldenTrophy); старые подставки с Tier
-- (Common/Rare/…/Robux) переводятся через Balance.LegacyCaseTier, пока строитель не обновил магазин.
local function buildCaseShop()
    local pedestals = MapRefs.casePedestals()
    local count = 0
    for key, pedestal in pedestals do
        local attr = pedestal:GetAttribute("CaseId")
        local caseId = if typeof(attr) == "string"
            then attr
            else (Balance.LegacyCaseTier[key] or key)
        local def = (Balance.Cases :: any)[caseId] :: Balance.CaseDef?
        if def then
            local m = ModelKit.cloneCase(caseId)
            if m then
                ModelKit.makeDisplay(m)
                ModelKit.placeOn(m, pedestal)
                m.Name = `Showcase_{caseId}`
                m:SetAttribute("CaseId", caseId)
                m:SetAttribute("CaseFx", caseId) -- пресет VFX кейса (CaseFx.preset)
                m.Parent = folder
            end
            local priceText = if def.price <= 0 then `R$ {def.robuxPrice or 0}` else `${def.price}`
            local prompt = makePrompt(pedestal, "Buy", `{def.displayName} — {priceText}`)
            prompt:SetAttribute("CaseId", caseId)
            prompt.Triggered:Connect(function(player)
                withData(player, function()
                    EconomyRouter.handle(player, "buyCase", caseId, nil)
                end)
            end)
            count += 1
        end
    end
    Logger.info("Shop", `магазин кейсов: подставок {count}`)
end

local function buildWeekly()
    for _, m in weeklyModels do
        m:Destroy()
    end
    table.clear(weeklyModels)
    local pedestals = MapRefs.weeklyPedestals()
    local offers = GarageService.weeklyOffers()
    for _, offer in offers do
        local pedestal = pedestals[offer.index]
        if pedestal then
            local m = ModelKit.cloneVehicle(offer.vehicleId, 1)
            if m then
                ModelKit.applyMutation(m, offer.mutation)
                ModelKit.makeDisplay(m)
                ModelKit.placeOn(m, pedestal)
                m.Name = `Weekly_{offer.index}`
                m:SetAttribute("VehicleId", offer.vehicleId)
                m:SetAttribute("Mutation", offer.mutation)
                m.Parent = folder
                table.insert(weeklyModels, m)
            end
            local def = Balance.Vehicles[offer.vehicleId]
            local name = if def then def.displayName else offer.vehicleId
            local prompt = weeklyPrompts[offer.index]
            if not prompt then
                local index = offer.index
                local created = makePrompt(pedestal, "Buy", "")
                created.Triggered:Connect(function(player)
                    withData(player, function(data)
                        GarageService.buyWeekly(player, data, index, false)
                    end)
                end)
                weeklyPrompts[index] = created
                prompt = created
            end
            prompt.ObjectText = `{name} ({offer.mutation}) — R$ {offer.robuxPrice}`
        end
    end
    Logger.info(
        "Shop",
        `недельный магазин: {#offers} машин (неделя {ShopLogic.weekIndex(
            os.time()
        )})`
    )
end

function ShopService.start(inRun: (Player) -> boolean)
    isInRun = inRun
    folder = Instance.new("Folder")
    folder.Name = "ShopDisplay"
    folder.Parent = workspace
    buildCaseShop()
    buildWeekly()
    local week = ShopLogic.weekIndex(os.time())
    task.spawn(function()
        while true do
            task.wait(WEEK_CHECK)
            local now = ShopLogic.weekIndex(os.time())
            if now ~= week then
                week = now
                buildWeekly()
            end
        end
    end)
end

return ShopService
