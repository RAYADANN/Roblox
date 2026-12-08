--!strict
-- "+$1,250"-style gain number (SAP / Steal An Egg "+33.8" pops): pops in 0 -> 1.3 -> 1,
-- rises `rise` units with an ease-out and fades over the last 40 % of `life`.
-- Mount with a new `key` per gain to replay.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local e = React.createElement

export type Props = {
    text: string,
    role: string?,
    gradient: { Color3 }?,
    Position: UDim2,
    rise: number?,
    life: number?,
    width: number?,
    ZIndex: number?,
}

return function(p: Props)
    local life = p.life or 0.9
    local rise = p.rise or 34
    local pop = Motion.useAppear(0, T.Motion.seq.reveal)
    local t, anim = Motion.useValue(0)
    React.useEffect(function()
        anim.to(1, life, "outCubic")
    end, {})
    local role = T.TextRole[p.role or "price"]
    local w = p.width or 220
    return e("CanvasGroup", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(w, role.size + 16),
        Position = t:map(function(v: number)
            return p.Position + UDim2.fromOffset(0, -rise * v)
        end),
        GroupTransparency = t:map(function(v: number)
            return math.clamp((v - 0.6) / 0.4, 0, 1)
        end),
        ZIndex = p.ZIndex or 20,
    }, {
        S = e("UIScale", { Scale = pop }),
        L = e(StrokeText, {
            text = p.text,
            role = p.role or "price",
            gradient = p.gradient or T.Grad.cash,
            optical = true,
        }),
    })
end
