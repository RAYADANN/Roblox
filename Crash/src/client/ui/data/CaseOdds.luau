--!strict
-- Шансы редкости для карточки кейса. Базовые шансы уровня — из state.caseShop[tier].odds
-- (= state.caseOdds[tierIndex], Balance кодера, contracts §13–14). Зелье удачи: Легендарный и выше
-- × Balance.LuckPotionHighMult, прибавка берётся из Обычного, затем из Редкого/Эпического
-- (то же правило, что у сервера: shared/logic/CaseLogic). Своей таблицы шансов нет.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(script.Parent.Parent.Types)

local CaseOdds = {}

CaseOdds.Order = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" }

local function luckMult(): number
    local ok, m = pcall(function()
        return (require :: any)(ReplicatedStorage.shared.config.Balance).LuckPotionHighMult
    end)
    return if ok and type(m) == "number" then m else 2
end

-- Проценты (0..100, до 0.1) в порядке Order, или nil, если шансов нет.
function CaseOdds.get(base: { [string]: number }?, luck: boolean): { number }?
    if not base then
        return nil
    end
    local odds: { [string]: number } = {}
    for _, r in CaseOdds.Order do
        odds[r] = base[r] or 0
    end
    if luck then
        local mult = luckMult()
        local extra = 0
        for _, r in { "Legendary", "Mythic", "Secret" } do
            extra += odds[r] * (mult - 1)
            odds[r] *= mult
        end
        for _, r in { "Common", "Rare", "Epic" } do
            local take = math.min(odds[r], extra)
            odds[r] -= take
            extra -= take
        end
    end
    local out: { number } = {}
    for i, r in CaseOdds.Order do
        out[i] = math.floor(odds[r] * 1000 + 0.5) / 10
    end
    return out
end

-- Шансы уровня из витрины магазина.
function CaseOdds.forTier(
    shop: { Types.CaseShopItem }?,
    tier: Types.CaseTier?
): { [string]: number }?
    local list: { Types.CaseShopItem } = shop or {}
    for _, item in list do
        if item.tier == tier then
            return item.odds
        end
    end
    return nil
end

return CaseOdds
