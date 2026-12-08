--!strict
-- Оверлей открытия кейса — СЕРЫЙ, без катсцены (катсцену выберет Даниил, GDD 7.2).
-- Показывает название машины, редкость, мутацию. Появляется, когда меняется state.lastOpened.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.components.Button)
local Locale = require(script.Parent.Parent.i18n.Locale)
local Modal = require(script.Parent.Parent.components.Modal)
local RarityTag = require(script.Parent.Parent.components.RarityTag)
local React = require(ReplicatedStorage.Packages.React)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useMotor = require(script.Parent.Parent.hooks.useMotor)

local e = React.createElement

local function CaseOpenOverlay(props: { vehicle: Types.OwnedVehicle, onClose: () -> () })
    local v = props.vehicle
    local pop, motor = useMotor(0.6)
    React.useEffect(function()
        motor:spring(1, 4, 0.5)
    end, { v.uid })

    return e(Modal, {
        title = Locale.t("open_title"),
        width = 600,
        height = 460,
        footer = {
            Ok = e(Button, {
                text = Locale.t("open_ok"),
                textSize = "h2",
                size = UDim2.fromOffset(280, Theme.TouchMin),
                onActivate = props.onClose,
            }),
        },
    }, {
        List = e("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, Theme.Space.s),
        }),
        Title = e("Frame", {
            LayoutOrder = 1,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Theme.Text.hero + 8),
        }, {
            Scale = e("UIScale", { Scale = pop }),
            Label = e(Text, { size = "hero", text = Locale.vehicleName(v) }),
        }),
        Rarity = e(RarityTag, { layoutOrder = 2, rarity = v.rarity, size = "h2" }),
        Mutation = v.mutation ~= "None" and e(Text, {
            layoutOrder = 3,
            size = "h2",
            color = Theme.Color.ok,
            text = Locale.t("veh_mutation") .. ": " .. Locale.t("mutation_" .. v.mutation),
        }) or nil,
    })
end

return CaseOpenOverlay
