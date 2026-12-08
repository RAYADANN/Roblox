--!strict
-- Keep GameAssets.BillboardGui labels in sync on planted eggs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local EggConfig = require(ReplicatedStorage.shared.data.EggConfig)
local EggPlaceLogic = require(ReplicatedStorage.shared.util.EggPlaceLogic)
local SoundManager = require(script.Parent.SoundManager)
local WorldBillboard = require(script.Parent.WorldBillboard)

local EggBillboards = {}

local _trove: any = nil
local _lastKey: { [Instance]: string } = {}
--- Last egg_ready play clock per grown owned egg (repeat every READY_SOUND_SEC).
local _readyLastAt: { [Instance]: number } = {}
local READY_SOUND_SEC = 3

local function folder(): Folder?
    return BaseLayout.findRuntimeFolder("PlantedEggs")
end

local function eggAdornee(egg: Instance): BasePart?
    if egg:IsA("BasePart") then
        return egg
    end
    if egg:IsA("Model") then
        if egg.PrimaryPart and egg.PrimaryPart.Parent then
            return egg.PrimaryPart
        end
        for _, d in egg:GetDescendants() do
            if d:IsA("BasePart") then
                return d
            end
        end
    end
    return nil
end

--- Studs above the adornee so the label sits just over the mesh top (grows with ScaleTo).
local function billboardOffsetY(egg: Instance, adornee: BasePart): number
    local pad = EggConfig.BillboardStudsOffsetY
    if egg:IsA("Model") then
        local ok, topY = pcall(function()
            local cf, size = egg:GetBoundingBox()
            return cf.Position.Y + size.Y * 0.5
        end)
        if ok and typeof(topY) == "number" then
            return math.max((topY :: number) - adornee.Position.Y, 0) + pad
        end
    elseif egg:IsA("BasePart") then
        return egg.Size.Y * 0.5 + pad
    end
    return pad
end

local function eggDisplayName(egg: Instance): string
    local zoneName = egg:GetAttribute("ZoneName")
    if typeof(zoneName) == "string" and zoneName ~= "" then
        return `{zoneName} Egg`
    end
    local zoneIndex = egg:GetAttribute("ZoneIndex")
    local zone = if typeof(zoneIndex) == "number" then zoneIndex else 1
    return `Zone {zone} Egg`
end

local function ensureBillboard(egg: Instance): (BillboardGui?, BasePart?)
    local name = EggConfig.BillboardName
    local existing = egg:FindFirstChild(name, true)
    if existing and existing:IsA("BillboardGui") then
        local adornee = existing.Adornee
        if adornee and adornee:IsA("BasePart") then
            return existing, adornee
        end
        local fallback = eggAdornee(egg)
        if fallback then
            existing.Adornee = fallback
            return existing, fallback
        end
        return existing, nil
    end
    local adornee = eggAdornee(egg)
    if not adornee then
        return nil, nil
    end
    return WorldBillboard.attach(adornee, name), adornee
end

local function updateEgg(egg: Instance, now: number)
    if egg:GetAttribute("Carried") == true then
        return
    end
    local bb, adornee = ensureBillboard(egg)
    if not bb or not adornee then
        return
    end
    local grown = egg:GetAttribute("Grown") == true
    local endsAt = egg:GetAttribute("GrowEndsAt")
    local remaining = 0
    if typeof(endsAt) == "number" then
        remaining = endsAt - now
    end
    local price = EggPlaceLogic.billboardPriceText(remaining, grown)
    local displayName = eggDisplayName(egg)
    -- Adornee = PrimaryPart (mesh), not the Model. Offset = top of AABB − part.Y + pad.
    local offsetY = billboardOffsetY(egg, adornee)
    bb.StudsOffset = Vector3.new(0, offsetY, 0)

    local key = `{displayName}|{price}|{string.format("%.2f", offsetY)}`
    if _lastKey[egg] == key then
        return
    end
    _lastKey[egg] = key
    WorldBillboard.set(bb, {
        displayName = displayName,
        rarity = nil,
        mutationText = nil,
        priceText = price,
    })
end

local function playReadyIfOwned(egg: Instance, nowClock: number)
    if egg:GetAttribute("Grown") ~= true then
        _readyLastAt[egg] = nil
        return
    end
    local owner = egg:GetAttribute("OwnerUserId")
    local localPlayer = Players.LocalPlayer
    if localPlayer == nil or owner ~= localPlayer.UserId then
        return
    end
    local last = _readyLastAt[egg]
    if last ~= nil and (nowClock - last) < READY_SOUND_SEC then
        return
    end
    _readyLastAt[egg] = nowClock
    SoundManager.play("egg_ready")
end

function EggBillboards.start()
    if _trove then
        _trove:Destroy()
    end
    _trove = Trove.new()
    table.clear(_lastKey)
    table.clear(_readyLastAt)

    _trove:Connect(RunService.Heartbeat, function()
        local planted = folder()
        if not planted then
            return
        end
        local now = Workspace:GetServerTimeNow()
        local clock = os.clock()
        for _, child in planted:GetChildren() do
            if child:IsA("Model") or child:IsA("BasePart") then
                updateEgg(child, now)
                playReadyIfOwned(child, clock)
            end
        end
        for egg, _ in _readyLastAt do
            if not egg.Parent then
                _readyLastAt[egg] = nil
            end
        end
    end)
end

function EggBillboards.stop()
    if _trove then
        _trove:Destroy()
        _trove = nil
    end
    table.clear(_lastKey)
    table.clear(_readyLastAt)
end

return EggBillboards
