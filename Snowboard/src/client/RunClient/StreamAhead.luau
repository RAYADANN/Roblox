--!strict
-- StreamAhead (streaming-fix 19.11): подгрузка карты ВПЕРЕДИ райдера во время заезда.
-- Зачем: StreamingEnabled + скорость 150–230 studs/s — стрим вокруг игрока не успевает, а с
-- StreamingIntegrityMode = PauseOutsideLoadedArea Roblox ставил системную паузу посреди спуска. Теперь режим Disabled
-- (пауз нет), а чтобы земля впереди была загружена заранее, клиент раз в INTERVAL просит у сервера
-- player:RequestStreamAroundAsync в точке впереди: по ломаной трассы (RunStart.track) на LOOK_TIME секунд хода,
-- без трассы — pos + скорость × LOOK_TIME. Один запрос за раз (не копим очередь), pcall, без ожидания в Heartbeat.
-- Единственное место запросов во время Riding (старт/PlayPrep/Revive стримят PlayService/RunManager — не дублируем).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local StreamAhead = {}

local INTERVAL = 0.6 -- с между запросами: при 230 studs/s это ~140 studs хода — точки перекрываются радиусом стрима
local LOOK_TIME = 2.5 -- с хода вперёд (230 studs/s → ~575 studs)
local MIN_AHEAD = 96 -- studs: на малой скорости всё равно смотрим немного вперёд
local MAX_AHEAD = 600 -- studs: дальше не просим (память телефона; дальнюю картинку даёт StreamingTargetRadius)
local TIMEOUT = 2 -- с: RequestStreamAroundAsync ждёт не дольше (иначе следующий запрос уже про другую точку)

local player = Players.LocalPlayer
local acc = 0
local busy = false
local lastPos: Vector3? = nil
local seg = 1 -- кэш ближайшего сегмента ломаной (идём только вперёд)
local trackRef: { Vector3 }? = nil
local count = 0

function StreamAhead.Reset()
	acc, lastPos, seg, trackRef = INTERVAL, nil, 1, nil -- первый запрос — сразу на первом шаге
end

-- Ближайший сегмент ломаной к pos (ищем от кэша вперёд на несколько сегментов) и параметр t на нём.
local function nearest(points: { Vector3 }, pos: Vector3): (number, number)
	local bestI, bestT, bestD = seg, 0, math.huge
	local from = math.max(1, seg - 1)
	local to = math.min(#points - 1, seg + 12)
	for i = from, to do
		local a, b = points[i], points[i + 1]
		local ab = b - a
		local len2 = ab:Dot(ab)
		local t = if len2 > 1e-6 then math.clamp((pos - a):Dot(ab) / len2, 0, 1) else 0
		local d = (pos - (a + ab * t)).Magnitude
		if d < bestD then
			bestI, bestT, bestD = i, t, d
		end
	end
	return bestI, bestT
end

-- Точка на ломаной на `dist` studs вперёд от проекции pos.
local function alongTrack(points: { Vector3 }, pos: Vector3, dist: number): Vector3?
	if #points < 2 then
		return nil
	end
	local i, t = nearest(points, pos)
	seg = i
	local p = points[i]:Lerp(points[i + 1], t)
	local left = dist
	while i < #points do
		local nxt = points[i + 1]
		local d = (nxt - p).Magnitude
		if d >= left then
			return p + (nxt - p).Unit * left
		end
		left -= d
		p = nxt
		i += 1
	end
	return p -- конец трассы (финиш)
end

local function request(at: Vector3)
	busy = true
	count += 1
	if RunService:IsStudio() then -- проверка агентом: атрибут живёт только в Play-сессии (на LocalPlayer)
		player:SetAttribute("DevStreamAhead", count)
	end
	task.spawn(function()
		local ok, err = pcall(player.RequestStreamAroundAsync, player, at, TIMEOUT)
		if not ok and not string.find(tostring(err), "StreamingEnabled", 1, true) then
			warn("[StreamAhead] request failed:", err)
		end
		busy = false
	end)
end

-- Шаг из Heartbeat (только фаза Riding). points — ломаная трассы заезда (может быть пустой).
function StreamAhead.Step(dt: number, pos: Vector3, points: { Vector3 }?)
	acc += dt
	if acc < INTERVAL or busy or not workspace.StreamingEnabled then
		return
	end
	local vel = if lastPos then (pos - lastPos) / acc else Vector3.zero
	lastPos = pos
	acc = 0
	local speed = vel.Magnitude
	local dist = math.clamp(speed * LOOK_TIME, MIN_AHEAD, MAX_AHEAD)
	if points ~= trackRef then
		trackRef, seg = points, 1
	end
	local at = if points then alongTrack(points, pos, dist) else nil
	if not at then
		if speed < 1 then
			return
		end
		at = pos + vel.Unit * dist
	end
	request(at)
end

-- Studio-отладка: сколько запросов отправлено.
function StreamAhead.Count(): number
	return count
end

return StreamAhead
