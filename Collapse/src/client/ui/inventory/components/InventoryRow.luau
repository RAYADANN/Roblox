--!strict
-- One equipped row = StarterGui.Main.Inventory.Item.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Formatters = require(script.Parent.Parent.Parent.util.Formatters)
local IndexHeroViewport = require(script.Parent.Parent.Parent.index.components.IndexHeroViewport)
local IndexShineStrokeText =
    require(script.Parent.Parent.Parent.index.components.IndexShineStrokeText)
local InventoryImageButton = require(script.Parent.InventoryImageButton)
local SG = require(script.Parent.Parent.layout)
local StrokeText = require(script.Parent.Parent.Parent.shop.components.StrokeText)
local assets = require(script.Parent.Parent.assets)
local hudTokens = require(script.Parent.Parent.Parent.hud.tokens)
local tokens = require(script.Parent.Parent.tokens)
local types = require(script.Parent.Parent.types)

export type Props = {
    item: types.InventoryItem,
    layoutOrder: number,
    size: UDim2,
    onUnequip: (uid: string) -> (),
}

local function InventoryRow(props: Props): React.Node
    local item = props.item
    local R = SG.row
    local showHero = typeof(item.heroId) == "string" and item.heroId ~= ""
    local rarity = item.rarity or "Common"
    local mutationKey = if item.mutations and #item.mutations > 0 then item.mutations[1] else nil
    local income = `({Formatters.money(item.incomePerSec)}/s)`

    return React.createElement("Frame", {
        Size = props.size,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = props.layoutOrder,
        ZIndex = 2,
    }, {
        Stroke = React.createElement("UIStroke", {
            Color = tokens.titleShadow,
            Thickness = tokens.strokeCard,
            StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
        }),
        Bg = React.createElement("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Image = assets.rowBg,
            ScaleType = Enum.ScaleType.Stretch,
            ZIndex = 1,
        }),
        Hero = if showHero
            then React.createElement(IndexHeroViewport, {
                heroId = item.heroId :: string,
                rarity = string.lower(rarity),
                mutations = item.mutations,
                fullColor = true,
                fill = R.icon.fill,
                size = R.icon.size,
                position = R.icon.pos,
                anchorPoint = R.icon.anchor,
                zIndex = 2,
            })
            else nil,
        Name = React.createElement("Frame", {
            Size = R.name.size,
            Position = R.name.pos,
            AnchorPoint = R.name.anchor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 3,
        }, {
            List = React.createElement("UIListLayout", {
                FillDirection = Enum.FillDirection.Vertical,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 0),
            }),
            Label = React.createElement(IndexShineStrokeText, {
                text = item.name,
                shineKind = if mutationKey then "mutation" else "rarity",
                shineKey = mutationKey or rarity,
                strokeThickness = tokens.strokeText,
                size = UDim2.fromScale(1, 0.55),
                layoutOrder = 1,
                zIndex = 3,
            }),
            Income = React.createElement(StrokeText, {
                text = income,
                color = hudTokens.titleWhite,
                strokeColor = hudTokens.moneyStroke,
                strokeThickness = hudTokens.strokeMoney,
                size = UDim2.fromScale(1, 0.4),
                layoutOrder = 2,
                zIndex = 3,
                gradient = {
                    color = hudTokens.moneyGradient,
                    rotation = 90,
                },
            }),
        }),
        Unequip = React.createElement(InventoryImageButton, {
            image = assets.unequip,
            text = "Unequip",
            size = R.unequip.size,
            position = R.unequip.pos,
            anchorPoint = R.unequip.anchor,
            labelY = R.unequip.labelY,
            zIndex = 3,
            onActivated = function()
                props.onUnequip(item.uid)
            end,
        }),
    })
end

return InventoryRow
