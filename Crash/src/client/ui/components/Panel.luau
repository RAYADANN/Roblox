--!strict
-- Серая панель-подложка.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)
local Theme = require(script.Parent.Parent.theme.Theme)

local e = React.createElement

export type Props = {
    size: UDim2?,
    position: UDim2?,
    anchor: Vector2?,
    autoSize: Enum.AutomaticSize?,
    padding: number?,
    color: Color3?,
    transparency: any?,
    layoutOrder: number?,
    list: ("vertical" | "horizontal")?,
    gap: number?,
    align: Enum.HorizontalAlignment?,
    vAlign: Enum.VerticalAlignment?,
    clip: boolean?,
    children: any?,
}

local function Panel(props: Props)
    local pad = props.padding or Theme.Space.s
    local kids: { [string]: any } = {
        Corner = e("UICorner", { CornerRadius = UDim.new(0, Theme.Radius) }),
        Stroke = e("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Thickness = Theme.StrokeThickness,
            Color = Theme.Color.stroke,
            Transparency = 0.4,
        }),
        Pad = e("UIPadding", {
            PaddingLeft = UDim.new(0, pad),
            PaddingRight = UDim.new(0, pad),
            PaddingTop = UDim.new(0, pad),
            PaddingBottom = UDim.new(0, pad),
        }),
    }
    if props.list then
        kids.List = e("UIListLayout", {
            FillDirection = if props.list == "horizontal"
                then Enum.FillDirection.Horizontal
                else Enum.FillDirection.Vertical,
            Padding = UDim.new(0, props.gap or Theme.Space.xs),
            SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = props.align or Enum.HorizontalAlignment.Center,
            VerticalAlignment = props.vAlign or Enum.VerticalAlignment.Center,
        })
    end
    return e("Frame", {
        BackgroundColor3 = props.color or Theme.Color.panel,
        BackgroundTransparency = props.transparency or Theme.PanelTransparency,
        Size = props.size or UDim2.fromScale(1, 1),
        Position = props.position,
        AnchorPoint = props.anchor,
        AutomaticSize = props.autoSize,
        LayoutOrder = props.layoutOrder,
        ClipsDescendants = props.clip == true,
    }, {
        Base = e(React.Fragment, nil, kids),
        Content = props.children and e(React.Fragment, nil, props.children) or nil,
    })
end

return Panel
