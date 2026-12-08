--!strict
-- Серверные решения по оружию: выстрел (hitscan + лаг-компенсация), удар, бросок, смена, отбивание.
-- Клиент присылает намерение; всё решается здесь (GDD §4.1, §4.3-bis, §5).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local CombatLogic = require(ReplicatedStorage.shared.combat.CombatLogic)
local EventData = require(ReplicatedStorage.shared.combat.EventData)
local AntiCheatConfig = require(script.Parent.AntiCheatConfig)
local Combatants = require(script.Parent.Combatants)
local LagHistory = require(script.Parent.LagHistory)
local World = require(script.Parent.World)
local Ctx = require(script.Parent.Ctx)
local Projectiles = require(script.Parent.Projectiles)

type Rec = Combatants.Rec
export type Input = {
	seq: number,
	action: string,
	origin: Vector3,
	dir: Vector3,
	charge: number,
	t: number,
}

local Weapons = {}

local rng = Random.new()
local SLACK = AntiCheatConfig.CooldownSlack

local function rewindOf(rec: Rec): number
	return LagHistory.rewindFor(Ctx.ping(rec), CombatConfig.Deflect.maxLagComp)
end

local function ready(now: number, last: number?, cooldown: number): boolean
	return CombatLogic.ready(now, last, cooldown - SLACK)
end

-- origin должен быть рядом с корнем на сервере и не «за стеной» от него.
function Weapons.validOrigin(rec: Rec, origin: Vector3): boolean
	local root = Combatants.root(rec)
	if root == nil then
		return false
	end
	local slack = AntiCheatConfig.MaxOriginOffset + root.AssemblyLinearVelocity.Magnitude * rewindOf(rec)
	if (origin - root.Position).Magnitude > slack then
		return false
	end
	return World.clear(World.chest(root.Position), origin)
end

local function equip(rec: Rec, w: Combatants.Weapon)
	-- неявная смена (клиент мог не прислать Swap) — без задержки, но фиксируем оружие
	if rec.equipped ~= w then
		Combatants.setWeapon(rec, w)
	end
end

-- Окно отбивания у жертвы в момент t, пуля/клинок летит в направлении travelDir.
function Weapons.isDeflecting(victim: Rec, t: number, travelDir: Vector3): boolean
	if victim.slashAt == nil then
		return false
	end
	local _, look = World.rootAt(victim, t)
	if look == nil then
		return false
	end
	return CombatLogic.isDeflect(look, travelDir, t - victim.slashAt, CombatConfig.Deflect.window, CombatConfig.Deflect.angleDeg)
end

-- Рикошет пули от отбившего в стрелка (луч с разбросом, нужен чистый путь).
local function ricochet(deflector: Rec, shooter: Rec)
	local dPos = World.rootAt(deflector, nil)
	local sPos = World.rootAt(shooter, nil)
	if dPos == nil or sPos == nil then
		return
	end
	local o, d, dist = CombatLogic.ricochet(World.chest(dPos), World.chest(sPos), CombatConfig.Deflect.ricochetSpreadDeg, rng:NextNumber(), rng:NextNumber())
	local reach = dist + 3
	local wall = World.wall(o, d * reach, false)
	local maxT = if wall then (wall.Position - o).Magnitude else reach
	local a, b = World.capsule(sPos)
	local hit, along = CombatLogic.rayHit(o, d, maxT, a, b, CombatConfig.Body.radius, CombatConfig.Gun.forgiveRadius)
	hit = hit and shooter.alive and along <= maxT
	local to = o + d * (if hit then along else maxT)
	Ctx.emit({ kind = "Deflect", actor = deflector, target = shooter, from = o, to = to })
	if hit then
		Ctx.kill(shooter, deflector, "Deflect")
	end
end

