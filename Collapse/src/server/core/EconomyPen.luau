--!strict
-- HatchedHeroes → earners / slotsJson / live $/s for EconomyManager.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local BoostOfferLogic = require(ReplicatedStorage.shared.util.BoostOfferLogic)
local DisplayTextLogic = require(ReplicatedStorage.shared.util.DisplayTextLogic)
local PenIncomeLogic = require(ReplicatedStorage.shared.util.PenIncomeLogic)
local PlayerDataMod = require(ReplicatedStorage.shared.types.PlayerData)
local UpgradeLogic = require(ReplicatedStorage.shared.util.UpgradeLogic)

type PlayerData = PlayerDataMod.PlayerData

local ATTR_UID = "HeroUid"

local EconomyPen = {}

local function ensureHeroUid(model: Model): string
    local existing = model:GetAttribute(ATTR_UID)
    if typeof(existing) == "string" and existing ~= "" then
        return existing
    end
    local uid = HttpService:GenerateGUID(false)
    model:SetAttribute(ATTR_UID, uid)
    return uid
end

local function eachHatched(ownerUserId: number, fn: (Model) -> ())
    for _, folder in BaseLayout.findAllRuntimeFolders("HatchedHeroes") do
        for _, child in folder:GetChildren() do
            if child:IsA("Model") and child:GetAttribute("OwnerUserId") == ownerUserId then
                fn(child)
            end
        end
    end
end

function EconomyPen.collectEarners(ownerUserId: number): { PenIncomeLogic.Earner }
    local earners: { PenIncomeLogic.Earner } = {}
    eachHatched(ownerUserId, function(child)
        local rate = child:GetAttribute("IncomePerSec")
        if typeof(rate) ~= "number" then
            rate = child:GetAttribute("IncomePerMini")
        end
        if typeof(rate) == "number" and rate > 0 then
            table.insert(earners, { incomePerSec = rate })
        end
    end)
    return earners
end

function EconomyPen.slotsJson(ownerUserId: number): string
    local rows = {}
    eachHatched(ownerUserId, function(child)
        local rate = child:GetAttribute("IncomePerSec")
        if typeof(rate) ~= "number" then
            rate = child:GetAttribute("IncomePerMini")
        end
        local mut = child:GetAttribute("Mutation")
        local rarity = child:GetAttribute("Rarity")
        local name = child:GetAttribute("BaseHeroName")
        if typeof(name) ~= "string" or name == "" then
            name = child.Name
        end
        local rarityLabel =
            DisplayTextLogic.rarityLabel(if typeof(rarity) == "string" then rarity else nil)
        local mutLabel = if typeof(mut) == "string"
            then DisplayTextLogic.mutationLabel(mut)
            else "Normal"
        -- Stable per-instance uid so identical heroes each get a row.
        local uid = ensureHeroUid(child)
        table.insert(rows, {
            uid = uid,
            templateId = name,
            boxModelName = "",
            rarity = rarityLabel,
            heroId = name,
            displayName = name,
            baseIncome = if typeof(rate) == "number" then rate else 0,
            mutations = if mutLabel ~= "" and mutLabel ~= "Normal" then { mutLabel } else {},
            unpacked = true,
            incomeRate = if typeof(rate) == "number" then rate else 0,
            level = 1,
            mutation = mutLabel,
        })
    end)
    return HttpService:JSONEncode(rows)
end

function EconomyPen.liveIncomePerSec(data: PlayerData, userId: number): number
    local earners = EconomyPen.collectEarners(userId)
    local base = PenIncomeLogic.totalIncomePerSec(earners, data.penLevel or 0)
    local cashMult = BoostOfferLogic.cashMultiplier({
        ownsMoneyX2 = data.ownsMoneyX2,
        ownsGrowX2 = data.ownsGrowX2,
    }) * UpgradeLogic.cashMultiplier(data.upgrades)
    return base * cashMult
end

return EconomyPen
