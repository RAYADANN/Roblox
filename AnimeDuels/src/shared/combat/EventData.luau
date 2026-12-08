--!strict
-- Кодек поля CombatEvent.data (строка "k=v;k=v"). Общий для сервера (coder-systems) и клиента.
-- Ключи (предложение coder-combat, см. docs/reports/coder-combat_v01.md):
--   seq    — номер CombatInput/TechniqueInput, к которому относится событие (Rejected, подтверждения)
--   reason — причина Rejected ("cooldown", "range", "los", "state", ...)
--   cause  — причина Kill: "Shot" | "Slash" | "Throw" | "Deflect"
--   tech   — id техники (kind = Technique)
--   phase  — фаза техники "Cast" | "Active" | "End" | "Hit"

local EventData = {}

function EventData.encode(fields: { [string]: string | number | boolean }): string
	local parts = {}
	for k, v in fields do
		table.insert(parts, `{k}={tostring(v)}`)
	end
	table.sort(parts)
	return table.concat(parts, ";")
end

function EventData.decode(data: string?): { [string]: string }
	local out: { [string]: string } = {}
	if data == nil or data == "" then
		return out
	end
	for pair in string.gmatch(data, "[^;]+") do
		local k, v = string.match(pair, "^([^=]+)=(.*)$")
		if k and v then
			out[k] = v
		elseif #pair > 0 then
			-- голое значение без ключа трактуем как "value" (сервер мог прислать просто id)
			out.value = pair
		end
	end
	return out
end

return EventData