local function shoot(rec: Rec, input: Input, now: number)
	if not ready(now, rec.lastShot, CombatConfig.Gun.cooldown) then
		return Ctx.reject(rec, input.seq, "cooldown")
	end
	if not Weapons.validOrigin(rec, input.origin) then
		Ctx.violation(rec, "input", "origin")
		return Ctx.reject(rec, input.seq, "origin")
	end
	equip(rec, "Gun")
	rec.lastShot = now
	local dir = input.dir.Unit
	local tShot = now - rewindOf(rec)
	local range = CombatConfig.Gun.range
	local wall = World.wall(input.origin, dir * range, false)
	local maxT = if wall then (wall.Position - input.origin).Magnitude else range
	local best: Rec?, bestT = nil, maxT
	for _, enemy in Combatants.enemiesOf(rec) do
		local pos = World.rootAt(enemy, tShot)
		if pos then
			local a, b = World.capsule(pos)
			local hit, along = CombatLogic.rayHit(input.origin, dir, maxT, a, b, CombatConfig.Body.radius, CombatConfig.Gun.forgiveRadius)
			if hit and along <= bestT then
				best, bestT = enemy, along
			end
		end
	end
	local to = input.origin + dir * bestT
	Ctx.emit({ kind = "Shot", actor = rec, target = best, from = input.origin, to = to, data = EventData.encode({ seq = input.seq }) })
	if best == nil then
		return
	end
	if Weapons.isDeflecting(best, tShot, dir) then
		ricochet(best, rec)
	else
		Ctx.kill(best, rec, "Shot")
	end
end

local function slash(rec: Rec, input: Input, now: number)
	if now < rec.bladeAwayUntil then
		return Ctx.reject(rec, input.seq, "noblade")
	end
	if not ready(now, rec.lastSlash, CombatConfig.Blade.slashCooldown) then
		return Ctx.reject(rec, input.seq, "cooldown")
	end
	local root = Combatants.root(rec)
	if root == nil then
		return Ctx.reject(rec, input.seq, "state")
	end
	equip(rec, "Blade")
	local rewind = rewindOf(rec)
	rec.lastSlash = now
	rec.slashAt = now - rewind -- окно отбивания открыто с момента взмаха у клиента (GDD §4.3-bis)
	local look = Vector3.new(input.dir.X, 0, input.dir.Z)
	if look.Magnitude < 1e-3 then
		look = root.CFrame.LookVector
	end
	look = look.Unit
	local from = root.Position
	local tSlash = now - rewind
	local range = CombatConfig.Blade.slashRange + CombatConfig.Gun.forgiveRadius
	local best: Rec?, bestD = nil, math.huge
	for _, enemy in Combatants.enemiesOf(rec) do
		local pos = World.rootAt(enemy, tSlash)
		if pos and CombatLogic.slashHits(from, look, pos, range, CombatConfig.Blade.slashConeDeg) then
			local d = (pos - from).Magnitude
			if d < bestD and World.clear(World.chest(from), World.chest(pos)) then
				best, bestD = enemy, d
			end
		end
	end
	Ctx.emit({ kind = "Slash", actor = rec, target = best, from = from, to = from + look * CombatConfig.Blade.slashRange, data = EventData.encode({ seq = input.seq }) })
	if best then
		Ctx.kill(best, rec, "Slash")
	end
end

local function throw(rec: Rec, input: Input, now: number)
	if now < rec.bladeAwayUntil then
		return Ctx.reject(rec, input.seq, "noblade")
	end
	if input.charge < CombatConfig.Blade.chargeTime - 0.05 then
		return Ctx.reject(rec, input.seq, "charge")
	end
	if not Weapons.validOrigin(rec, input.origin) then
		Ctx.violation(rec, "input", "origin")
		return Ctx.reject(rec, input.seq, "origin")
	end
	if not Projectiles.spawnBlade(rec, input.origin, input.dir.Unit) then
		return Ctx.reject(rec, input.seq, "limit")
	end
	equip(rec, "Blade")
	local returnTime = CombatConfig.Blade.returnTime
	rec.bladeAwayUntil = now + returnTime - SLACK
	local model = rec.model
	task.delay(returnTime, function()
		if rec.model == model and rec.alive then
			Ctx.emit({ kind = "ThrowReturn", actor = rec })
		end
	end)
end

function Weapons.handle(rec: Rec, input: Input, now: number)
	local action = input.action
	if action == "Swap" then
		Combatants.setWeapon(rec, if rec.equipped == "Gun" then "Blade" else "Gun")
		rec.swapReadyAt = now + CombatConfig.SwapTime - SLACK
		return
	end
	if now < rec.swapReadyAt then
		return Ctx.reject(rec, input.seq, "swap")
	end
	if now < rec.noAttackUntil then
		return Ctx.reject(rec, input.seq, "noattack")
	end
	if action == "Shoot" then
		shoot(rec, input, now)
	elseif action == "Slash" then
		slash(rec, input, now)
	elseif action == "Throw" then
		throw(rec, input, now)
	end
end

return Weapons
