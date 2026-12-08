--!strict
-- VIP-тег в чате (пасс VIP): «[★ VIP ★] name: …». Атрибут Player VIP ставит только сервер (EconomyServer).
-- TextChatService: префикс ставится на клиенте каждого игрока в OnIncomingMessage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local EconomyConfig = require(ReplicatedStorage.shared.config.EconomyConfig)

local ChatTags = {}

function ChatTags.start()
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		return
	end
	local tag = EconomyConfig.VipChatTag
	TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
		local source = message.TextSource
		if not source then
			return nil
		end
		local player = Players:GetPlayerByUserId(source.UserId)
		if not player or player:GetAttribute("VIP") ~= true then
			return nil
		end
		local props = Instance.new("TextChatMessageProperties")
		props.PrefixText = `<font color="{tag.color}">{tag.text}</font> {message.PrefixText}`
		return props
	end
end

return ChatTags
