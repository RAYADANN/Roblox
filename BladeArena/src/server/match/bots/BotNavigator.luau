--!strict
-- Передвижение бота: PathfindingService (путь считается асинхронно, устаревшие ответы отбрасываются),
-- проход по точкам через Humanoid:MoveTo, защита от застревания (прыжок → новый путь).
-- Паркур — хук для coder-feel: setTraversalHook (см. docs/contracts.md → «Матч/боты»).

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BotConfig = require(ReplicatedStorage.shared.config.BotConfig)

--[[ Хук паркура: вызывается перед каждым отрезком пути (from → to). Вернул true — coder-feel сам
	проведёт бота по отрезку (слайд, стена, перелаз); навигатор ждёт, пока атрибут модели
	"Traversing" не станет false, и продолжит со следующей точки. ]]
export type TraversalHook = (bot: Model, humanoid: Humanoid, from: PathWaypoint, to: PathWaypoint) -> boolean

export type Navigator = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	path: Path,
	waypoints: { PathWaypoint },
	index: number,
	goal: Vector3?,
	token: number,
	computing: boolean,
	failed: boolean,
	lastPathAt: number,
	progressAt: number,
	progressPos: Vector3,
	direct: boolean,
	traversing: boolean, -- последний кадр бота вёл хук паркура (Traversing = true)
}

local BotNavigator = {}

local traversalHook: TraversalHook? = nil

function BotNavigator.setTraversalHook(hook: TraversalHook?)
	traversalHook = hook
end

function BotNavigator.new(model: Model, humanoid: Humanoid, root: BasePart): Navigator
	return {
		model = model,
		humanoid = humanoid,
		root = root,
		path = PathfindingService:CreatePath(BotConfig.Agent),
		waypoints = {},
		index = 0,
		goal = nil,
		token = 0,
		computing = false,
		failed = false,
		lastPathAt = -math.huge,
		progressAt = 0,
		progressPos = root.Position,
		direct = false,
		traversing = false,
	}
end

local function isTraversing(n: Navigator): boolean
	return n.model:GetAttribute("Traversing") == true
end

local function issue(n: Navigator)
	local wp = n.waypoints[n.index]
	if not wp or isTraversing(n) then
		return -- во время паркура команду отдаст resume() по его окончании
	end
	local prev = n.waypoints[n.index - 1]
	if traversalHook and prev and traversalHook(n.model, n.humanoid, prev, wp) then
		return
	end
	if wp.Action == Enum.PathWaypointAction.Jump then
		n.humanoid.Jump = true
	end
	n.humanoid:MoveTo(wp.Position)
end

local function compute(n: Navigator, goal: Vector3, now: number)
	n.token += 1
	local token = n.token
	n.computing = true
	n.lastPathAt = now
	local start = n.root.Position
	task.spawn(function()
		local ok = pcall(function()
			n.path:ComputeAsync(start, goal)
		end)
		if token ~= n.token then
			return -- пока считали, цель сменилась
		end
		n.computing = false
		if ok and n.path.Status == Enum.PathStatus.Success then
			n.waypoints = n.path:GetWaypoints()
			n.index = math.min(2, #n.waypoints)
			n.failed = false
			issue(n)
		else
			n.waypoints = {}
			n.index = 0
			n.failed = true
		end
	end)
end

-- Дошёл (или пути нет и не считается). failed — путь не найден, нужна другая цель.
function BotNavigator.isIdle(n: Navigator): boolean
	if n.computing then
		return false
	end
	if n.direct then
		return n.goal == nil or (n.root.Position - n.goal).Magnitude <= BotConfig.WaypointReach
	end
	return n.index == 0 or n.index > #n.waypoints
end

-- Идти к goal по пути. К движущейся цели путь пересчитывается не чаще RepathInterval.
function BotNavigator.moveTo(n: Navigator, goal: Vector3, now: number)
	n.direct = false
	local busy = n.computing or not BotNavigator.isIdle(n)
	local sameGoal = n.goal ~= nil and ((n.goal :: Vector3) - goal).Magnitude <= BotConfig.WaypointReach
	local throttled = now - n.lastPathAt < BotConfig.RepathInterval
	if sameGoal and (busy or (n.failed and throttled)) then
		return
	end
	if busy and throttled then
		return
	end
	n.goal = goal
	compute(n, goal, now)
end

-- Короткий шаг без пути (стрейф в бою).
function BotNavigator.moveDirect(n: Navigator, goal: Vector3)
	n.token += 1
	n.computing = false
	n.waypoints = {}
	n.index = 0
	n.goal = goal
	n.direct = true
	if not isTraversing(n) then
		n.humanoid:MoveTo(goal)
	end
end

function BotNavigator.stop(n: Navigator)
	n.token += 1
	n.computing = false
	n.waypoints = {}
	n.index = 0
	n.goal = nil
	n.direct = false
	n.humanoid:MoveTo(n.root.Position)
end

local function checkStuck(n: Navigator, now: number)
	if now - n.progressAt < BotConfig.StuckTime then
		return
	end
	local moved = (n.root.Position - n.progressPos).Magnitude
	n.progressAt = now
	n.progressPos = n.root.Position
	if moved >= BotConfig.StuckMinProgress or BotNavigator.isIdle(n) then
		return
	end
	n.humanoid.Jump = true
	if n.goal and not n.direct then
		compute(n, n.goal, now)
	end
end

-- Паркур закончился: ядро оставило Humanoid:Move(dir) — без новой команды бот ушёл бы по прямой.
-- Достигнутую точку пропускаем, иначе повторяем MoveTo к текущей цели (без повторного хука).
local function resume(n: Navigator)
	if n.direct then
		if n.goal then
			n.humanoid:MoveTo(n.goal :: Vector3)
		end
		return
	end
	local wp = n.waypoints[n.index]
	if not wp then
		n.humanoid:MoveTo(n.root.Position)
		return
	end
	local flat = wp.Position - n.root.Position
	if Vector3.new(flat.X, 0, flat.Z).Magnitude <= BotConfig.WaypointReach then
		n.index += 1
		issue(n)
	else
		n.humanoid:MoveTo(wp.Position)
	end
end

-- Каждый кадр: смена точки пути при подходе, ожидание хука паркура, застревание.
function BotNavigator.update(n: Navigator, now: number)
	if isTraversing(n) then
		n.traversing = true
		n.progressAt = now
		n.progressPos = n.root.Position
		return
	end
	if n.traversing then
		n.traversing = false
		resume(n)
	end
	local wp = n.waypoints[n.index]
	if wp then
		local flat = wp.Position - n.root.Position
		flat = Vector3.new(flat.X, 0, flat.Z)
		if flat.Magnitude <= BotConfig.WaypointReach then
			n.index += 1
			issue(n)
		end
	end
	checkStuck(n, now)
end

return BotNavigator
