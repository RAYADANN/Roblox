--!strict
-- ChatTag (coder-systems v3): тег [VIP] в чате (TextChatService) у игроков с атрибутом Vip (ставит сервер).
-- Единственный обработчик OnIncomingMessage в проекте — если ui захочет свои теги, расширять здесь.
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

local ChatTag = {}
ChatTag.Vip = "<font color='#FFC83C'>[VIP]</font> "

function ChatTag.Start()
	TextChatService.OnIncomingMessage = function(msg: TextChatMessage)
		local props = Instance.new("TextChatMessageProperties")
		local src = msg.TextSource
		local p = src and Players:GetPlayerByUserId(src.UserId)
		if p and p:GetAttribute("Vip") == true then
			props.PrefixText = ChatTag.Vip .. msg.PrefixText
		end
		return props
	end
end

return ChatTag
