--!strict
-- Итог полёта ножа: попадание в бойца = убийство (§14.5), иначе нож втыкается в мир.
-- Подписывается на ProjectileSim и рассылает события через CombatNet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local KnifeBallistics = require(ReplicatedStorage.shared.combat.KnifeBallistics)
local Participants = require(ReplicatedStorage.shared.combat.Participants)
local HitRegLog = require(ReplicatedStorage.shared.combat.HitRegLog)
local ActorRegistry = require(script.Parent.ActorRegistry)
local ProjectileSim = require(script.Parent.ProjectileSim)
local Ragdoll = require(script.Parent.Ragdoll)
local BodyKnives = require(script.Parent.BodyKnives)
local CombatStats = require(script.Parent.CombatStats)
local CombatNet = require(script.Parent.CombatNet)

export type Deps = {
	canDamage: (victim: Model, attacker: Model) -> boolean,
	onHit: (attacker: Model, victim: Model, part: BasePart, position: Vector3) -> (),
	onKill: (killer: Model, victim: Model, coins: number, headshot: boolean) -> (), -- coins: награда убийце-игроку (начисляет server/init)
	onStuck: (part: BasePart, material: string, position: Vector3, normal: Vector3) -> (),
}

local KillResolver = {}

local function stickMaterial(part: BasePart, material: Enum.Material): string
	local custom = part:GetAttribute(CombatConfig.StickMaterialAttribute)
	if typeof(custom) == "string" and custom ~= "" then
		return custom
	end
	return material.Name
end

local function kill(deps: Deps, p: ProjectileSim.Projectile, victim: ActorRegistry.Actor, part: BasePart, position: Vector3)
	local direction = KnifeBallistics.velocity(p.direction, p.tau).Unit
	victim.alive = false

	-- Нож в теле и рэгдолл — до Health = 0, чтобы Roblox не успел разобрать персонажа.
	BodyKnives.attach(victim.model, part, position, direction, p.knifeId, p.shooter and p.shooter:GetAttribute("KnifeSkin"))
	local impulse = direction * CombatConfig.KillImpulse + Vector3.yAxis * CombatConfig.KillImpulseUp
	Ragdoll.apply(victim.model, part, position, impulse)
	victim.humanoid.Health = 0

	local killerActor = ActorRegistry.get(p.shooter)
	local killerHolder: Instance? = if killerActor then (killerActor.player or killerActor.model) else p.shooter
	local victimHolder: Instance = victim.player or victim.model
	local streak = CombatStats.recordKill(killerHolder, victimHolder)
	-- Хедшот: часть, в которую попал серверный луч (HitboxHistory, стандартный хитбокс), — Head.
	-- Бонус +CombatConfig.HeadshotCoins монет (и +XP в QuestServer) — coder-hs2, RA C6.
	local headshot = part.Name == CombatConfig.HeadshotPart
	-- монеты только убийце-игроку (не боту, не себе); одна сумма уходит и в сеть, и в начисление
	local coins = if killerActor and killerActor.player and killerActor.player ~= victim.player
		then MatchConfig.KillCoins + (if headshot then CombatConfig.HeadshotCoins else 0)
		else 0
	if coins > 0 and killerActor and killerActor.player then
		-- пасс 2× Coins (eco_stage5): множитель ставит экономика атрибутом Player CoinMultiplier
		local mult = killerActor.player:GetAttribute("CoinMultiplier")
		if typeof(mult) == "number" and mult > 1 then
			coins = math.floor(coins * mult)
		end
	end

	CombatNet.broadcastImpact(p, position, -direction, part, "Flesh", victim.model)
	CombatNet.broadcastKill(p.shooter, victim.model, Participants.displayName(p.shooter), Participants.displayName(victim.model), p.knifeId, streak, coins, headshot)
	deps.onHit(p.shooter, victim.model, part, position)
	deps.onKill(p.shooter, victim.model, coins, headshot)
end

function KillResolver.start(deps: Deps)
	ProjectileSim.setHandlers({
		onActorHit = function(p, victim, part, position)
			if not deps.canDamage(victim.model, p.shooter) then
				if HitRegLog.enabled() then
					local m = victim.model
					HitRegLog.log("server", `{p.shooter.Name}#{p.seq}: SHIELD {m.Name} — Invulnerable={m:GetAttribute(CombatConfig.InvulnerableAttribute)} InLobby={m:GetAttribute("InLobby")} ForceField={m:FindFirstChildOfClass("ForceField") ~= nil} (или фаза матча не Playing)`)
				end
				-- Защищённая цель (спавн): нож гаснет на ней без убийства.
				CombatNet.broadcastImpact(p, position, -p.direction, part, "Shield", victim.model)
				return
			end
			kill(deps, p, victim, part, position)
		end,
		onWorldHit = function(p, hit)
			local material = stickMaterial(hit.part, hit.material)
			CombatNet.broadcastImpact(p, hit.position, hit.normal, hit.part, material, nil)
			deps.onStuck(hit.part, material, hit.position, hit.normal)
		end,
		onExpired = function() end,
	})
end

return KillResolver
