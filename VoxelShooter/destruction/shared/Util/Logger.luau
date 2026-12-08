local Config = require(script.Parent.Parent.Config.Game)

local Logger = {}
Logger.__index = Logger

function Logger.new(tag: string)
	return setmetatable({ _tag = tag }, Logger)
end

function Logger:Info(...)
	if Config.Debug.Verbose then
		print(`[{self._tag}]`, ...)
	end
end

function Logger:Warn(...)
	warn(`[{self._tag}]`, ...)
end

function Logger:Error(...)
	warn(`[{self._tag}] ERROR`, ...)
end

return Logger
