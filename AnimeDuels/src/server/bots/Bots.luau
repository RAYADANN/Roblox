--!strict
-- Боты (GDD §3.3, contracts §3). API для матчей coder-systems:
--   local Bots = require(ServerScriptService.server.bots.Bots)
--   local model = Bots.spawn(match, "B", 2)  -- difficulty: 1|2|3 или "Easy"|"Normal"|"Hard"
--   Bots.despawn(model) / Bots.despawnMatch(match)
--   match: объект Match coder-systems ({ id, arena, enemyModels(team) }); все поля необязательны.
-- Регистрацию в боёвке (CombatServer.registerBot) и позицию/заморозку на раунд делает Match.
-- Модель — R15 в workspace.Bots, атрибуты: IsBot, Team, Weapon, MatchId. Бьёт через ту же серверную
-- боёвку: CombatServer.handleBot(botModel, input) (input как у CombatInput / TechniqueInput).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Logger = require(ReplicatedStorage.shared.util.Logger)
local Ragdoll = require(ReplicatedStorage.shared.combat.Ragdoll)
local BotConfig = require(script.Parent.BotConfig)
local BotBrain = require(script.Parent.BotBrain)
local BotAnim = require(script.Parent.BotAnim)

export type MatchLike = {
	id: any?,
	arena: Model?,
	players: { Player }?,
	enemyModels: ((self: any, team: string) -> { Model })?,
}

export type Bot = {
	name: string,
	team: string,
	difficulty: BotConfig.Difficulty,
	match: MatchLike,
	model: Model?,
	stop: (() -> ())?,
}

local Bots = {}
local counter = 0
local all: { [Bot]: true } = {}
local byModel: { [Model]: Bot } = {}
local DIFF_BY_NUMBER: { [number]: BotConfig.Difficulty } = { "Easy", "Normal", "Hard" }
local warnedBridge = false

local function folder(): Folder
	local f = workspace:FindFirstChild("Bots")
	if f and f:IsA("Folder") then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = "Bots"
	nf.Parent = workspace
	return nf
end

-- Мост к серверной боёвке coder-systems. Если модуля ещё нет — бот только ходит и целится.
local function sendToCombat(model: Model, input: { [string]: any })
	local ok, err = pcall(function()
		local combat = ServerScriptService:FindFirstChild("server")
		local mod = combat and combat:FindFirstChild("combat")
		local cs = mod and mod:FindFirstChild("CombatServer")
		if cs == nil or not cs:IsA("ModuleScript") then
			error("CombatServer module missing")
		end
		local api = (require :: any)(cs)
		if typeof(api.handleBot) ~= "function" then
			error("CombatServer.handleBot missing")
		end
		api.handleBot(model, input)
	end)
	if not ok and not warnedBridge then
		warnedBridge = true
		Logger.warn("bots", `combat bridge unavailable: {err}`)
	end
end

local function spawnPoint(match: MatchLike, team: string, index: number): CFrame
	local arena = match.arena
	if arena then
		local sp = arena:FindFirstChild(`Spawn{team}_{index}`, true) or arena:FindFirstChild(`Spawn{team}_1`, true)
		if sp and sp:IsA("BasePart") then
			return sp.CFrame + Vector3.new(0, 3, 0)
		end
		return arena:GetPivot() + Vector3.new(0, 5, 0)
	end
	return CFrame.new(0, 10, 0)
end

local function buildModel(bot: Bot, index: number): Model
	local desc = Instance.new("HumanoidDescription")
	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	model.Name = bot.name
	model:SetAttribute("IsBot", true)
	model:SetAttribute("Team", bot.team)
	model:SetAttribute("Weapon", "Gun")
	model:SetAttribute("MatchId", if bot.match.id ~= nil then tostring(bot.match.id) else "")
	model:SetAttribute("BladeSkin", "BladeBase")
	model:SetAttribute("GunSkin", "GunBase")
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayName = "BOT"
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	Ragdoll.prepare(hum)
	model:PivotTo(spawnPoint(bot.match, bot.team, index))
	model.Parent = folder()
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		pcall(function()
			root:SetNetworkOwner(nil) -- физика бота на сервере (анти-чит не обманешь, лагов нет)
		end)
	end
	hum.Died:Connect(function()
		Ragdoll.apply(model, nil)
	end)
	BotAnim.attach(hum)
	return model
end

local function start(bot: Bot, index: number)
	local model = buildModel(bot, index)
	bot.model = model
	byModel[model] = bot
	bot.stop = BotBrain.run({
		model = model,
		team = bot.team,
		profile = BotConfig[bot.difficulty],
		match = bot.match,
		send = function(input)
			sendToCombat(model, input)
		end,
	})
end

local function resolveDifficulty(d: any): BotConfig.Difficulty
	if typeof(d) == "number" then
		return DIFF_BY_NUMBER[math.clamp(math.floor(d), 1, 3)]
	end
	if typeof(d) == "string" and (BotConfig :: any)[d] then
		return d :: BotConfig.Difficulty
	end
	return "Normal"
end

-- Возвращает модель бота (так ждёт BotBridge coder-systems). Хэндл — Bots.handle(model).
function Bots.spawn(match: MatchLike, team: string, difficulty: any): Model
	counter += 1
	local diff = resolveDifficulty(difficulty)
	local bot: Bot = {
		name = `BOT_{counter}`,
		team = team,
		difficulty = diff,
		match = match,
		model = nil,
		stop = nil,
	}
	all[bot] = true
	start(bot, 1)
	Logger.info("bots", `spawn {bot.name} team={team} diff={diff}`)
	return bot.model :: Model
end

function Bots.handle(model: Model): Bot?
	return byModel[model]
end

local function clear(bot: Bot)
	if bot.stop then
		bot.stop()
		bot.stop = nil
	end
	if bot.model then
		byModel[bot.model] = nil
		bot.model:Destroy()
		bot.model = nil
	end
end

function Bots.respawn(bot: Bot, spawnIndex: number?)
	clear(bot)
	start(bot, spawnIndex or 1)
end

function Bots.despawn(target: Model | Bot)
	local bot: Bot? = if typeof(target) == "Instance" then byModel[target :: Model] else target :: Bot
	if bot == nil then
		if typeof(target) == "Instance" then
			(target :: Model):Destroy()
		end
		return
	end
	clear(bot)
	all[bot] = nil
end

function Bots.despawnMatch(match: MatchLike)
	for bot in all do
		if bot.match == match then
			Bots.despawn(bot)
		end
	end
end

function Bots.isBot(model: Instance?): boolean
	return model ~= nil and model:GetAttribute("IsBot") == true
end

function Bots.list(): { Bot }
	local out = {}
	for b in all do
		table.insert(out, b)
	end
	return out
end

return Bots
