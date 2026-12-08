--!strict
-- World +N$ float over a pen hero each income tick.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local WorldBillboard = require(script.Parent.WorldBillboard)

local PenIncomePop = {}

local POP_NAME = "PenIncomePop"
local RISE_STUDS = 2.2
local DURATION = 0.85

local function heroAdornee(hero: Model): BasePart?
    if hero.PrimaryPart and hero.PrimaryPart.Parent then
        return hero.PrimaryPart
    end
    for _, d in hero:GetDescendants() do
        if d:IsA("BasePart") then
            return d
        end
    end
    return nil
end

local function startOffsetY(hero: Model, adornee: BasePart): number
    local ok, topY = pcall(function()
        local cf, size = hero:GetBoundingBox()
        return cf.Position.Y + size.Y * 0.15
    end)
    if ok and typeof(topY) == "number" then
        return math.max((topY :: number) - adornee.Position.Y, 0) + 0.4
    end
    return 4
end

--- Float `+8$` above the hero (amount = that hero's $/s for the tick).
function PenIncomePop.play(hero: Model, amount: number)
    local coins = math.floor(amount + 0.5)
    if coins <= 0 then
        return
    end
    local adornee = heroAdornee(hero)
    if not adornee then
        return
    end

    local bb = Instance.new("BillboardGui")
    bb.Name = POP_NAME
    bb.Adornee = adornee
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.Size = UDim2.fromOffset(250, 80)
    bb.StudsOffset = Vector3.new((math.random() - 0.5) * 0.6, startOffsetY(hero, adornee), 0)
    bb.MaxDistance = 40
    bb.Parent = hero

    local label = Instance.new("TextLabel")
    label.Name = "Amount"
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.FredokaOne
    label.TextSize = 28
    label.TextColor3 = Color3.fromRGB(80, 255, 80)
    label.TextStrokeColor3 = Color3.new(0, 0, 0)
    label.TextStrokeTransparency = 0
    local body = if coins >= 1000
        then (WorldBillboard.shortMoney(coins):gsub("^%$", ""))
        else tostring(coins)
    label.Text = `+{body}$`
    label.Parent = bb

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.new(0, 0, 0)
    stroke.Thickness = 2
    stroke.Parent = label

    local start = bb.StudsOffset
    local goal = start + Vector3.new(0, RISE_STUDS, 0)
    local info = TweenInfo.new(DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(bb, info, { StudsOffset = goal }):Play()
    TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
    TweenService:Create(stroke, info, { Transparency = 1 }):Play()
    Debris:AddItem(bb, DURATION + 0.05)
end

return PenIncomePop
