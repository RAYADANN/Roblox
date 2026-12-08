--!strict
-- Local bindings for Base.Upgrade / Base.UpgradePen SurfaceGuis (player-specific text + clicks).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] Packages missing")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local Formatters = require(script.Parent.Parent.ui.util.Formatters)
local PenUpgradeDatabase = require(ReplicatedStorage.shared.data.PenUpgradeDatabase)
local PenUpgradeLogic = require(ReplicatedStorage.shared.util.PenUpgradeLogic)
local ProductIds = require(ReplicatedStorage.shared.data.ProductIds)
local SoundManager = require(script.Parent.SoundManager)
local TreadmillController = require(script.Parent.TreadmillController)
local TreadmillDatabase = require(ReplicatedStorage.shared.data.TreadmillDatabase)
local UpgradeDatabase = require(ReplicatedStorage.shared.data.UpgradeDatabase)
local UpgradeLogic = require(ReplicatedStorage.shared.util.UpgradeLogic)
local WorldUpgradeConfig = require(ReplicatedStorage.shared.data.WorldUpgradeConfig)
local Zap = require(script.Parent.Parent.net.NetClient)
local theme = require(script.Parent.Parent.ui.theme)

local WorldUpgradeBoards = {}

-- Authored board colors from Workspace models (not muted theme.success/error).
local COLOR_CAN_BUY = Color3.fromRGB(85, 255, 0) -- UpgradePen BuyButton
local COLOR_CANT_BUY = Color3.fromRGB(170, 0, 0) -- Upgrade BuyButton

type Board = {
    upgradeId: string,
    modelName: string,
    gui: SurfaceGui,
    title: TextLabel?,
    levels: TextLabel?,
    coinPrice: TextLabel?,
    robuxPrice: TextLabel?,
    buyButton: GuiButton?,
}

local _trove: any = nil
local _upgrades: { [string]: number } = {}
local _treadmillLevel = 1
local _penLevel = 0
local _coins = 0
local _boards: { Board } = {}
local _boundModels: { [Model]: boolean } = {}

local function findLabel(root: Instance, name: string): TextLabel?
    local hit = root:FindFirstChild(name, true)
    if hit and hit:IsA("TextLabel") then
        return hit
    end
    return nil
end

local function findButton(root: Instance, name: string): GuiButton?
    local hit = root:FindFirstChild(name, true)
    if hit and hit:IsA("GuiButton") then
        return hit
    end
    return nil
end

local function priceUnder(button: GuiButton): TextLabel?
    local direct = button:FindFirstChild("Price")
    if direct and direct:IsA("TextLabel") then
        return direct
    end
    return findLabel(button, "Price")
end

local function resolveUpgradeId(model: Model, fallback: string): string
    -- WorldUpgradeConfig is source of truth. Only honor explicit treadmill/pen attrs;
    -- ignore legacy cash/base/etc. left on the models.
    local attr = model:GetAttribute("UpgradeId")
    if typeof(attr) == "string" and (attr == "treadmill" or attr == "pen") then
        return attr
    end
    return fallback
end

local function findSurfaceGui(model: Model): SurfaceGui?
    for _, d in model:GetDescendants() do
        if d:IsA("SurfaceGui") then
            return d
        end
    end
    return nil
end

local function nextCoinCost(upgradeId: string): (number?, boolean)
    if upgradeId == "treadmill" then
        local level = math.clamp(_treadmillLevel, 1, TreadmillDatabase.tierCount())
        if level >= TreadmillDatabase.tierCount() then
            return nil, true
        end
        return TreadmillDatabase.coinCostForLevel(level + 1), false
    end
    if upgradeId == "pen" then
        local level = math.clamp(_penLevel, 0, PenUpgradeDatabase.maxLevel())
        if level >= PenUpgradeDatabase.SoftLaunchMaxLevel then
            return nil, true
        end
        return PenUpgradeLogic.costToNext(level), false
    end
    local level = math.max(0, math.floor(tonumber(_upgrades[upgradeId]) or 0))
    if UpgradeLogic.isMaxLevel(upgradeId, level) then
        return nil, true
    end
    return UpgradeLogic.cost(upgradeId, level), false
