--!strict
-- Разбор действий экономики от UI (EconomyAction, BuyCase, SellVehicle) — одна точка входа.
-- Перед любым действием касса гаража досчитывается: действие может поменять доход (слоты, Index,
-- перерождение), а новый доход не должен применяться к прошедшему времени.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CaseService = require(script.Parent.CaseService)
local GarageService = require(script.Parent.GarageService)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MarketService = require(script.Parent.Parent.monet.MarketService)
local MonetService = require(script.Parent.Parent.monet.MonetService)
local ProgressService = require(script.Parent.ProgressService)
local SessionStore = require(script.Parent.Parent.player.SessionStore)

type Data = SessionStore.Data

local EconomyRouter = {}

-- true — действие известно (выполнено или отклонено с Notice).
function EconomyRouter.handle(player: Player, action: string, uid: string?, slot: number?): boolean
    local data = SessionStore.get(player)
    if not data then
        return true
    end
    SessionStore.settleRegister(data, player)
    if action == "buyCase" and uid == "GoldenTrophy" then
        MarketService.prompt(player, "GoldenTrophy1") -- Robux (contracts §29: 99 R$, с первой минуты)
    elseif action == "skipRobux" and slot then
        MonetService.openNow(player, data, slot) -- Open Now: VIP / кредит / покупка по остатку
    elseif action == "openCase" and slot then
        CaseService.openCase(player, data, slot)
    elseif action == "buyCase" and uid then
        CaseService.buyCase(player, data, uid) -- uid здесь — CaseId
    elseif action == "collectCash" then
        ProgressService.collect(player, data)
    elseif action == "rebirth" then
        ProgressService.rebirth(player, data)
    elseif not GarageService.handle(player, data, action, uid, slot) then
        Logger.debug("Economy", `неизвестное действие {action}`)
        return false
    end
    return true
end

return EconomyRouter
