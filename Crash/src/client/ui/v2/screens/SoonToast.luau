--!strict
-- Small "COMING SOON" bubble for HUD buttons whose screens do not exist yet (Daily,
-- Rewards, Settings, x2 Cash). Pops under the top bar for 1.6 s; `id` changes re-trigger it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Parent.Tokens)
local useSpring = require(script.Parent.Parent.useSpring)
local e = React.createElement

return function(p: { id: number, text: string })
    local s, spring, set = useSpring(0)
    React.useEffect(function()
        if p.id == 0 then
            return
        end
        set(0.5)
        spring(1, 4, 0.5)
        local th = task.delay(1.6, function()
            spring(0, 5, 1)
        end)
        return function()
            task.cancel(th)
        end
    end, { p.id })
    if p.id == 0 then
        return nil
    end
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, T.Toast.y),
        Size = UDim2.fromOffset(10, 10),
        ZIndex = 70,
    }, {
        S = e("UIScale", { Scale = s }),
        P = e(Pill.Component, {
            text = p.text,
            role = "price",
            colors = { T.Color.plateTop, T.Color.plateBottom },
            textGradient = T.Grad.gold,
            height = T.Toast.h,
            padX = T.Space.m,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
        }),
    })
end