end

local function paintBuyButton(button: GuiButton?, canBuy: boolean, maxed: boolean)
    if not button then
        return
    end
    local color = if maxed
        then theme.Colors.textMuted
        elseif canBuy then COLOR_CAN_BUY
        else COLOR_CANT_BUY
    button.BackgroundColor3 = color
    if button:IsA("ImageButton") then
        button.ImageColor3 = color
    end
end

local function refreshBoard(board: Board)
    local cost: number? = nil
    local maxed = false

    if board.upgradeId == "treadmill" then
        local level = math.clamp(_treadmillLevel, 1, TreadmillDatabase.tierCount())
        maxed = level >= TreadmillDatabase.tierCount()
        if board.title then
            board.title.Text = "Treadmill Level"
        end
        if board.levels then
            if maxed then
                board.levels.Text = `Level {level} · MAX`
            else
                board.levels.Text = `Level {level} > Level {level + 1}`
            end
        end
        cost = if maxed then nil else TreadmillDatabase.coinCostForLevel(level + 1)
        if board.coinPrice then
            board.coinPrice.Text = if maxed then "MAX" else Formatters.money(cost or 0)
        end
        if board.robuxPrice then
            if maxed then
                board.robuxPrice.Text = "—"
            else
                board.robuxPrice.Text =
                    tostring(TreadmillDatabase.robuxSkipForLevel(level + 1) or 0)
            end
        end
    elseif board.upgradeId == "pen" then
        local level = math.clamp(_penLevel, 0, PenUpgradeDatabase.maxLevel())
        maxed = level >= PenUpgradeDatabase.SoftLaunchMaxLevel
        local slots = PenUpgradeLogic.activeSlots(level)
        local nextSlots = PenUpgradeLogic.activeSlots(level + 1)
        if board.title then
            board.title.Text = "Base Slots"
        end
        if board.levels then
            if maxed then
                board.levels.Text = `{slots} slots · MAX`
            else
                board.levels.Text = `{slots} > {nextSlots} slots`
            end
        end
        cost = if maxed then nil else PenUpgradeLogic.costToNext(level)
        if board.coinPrice then
            board.coinPrice.Text = if maxed then "MAX" else Formatters.money(cost or 0)
        end
        if board.robuxPrice then
            board.robuxPrice.Text = "—"
        end
    else
        local entry = UpgradeDatabase.get(board.upgradeId)
        local level = math.max(0, math.floor(tonumber(_upgrades[board.upgradeId]) or 0))
        maxed = UpgradeLogic.isMaxLevel(board.upgradeId, level)
        if board.title and entry then
            board.title.Text = entry.title
        end
        if board.levels then
            if maxed then
                board.levels.Text = `Level {level} · MAX`
            else
                board.levels.Text = `Level {level} > Level {level + 1}`
            end
        end
        cost = if maxed then nil else UpgradeLogic.cost(board.upgradeId, level)
        if board.coinPrice then
            board.coinPrice.Text = if maxed then "MAX" else Formatters.money(cost or 0)
        end
        if board.robuxPrice and entry then
            board.robuxPrice.Text = tostring(entry.robuxCost)
        end
    end

    local canBuy = not maxed and typeof(cost) == "number" and _coins >= cost
    paintBuyButton(board.buyButton, canBuy, maxed)
end

local function refreshAll()
    for _, board in _boards do
        refreshBoard(board)
    end
end

local function wireBuy(button: GuiButton, fn: () -> ())
    local function run()
        task.spawn(fn)
    end
    _trove:Connect(button.Activated, run)
    _trove:Connect(button.MouseButton1Click, run)
end

