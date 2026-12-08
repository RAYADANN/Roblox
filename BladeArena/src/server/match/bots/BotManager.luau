--!strict
-- Жизненный цикл ботов: появление по botId, смерть → тело лежит → респаун (новая модель, тот же ключ
-- и счёт), удаление при замене игроком. Тик ИИ: think по расписанию (вразнобой), update каждый кадр.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local Participants = require(ReplicatedStorage.shared.combat.Participants)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local CombatServer = require(script.Parent.Parent.Parent.combat.CombatServer)
local BotAnimator = require(script.Parent.BotAnimator)
local BotBrain = require(script.Parent.BotBrain)
local BotFactory = require(script.Parent.BotFactory)

export type Deps = {
	pickSpawn: (model: Model?) -> CFrame,
	protect: (model: Model) -> (),
	noteDeath: (model: Model) -> (),
	-- Счёт матча для новой модели (атрибуты Kills/Deaths переносятся между жизнями).
	statsFor: (botId: number) -> (number, number),
}

type Bot = {
	botId: number,
	name: string,
	life: number, -- растёт на каждой жизни; отменяет устаревшие отложенные респауны
	model: Model?,
	brain: BotBrain.Brain?,
	cleanup: (() -> ())?,
	connections: { RBXScriptConnection },
}

local BotManager = {}

local bots: { [number]: Bot } = {}
local active = false
local deps: Deps? = nil
local rng = Random.new()

local function now(): number
	return workspace:GetServerTimeNow()
end

local function nameFor(botId: number): string
	local names = MatchConfig.BotNames
	return names[(botId - 1) % #names + 1]
end

local function clearBody(bot: Bot)
	for _, c in bot.connections do
		c:Disconnect()
	end
	table.clear(bot.connections)
	if bot.cleanup then
		bot.cleanup()
		bot.cleanup = nil
	end
	if bot.brain then
		BotBrain.destroy(bot.brain)
		bot.brain = nil
	end
	if bot.model then
		bot.model:Destroy()
		bot.model = nil
	end
end

local spawnLife: (bot: Bot) -> ()

local function onDied(bot: Bot, model: Model, life: number)
	if bot.life ~= life then
		return
	end
	if bot.brain then
		BotBrain.setActive(bot.brain, false)
	end
	if deps then
		deps.noteDeath(model)
	end
	local delay = MatchConfig.BotRespawnDelay + rng:NextNumber() * MatchConfig.BotRespawnJitter
	task.delay(delay, function()
		if bots[bot.botId] == bot and bot.life == life then
			spawnLife(bot)
		end
	end)
end

local function wire(bot: Bot, model: Model, life: number): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	if not humanoid or not root or not root:IsA("BasePart") or not head or not head:IsA("BasePart") then
		Logger.error("Bots", `bot {bot.botId}: model has no Humanoid/HumanoidRootPart/Head`)
		return false
	end
	local brain = BotBrain.new(model, humanoid, root, head, bot.botId * 1000 + life)
	brain.nextThinkAt = now() + rng:NextNumber() / 8 -- вразнобой, не все в один кадр
	BotBrain.setActive(brain, active)
	bot.brain = brain
	bot.cleanup = BotAnimator.attach(model, humanoid)
	table.insert(
		bot.connections,
		humanoid.Died:Connect(function()
			onDied(bot, model, life)
		end)
	)
	return true
end

spawnLife = function(bot: Bot)
	local d = deps
	local folder = Participants.folder()
	if not d or not folder then
		Logger.error("Bots", "BotManager not started or workspace.Participants missing")
		return
	end
	clearBody(bot)
	bot.life += 1
	local life = bot.life
	local cf = d.pickSpawn(nil) -- старое тело уже убрано, врагами считаются все живые
	local model = BotFactory.spawn(bot.botId, bot.name, cf, folder)
	if bots[bot.botId] ~= bot or bot.life ~= life then
		if model then
			model:Destroy() -- пока строился шаблон, бота убрали или перезапустили
		end
		return
	end
	if not model then
		task.delay(2, function() -- Roblox не собрал модель: пробуем ещё, игра не молчит (ошибка в логе)
			if bots[bot.botId] == bot and bot.life == life then
				spawnLife(bot)
			end
		end)
		return
	end
	bot.model = model
	local kills, deaths = d.statsFor(bot.botId)
	model:SetAttribute("Kills", kills)
	model:SetAttribute("Deaths", deaths)
	model:SetAttribute("Streak", 0)
	d.protect(model)
	if not wire(bot, model, life) then
		clearBody(bot)
	end
end

function BotManager.add(botId: number): string
	local existing = bots[botId]
	if existing then
		return existing.name
	end
	local bot: Bot = { botId = botId, name = nameFor(botId), life = 0, model = nil, brain = nil, cleanup = nil, connections = {} }
	bots[botId] = bot
	task.spawn(spawnLife, bot)
	return bot.name
end

function BotManager.nameFor(botId: number): string
	return nameFor(botId)
end

function BotManager.remove(botId: number)
	local bot = bots[botId]
	if not bot then
		return
	end
	bots[botId] = nil
	bot.life += 1
	clearBody(bot)
	BotFactory.forget(botId)
end

function BotManager.model(botId: number): Model?
	local bot = bots[botId]
	return if bot then bot.model else nil
end

function BotManager.isAlive(botId: number): boolean
	local bot = bots[botId]
	local model = if bot then bot.model else nil
	return model ~= nil and Participants.isAlive(model)
end

-- Новый матч: все боты заново в безопасных точках.
function BotManager.respawnAll()
	for _, bot in bots do
		task.spawn(spawnLife, bot)
	end
end

function BotManager.setActive(value: boolean)
	active = value
	for _, bot in bots do
		if bot.brain and bot.model and Participants.isAlive(bot.model) then
			BotBrain.setActive(bot.brain, value)
		end
	end
end

local function onThrown(actor: Model)
	local root = actor:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local t = now()
	for _, bot in bots do
		if bot.brain and bot.model ~= actor then
			BotBrain.hear(bot.brain, root.Position, t)
		end
	end
end

function BotManager.start(d: Deps)
	deps = d
	CombatServer.Thrown:Connect(onThrown)
	RunService.Heartbeat:Connect(function()
		local t = now()
		for _, bot in bots do
			local brain = bot.brain
			if brain and brain.active then
				if t >= brain.nextThinkAt then
					BotBrain.think(brain, t)
				end
				BotBrain.update(brain, t)
			end
		end
	end)
end

return BotManager
