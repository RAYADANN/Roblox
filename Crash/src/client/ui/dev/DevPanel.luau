--!strict
-- ТОЛЬКО STUDIO: панель отладки UI. Переключает реальный ClientStore ↔ мок (mock/MockStore),
-- ставит пресеты экранов и прогоняет демо-заход. В опубликованной игре не создаётся.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.components.Button)
local MockStore = require(script.Parent.Parent.mock.MockStore)
local React = require(ReplicatedStorage.Packages.React)
local Theme = require(script.Parent.Parent.theme.Theme)

local e = React.createElement

export type Props = {
    useMock: boolean,
    onToggleMock: () -> (),
    onPreset: (name: string) -> (),
    onDemo: () -> (),
}

local W = 150

local function DevPanel(props: Props)
    local open, setOpen = React.useState(false)
    local kids: { [string]: any } = {
        List = e("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 4),
        }),
        Toggle = e(Button, {
            layoutOrder = 0,
            variant = "secondary",
            textSize = "small",
            size = UDim2.fromOffset(W, Theme.TouchMin),
            text = if open then "DEV UI (hide)" else "DEV UI",
            onActivate = function()
                setOpen(not open)
            end,
        }),
    }
    if open then
        kids.Mock = e(Button, {
            layoutOrder = 1,
            textSize = "small",
            size = UDim2.fromOffset(W, Theme.TouchMin),
            selected = props.useMock,
            text = if props.useMock then "Mock: ON" else "Mock: off",
            onActivate = props.onToggleMock,
        })
        if props.useMock then
            kids.Demo = e(Button, {
                layoutOrder = 3,
                textSize = "small",
                size = UDim2.fromOffset(W, Theme.TouchMin),
                text = "Demo run",
                onActivate = props.onDemo,
            })
            for i, name in MockStore.Presets do
                kids["P" .. i] = e(Button, {
                    layoutOrder = 10 + i,
                    variant = "secondary",
                    textSize = "small",
                    size = UDim2.fromOffset(W, Theme.TouchMin),
                    text = name,
                    onActivate = function()
                        props.onPreset(name)
                    end,
                })
            end
        end
    end
    return e("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        -- Слева по центру (между кошельком и джойстиком). Только Studio.
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, Theme.Space.xs, 0.5, 0),
        Size = UDim2.new(
            0,
            W + 12,
            if open then 0.8 else 0,
            if open then 0 else Theme.TouchMin + 4
        ),
        CanvasSize = UDim2.fromScale(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 6,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
    }, kids)
end

return DevPanel
