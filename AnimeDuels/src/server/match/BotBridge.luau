--!strict
-- Мост к ботам coder-combat (src/server/bots/Bots): Bots.spawn(match, team, difficulty) -> Model.
-- Модуль может ещё не существовать — всё в pcall, матч с ботом тогда отменяется с уведомлением.

local Logger = require(game:GetService("ReplicatedStorage").shared.util.Logger)

local BotBridge = {}

local cached: any = nil

local function bots(): any
	if cached then
		return cached
	end
	local folder = script.Parent.Parent:FindFirstChild("bots")
	local mod = folder and folder:FindFirstChild("Bots")
	if mod == nil or not mod:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, mod)
	if ok and typeof(result) == "table" then
		cached = result
		return result
	end
	Logger.warn("BotBridge", `Bots require failed: {result}`)
	return nil
end

function BotBridge.available(): boolean
	local b = bots()
	return b ~= nil and typeof(b.spawn) == "function"
end

function BotBridge.spawn(match: any, team: string, difficulty: number): Model?
	local b = bots()
	if b == nil or typeof(b.spawn) ~= "function" then
		Logger.warn("BotBridge", "server/bots/Bots.spawn is missing")
		return nil
	end
	local ok, model = pcall(b.spawn, match, team, difficulty)
	if ok and typeof(model) == "Instance" and model:IsA("Model") then
		return model
	end
	Logger.warn("BotBridge", `Bots.spawn failed: {model}`)
	return nil
end

function BotBridge.despawn(model: Model)
	local b = bots()
	if b and typeof(b.despawn) == "function" then
		local ok = pcall(b.despawn, model)
		if ok then
			return
		end
	end
	model:Destroy()
end

return BotBridge
