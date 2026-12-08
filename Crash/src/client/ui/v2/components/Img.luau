--!strict
-- ImageLabel fed from Images (asset id or dev EditableImage).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Images = require(script.Parent.Parent.Images)
local React = require(ReplicatedStorage.Packages.React)
local Util = require(script.Parent.Parent.Util)

return function(props: { [string]: any })
    local name = props.image
    local p = Util.merge({ BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit }, props)
    p.image = nil
    p.children = nil
    for k, v in Images.props(name) do
        p[k] = v
    end
    return React.createElement("ImageLabel", p, props.children)
end
