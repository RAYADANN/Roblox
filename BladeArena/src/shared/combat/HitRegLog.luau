--!strict
-- Dev-лог регистрации попаданий (coder-hitreg 30.11): почему «нож вошёл» на клиенте, а сервер не убил.
-- Только Studio и только при workspace.BA_HitRegLog = true или workspace.BA_DevLogs = true.
-- В игре (не Studio) всегда выключен: ни строк, ни лишних расчётов (enabled() проверять до дорогих проверок).

local RunService = game:GetService("RunService")

local HitRegLog = {}

local IS_STUDIO = RunService:IsStudio()
local MAX_LINES = 200 -- на сессию: лог не превращается в спам

local lines = 0

function HitRegLog.enabled(): boolean
	return IS_STUDIO and (workspace:GetAttribute("BA_HitRegLog") == true or workspace:GetAttribute("BA_DevLogs") == true)
end

function HitRegLog.log(side: string, message: string)
	if not HitRegLog.enabled() or lines >= MAX_LINES then
		return
	end
	lines += 1
	print(`[HitReg][{side}] {message}`)
end

return HitRegLog
