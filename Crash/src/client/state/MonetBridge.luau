--!strict
-- Сеть → ClientStore для монетизации: ShopSync (магазин, бусты, Daily, подарки, группа, настройки),
-- PurchaseGranted (окно «выдано»), ServerBoost (объявление «<Name> gave everyone x2 CASH!»).

local ClientStore = require(script.Parent.ClientStore)
local Net = require(script.Parent.Parent.net.NetClient)

local MonetBridge = {}

local grantId = 0
local boostId = 0

local function setOf(list: { string }): { [string]: boolean }
    local out = {}
    for _, k in list do
        out[k] = true
    end
    return out
end

function MonetBridge.start()
    Net.ShopSync.On(function(s)
        local equipped, cashPacks, packs, credits, settings = {}, {}, {}, {}, {}
        for _, e in s.equipped do
            equipped[e.category] = e.id
        end
        for _, c in s.cashPacks do
            cashPacks[c.key] = c.amount
        end
        for _, p in s.packs do
            packs[p.key] = p.endsAt
        end
        for _, c in s.openNowCredits do
            credits[tostring(c.minutes)] = c.count
        end
        for _, kv in s.settings do
            local v: any = kv.num
            if v == nil then
                v = kv.text
            end
            if v == nil then
                v = kv.flag
            end
            settings[kv.key] = v
        end
        local days = {}
        for _, d in s.daily.days do
            table.insert(days, d.rewards)
        end
        ClientStore.set({
            shop = {
                loaded = true,
                passes = setOf(s.passes),
                cosmetics = setOf(s.cosmetics),
                equipped = equipped,
                x2EndsAt = s.x2EndsAt,
                serverX2EndsAt = s.serverX2EndsAt,
                serverX2By = s.serverX2By,
                permanentMult = s.permanentMult,
                boostMult = s.boostMult,
                nextGateCase = s.nextGateCase,
                nextGateCash = s.nextGateCash,
                cashPacks = cashPacks,
                packs = packs,
                openNowCredits = credits,
                vipFreeOpenNow = s.vipFreeOpenNow,
            },
            daily = {
                day = s.daily.day,
                streak = s.daily.streak,
                claimable = s.daily.claimable,
                firstCycle = s.daily.firstCycle,
                nextResetAt = s.daily.nextResetAt,
                days = days,
            },
            gifts = s.gifts,
            group = s.group,
            settings = settings,
        })
    end)
    Net.PurchaseGranted.On(function(msg)
        grantId += 1
        ClientStore.set({
            lastGrant = { id = grantId, key = msg.key, source = msg.source, rewards = msg.rewards },
        })
    end)
    Net.ServerBoost.On(function(msg)
        boostId += 1
        ClientStore.set({
            serverBoost = {
                id = boostId,
                userId = msg.userId,
                playerName = msg.playerName,
                minutes = msg.minutes,
                endsAt = msg.endsAt,
            },
        })
    end)
end

return MonetBridge
