--!strict
-- DebugConfig (onboarding v3, 17.11, Daniil): debug tools for Daniil. One switch per tool — set it to false to remove
-- the tool from the game.
--   DEBUG_TUTORIAL_BUTTON — lobby HUD button «RESTART TUTORIAL» (above Level / Cash, bottom-left): TutorialDone = false
--   (saved, the scripted ride tutorial v2 runs on the next run) + the UI onboarding (PLAY → Main Line → GO!) starts at
--   once from step PLAY. Shown only in Studio or to DebugUsers.
local RunService = game:GetService("RunService")

local DebugConfig = {}

DebugConfig.DEBUG_TUTORIAL_BUTTON = true
DebugConfig.DebugUsers = { 7814861363 } :: { number } -- Daniil

function DebugConfig.IsDebugUser(player: Player?): boolean
	if RunService:IsStudio() then
		return true
	end
	return player ~= nil and table.find(DebugConfig.DebugUsers, player.UserId) ~= nil
end

function DebugConfig.TutorialButton(player: Player?): boolean
	return DebugConfig.DEBUG_TUTORIAL_BUTTON == true and DebugConfig.IsDebugUser(player)
end

return DebugConfig
