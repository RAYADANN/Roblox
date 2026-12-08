--!strict
-- Реакция на CombatEvent от сервера: подтверждения своих действий, действия других (Fx/звук),
-- Rejected → откат предсказания, хит-маркер, хит-стоп, тряска, kill-cam, отбивание, Ink Veil.
-- Соглашение по полям — src/shared/combat/EventData.luau и отчёт coder-combat_v01.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local EventData = require(ReplicatedStorage.shared.combat.EventData)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local Fx = require(ReplicatedStorage.shared.vfx.Fx)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Zap = require(script.Parent.Parent.net.NetClient)
local WeaponActions = require(script.Parent.WeaponActions)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local CombatFeedback = require(script.Parent.CombatFeedback)
local WeaponVisuals = require(script.Parent.WeaponVisuals)
local ThrowVisual = require(script.Parent.ThrowVisual)
local Targets = require(script.Parent.Targets)

type Ev = {
	kind: string,
	actor: Player?,
	target: Player?,
	actorModel: Model?,
	targetModel: Model?,
	from: Vector3?,
	to: Vector3?,
	skin: string?,
	data: string?,
}

local FEEL = CombatConfig.Feel
local DEF = CombatConfig.Deflect
local player = Players.LocalPlayer
local CombatEvents = {}

-- активные чужие броски: ключ — актёр (Player) или имя бота
local thrown: { [any]: ThrowVisual.Handle } = {}

local function charOf(p: Player?): Model?
	return p and p.Character
end

-- У ботов нет Player: сервер шлёт actorModel/targetModel (net.zap).
local function actorKey(ev: Ev, _d: { [string]: string }): any
	return ev.actor or ev.actorModel or "?"
end

local function actorModel(ev: Ev, _d: { [string]: string }): Model?
	return ev.actorModel or charOf(ev.actor)
end

local function victimModel(ev: Ev, _d: { [string]: string }): Model?
	return ev.targetModel or charOf(ev.target)
end

local function parseNormal(d: { [string]: string }): Vector3?
	local x, y, z = string.match(d.normal or "", "^([^,]+),([^,]+),([^,]+)$")
	if x and y and z then
		return Vector3.new(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0)
	end
	return nil
end

local function onRejected(d: { [string]: string })
	local seq = tonumber(d.seq)
	local st = WeaponActions.state()
	local p = seq and st.pending[seq]
	if p then
		st.pending[seq :: number] = nil
		p.undo()
	end
	CombatFeedback.callout("NOT REGISTERED", Color3.fromRGB(200, 200, 200))
	CombatFeedback.sound("combat_rejected", 0)
	Logger.debug("combat", `rejected seq={d.seq} reason={d.reason}`)
end

local function onShot(ev: Ev, d: { [string]: string }, mine: boolean)
	if mine then
		return -- попадание = убийство: хит-маркер придёт с Kill
	end
	local m = actorModel(ev, d)
	if m then
		WeaponVisuals.set(m, "Gun")
		local gun = WeaponVisuals.model(m, "Gun")
		if gun then
			Fx.Muzzle(gun, ev.skin or "GunBase")
		end
	end
	local from = (m and WeaponVisuals.muzzlePos(m)) or ev.from
	if from and ev.to then
		Fx.Tracer(from, ev.to, ev.skin or "GunBase")
	end
	CombatFeedback.sound("combat_shot")
end

local function onThrowStart(ev: Ev, d: { [string]: string }, mine: boolean)
	if mine or ev.from == nil or ev.to == nil then
		return
	end
	local m = actorModel(ev, d)
	local dir = (ev.to :: Vector3) - (ev.from :: Vector3)
	if dir.Magnitude < 1e-3 then
		return
	end
	if m then
		WeaponVisuals.set(m, "Blade", true)
	end
	local key = actorKey(ev, d)
	local old = thrown[key]
	if old then
		old.stop(nil)
	end
	thrown[key] = ThrowVisual.launch(ev.from :: Vector3, dir.Unit, ev.skin, if m then { m } else {})
	CombatFeedback.sound("combat_throw")
end

local function onThrowEnd(ev: Ev, d: { [string]: string }, mine: boolean, returned: boolean)
	local key = actorKey(ev, d)
	local h = if mine then WeaponActions.localThrow() else thrown[key]
	if h and not returned then
		h.stop(ev.to)
		if not mine then
			thrown[key] = nil
		end
		if ev.to and ev.target == nil and ev.targetModel == nil then
			Fx.Impact(ev.to :: Vector3, parseNormal(d) or Vector3.yAxis, "Blade")
		end
	end
	if returned then
		local m = if mine then player.Character else actorModel(ev, d)
		WeaponVisuals.setBladeAway(m, false)
		if mine then
			WeaponActions.state().bladeAwayUntil = 0
		end
	end
end

