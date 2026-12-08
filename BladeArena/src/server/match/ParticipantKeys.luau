--!strict
-- Ключ участника матча: "p<UserId>" — игрок, "b<BotId>" — бот. Один ключ живёт весь матч,
-- хотя модель бота меняется на каждом респауне (атрибут ParticipantKey на модели).

local Players = game:GetService("Players")

local ParticipantKeys = {}

ParticipantKeys.Attribute = "ParticipantKey"
ParticipantKeys.BotIdAttribute = "BotId"

function ParticipantKeys.player(player: Player): string
	return `p{player.UserId}`
end

function ParticipantKeys.bot(botId: number): string
	return `b{botId}`
end

-- Ключ по модели бойца (персонаж игрока или бот) или nil, если это не участник матча.
function ParticipantKeys.fromModel(model: Model?): string?
	if not model then
		return nil
	end
	local player = Players:GetPlayerFromCharacter(model)
	if player then
		return ParticipantKeys.player(player)
	end
	local key = model:GetAttribute(ParticipantKeys.Attribute)
	return if typeof(key) == "string" then key else nil
end

return ParticipantKeys
