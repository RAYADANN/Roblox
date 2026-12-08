--!strict
-- Studio-only команды для теста: /gems [n] — добавить гемы.

local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)

export type Deps = {
	addGems: (player: Player, delta: number) -> boolean,
}

local DevCommands = {}

function DevCommands.start(deps: Deps)
	if not RunService:IsStudio() then
		return
	end
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		Logger.warn("DevCommands", "legacy chat — dev commands disabled")
		return
	end
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "DevGems"
	cmd.PrimaryAlias = "/gems"
	cmd.Triggered:Connect(function(textSource, message)
		local player = Players:GetPlayerByUserId(textSource.UserId)
		if player == nil then
			return
		end
		local amount = tonumber(string.split(message, " ")[2]) or 1000
		if deps.addGems(player, amount) then
			Logger.info("DevCommands", `+{amount} gems → {player.Name}`)
		end
	end)
	cmd.Parent = TextChatService
end

return DevCommands
