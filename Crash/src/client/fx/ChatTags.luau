--!strict
-- Золотой тег [VIP] в чате (пасс VIP). Атрибут игрока VIP ставит сервер (Grants.applyAttributes).

local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

local ChatTags = {}

local VIP_PREFIX = "<font color='#FFC83D'>[VIP]</font> "

function ChatTags.start()
    if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
        return
    end
    TextChatService.OnIncomingMessage = function(message: TextChatMessage)
        local props = Instance.new("TextChatMessageProperties")
        local source = message.TextSource
        local player = if source then Players:GetPlayerByUserId(source.UserId) else nil
        if player and player:GetAttribute("VIP") == true then
            props.PrefixText = VIP_PREFIX .. message.PrefixText
        end
        return props
    end
end

return ChatTags
