--!strict
-- Корень ScreenGui с UIScale: внутри — координаты макета (база 720 по высоте).
-- Размер корня = 1/scale, чтобы после UIScale он ровно занимал экран.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)

local e = React.createElement

local function ScaledRoot(props: { scale: number, children: any? })
    local s = props.scale
    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1 / s, 1 / s),
    }, {
        Scale = e("UIScale", { Scale = s }),
        Kids = props.children and e(React.Fragment, nil, props.children) or nil,
    })
end

return ScaledRoot
