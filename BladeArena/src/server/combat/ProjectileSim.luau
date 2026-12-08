--!strict
-- Серверная симуляция ножей с лаг-компенсацией.
-- Время полёта tau считается от t0 (момент броска по общим часам). Нож на шаге tau
-- проверяется против бойцов в момент истории t0 + tau − rewind: так сервер видит
-- цель там, где её видел бросающий. Сразу после получения броска нож «догоняется»
-- на задержку сети (быстрый прогон от 0 до now − t0).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeBallistics = require(ReplicatedStorage.shared.combat.KnifeBallistics)
local HitRegLog = require(ReplicatedStorage.shared.combat.HitRegLog)
local ActorRegistry = require(script.Parent.ActorRegistry)

export type Projectile = {
	shooter: Model,
	seq: number,
	origin: Vector3,
	direction: Vector3,
	t0: number,
	rewind: number,
	tau: number,
	knifeId: string,
	diag: string?, -- dev (HitRegLog): ближайшая причина промаха по бойцу за полёт
}

export type WorldHit = {
	position: Vector3,
	normal: Vector3,
	part: BasePart,
	material: Enum.Material,
}

export type Handlers = {
	onActorHit: (Projectile, ActorRegistry.Actor, BasePart, Vector3) -> (),
	onWorldHit: (Projectile, WorldHit) -> (),
	onExpired: (Projectile) -> (),
}

local ProjectileSim = {}

local active: { Projectile } = {}
local handlers: Handlers? = nil
local lifetime = KnifeBallistics.lifetime()

function ProjectileSim.setHandlers(h: Handlers)
	handlers = h
end

function ProjectileSim.spawn(p: Projectile)
	table.insert(active, p)
end

local SLACK = CombatConfig.LagCompSlack

-- Попадание отрезка в бойца: сначала момент histTime, затем (только броски игроков, rewind > 0) соседние
-- моменты окна LagCompSlack — задержка интерполяции у клиента Roblox плавает, а InterpDelay — оценка.
local function actorRaycast(actor: ActorRegistry.Actor, p: Projectile, a: Vector3, segment: Vector3, histTime: number): (number?, BasePart?)
	local t, part = actor.history:raycastAt(a, segment, histTime, KnifeBallistics.segmentVsBox)
	if t or p.rewind <= 0 then
		return t, part
	end
	for i = 1, SLACK.Samples do
		local k = i / SLACK.Samples
		t, part = actor.history:raycastAt(a, segment, histTime - SLACK.Back * k, KnifeBallistics.segmentVsBox)
		if t then
			HitRegLog.log("server", `{p.shooter.Name}#{p.seq}: окно лаг-компенсации спасло попадание в {actor.model.Name} (−{math.floor(SLACK.Back * k * 1000)} мс)`)
			return t, part
		end
		if SLACK.Forward > 0 then
			t, part = actor.history:raycastAt(a, segment, histTime + SLACK.Forward * k, KnifeBallistics.segmentVsBox)
			if t then
				HitRegLog.log("server", `{p.shooter.Name}#{p.seq}: окно лаг-компенсации спасло попадание в {actor.model.Name} (+{math.floor(SLACK.Forward * k * 1000)} мс)`)
				return t, part
			end
		end
	end
	return nil, nil
end

-- Ближайший боец на отрезке в момент истории histTime. Возвращает долю, бойца, часть.
local function actorHit(p: Projectile, a: Vector3, b: Vector3, histTime: number): (number?, ActorRegistry.Actor?, BasePart?)
	local segment = b - a
	local bestT: number? = nil
	local bestActor: ActorRegistry.Actor? = nil
	local bestPart: BasePart? = nil
	for _, actor in ActorRegistry.all() do
		if actor.alive and actor.model ~= p.shooter then
			local rootPos = actor.history:rootPositionAt(histTime)
			if KnifeBallistics.distanceToSegment(rootPos, a, b) <= CombatConfig.CoarseHitRadius then
				local t, part = actorRaycast(actor, p, a, segment, histTime)
				if t and (bestT == nil or t < bestT) then
					bestT, bestActor, bestPart = t, actor, part
				end
			end
		end
	end
	return bestT, bestActor, bestPart