local function onKill(ev: Ev, d: { [string]: string }, mine: boolean)
	local victim = victimModel(ev, d)
	if victim then
		Fx.Kill(victim, ev.actor, d.finisher)
	end
	if mine then
		CombatFeedback.hitMarker(true)
		CombatFeedback.callout("ELIMINATED", Color3.fromRGB(255, 80, 80))
		ShoulderCamera.freeze(FEEL.killHitStop)
		CombatFeedback.freezeAnimations({ victim, player.Character } :: any, FEEL.killHitStop)
		CombatFeedback.haptic(0.8, 0.1)
	end
	if ev.target == player then
		local st = WeaponActions.state()
		st.alive = false
		ShoulderCamera.addTrauma(FEEL.deathTrauma)
		CombatFeedback.haptic(1, 0.25)
		local killer = actorModel(ev, d)
		local fallback = ev.from
		ShoulderCamera.killCam(function(): Vector3?
			local pos = killer and Targets.rootPos(killer)
			return pos or fallback
		end, FEEL.killCamTime)
	end
end

local function onDeflect(ev: Ev, d: { [string]: string }, mine: boolean)
	local pos = ev.from or (actorModel(ev, d) and Targets.rootPos(actorModel(ev, d) :: Model)) or Vector3.zero
	local dir = if ev.to and ev.from then (ev.to :: Vector3) - (ev.from :: Vector3) else Vector3.zAxis
	Fx.Deflect(pos, if dir.Magnitude > 0 then dir.Unit else Vector3.zAxis)
	CombatFeedback.sound("combat_deflect", 0.03)
	if mine then
		-- отбивший: хит-стоп 0.1, «slow-mo» 0.25 (зум FOV + заморозка), надпись
		ShoulderCamera.freeze(DEF.hitStop)
		ShoulderCamera.fovPunch(-12, DEF.slowMo)
		ShoulderCamera.addTrauma(FEEL.deflectTrauma)
		CombatFeedback.freezeAnimations({ player.Character } :: any, DEF.hitStop)
		CombatFeedback.callout("DEFLECT!", Color3.fromRGB(120, 220, 255))
		CombatFeedback.haptic(0.7, 0.12)
	end
end

local function onTechnique(ev: Ev, d: { [string]: string }, mine: boolean)
	local tech = d.tech or d.value
	if tech == "InkVeil" and (d.phase == nil or d.phase == "Hit") then
		local def = TechniqueConfig.InkVeil
		local blindTime = def.blindTime or FEEL.inkVeilBlind
		local victim = ev.targetModel or (ev.target and ev.target.Character)
		if victim then
			Fx.Technique("InkVeil", "Active", victim, { to = ev.to, owner = ev.actor, blindTime = blindTime })
		end
		if ev.target == player then
			CombatFeedback.blind(blindTime)
		end
		return
	end
	if mine or tech == nil then
		return
	end
	local m = actorModel(ev, d)
	local phase = d.phase
	if m and (phase == "Cast" or phase == "Active" or phase == "End") then
		Fx.Technique(tech, phase, m, { from = ev.from, to = ev.to })
	elseif m then
		Fx.Technique(tech, "Cast", m, { from = ev.from, to = ev.to })
	end
end

local function handle(ev: Ev)
	local d = EventData.decode(ev.data)
	local mine = ev.actor == player
	local k = ev.kind
	if k == "Rejected" then
		if mine or ev.actor == nil then
			onRejected(d)
		end
	elseif k == "Shot" then
		onShot(ev, d, mine)
	elseif k == "Slash" then
		if not mine then
			local m = actorModel(ev, d)
			if m then
				WeaponVisuals.set(m, "Blade")
				local blade = WeaponVisuals.model(m, "Blade")
				if blade then
					Fx.Slash(blade, ev.skin or "BladeBase")
				end
				CombatFeedback.sound("combat_slash")
			end
		end
	elseif k == "ThrowStart" then
		onThrowStart(ev, d, mine)
	elseif k == "ThrowHit" then
		onThrowEnd(ev, d, mine, false)
	elseif k == "ThrowReturn" then
		onThrowEnd(ev, d, mine, true)
	elseif k == "Deflect" then
		onDeflect(ev, d, mine)
	elseif k == "Clash" then
		-- actor — отбивший клинком, target — бросивший (его снаряд останавливаем)
		Fx.Clash(ev.to or ev.from or Vector3.zero)
		CombatFeedback.sound("combat_clash")
		local thrower: Ev = table.clone(ev)
		thrower.actor, thrower.actorModel = ev.target, ev.targetModel
		onThrowEnd(thrower, d, ev.target == player, false)
		if mine then
			CombatFeedback.callout("CLASH!", Color3.fromRGB(255, 220, 120))
			ShoulderCamera.freeze(DEF.hitStop)
		end
	elseif k == "Kill" then
		onKill(ev, d, mine)
	elseif k == "Technique" then
		onTechnique(ev, d, mine)
	end
end

function CombatEvents.start(): () -> ()
	return Zap.CombatEvent.On(function(ev)
		local ok, err = pcall(handle, ev :: any)
		if not ok then
			Logger.warn("combat", `CombatEvent {ev.kind} failed: {err}`)
		end
	end)
end

-- Для отладки без сервера.
CombatEvents._handle = handle

return CombatEvents