local function bindModel(model: Model, fallbackId: string): boolean
    if _boundModels[model] then
        return true
    end
    local upgradeId = resolveUpgradeId(model, fallbackId)
    local gui = findSurfaceGui(model)
    if not gui then
        return false
    end

    gui.Enabled = true
    pcall(function()
        gui.ResetOnSpawn = false
    end)
    if gui.MaxDistance < 40 then
        gui.MaxDistance = 64
    end

    local board: Board = {
        upgradeId = upgradeId,
        modelName = model.Name,
        gui = gui,
        title = findLabel(gui, "Title"),
        levels = findLabel(gui, "Levels"),
        coinPrice = nil,
        robuxPrice = nil,
        buyButton = nil,
    }

    local buy = findButton(gui, "BuyButton")
    if buy then
        buy.Active = true
        board.buyButton = buy
        board.coinPrice = priceUnder(buy)
        wireBuy(buy, function()
            local cost, maxed = nextCoinCost(upgradeId)
            if maxed or cost == nil or _coins < cost then
                return
            end
            if upgradeId == "treadmill" then
                local result = Zap.BuyTreadmill.Call(0)
                if result and result.ok == true then
                    SoundManager.play("purchase")
                    if typeof(result.coins) == "number" then
                        _coins = result.coins
                    end
                    if typeof(result.treadmillLevel) == "number" then
                        _treadmillLevel = result.treadmillLevel
                        TreadmillController.setLevel(result.treadmillLevel)
                    end
                    refreshAll()
                end
            elseif upgradeId == "pen" then
                local result = Zap.BuyPenSlot.Call(0)
                if result and result.ok == true then
                    SoundManager.play("purchase")
                    if typeof(result.coins) == "number" then
                        _coins = result.coins
                    end
                    if typeof(result.penLevel) == "number" then
                        _penLevel = result.penLevel
                    end
                    refreshAll()
                end
            else
                local result = Zap.BuyUpgrade.Call(upgradeId)
                if result and result.ok == true then
                    SoundManager.play("purchase")
                    if typeof(result.coins) == "number" then
                        _coins = result.coins
                    end
                    refreshAll()
                end
            end
        end)
    else
        warn(`[WorldUpgrade] BuyButton missing on {model.Name}`)
    end

    local robux = findButton(gui, "RobuxButton")
    if robux then
        robux.Active = true
        board.robuxPrice = priceUnder(robux)
        wireBuy(robux, function()
            if upgradeId == "treadmill" then
                local nextLevel = math.min(_treadmillLevel + 1, TreadmillDatabase.tierCount())
                local id = ProductIds.treadmillSkipProductId(nextLevel)
                if id then
                    MarketplaceService:PromptProductPurchase(Players.LocalPlayer, id)
                else
                    warn(
                        `[WorldUpgrade] TreadmillSkip{nextLevel} id is 0 — create in Creator Hub`
                    )
                end
                return
            end

            if upgradeId == "pen" then
                return
            end
            local productId = UpgradeLogic.productId(upgradeId)
            if typeof(productId) == "number" and productId > 0 then
                MarketplaceService:PromptProductPurchase(Players.LocalPlayer, productId)
            end
        end)
    end

    if board.coinPrice == nil then
        warn(`[WorldUpgrade] coin Price label missing on {model.Name}`)
    end

    _boundModels[model] = true
    table.insert(_boards, board)
    refreshBoard(board)
    return true
end

local function watchModel(model: Model, fallbackId: string)
    if bindModel(model, fallbackId) then
        return
    end
    local conn: RBXScriptConnection? = nil
    conn = model.DescendantAdded:Connect(function(desc)
        if desc:IsA("SurfaceGui") or desc.Name == "BuyButton" or desc.Name == "Price" then
            if bindModel(model, fallbackId) and conn then
                conn:Disconnect()
                conn = nil
            end
        end
    end)
    _trove:Add(function()
        if conn then
            conn:Disconnect()
            conn = nil
        end
    end)
    task.spawn(function()
        for _ = 1, 30 do
            if _boundModels[model] or not model.Parent then
                return
            end
            if bindModel(model, fallbackId) then
                if conn then
                    conn:Disconnect()
                    conn = nil
                end
                return
            end
            task.wait(0.25)
        end
        if not _boundModels[model] then
            warn(`[WorldUpgrade] timed out waiting for SurfaceGui on {model.Name}`)
        end
    end)