end

-- Dev (HitRegLog): почему этот шаг не убил бойца рядом с лучом. Пишет первую найденную причину в p.diag.
local function diagnose(p: Projectile, a: Vector3, b: Vector3, histTime: number, worldT: number, now: number)
	if p.diag or p.rewind <= 0 then
		return -- одна причина на нож; только броски игроков
	end
	local segment = b - a
	for _, actor in ActorRegistry.all() do
		if actor.model ~= p.shooter and KnifeBallistics.distanceToSegment(actor.root.Position, a, b) <= CombatConfig.CoarseHitRadius then
			local name = actor.model.Name
			if not actor.alive then
				p.diag = `{name}: уже мёртв на сервере (alive=false)`
				return
			end
			local tHist = actor.history:raycastAt(a, segment, histTime, KnifeBallistics.segmentVsBox)
			if tHist and tHist > worldT then
				p.diag = `{name}: БЛОК МИРОМ — луч сервера упёрся в стену раньше хитбокса`
				return
			end
			local tNow = actor.history:raycastAt(a, segment, now, KnifeBallistics.segmentVsBox)
			if tNow and not tHist then
				p.diag = `{name}: ЛАГ-КОМП — попал бы в «сейчас», но не в перемотанное время (rewind {math.floor(p.rewind * 1000)} мс)`
				return
			end
			local wide = actor.history:raycastAt(a, segment, histTime, function(o, s, cf, size, pad)
				return KnifeBallistics.segmentVsBox(o, s, cf, size, pad + 1.5)
			end)
			if wide then
				p.diag = `{name}: ХИТБОКС — мимо стандартного хитбокса меньше чем на 1.5 studs`
				return
			end
		end
	end
end

-- Один подшаг. true — нож завершён.
local function step(p: Projectile, dt: number, h: Handlers): boolean
	local a = KnifeBallistics.position(p.origin, p.direction, p.tau)
	local b = KnifeBallistics.position(p.origin, p.direction, p.tau + dt)
	local histTime = p.t0 + p.tau + dt * 0.5 - p.rewind

	local world = workspace:Raycast(a, b - a, ActorRegistry.raycastParams())
	local worldT = if world then (world.Position - a).Magnitude / math.max((b - a).Magnitude, 1e-6) else math.huge

	local hitT, actor, part = actorHit(p, a, b, histTime)
	if hitT and actor and part and hitT <= worldT then
		h.onActorHit(p, actor, part, a + (b - a) * hitT)
		return true
	end
	if HitRegLog.enabled() then
		diagnose(p, a, b, histTime, worldT, histTime + p.rewind)
	end
	if world then
		if p.diag then
			HitRegLog.log("server", `{p.shooter.Name}#{p.seq}: MISS -> world {world.Instance:GetFullName()}; причина: {p.diag}`)
		end
		local hitPart = world.Instance
		if hitPart:IsA("BasePart") then
			h.onWorldHit(p, {
				position = world.Position,
				normal = world.Normal,
				part = hitPart,
				material = world.Material,
			})
		else
			h.onExpired(p) -- Terrain и прочее без BasePart-формы: нож просто гаснет
		end
		return true
	end
	p.tau += dt
	if p.tau >= lifetime then
		if p.diag then
			HitRegLog.log("server", `{p.shooter.Name}#{p.seq}: MISS -> улетел; причина: {p.diag}`)
		end
		h.onExpired(p)
		return true
	end
	return false
end

-- Продвигает нож до текущего времени. true — завершён.
function ProjectileSim.advance(p: Projectile, now: number): boolean
	local h = handlers
	if not h then
		return true
	end
	local target = math.min(now - p.t0, lifetime)
	while p.tau < target - 1e-6 do
		local dt = math.min(CombatConfig.SimStep, target - p.tau)
		if step(p, dt, h) then
			return true
		end
	end
	return p.tau >= lifetime
end

function ProjectileSim.update(now: number)
	for i = #active, 1, -1 do
		if ProjectileSim.advance(active[i], now) then
			table.remove(active, i)
		end
	end
end

return ProjectileSim
