--!strict
-- Только Studio: хуки для агентов-тестеров (команды из командной строки получают свою копию
-- модулей и не видят состояние игры). ServerStorage.DbgHooks:
--   DbgData:Invoke(player) → копия сохранения;
--   DbgAction:Invoke(player, action, arg) → то же, что действие UI, плюс отладочные: "setCaseReady" (место),
--   "addCase" (уровень), "grantRobuxCase", "grantWeekly" (1..3), "buyCase" (уровень), "sellVehicle" (uid),
--   "devGrantAll", "devCoins", "startRun" (полоса), "selectVehicleId",
--   "setGateRank" (arg = 1..8, 0/nil — снять; ранг ворот для проверки зон),
--   "shop" (arg = { action, id?, num?, text?, flag? } — как ShopAction; devGrant id=<товар> text=<PurchaseId>).
-- В живой игре не создаётся.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

export type Deps = {
    getData: (Player) -> any,
    handle: (Player, string, string?, number?) -> boolean,
    changed: (Player, any) -> (),
    addCase: (Player, any, string) -> string,
    grantRobuxCase: (Player, any) -> string,
    grantWeekly: (Player, any, number) -> (),
    startRun: (Player, number) -> boolean,
    grantAll: (any) -> number,
    shop: (Player, any) -> (), -- монетизация: как ShopAction от UI (+ devGrant/devResetShop)
    setRank: (Player, any, number?) -> (), -- ранг ворот вместо расчётного (nil/0 — снять)
}

local DevHooks = {}

function DevHooks.start(deps: Deps)
    if not RunService:IsStudio() then
        return
    end
    local folder = Instance.new("Folder")
    folder.Name = "DbgHooks"
    local getData = Instance.new("BindableFunction")
    getData.Name = "DbgData"
    getData.OnInvoke = function(player: Player)
        local d = deps.getData(player)
        return if d then HttpService:JSONDecode(HttpService:JSONEncode(d)) else nil
    end
    getData.Parent = folder
    local action = Instance.new("BindableFunction")
    action.Name = "DbgAction"
    action.OnInvoke = function(player: Player, name: string, arg: any)
        local d = deps.getData(player)
        if not d then
            return "no data"
        end
        if name == "setCaseReady" then
            local s = d.slots[arg]
            if s and s.kind == "Case" then
                s.readyAt = os.time()
                deps.changed(player, d)
            end
        elseif name == "addCase" then
            return deps.addCase(player, d, if typeof(arg) == "string" then arg else "JunkCrate")
        elseif name == "grantRobuxCase" then
            return deps.grantRobuxCase(player, d)
        elseif name == "grantWeekly" then
            deps.grantWeekly(player, d, arg)
        elseif name == "devGrantAll" then
            deps.grantAll(d)
            deps.changed(player, d)
        elseif name == "devCoins" then
            d.coins += 10000
            deps.changed(player, d)
        elseif name == "startRun" then
            return if deps.startRun(player, arg) then "ok" else "busy"
        elseif name == "shop" then
            deps.shop(player, arg)
        elseif name == "setGateRank" then
            deps.setRank(player, d, if typeof(arg) == "number" then arg else nil)
        elseif name == "selectVehicleId" then
            for _, v in d.vehicles do
                if v.vehicleId == arg then
                    d.selectedUid = v.uid
                end
            end
            deps.changed(player, d)
        else
            local uid = if typeof(arg) == "string" then arg else nil
            local slot = if typeof(arg) == "number" then arg else nil
            deps.handle(player, name, uid, slot)
        end
        return "ok"
    end
    action.Parent = folder
    folder.Parent = ServerStorage
end

return DevHooks
