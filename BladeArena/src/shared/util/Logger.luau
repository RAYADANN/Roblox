--!strict
-- Единый логгер. Не использовать print() по проекту.
-- Pure: без game API — уровень задаётся через setMinLevel из init.

export type Level = "debug" | "info" | "warn" | "error"

local Logger = {}

local MIN_LEVEL: Level = "info"

local ORDER: { [Level]: number } = {
	debug = 1,
	info = 2,
	warn = 3,
	error = 4,
}

function Logger.setMinLevel(level: Level)
	MIN_LEVEL = level
end

-- coder-hitreg 30.11: частые логи боя (на каждый бросок/удар) — только Logger.debug или под isDebug().
-- В Studio уровень debug включает dev-флаг workspace.BA_DevLogs = true (см. applyDevFlag), по умолчанию info.
function Logger.isDebug(): boolean
	return MIN_LEVEL == "debug"
end

-- Studio: info, а с атрибутом workspace.BA_DevLogs = true — debug (переключается на лету). Вне Studio — warn.
-- Принимает workspace и флаг Studio снаружи (модуль остаётся без game API).
function Logger.applyDevFlag(ws: Instance, isStudio: boolean)
	local function apply()
		if not isStudio then
			MIN_LEVEL = "warn"
		elseif ws:GetAttribute("BA_DevLogs") == true then
			MIN_LEVEL = "debug"
		else
			MIN_LEVEL = "info"
		end
	end
	apply()
	ws:GetAttributeChangedSignal("BA_DevLogs"):Connect(apply)
end

local function shouldLog(level: Level): boolean
	return ORDER[level] >= ORDER[MIN_LEVEL]
end

function Logger.debug(tag: string, message: string)
	if shouldLog("debug") then
		print(`[DEBUG][{tag}] {message}`)
	end
end

function Logger.info(tag: string, message: string)
	if shouldLog("info") then
		print(`[INFO][{tag}] {message}`)
	end
end

function Logger.warn(tag: string, message: string)
	if shouldLog("warn") then
		warn(`[WARN][{tag}] {message}`)
	end
end

function Logger.error(tag: string, message: string)
	if shouldLog("error") then
		warn(`[ERROR][{tag}] {message}`)
	end
end

return Logger
