--!strict
-- Проекция PlayerData → HudPayload. Pure, тестируемо.

local PlayerDataModule = require(script.Parent.Parent.types.PlayerData)
export type PlayerData = PlayerDataModule.PlayerData
local HudPayloadModule = require(script.Parent.Parent.types.HudPayload)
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
