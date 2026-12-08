--!strict
-- «Открыта зона» (GDD 14.2): название и награда. Награды нет в контракте (запрос кодеру) —
-- строка награды показывается, только если поле reward появится.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.components.Button)
local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local Modal = require(script.Parent.Parent.components.Modal)
local React = require(ReplicatedStorage.Packages.React)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useMotor = require(script.Parent.Parent.hooks.useMotor)

local e = React.createElement

local function ZoneUnlocked(props: { zone: Types.ZoneUnlocked, onClose: () -> () })
    local z = props.zone
    local pop, motor = useMotor(0.6)
    React.useEffect(function()
        motor:spring(1, 4, 0.5)
    end, { z.zoneIndex })

    local rewards: { string } = {}
    if z.reward then
        if z.reward.coins then
            table.insert(
                rewards,
                Locale.t("zone_reward_coins", { n = Format.int(z.reward.coins, Locale.get()) })
            )
        end
        if z.reward.caseZone then
            table.insert(rewards, Locale.t("zone_reward_case", { n = z.reward.caseZone }))
        end
    end

    return e(Modal, {
        title = Locale.t("zone_title"),
        width = 640,
        height = 440,
        footer = {
            Ok = e(Button, {
                text = Locale.t("zone_ok"),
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
            Size = UDim2.new(1, 0, 0, Theme.Text.h1 + 8),
        }, {
            Scale = e("UIScale", { Scale = pop }),
            Label = e(Text, {
                size = "h1",
                text = Locale.t(
                    "zone_name",
                    { n = z.zoneIndex, name = Locale.zoneName(z.zoneName, z.zoneNameEn) }
                ),
            }),
        }),
        Reward = #rewards > 0 and e(Text, {
            layoutOrder = 2,
            size = "h2",
            color = Theme.Color.ok,
            text = Locale.t("zone_reward") .. ": " .. table.concat(rewards, ", "),
        }) or nil,
    })
end

return ZoneUnlocked
