--!strict
-- Серверная часть техник v0.1 (GDD §4.2): кулдауны, владение, эффект, лимиты экземпляров.
-- ShadowStep/WindLeap двигает клиент (он владелец физики персонажа) — сервер выдаёт «разрешение»
-- MovementGuard-у на лишнее перемещение. У ботов сервер двигает сам.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatLogic = require(ReplicatedStorage.shared.combat.CombatLogic)
local EventData = require(ReplicatedStorage.shared.combat.EventData)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local AntiCheatConfig = require(script.Parent.AntiCheatConfig)
local Combatants = require(script.Parent.Combatants)
local World = require(script.Parent.World)
local Ctx = require(script.Parent.Ctx)
local Projectiles = require(script.Parent.Projectiles)
local Weapons = require(script.Parent.Weapons)

type Rec = Combatants.Rec
export type Input = { seq: number, id: string, origin: Vector3, dir: Vector3, t: number }

local Techniques = {}

-- Высота обычного прыжка гуманоида (studs).
function Techniques.jumpHeight(hum: Humanoid): number
	if hum.UseJumpPower then
		return hum.JumpPower ^ 2 / (2 * workspace.Gravity)
	end
	return hum.JumpHeight
end

local function flat(v: Vector3, fallback: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else fallback
end

local function shadowStep(rec: Rec, input: Input, now: number, cfg: any)
	local dist = cfg.dashDistance or 14
	rec.noAttackUntil = now + (cfg.noAttackTime or 0.15)
	Ctx.allowMove(rec, dist + 2, 0, 0.6)
	if rec.kind == "Bot" then
		local root = Combatants.root(rec)
		local model = rec.model
		if root and model then
			local dir = flat(input.dir, root.CFrame.LookVector)
			local wall = World.wall(root.Position, dir * dist, false)
			local go = if wall then math.max((wall.Position - root.Position).Magnitude - 1.5, 0) else dist
			model:PivotTo(model:GetPivot() + dir * go)
		end
	end
end

local function windLeap(rec: Rec, cfg: any)
	local hum = Combatants.humanoid(rec)
	local base = if hum then Techniques.jumpHeight(hum) else 7.2
	local mult = cfg.jumpMultiplier or 2.5
	local slowFall = cfg.slowFallTime or 1
	Ctx.allowMove(rec, 0, base * (mult - 1) + 1, 1.5 + slowFall)
	if rec.kind == "Bot" then
		local root = Combatants.root(rec)
		if root then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, CombatLogic.jumpVelocity(base * mult, workspace.Gravity), v.Z)
		end
	end
end

function Techniques.handle(rec: Rec, input: Input, now: number)
	local cfg = TechniqueConfig[input.id]
	if cfg == nil then
		Ctx.violation(rec, "input", "technique_id")
		return Ctx.reject(rec, input.seq, "unknown")
	end
	if rec.kind == "Player" and input.id ~= rec.technique then
		return Ctx.reject(rec, input.seq, "notequipped")
	end
	if not CombatLogic.ready(now, rec.techLast[input.id], cfg.cooldown - AntiCheatConfig.CooldownSlack) then
		return Ctx.reject(rec, input.seq, "cooldown")
	end
	local root = Combatants.root(rec)
	if root == nil then
		return Ctx.reject(rec, input.seq, "state")
	end
	local dir = if input.dir.Magnitude > 1e-3 then input.dir.Unit else root.CFrame.LookVector
	if input.id == "ShadowStep" then
		shadowStep(rec, input, now, cfg)
	elseif input.id == "InkVeil" then
		local origin = if Weapons.validOrigin(rec, input.origin) then input.origin else World.chest(root.Position)
		if not Projectiles.spawnInk(rec, origin, dir) then
			return Ctx.reject(rec, input.seq, "limit")
		end
	elseif input.id == "WindLeap" then
		windLeap(rec, cfg)
	else
		return Ctx.reject(rec, input.seq, "unsupported")
	end
	rec.techLast[input.id] = now
	Ctx.emit({
		kind = "Technique",
		actor = rec,
		from = root.Position,
		to = root.Position + dir,
		data = EventData.encode({ tech = input.id, phase = "Cast", seq = input.seq }),
	})
end

return Techniques
