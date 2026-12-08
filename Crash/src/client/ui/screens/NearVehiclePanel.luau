--!strict
-- Решение Даниила (этап 2): игрок подходит к своей машине в гараже → внизу экрана по центру
-- две крупные кнопки: «Улучшить — цена» → upgradeVehicle(uid) и «Продать — цена» (через окно
-- подтверждения). Над кнопками — название машины и уровень.
-- Какая машина: state.nearVehicle (contracts §15) — кодер ставит по ProximityPrompt «Машина» на своей
-- машине (только владелец, не витрина) и сам снимает при отходе, продаже, старте захода.
-- Крестик → closeVehicleMenu().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.components.Button)
local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useMotor = require(script.Parent.Parent.hooks.useMotor)

local e = React.createElement

local function NearVehiclePanel(props: { hidden: boolean?, onSell: (uid: string) -> () })
    local actions = StoreContext.useActions()
    local st = StoreContext.useSelector(function(s: Types.State)
        return { near = s.nearVehicle, vehicles = s.vehicles, coins = s.coins, phase = s.phase }
    end)
    local uid = st.near
    local v: Types.OwnedVehicle? = nil
    for _, x in st.vehicles do
        if x.uid == uid then
            v = x
        end
    end
    local appear, motor = useMotor(0)
    React.useEffect(function()
        if v then
            motor:instant(0.8)
            motor:spring(1, 6, 0.7)
        end
    end, { uid })

    if not v or props.hidden then
        return nil
    end
    local veh = v :: Types.OwnedVehicle
    local lang = Locale.get()
    local maxed = veh.level >= veh.maxLevel or veh.upgradeCost == nil
    local cost = veh.upgradeCost or 0
    local BTN_W = 300
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -Theme.Space.s),
        Size = UDim2.fromOffset(2 * BTN_W + Theme.Space.s, 2 * Theme.TouchMin + Theme.Space.xs),
    }, {
        Scale = e("UIScale", { Scale = appear }),
        -- Верхний ряд: название слева от крестика (крестик над «Продать», не у кнопки прыжка Roblox)
        Title = e(Text, {
            size = "body",
            yAlign = Enum.TextYAlignment.Center,
            boxSize = UDim2.new(1, -(Theme.TouchMin + Theme.Space.s), 0, Theme.TouchMin),
            text = Locale.vehicleName(veh)
                .. " · "
                .. Locale.t("gar_level", { lvl = veh.level, max = veh.maxLevel }),
        }),
        Upgrade = e(Button, {
            textSize = "h2",
            anchor = Vector2.new(0, 1),
            position = UDim2.fromScale(0, 1),
            size = UDim2.fromOffset(BTN_W, Theme.TouchMin),
            disabled = maxed or st.coins < cost,
            text = if maxed
                then Locale.t("veh_maxed")
                else Locale.t("near_upgrade", { price = Format.int(cost, lang) }),
            onActivate = function()
                actions.upgradeVehicle(veh.uid)
            end,
        }),
        Close = e(Button, {
            text = "X",
            variant = "secondary",
            textSize = "h2",
            anchor = Vector2.new(1, 0),
            position = UDim2.fromScale(1, 0),
            size = UDim2.fromOffset(Theme.TouchMin, Theme.TouchMin),
            onActivate = function()
                actions.closeVehicleMenu()
            end,
        }),
        Sell = e(Button, {
            textSize = "h2",
            variant = "secondary",
            anchor = Vector2.new(1, 1),
            position = UDim2.fromScale(1, 1),
            size = UDim2.fromOffset(BTN_W, Theme.TouchMin),
            text = Locale.t("veh_sell", { price = Format.int(veh.sellPrice or 0, lang) }),
            onActivate = function()
                props.onSell(veh.uid)
            end,
        }),
    })
end

return NearVehiclePanel
