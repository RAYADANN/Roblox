--!strict
-- «Враг или свой» (gameplay_v2). Один источник правды для обводки, авто-броска, aim assist и будущих командных
-- режимов. Сейчас FFA: у бойцов нет команды → все враги. Командный режим: сервер ставит атрибут
-- CombatConfig.Outline.TeamAttribute (строка, напр. "Red"/"Blue") на Player и на модель бота —
-- одинаковое непустое значение = союзник. Без атрибута = враг.

local Players = game:GetService("Players")

local CombatConfig = require(script.Parent.Parent.config.CombatConfig)

export type Kind = "Self" | "Ally" | "Enemy"

local Relation = {}

-- Команда бойца: атрибут игрока (персонаж → Player) или модели бота; "" — без команды.
function Relation.teamOf(model: Model): string
	local attr = CombatConfig.Outline.TeamAttribute
	local player = Players:GetPlayerFromCharacter(model)
	local v = if player then player:GetAttribute(attr) else model:GetAttribute(attr)
	return if type(v) == "string" then v else ""
end

-- Отношение бойца model к игроку viewer (по умолчанию — локальный игрок на клиенте).
function Relation.of(model: Model, viewer: Player?): Kind
	local who = viewer or Players.LocalPlayer
	if who and who.Character == model then
		return "Self"
	end
	local attr = CombatConfig.Outline.TeamAttribute
	local mine = if who then who:GetAttribute(attr) else nil
	if type(mine) == "string" and mine ~= "" and mine == Relation.teamOf(model) then
		return "Ally"
	end
	return "Enemy"
end

function Relation.isEnemy(model: Model, viewer: Player?): boolean
	return Relation.of(model, viewer) == "Enemy"
end

return Relation
