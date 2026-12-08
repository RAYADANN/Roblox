--!strict
-- Edit-mode preview of the V2 layer (screenshots / layout checks without Play; images are
-- dev EditableImages, which work in Edit even when "Allow Mesh / Image APIs" is off).
-- Uses the real ClientStore's initial state (caseShop, zones from the config) + a demo
-- patch, a fake store and no-op actions.
--
--   local c = game.ReplicatedStorage.UI:Clone(); c.Parent = Instance.new("Folder")
--   local h = require(c.v2.Preview).mount(game.StarterGui, { window = "CaseShop" })
--   h.update({ window = "Index", patch = { phase = "Flying" } }) ; h.unmount()
-- ALWAYS unmount before saving / Play. (The game itself mounts V2 through ui/init -> App.)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local AppV2 = require(script.Parent.AppV2)
local Images = require(script.Parent.Images)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)
local StoreContext = require(script.Parent.Parent.store.StoreContext)

local Preview = {}

-- Demo player: mid-game (Forest reached, a few finds, LUCKY bars partly filled).
local DEMO: { [string]: any } = {
    phase = "Hub",
    coins = 48250,
    bestDepth = 1240,
    rebirths = 0,
    rebirthCost = 150000,
    rebirthZoneReached = false,
    rebirthMult = 1,
    indexCount = 9,
    indexTotal = 42,
    indexMult = 1.18,
    discovered = {
        "ShoppingCart",
        "WheelbarrowRacer",
        "TrashBinKart",
        "LawnMower",
        "GolfCart",
        "GoKart",
        "PizzaScooter",
        "PoliceCruiser",
        "OldTaxi",
    },
    luckyCounters = {
        JunkCrate = 5,
        Toolbox = 11,
        GarageVault = 3,
        NitroEngine = 0,
        GoldenTrophy = 2,
    },
    cashRegister = 1820,
    incomePerSec = 14,
    registerAt = 0,
    rarePulls = {},
    rarestPull = {
        userId = 1,
        playerName = "DigMaster3000",
        vehicleId = "BigRed07",
        displayName = "Big Red 07",
        rarity = "Legendary",
        mutation = "Gold",
        caseTier = "CrystalCore",
        chanceOneIn = 4312,
    },
    slots = {},
    vehicles = {},
    weeklyShop = { week = 1, endsAt = 0, offers = { {} } },
}

-- Monetization demo (coder-monetization §4 shapes): a day-3 streak, 12 min played, the
-- Starter Pack window open; catalogue items shown as configured (ids set) so prices show.
local function monetDemo(s: { [string]: any })
    local now = workspace:GetServerTimeNow()
    local cat = {}
    for _, it in s.shopCatalog or {} do
        local c = table.clone(it)
        c.configured = true
        table.insert(cat, c)
    end
    s.shopCatalog = cat
    local shop = table.clone(s.shop or {})
    shop.loaded = true
    shop.nextGateCash = 1200
    shop.cashPacks = { CashPackS = 360, CashPackM = 1200, CashPackL = 2640, CashPackXL = 5760 }
    shop.packs = { StarterPack = now + 47 * 3600 + 12 * 60 }
    shop.passes = { PassAutoCollect = true }
    s.shop = shop
    local function cash(n: number)
        return { kind = "Cash", amount = n, minutes = 0 }
    end
    s.daily = {
        day = 3,
        streak = 3,
        claimable = true,
        firstCycle = true,
        nextResetAt = now + 5 * 3600,
        days = {
            { cash(360) },
            { { kind = "X2Cash", amount = 0, minutes = 15 } },
            { cash(720) },
            { { kind = "OwnCase", amount = 1, minutes = 0, id = "Toolbox" } },
            { cash(1200), { kind = "OpenNow", amount = 0, minutes = 15 } },
            {
                { kind = "X2Cash", amount = 0, minutes = 30 },
                { kind = "Cosmetic", amount = 1, minutes = 0, id = "DailySpark" },
            },
            { { kind = "GoldenTrophy", amount = 1, minutes = 0 } },
        },
    }
    local gl = {}
    for i, m in { 3, 6, 10, 15, 20, 30, 45, 60 } do
        local r = ({
            cash(120),
            { kind = "X2Cash", amount = 0, minutes = 5 },
            cash(240),
            { kind = "OpenNow", amount = 0, minutes = 5 },
            cash(360),
            { kind = "X2Cash", amount = 0, minutes = 10 },
            cash(600),
            { kind = "OwnCase", amount = 1, minutes = 0 },
        })[i]
        table.insert(gl, { minutes = m, reward = r })
    end
    s.gifts = {
        seconds = 12 * 60 + 30,
        at = now,
        resetAt = now + 9 * 3600,
        claimed = { true, true },
        list = gl,
    }
    s.group = {
        groupId = 1,
        claimed = false,
        rewards = {
            { kind = "X2Cash", amount = 0, minutes = 30 },
            { kind = "Cosmetic", amount = 1, minutes = 0, id = "CrewTrail" },
        },
    }
end

local function baseState(): { [string]: any }
    local ok, store = pcall(function()
        -- require a fresh copy: Studio caches modules per instance between command runs
        local client = (StarterPlayer.StarterPlayerScripts:FindFirstChild("client") :: any):Clone()
        client.Parent = Instance.new("Folder")
        return require(client.state.ClientStore)
    end)
    local s: { [string]: any } = if ok and store then table.clone(store.get()) else {}
    for k, v in DEMO do
        s[k] = v
    end
    monetDemo(s)
    return s
end

function Preview.mount(parent: Instance, opts: { [string]: any }?)
    Images.preload()
    require(script.Parent.Motion).freezeAt = opts and opts.freezeAt or nil
    local old = parent:FindFirstChild("_UIStyleV2")
    if old then
        old:Destroy()
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = "_UIStyleV2"
    gui.ResetOnSpawn = false
    gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 20
    gui.Parent = parent
    local root = ReactRoblox.createRoot(gui)
    local state = baseState()
    local listeners: { (any) -> () } = {}
    local store = {
        get = function()
            return state
        end,
        subscribe = function(fn: (any) -> ())
            table.insert(listeners, fn)
            return function()
                local i = table.find(listeners, fn)
                if i then
                    table.remove(listeners, i)
                end
            end
        end,
    }
    local noop = function() end
    local actions = setmetatable({}, {
        __index = function()
            return noop
        end,
    })
    local current = opts or {}
    local function render()
        if current.patch then
            local nextState = table.clone(state)
            for k, v in current.patch do
                nextState[k] = v
            end
            state = nextState
            for _, fn in listeners do
                fn(state)
            end
        end
        root:render(React.createElement(StoreContext.Context.Provider, {
            value = { store = store, actions = actions },
        }, {
            App = React.createElement(AppV2, {
                window = current.window,
                shopTab = current.shopTab,
                focusCase = current.focusCase,
                forceHover = current.forceHover,
                aspect = current.aspect,
                onOpen = noop,
                onClose = noop,
                onRevealClose = noop,
                onNeedRideGet = noop,
                onAgain = noop,
            }),
        }))
    end
    render()
    return {
        gui = gui,
        update = function(o: { [string]: any })
            current = o
            render()
        end,
        unmount = function()
            root:unmount()
            gui:Destroy()
        end,
    }
end

return Preview
