--!strict
-- Серверные снаряды: брошенный клинок (GDD §4.1) и сгусток Ink Veil (GDD §4.2).
-- Только математика (без Part-ов): клиенты рисуют полёт по ThrowStart / Technique-событиям.
-- Лимиты экземпляров на игрока и на сервер — защита от краша (GDD §5).

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local CombatLogic = require(ReplicatedStorage.shared.combat.CombatLogic)
local EventData = require(ReplicatedStorage.shared.combat.EventData)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local AntiCheatConfig = require(script.Parent.AntiCheatConfig)
local Combatants = require(script.Parent.Combatants)
local World = require(script.Parent.World)
local Ctx = require(script.Parent.Ctx)

type Rec = Combatants.Rec
type Projectile = {
	kind: "Blade" | "Ink",
	owner: Rec,
	matchId: string?,
	pos: Vector3,
	vel: Vector3,
	age: number,
	maxAge: number,
	radius: number,
	hit: { [Rec]: boolean },
}

local Projectiles = {}

local active: { Projectile } = {}
local inkCount = 0

local function countFor(owner: Rec, kind: string): number
	local n = 0
	for _, p in active do
		if p.owner == owner and p.kind == kind then
			n += 1
		end
	end
	return n
end

function Projectiles.spawnBlade(owner: Rec, origin: Vector3, dir: Vector3): boolean
	if #active >= AntiCheatConfig.MaxServerProjectiles or countFor(owner, "Blade") >= 1 then
		return false
	end
	local speed = CombatConfig.Blade.throwSpeed
	table.insert(active, {
		kind = "Blade",
		owner = owner,
		matchId = owner.matchId,
		pos = origin,
		vel = CombatLogic.throwVelocity(dir, speed),
		age = 0,
		maxAge = CombatConfig.Blade.throwMaxTime,
		radius = CombatConfig.Blade.throwRadius,
		hit = {},
	})
	Ctx.emit({ kind = "ThrowStart", actor = owner, from = origin, to = origin + dir, data = EventData.encode({ speed = speed }) })
	return true
end

function Projectiles.spawnInk(owner: Rec, origin: Vector3, dir: Vector3): boolean
	local cfg = TechniqueConfig.InkVeil
	local perPlayer = cfg.maxActivePerPlayer or 1
	if #active >= AntiCheatConfig.MaxServerProjectiles or inkCount >= AntiCheatConfig.MaxInkVeilPerServer then
		return false
	end
	if countFor(owner, "Ink") >= perPlayer then
		return false
	end
	local speed = cfg.projectileSpeed or 70
	inkCount += 1
	table.insert(active, {
		kind = "Ink",
		owner = owner,
		matchId = owner.matchId,
		pos = origin,
		vel = dir.Unit * speed,
		age = 0,
		maxAge = (cfg.projectileRange or 120) / speed,
		radius = cfg.projectileRadius or 4,
		hit = {},
	})
	return true
end

-- Ближайший враг, задетый отрезком [a, b] с радиусом снаряда. Возвращает (враг, доля 0..1).
local function sweep(p: Projectile, a: Vector3, b: Vector3): (Rec?, number)
	local best: Rec?, bestS = nil, math.huge
	for _, enemy in Combatants.enemiesOf(p.owner) do
		if not p.hit[enemy] then
			local pos = World.rootAt(enemy, nil)
			if pos then
				local c1, c2 = World.capsule(pos)
				local d, s = CombatLogic.segmentDistance(a, b, c1, c2)
				if d <= p.radius + CombatConfig.Body.radius and s < bestS then
					best, bestS = enemy, s
				end
			end
		end
	end
	return best, bestS
end

local function stepBlade(p: Projectile, dt: number): boolean
	local newPos, newVel = CombatLogic.throwStep(p.pos, p.vel, dt, CombatConfig.Blade.throwGravity)
	local wall = World.wall(p.pos, newPos - p.pos, true)
	local segEnd = if wall then wall.Position else newPos
	local victim, s = sweep(p, p.pos, segEnd)
	if victim then
		local hitPos = p.pos:Lerp(segEnd, s)
		local deflect = false
		if victim.slashAt then
			local _, look = World.rootAt(victim, nil)
			if look then
				deflect = CombatLogic.isDeflect(look, p.vel, os.clock() - victim.slashAt, CombatConfig.Deflect.window, CombatConfig.Deflect.angleDeg)
			end
		end
		if deflect then
			Ctx.emit({ kind = "Clash", actor = victim, target = p.owner, to = hitPos })
		else
			Ctx.emit({ kind = "ThrowHit", actor = p.owner, target = victim, to = hitPos })
			Ctx.kill(victim, p.owner, "Throw")
		end
		return false
	end
	if wall then
		Ctx.emit({ kind = "ThrowHit", actor = p.owner, to = wall.Position, data = EventData.encode({ normal = `{wall.Normal.X},{wall.Normal.Y},{wall.Normal.Z}` }) })
		return false
	end
	p.pos, p.vel = newPos, newVel
	return true
end

local function stepInk(p: Projectile, dt: number): boolean
	local newPos = p.pos + p.vel * dt
	-- летит сквозь стены: проверяем только бойцов; каждый задет максимум один раз
	while true do
		local victim = sweep(p, p.pos, newPos)
		if victim == nil then
			break
		end
		p.hit[victim] = true
		Ctx.emit({ kind = "Technique", actor = p.owner, target = victim, to = newPos, data = EventData.encode({ tech = "InkVeil", phase = "Hit" }) })
	end
	p.pos = newPos
	return true
end

local function step(dt: number)
	for i = #active, 1, -1 do
		local p = active[i]
		p.age += dt
		local keep = p.owner.matchId == p.matchId and p.age <= p.maxAge
		if keep then
			keep = if p.kind == "Blade" then stepBlade(p, dt) else stepInk(p, dt)
		end
		if not keep then
			if p.kind == "Ink" then
				inkCount -= 1
				Ctx.emit({ kind = "Technique", actor = p.owner, to = p.pos, data = EventData.encode({ tech = "InkVeil", phase = "End" }) })
			end
			table.remove(active, i)
		end
	end
end

-- Снять все снаряды владельца (выход из матча / уход игрока).
function Projectiles.clearOwner(owner: Rec)
	for i = #active, 1, -1 do
		if active[i].owner == owner then
			if active[i].kind == "Ink" then
				inkCount -= 1
			end
			table.remove(active, i)
		end
	end
end

function Projectiles.start()
	RunService.Heartbeat:Connect(function(dt)
		if #active > 0 then
			step(math.min(dt, 0.1))
		end
	end)
end

return Projectiles
