--!strict
-- BillboardGui over hatched heroes in the pen (Base.HatchedHeroes).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local BrainrotDatabase = require(ReplicatedStorage.shared.data.BrainrotDatabase)
local BrainrotLogic = require(ReplicatedStorage.shared.util.BrainrotLogic)
local DisplayTextLogic = require(ReplicatedStorage.shared.util.DisplayTextLogic)
local HatchMutationLogic = require(ReplicatedStorage.shared.util.HatchMutationLogic)
local PenIncomePop = require(script.Parent.PenIncomePop)
local WorldBillboard = require(script.Parent.WorldBillboard)

local PenBillboards = {}

local BILLBOARD_NAME = "PenBillboard"
-- Extra studs above the hero AABB top (Adornee is PrimaryPart, often near feet).
local BILLBOARD_PAD_Y = -1.5
local INCOME_POP_SEC = 1

local _trove: any = nil
local _lastKey: { [Instance]: string } = {}
local _incomeAcc = 0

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

--- Studs above adornee so the label sits just over the mesh top.
local function billboardOffsetY(hero: Model, adornee: BasePart): number
    local ok, topY = pcall(function()
        local cf, size = hero:GetBoundingBox()
        return cf.Position.Y + size.Y * 0.5
    end)
    if ok and typeof(topY) == "number" then
        return math.max((topY :: number) - adornee.Position.Y, 0) + BILLBOARD_PAD_Y
    end
    return BILLBOARD_PAD_Y + 4
end

local function resolvePerSec(hero: Model): number
    local incomeAttr = hero:GetAttribute("IncomePerSec")
    local perSec = if typeof(incomeAttr) == "number" then incomeAttr else 0
    if perSec > 0 then
        return perSec
    end
    local mutAttr = hero:GetAttribute("Mutation")
    local mutation = if typeof(mutAttr) == "string" then mutAttr else "Normal"
    local baseNameAttr = hero:GetAttribute("BaseHeroName")
    local baseName = if typeof(baseNameAttr) == "string" and baseNameAttr ~= ""
        then baseNameAttr
        else hero.Name
    local entry = BrainrotLogic.findHero(BrainrotDatabase.ZoneRoster, baseName)
    local base = if entry then BrainrotLogic.baseIncomeOf(entry) else 0
    return HatchMutationLogic.incomePerSec(base, mutation)
end

local function ensureBillboard(hero: Model): (BillboardGui?, BasePart?)
    local existing = hero:FindFirstChild(BILLBOARD_NAME, true)
    if existing and existing:IsA("BillboardGui") then
        local adornee = existing.Adornee
        if adornee and adornee:IsA("BasePart") then
            return existing, adornee
        end
        local fallback = heroAdornee(hero)
        if fallback then
            existing.Adornee = fallback
            return existing, fallback
        end
        return existing, nil
    end
    local adornee = heroAdornee(hero)
    if not adornee then
        return nil, nil
    end
    return WorldBillboard.attach(adornee, BILLBOARD_NAME), adornee
end

local function updateHero(hero: Model)
    if hero:GetAttribute("Hatched") ~= true then
        return
    end
    local bb, adornee = ensureBillboard(hero)
    if not bb or not adornee then
        return
    end
    local rarityAttr = hero:GetAttribute("Rarity")
    local rarity =
        DisplayTextLogic.rarityLabel(if typeof(rarityAttr) == "string" then rarityAttr else nil)
    local mutAttr = hero:GetAttribute("Mutation")
    local mutation =
        DisplayTextLogic.mutationLabel(if typeof(mutAttr) == "string" then mutAttr else nil)
    local perSec = resolvePerSec(hero)
    local priceText = `{WorldBillboard.shortMoney(perSec)}/s`
    local mutText = if mutation ~= "Normal" and mutation ~= "" then mutation else ""
    local offsetY = billboardOffsetY(hero, adornee)
    bb.StudsOffset = Vector3.new(0, offsetY, 0)

    local key = `{hero.Name}|{rarity}|{mutText}|{priceText}|{string.format("%.2f", offsetY)}`
    if _lastKey[hero] == key then
        return
    end
    _lastKey[hero] = key
    WorldBillboard.set(bb, {
        displayName = hero.Name,
        rarity = rarity,
        mutationText = mutText,
        priceText = priceText,
    })
end

local function eachHatched(fn: (Model) -> ())
    for _, heroes in BaseLayout.findAllRuntimeFolders("HatchedHeroes") do
        for _, child in heroes:GetChildren() do
            if child:IsA("Model") then
                fn(child)
            end
        end
    end
end

local function tickIncomePops()
    local localId = Players.LocalPlayer.UserId
    eachHatched(function(hero)
        if hero:GetAttribute("Hatched") ~= true then
            return
        end
        local owner = hero:GetAttribute("OwnerUserId")
        if typeof(owner) == "number" and owner ~= localId then
            return
        end
        local perSec = resolvePerSec(hero)
        if perSec > 0 then
            PenIncomePop.play(hero, perSec)
        end
    end)
end

function PenBillboards.start()
    if _trove then
        _trove:Destroy()
    end
    _trove = Trove.new()
    table.clear(_lastKey)
    _incomeAcc = 0

    _trove:Connect(RunService.Heartbeat, function(dt)
        eachHatched(updateHero)
        _incomeAcc += dt
        if _incomeAcc >= INCOME_POP_SEC then
            _incomeAcc -= INCOME_POP_SEC
            tickIncomePops()
        end
    end)
end

function PenBillboards.stop()
    if _trove then
        _trove:Destroy()
        _trove = nil
    end
    table.clear(_lastKey)
    _incomeAcc = 0
end

return PenBillboards
