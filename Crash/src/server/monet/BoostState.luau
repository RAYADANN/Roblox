--!strict
-- Серверный x2 Cash (на весь сервер): время конца и кто купил. Живёт, пока жив сервер
-- (не сохраняется: новый сервер — без буста). Без зависимостей — его читает SessionStore.

local BoostState = {}

BoostState.serverX2EndsAt = 0 -- os.time конца; 0 — нет
BoostState.serverX2By = "" -- DisplayName последнего купившего

return BoostState
