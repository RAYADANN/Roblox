--!strict
-- Счёт боя в атрибутах: Kills, Deaths, Streak. holder — Player (люди) или модель бота.
-- Сбрасывает матч (coder-systems) через CombatServer.resetStats.

local CombatStats = {}

local function getNumber(holder: Instance, name: string): number
	local v = holder:GetAttribute(name)
	return if typeof(v) == "number" then v else 0
end

function CombatStats.ensure(holder: Instance)
	for _, name in { "Kills", "Deaths", "Streak" } do
		if holder:GetAttribute(name) == nil then
			holder:SetAttribute(name, 0)
		end
	end
end

function CombatStats.reset(holder: Instance)
	holder:SetAttribute("Kills", 0)
	holder:SetAttribute("Deaths", 0)
	holder:SetAttribute("Streak", 0)
end

-- Возвращает новый стрик убийцы.
function CombatStats.recordKill(killer: Instance?, victim: Instance): number
	local streak = 0
	if killer and killer ~= victim then
		killer:SetAttribute("Kills", getNumber(killer, "Kills") + 1)
		streak = getNumber(killer, "Streak") + 1
		killer:SetAttribute("Streak", streak)
	end
	victim:SetAttribute("Deaths", getNumber(victim, "Deaths") + 1)
	victim:SetAttribute("Streak", 0)
	return streak
end

return CombatStats
