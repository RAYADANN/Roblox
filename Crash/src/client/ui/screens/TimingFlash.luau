--!strict
-- Короткий результат тайминга (state.timingResult): «Идеально!» / «Хорошо», при промахе — ничего.
-- Появляется пружиной на ~1.2 с над нижней третью, центр кадра удара не закрывает.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Locale = require(script.Parent.Parent.i18n.Locale)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useMotor = require(script.Parent.Parent.hooks.useMotor)

local e = React.createElement

local SHOW_TIME = 1.2

local function TimingFlash(_props: {})
    local result = StoreContext.useSelector(function(s: Types.State)
        return s.timingResult
    end)
    local shown: string?, setShown = React.useState(nil :: string?)
    local pop, motor = useMotor(0)

    React.useEffect(function(): (() -> ())?
        if result ~= "Perfect" and result ~= "Good" then
            return nil
        end
        setShown(result)
        motor:instant(1.5)
        motor:spring(1, 5, 0.45)
        local th = task.delay(SHOW_TIME, function()
            setShown(nil)
        end)
        return function()
            task.cancel(th)
        end
    end, { result })

    if not shown then
        return nil
    end
    local perfect = shown == "Perfect"
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 1),
        -- над полоской тайминга (она внизу, ≈160 ед. высотой)
        Position = UDim2.new(0.5, 0, 1, -(Theme.Space.xl + 170)),
        Size = UDim2.fromOffset(480, Theme.Text.hero + 8),
    }, {
        Scale = e("UIScale", { Scale = pop }),
        Label = e(Text, {
            size = if perfect then "hero" else "h1",
            color = if perfect then Theme.Color.good else Theme.Color.ok,
            text = Locale.t(if perfect then "timing_perfect" else "timing_good"),
        }),
    })
end

return TimingFlash
