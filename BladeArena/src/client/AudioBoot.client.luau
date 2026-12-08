--!strict
-- Запуск звука боя (sound v1). Отдельный boot, чтобы не трогать init.client (владелец — lead).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)
local CombatAudio = require(script.Parent.audio.CombatAudio)

local ok, err = pcall(CombatAudio.start)
if not ok then
	Logger.warn("AudioBoot", `CombatAudio.start failed: {err}`)
end