end

local function discoverBoards()
    local plot = BaseLayout.getLocal() or BaseLayout.getPrimary()
    for _, def in WorldUpgradeConfig.Boards do
        local model = BaseLayout.findChild(def.modelName, plot)
        if model and model:IsA("Model") then
            watchModel(model, def.upgradeId)
        end
    end
end

function WorldUpgradeBoards.setUpgrades(
    upgrades: { [string]: number },
    treadmillLevel: number?,
    penLevel: number?,
    coins: number?
)
    _upgrades = upgrades
    if typeof(treadmillLevel) == "number" then
        _treadmillLevel = math.clamp(math.floor(treadmillLevel), 1, TreadmillDatabase.tierCount())
        TreadmillController.setLevel(_treadmillLevel)
    end
    if typeof(penLevel) == "number" then
        _penLevel = math.clamp(math.floor(penLevel), 0, PenUpgradeDatabase.maxLevel())
    end
    if typeof(coins) == "number" then
        _coins = coins
    end
    if #_boards < #WorldUpgradeConfig.Boards then
        discoverBoards()
    end
    refreshAll()
end

function WorldUpgradeBoards.start()
    if _trove then
        _trove:Destroy()
    end
    _trove = Trove.new()
    table.clear(_boards)
    table.clear(_boundModels)

    discoverBoards()

    local function onMaybeBoard(child: Instance)
        if not child:IsA("Model") then
            return
        end
        for _, def in WorldUpgradeConfig.Boards do
            if child.Name == def.modelName then
                watchModel(child, def.upgradeId)
                return
            end
        end
    end

    _trove:Connect(Workspace.ChildAdded, onMaybeBoard)
    _trove:Connect(Workspace.DescendantAdded, function(desc)
        if desc:IsA("Model") then
            onMaybeBoard(desc)
        elseif desc:IsA("SurfaceGui") or desc.Name == "BuyButton" then
            local model = desc:FindFirstAncestorOfClass("Model")
            if model then
                onMaybeBoard(model)
            end
        end
    end)

    local watchedPlot: Instance? = nil
    local function watchPlot(plot: Instance?)
        if not plot or plot == watchedPlot or not _trove then
            return
        end
        watchedPlot = plot
        _trove:Connect(plot.ChildAdded, onMaybeBoard)
    end
    watchPlot(BaseLayout.getLocal() or BaseLayout.getPrimary())

    local localPlayer = Players.LocalPlayer
    _trove:Connect(
        localPlayer:GetAttributeChangedSignal(BaseLayout.PLAYER_ATTR_BASE_NAME),
        function()
            table.clear(_boards)
            table.clear(_boundModels)
            watchedPlot = nil
            watchPlot(BaseLayout.getLocal() or BaseLayout.getPrimary())
            discoverBoards()
            refreshAll()
        end
    )

    -- Streaming: Base / boards may arrive after boot / claim.
    task.spawn(function()
        for _ = 1, 40 do
            if not _trove then
                return
            end
            if #_boards >= #WorldUpgradeConfig.Boards then
                return
            end
            watchPlot(BaseLayout.getLocal() or BaseLayout.getPrimary())
            discoverBoards()
            task.wait(0.5)
        end
    end)
end

function WorldUpgradeBoards.stop()
    if _trove then
        _trove:Destroy()
        _trove = nil
    end
    table.clear(_boards)
    table.clear(_boundModels)
end

return WorldUpgradeBoards
