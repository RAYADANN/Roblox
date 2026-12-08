--!strict
-- Graybox fighter: a capsule in the fighter's colour with a rarity outline (GDD 15, stage 1).
-- Used by the server (guardians, pedestals) and the client (fight staging). Replaced by real models in stage 4.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FighterDatabase = require(ReplicatedStorage.shared.data.FighterDatabase)
local theme = require(ReplicatedStorage.UI.theme)

local CapsuleFactory = {}

CapsuleFactory.BODY_HEIGHT = 4
CapsuleFactory.BODY_WIDTH = 2.6
CapsuleFactory.HEAD_SIZE = 2.4
CapsuleFactory.BIG_SCALE = 1.4
CapsuleFactory.GUARDIAN_SCALE = 1.6

local function rgb(c: { number }): Color3
    return Color3.fromRGB(c[1], c[2], c[3])
end

function CapsuleFactory.fighterColor(fighterId: string): Color3
    local def = FighterDatabase.get(fighterId)
    return if def then rgb(def.color) else theme.Colors.textSub
end

function CapsuleFactory.rarityColor(fighterId: string): Color3
    local def = FighterDatabase.get(fighterId)
    return if def then theme.Rarity[def.rarity] else theme.Colors.textSub
end

local function part(name: string, shape: Enum.PartType, size: Vector3, color: Color3): Part
    local p = Instance.new("Part")
    p.Name = name
    p.Shape = shape
    p.Size = size
    p.Color = color
    p.Material = Enum.Material.SmoothPlastic
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CastShadow = true
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    return p
end

export type Options = {
    scale: number?,
    label: string?,
    sublabel: string?,
    mutation: string?,
}

--- Builds an unparented Model; its pivot is at the feet. Caller sets PivotTo and Parent.
function CapsuleFactory.build(fighterId: string, opts: Options?): Model
    local o: Options = opts or {}
    local def = FighterDatabase.get(fighterId)
    local scale = (o.scale or 1) * (if def and def.big then CapsuleFactory.BIG_SCALE else 1)
    local color = CapsuleFactory.fighterColor(fighterId)
    if o.mutation == "gold" then
        color = color:Lerp(theme.Colors.gold, 0.55)
    elseif o.mutation == "shadow" then
        color = color:Lerp(Color3.new(0.1, 0.05, 0.15), 0.7)
    end

    local model = Instance.new("Model")
    model.Name = `Fighter_{fighterId}`
    model:SetAttribute("FighterId", fighterId)

    local h = CapsuleFactory.BODY_HEIGHT * scale
    local w = CapsuleFactory.BODY_WIDTH * scale
    local body = part("Body", Enum.PartType.Cylinder, Vector3.new(h, w, w), color)
    -- Cylinder axis is X; stand it up.
    body.CFrame = CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
    body.Parent = model

    local headSize = CapsuleFactory.HEAD_SIZE * scale
    local head = part(
        "Head",
        Enum.PartType.Ball,
        Vector3.one * headSize,
        color:Lerp(Color3.new(1, 1, 1), 0.25)
    )
    head.CFrame = CFrame.new(0, h + headSize * 0.4, 0)
    head.Parent = model

    -- Eyes give the capsule a facing (−Z) so fights and bows read.
    local eyes = part(
        "Eyes",
        Enum.PartType.Block,
        Vector3.new(headSize * 0.6, headSize * 0.18, 0.2),
        Color3.new(0.05, 0.05, 0.08)
    )
    eyes.CFrame = head.CFrame * CFrame.new(0, headSize * 0.08, -headSize * 0.48)
    eyes.Parent = model

    model.PrimaryPart = body
    model.WorldPivot = CFrame.new(0, 0, 0)

    local highlight = Instance.new("Highlight")
    highlight.FillTransparency = 1
    highlight.OutlineColor = CapsuleFactory.rarityColor(fighterId)
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    highlight.Parent = model

    if o.label then
        local bb = Instance.new("BillboardGui")
        bb.Name = "Label"
        bb.Size = UDim2.fromOffset(200, 50)
        bb.StudsOffsetWorldSpace = Vector3.new(0, h + headSize + 1.5, 0)
        bb.AlwaysOnTop = false
        bb.MaxDistance = 120
        bb.LightInfluence = 0
        bb.Adornee = body
        local title = Instance.new("TextLabel")
        title.Name = "Title"
        title.BackgroundTransparency = 1
        title.Size = UDim2.fromScale(1, 0.55)
        title.Font = theme.Font.heavy
        title.TextScaled = true
        title.TextColor3 = CapsuleFactory.rarityColor(fighterId)
        title.TextStrokeTransparency = 0.2
        title.Text = o.label
        title.Parent = bb
        local sub = Instance.new("TextLabel")
        sub.Name = "Sub"
        sub.BackgroundTransparency = 1
        sub.Position = UDim2.fromScale(0, 0.55)
        sub.Size = UDim2.fromScale(1, 0.45)
        sub.Font = theme.Font.title
        sub.TextScaled = true
        sub.TextColor3 = theme.Colors.white
        sub.TextStrokeTransparency = 0.3
        sub.Text = o.sublabel or ""
        sub.Parent = bb
        bb.Parent = model
    end

    return model
end

return CapsuleFactory
