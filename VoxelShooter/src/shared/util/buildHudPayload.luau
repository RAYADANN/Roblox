--!strict
-- Проекция PlayerData → HudPayload. Pure, тестируемо.

local HudPayloadModule = require(script.Parent.Parent.types.HudPayload)
local PlayerDataModule = require(script.Parent.Parent.types.PlayerData)

export type PlayerData = PlayerDataModule.PlayerData
export type HudPayload = HudPayloadModule.HudPayload

local buildHudPayload = {}

function buildHudPayload.fromPlayerData(data: PlayerData): HudPayload
    return {
        coins = data.coins,
        rebirths = data.rebirths,
        upgrades = table.clone(data.upgrades),
    }
end

return buildHudPayload
