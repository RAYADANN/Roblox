--!strict
-- Сеть боя (клиент). Только Zap (net.zap, раздел «-- combat»). Переводит пакеты в
-- вызовы KnifeFlights и колбэки CombatClient, логики боя не содержит.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local CombatTypes = require(ReplicatedStorage.shared.combat.CombatTypes)
local KnifeModel = require(ReplicatedStorage.shared.combat.KnifeModel)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Zap = require(script.Parent.Parent.net.NetClient)
local KnifeFlights = require(script.Parent.KnifeFlights)
local ThrowAim = require(script.Parent.ThrowAim)

export type Deps = {
	onRemoteThrown: (shooter: Model, hand: CombatTypes.HandName) -> (),
	onHit: (victim: Model, position: Vector3, mine: boolean) -> (),
	onKill: (killer: Model?, victim: Model?, killerName: string, victimName: string, streak: number, knifeId: string, coins: number, headshot: boolean) -> (),
	onRejected: (knives: number, reloading: boolean) -> (),
}

local CombatNetClient = {}

-- Ключ ножа = (кто бросил, seq). Instance нельзя склеить в строку — выдаём им номера.
local ids: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local nextId = 0

function CombatNetClient.key(shooter: Instance?, seq: number): string
	if not shooter then
		return `?:{seq}`
	end
	local id = ids[shooter]
	if not id then
		nextId += 1
		id = nextId
		ids[shooter] = id
	end
	return `{id}:{seq}`
end

function CombatNetClient.sendThrow(seq: number, origin: Vector3, direction: Vector3, hand: number)
	Zap.ThrowKnife.Fire({
		seq = seq,
		origin = origin,
		direction = direction,
		clientTime = workspace:GetServerTimeNow(),
		hand = hand,
	})
end

function CombatNetClient.sendReload()
	Zap.ReloadKnives.Fire({ clientTime = workspace:GetServerTimeNow() })
end

local function asModel(i: Instance?): Model?
	return if i and i:IsA("Model") then i else nil
end

function CombatNetClient.start(deps: Deps)
	local player = Players.LocalPlayer

	Zap.ThrowRejected.On(function(data)
		local char = player.Character
		KnifeFlights.cancel(CombatNetClient.key(char, data.seq))
		deps.onRejected(data.knives, data.reloading)
		Logger.debug("Combat", `throw {data.seq} rejected by server`)
	end)

	Zap.KnifeThrown.On(function(data)
		local shooter = asModel(data.shooter)
		if shooter and shooter == player.Character then
			return -- свой нож уже нарисован предсказанием
		end
		local age = workspace:GetServerTimeNow() - data.serverTime
		KnifeFlights.launch({
			key = CombatNetClient.key(data.shooter, data.seq),
			knifeId = KnifeModel.key(data.knifeId, KnifeModel.skinOf(shooter)), -- модельный скин бросившего
			origin = data.origin,
			direction = data.direction.Unit,
			startTau = math.clamp(age, 0, CombatConfig.RemoteFastForwardMax),
			visualStart = if shooter then ThrowAim.remoteHandPoint(shooter, data.hand) else nil,
			own = false,
		})
		if shooter then
			deps.onRemoteThrown(shooter, CombatTypes.handName(data.hand))
		end
	end)

	Zap.KnifeImpact.On(function(data)
		KnifeFlights.applyImpact(CombatNetClient.key(data.shooter, data.seq), CombatConfig.DefaultKnifeId, {
			position = data.position,
			normal = data.normal,
			part = data.part,
			material = data.material,
			victim = data.victim,
		})
		local victim = asModel(data.victim)
		if victim and data.material ~= "Shield" then
			local mine = data.shooter ~= nil and data.shooter == player.Character
			deps.onHit(victim, data.position, mine)
		end
	end)

	Zap.KnifeKill.On(function(data)
		deps.onKill(asModel(data.killer), asModel(data.victim), data.killerName, data.victimName, data.streak, data.knifeId, data.coins, data.headshot == true)
	end)
end

return CombatNetClient
