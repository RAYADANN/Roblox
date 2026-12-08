--!strict
-- Boot клиента: состояние, сеть, заход, камера, отладочные клавиши; затем UI (зона UI-агента).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AmbientAnim = require(script.fx.AmbientAnim)
local CaseCutscene = require(script.cutscene.CaseCutscene)
local ChatTags = require(script.fx.ChatTags)
local ClientActions = require(script.state.ClientActions)
local ClientStore = require(script.state.ClientStore)
local DevKeys = require(script.dev.DevKeys)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MonetBridge = require(script.state.MonetBridge)
local RunController = require(script.run.RunController)
local StateBridge = require(script.state.StateBridge)
local VehiclePrompts = require(script.state.VehiclePrompts)
local ZoneLighting = require(script.fx.ZoneLighting)

Logger.setMinLevel(if RunService:IsStudio() then "debug" else "warn")

StateBridge.start()
MonetBridge.start()
ChatTags.start()
VehiclePrompts.start()
ZoneLighting.start()
AmbientAnim.start()
RunController.start()
DevKeys.start()
CaseCutscene.start() -- катсцена открытия кейса «Crash-test» (до UI: UI получает её действия в ClientActions)

-- UI-агент: ReplicatedStorage.UI (src/client/ui/init.luau) возвращает { start: (store, actions) -> () }.
local ui = ReplicatedStorage:FindFirstChild("UI")
if ui and ui:IsA("ModuleScript") then
    local ok, err = pcall(function()
        (require :: any)(ui).start(ClientStore, ClientActions)
    end)
    if not ok then
        Logger.error("client", `UI не запустился: {tostring(err)}`)
    end
else
    Logger.info(
        "client",
        "UI ещё нет (ReplicatedStorage.UI) — работаю без интерфейса"
    )
end

Logger.info("client", "boot complete")
