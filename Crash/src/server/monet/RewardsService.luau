--!strict
-- Бесплатные награды: Daily (7 дней подряд по UTC, пропуск — с дня 1, Golden Trophy на 7-й день
-- только первого цикла), Playtime Gifts (8 подарков 3–60 мин за UTC-сутки), награда за группу.
-- Цифры и награды — Monetization. Всё решает сервер.

local GroupService = game:GetService("GroupService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GarageService = require(ServerScriptService.server.economy.GarageService)
local Grants = require(script.Parent.Grants)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Monetization = require(ReplicatedStorage.shared.config.Monetization)
local Net = require(ServerScriptService.server.net.NetServer)
local RewardsLogic = require(ReplicatedStorage.shared.logic.RewardsLogic)
local SessionStore = require(ServerScriptService.server.player.SessionStore)

type Data = SessionStore.Data

local M = Monetization :: any
local RewardsService = {}
local notice = GarageService.notice

local function grantAll(player: Player, data: Data, items: { any }, key: string, source: string)
    SessionStore.settleRegister(data, player)
    local views = {}
    for _, item in items do
        table.insert(views, Grants.reward(player, data, item))
    end
    Grants.changed(player, data)
    Net.PurchaseGranted.Fire(player, { key = key, source = source, rewards = views })
end

function RewardsService.claimDaily(player: Player, data: Data)
    local day, firstCycle = RewardsLogic.dailyClaim(data.shop.daily, os.time())
    if not day then
        notice(player, "notice.daily_already", "error")
        return
    end
    local items = RewardsLogic.dayRewards(M.Daily.Days, day, firstCycle)
    grantAll(player, data, items, `Daily{day}`, "Daily")
    notice(player, "notice.daily_claimed", "success", day)
    Logger.info(
        "Rewards",
        `{player.Name}: Daily день {day}{if firstCycle then " (1-й цикл)" else ""}`
    )
end

function RewardsService.claimGift(player: Player, data: Data, index: number)
    local gifts = M.PlaytimeGifts.Gifts
    local err = RewardsLogic.claimGift(data.shop.playtime, gifts, index, os.time())
    if err then
        notice(player, err, "error")
        Grants.changed(player, data) -- время на клиенте могло разойтись — прислать заново
        return
    end
    grantAll(player, data, { gifts[index].reward }, `Gift{index}`, "Gift")
    notice(player, "notice.gift_claimed", "success", index)
end

-- Свежая проверка членства (IsInGroup кэшируется на сессию; GetGroupsAsync — запрос к Roblox).
local function inGroup(player: Player, groupId: number): boolean?
    local ok, groups = pcall(GroupService.GetGroupsAsync, GroupService, player.UserId)
    if not ok then
        Logger.warn("Rewards", `GetGroupsAsync: {tostring(groups)}`)
        local ok2, result = pcall(player.IsInGroupAsync, player, groupId)
        return if ok2 then result else nil
    end
    for _, g in groups :: any do
        if g.Id == groupId then
            return true
        end
    end
    return false
end

function RewardsService.claimGroup(player: Player, data: Data)
    local groupId = M.Group.GroupId
    if groupId <= 0 then
        notice(player, "notice.group_not_configured", "error")
        return
    end
    if data.shop.groupClaimed then
        notice(player, "notice.group_already", "error")
        return
    end
    local member = inGroup(player, groupId)
    data = SessionStore.get(player) :: Data -- после запроса к Roblox (yield) — свежие данные
    if not data or data.shop.groupClaimed then
        return
    end
    if member == nil then
        notice(player, "notice.group_check_failed", "error")
        return
    end
    if not member then
        notice(player, "notice.group_join_first", "error")
        return
    end
    data.shop.groupClaimed = true
    grantAll(player, data, M.Group.Rewards, "Group", "Group")
    notice(player, "notice.group_claimed", "success")
end

return RewardsService
