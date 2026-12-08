--!strict
-- World nameplate above each claimed Base: avatar headshot + owner name.
-- State from server attributes (OwnerUserId / OwnerName); all clients render all plots.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] Packages missing")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)

local BaseOwnerBillboards = {}

local BILLBOARD_NAME = "BaseOwnerBillboard"
local STUD_OFFSET_Y = 22
local MAX_DISTANCE = 280

local _trove: any = nil
local _lastKey: { [Instance]: string } = {}

local function padOf(base: Instance): BasePart?
    local pad = base:FindFirstChild("Base")
    if pad and pad:IsA("BasePart") then
        return pad
    end
    return nil
end

local function headshotUrl(userId: number): string
    return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId)
end

local function resolveDisplayName(userId: number, attrName: string?): string
    local player = Players:GetPlayerByUserId(userId)
    if player then
        local dn = player.DisplayName
        if typeof(dn) == "string" and dn ~= "" then
            return dn
        end
        return player.Name
    end
    if typeof(attrName) == "string" and attrName ~= "" then
        return attrName
    end
    return "Player"
end

local function ensureBillboard(pad: BasePart): BillboardGui
    local existing = pad:FindFirstChild(BILLBOARD_NAME)
    if existing and existing:IsA("BillboardGui") then
        return existing
    end
    if existing then
        existing:Destroy()
    end

    local bb = Instance.new("BillboardGui")
    bb.Name = BILLBOARD_NAME
    bb.Adornee = pad
    bb.Size = UDim2.fromOffset(220, 56)
    bb.StudsOffset = Vector3.new(0, STUD_OFFSET_Y, 0)
    bb.MaxDistance = MAX_DISTANCE
    bb.AlwaysOnTop = false
    bb.LightInfluence = 0
    bb.Enabled = false
    bb.Parent = pad

    local root = Instance.new("Frame")
    root.Name = "Root"
    root.Size = UDim2.fromScale(1, 1)
    root.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
    root.BackgroundTransparency = 0.35
    root.BorderSizePixel = 0
    root.Parent = bb

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0.35, 0)
    corner.Parent = root

    local padUi = Instance.new("UIPadding")
    padUi.PaddingLeft = UDim.new(0.04, 0)
    padUi.PaddingRight = UDim.new(0.06, 0)
    padUi.PaddingTop = UDim.new(0.08, 0)
    padUi.PaddingBottom = UDim.new(0.08, 0)
    padUi.Parent = root

    local list = Instance.new("UIListLayout")
    list.FillDirection = Enum.FillDirection.Horizontal
    list.HorizontalAlignment = Enum.HorizontalAlignment.Left
    list.VerticalAlignment = Enum.VerticalAlignment.Center
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0.04, 0)
    list.Parent = root

    local icon = Instance.new("ImageLabel")
    icon.Name = "Icon"
    icon.Size = UDim2.fromScale(0.22, 1)
    icon.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    icon.BackgroundTransparency = 0.2
    icon.BorderSizePixel = 0
    icon.ScaleType = Enum.ScaleType.Crop
    icon.LayoutOrder = 1
    icon.Parent = root

    local iconCorner = Instance.new("UICorner")
    iconCorner.CornerRadius = UDim.new(1, 0)
    iconCorner.Parent = icon

    local aspect = Instance.new("UIAspectRatioConstraint")
    aspect.AspectRatio = 1
    aspect.DominantAxis = Enum.DominantAxis.Height
    aspect.Parent = icon

    local name = Instance.new("TextLabel")
    name.Name = "Name"
    name.Size = UDim2.fromScale(0.72, 1)
    name.BackgroundTransparency = 1
    name.BorderSizePixel = 0
    name.Font = Enum.Font.FredokaOne
    name.TextScaled = true
    name.TextColor3 = Color3.fromRGB(255, 255, 255)
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextYAlignment = Enum.TextYAlignment.Center
    name.Text = ""
    name.LayoutOrder = 2
    name.Parent = root

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.5
    stroke.Color = Color3.fromRGB(0, 0, 0)
    stroke.Parent = name

    return bb
end

local function applyOwner(base: Instance)
    local pad = padOf(base)
    if not pad then
        return
    end
    local bb = ensureBillboard(pad)
    local userId = BaseLayout.getOwnerUserId(base)
    local attrName = base:GetAttribute(BaseLayout.ATTR_OWNER_NAME)
    local nameAttr = if typeof(attrName) == "string" then attrName else nil

    if typeof(userId) ~= "number" or userId <= 0 then
        bb.Enabled = false
        _lastKey[base] = ""
        return
    end

    local displayName = resolveDisplayName(userId, nameAttr)
    local key = `{userId}|{displayName}`
    if _lastKey[base] == key and bb.Enabled then
        return
    end
    _lastKey[base] = key

    local root = bb:FindFirstChild("Root")
    local icon = if root then root:FindFirstChild("Icon") else nil
    local nameLabel = if root then root:FindFirstChild("Name") else nil
    if icon and icon:IsA("ImageLabel") then
        icon.Image = headshotUrl(userId)
    end
    if nameLabel and nameLabel:IsA("TextLabel") then
        nameLabel.Text = displayName
    end
    bb.Enabled = true
end

local function bindBase(base: Instance)
    applyOwner(base)
    _trove:Connect(base:GetAttributeChangedSignal(BaseLayout.ATTR_OWNER_USER_ID), function()
        applyOwner(base)
    end)
    _trove:Connect(base:GetAttributeChangedSignal(BaseLayout.ATTR_OWNER_NAME), function()
        applyOwner(base)
    end)
end

function BaseOwnerBillboards.start()
    if _trove then
        _trove:Destroy()
    end
    _trove = Trove.new()
    table.clear(_lastKey)

    for _, base in BaseLayout.getAll() do
        bindBase(base)
    end

    -- DisplayName may load after PlayerAdded; refresh when players join.
    _trove:Connect(Players.PlayerAdded, function()
        for _, base in BaseLayout.getAll() do
            applyOwner(base)
        end
    end)
    _trove:Connect(Players.PlayerRemoving, function()
        task.defer(function()
            for _, base in BaseLayout.getAll() do
                applyOwner(base)
            end
        end)
    end)
end

function BaseOwnerBillboards.stop()
    if _trove then
        _trove:Destroy()
        _trove = nil
    end
    table.clear(_lastKey)
end

return BaseOwnerBillboards
