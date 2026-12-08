--!strict
-- Clone authored BillboardGui as-is (GameAssets / Egg4_Deep BézierCurve).
-- Sets label Text / Visible and binds rarity + mutation shine animations.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ContentRoots = require(ReplicatedStorage.shared.util.ContentRoots)
local DisplayTextLogic = require(ReplicatedStorage.shared.util.DisplayTextLogic)
local MutationShine = require(script.Parent.MutationShine)
local RarityShine = require(script.Parent.RarityShine)

export type BillboardProps = {
    displayName: string?,
    rarity: string?,
    mutationText: string?,
    priceText: string?,
}

local WorldBillboard = {}

local _cachedTemplate: BillboardGui? = nil

--- Compact money for PerToy / reveal panels ($8, $1.5M, $12K, …).
--- Whole dollars below 1K (no "$8.0"); suffixes keep one/two decimals.
function WorldBillboard.shortMoney(amount: number): string
    local n = math.abs(amount)
    local sign = if amount < 0 then "-" else ""
    local suffixes = {
        { 1e24, "Qc" },
        { 1e21, "Qi" },
        { 1e18, "Q" },
        { 1e15, "Qa" },
        { 1e12, "T" },
        { 1e9, "B" },
        { 1e6, "M" },
        { 1e3, "K" },
    }
    for _, row in suffixes do
        local div = row[1] :: number
        local suf = row[2] :: string
        if n >= div then
            local v = n / div
            if v >= 100 then
                return `{sign}${math.floor(v + 0.5)}{suf}`
            end
            if v >= 10 then
                return `{sign}${string.format("%.1f", v)}{suf}`
            end
            return `{sign}${string.format("%.2f", v)}{suf}`
        end
    end
    return `{sign}${math.floor(n + 0.5)}`
end

local function findTemplate(): BillboardGui?
    if _cachedTemplate and _cachedTemplate.Parent then
        return _cachedTemplate
    end
    local preferred = ContentRoots.billboardTemplate()
    if preferred then
        _cachedTemplate = preferred
        return preferred
    end
    return nil
end

function WorldBillboard.findLabel(root: Instance, name: string): TextLabel?
    local direct = root:FindFirstChild(name, true)
    if direct and direct:IsA("TextLabel") then
        return direct
    end
    return nil
end

function WorldBillboard.findPriceLabel(root: Instance): TextLabel?
    return WorldBillboard.findLabel(root, "PerToy") or WorldBillboard.findLabel(root, "Price")
end

function WorldBillboard.attach(adornee: BasePart, name: string?): BillboardGui?
    local existingName = name or "ItemBillboard"
    local old = adornee:FindFirstChild(existingName)
    if old then
        old:Destroy()
    end
    local template = findTemplate()
    if not template then
        return nil
    end
    local bb = template:Clone()
    bb.Name = existingName
    bb.Adornee = adornee
    bb.Enabled = true
    bb.Parent = adornee
    return bb
end

function WorldBillboard.clonePanel(parent: Instance, name: string?): Frame?
    local template = findTemplate()
    if not template then
        return nil
    end
    local src = template:FindFirstChild("Frame")
    if not src or not src:IsA("Frame") then
        return nil
    end
    local panel = src:Clone()
    panel.Name = name or "BillboardPanel"
    panel.Visible = true
    panel.Parent = parent
    return panel
end

function WorldBillboard.set(root: Instance, props: BillboardProps)
    local nameLabel = WorldBillboard.findLabel(root, "NameLabel")
    local rare = WorldBillboard.findLabel(root, "Rare")
    local mutation = WorldBillboard.findLabel(root, "Mutation")
    local price = WorldBillboard.findPriceLabel(root)

    if nameLabel then
        local name = props.displayName or ""
        local show = name ~= ""
        nameLabel.Text = name
        nameLabel.Visible = show
    end
    if rare then
        local rar = if props.rarity and props.rarity ~= ""
            then DisplayTextLogic.rarityLabel(props.rarity)
            else ""
        local show = rar ~= ""
        rare.Text = rar
        rare.Visible = show
        if show then
            RarityShine.apply(rare, rar)
        else
            RarityShine.unbind(rare)
        end
    end
    if mutation then
        local mutRaw = props.mutationText or ""
        local mut = if mutRaw ~= "" then DisplayTextLogic.mutationLabel(mutRaw) else ""
        local show = mut ~= "" and mut ~= "Normal"
        mutation.Text = if show then mut else ""
        mutation.Visible = show
        if show then
            MutationShine.apply(mutation, mut)
        else
            MutationShine.unbind(mutation)
        end
    end
    if price then
        local p = props.priceText
        if p and p ~= "" then
            price.Text = p
            price.Visible = true
        else
            price.Text = ""
            price.Visible = false
        end
    end
end

return WorldBillboard
