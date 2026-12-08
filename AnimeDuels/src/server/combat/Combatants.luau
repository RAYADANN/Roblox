--!strict
-- Реестр бойцов (игроки, боты, манекены) и их серверное боевое состояние. Один источник правды для боя.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local AntiCheatConfig = require(script.Parent.AntiCheatConfig)
local LagHistory = require(script.Parent.LagHistory)

export type Weapon = "Gun" | "Blade"
export type Rec = {
	key: Player | Model,
	player: Player?,
	model: Model?,
	kind: "Player" | "Bot" | "Dummy",
	team: string?,
	matchId: string?,
	canFight: boolean,
	alive: boolean,
	history: LagHistory.History,
	technique: string,
	-- оружие (серверное время os.clock)
	equipped: Weapon,
	swapReadyAt: number,
	lastShot: number?,
	lastSlash: number?,
	slashAt: number?, -- начало окна отбивания (уже с вычетом пинга)
	bladeAwayUntil: number,
	noAttackUntil: number,
	techLast: { [string]: number },
	activeTech: { [string]: number },
	seq: { [string]: number },
	kills: number,
}

local Combatants = {}

local byKey: { [any]: Rec } = {}
local byModel: { [Model]: Rec } = {}

function Combatants.add(key: Player | Model, kind: "Player" | "Bot" | "Dummy"): Rec
	local existing = byKey[key]
	if existing then
		return existing
	end
	local rec: Rec = {
		key = key,
		player = if typeof(key) == "Instance" and key:IsA("Player") then key else nil,
		model = nil,
		kind = kind,
		team = nil,
		matchId = nil,
		canFight = kind == "Dummy",
		alive = false,
		history = LagHistory.new(AntiCheatConfig.HistoryLength),
		technique = CombatConfig.DefaultTechnique,
		equipped = "Gun",
		swapReadyAt = 0,
		lastShot = nil,
		lastSlash = nil,
		slashAt = nil,
		bladeAwayUntil = 0,
		noAttackUntil = 0,
		techLast = {},
		activeTech = {},
		seq = {},
		kills = 0,
	}
	byKey[key] = rec
	return rec
end

function Combatants.setModel(rec: Rec, model: Model?)
	if rec.model then
		byModel[rec.model] = nil
	end
	rec.model = model
	LagHistory.clear(rec.history)
	if model then
		byModel[model] = rec
		rec.alive = true
	else
		rec.alive = false
	end
end

-- Оружие в руке + атрибут персонажа Weapon ("Blade"/"Gun") — для визуала у других клиентов.
function Combatants.setWeapon(rec: Rec, w: Weapon)
	rec.equipped = w
	if rec.model then
		rec.model:SetAttribute("Weapon", w)
	end
end

-- Сброс боевого состояния (новый раунд / новый персонаж).
function Combatants.resetCombat(rec: Rec)
	Combatants.setWeapon(rec, "Gun")
	rec.swapReadyAt = 0
	rec.lastShot = nil
	rec.lastSlash = nil
	rec.slashAt = nil
	rec.bladeAwayUntil = 0
	rec.noAttackUntil = 0
	table.clear(rec.techLast)
end

function Combatants.remove(key: Player | Model)
	local rec = byKey[key]
	if rec then
		if rec.model then
			byModel[rec.model] = nil
		end
		byKey[key] = nil
	end
end

function Combatants.get(key: Player | Model): Rec?
	return byKey[key]
end

function Combatants.fromModel(model: Instance?): Rec?
	if model == nil or not model:IsA("Model") then
		return nil
	end
	return byModel[model]
end

function Combatants.all(): { [any]: Rec }
	return byKey
end

function Combatants.root(rec: Rec): BasePart?
	local m = rec.model
	if m == nil or m.Parent == nil then
		return nil
	end
	local r = m:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

function Combatants.humanoid(rec: Rec): Humanoid?
	local m = rec.model
	return if m then m:FindFirstChildOfClass("Humanoid") else nil
end

-- Враги для атакующего: тот же матч, другая команда, живые. Вне матча (лобби/полигон) — только манекены.
function Combatants.enemiesOf(rec: Rec): { Rec }
	local out = {}
	for _, other in byKey do
		if other ~= rec and other.alive and other.model then
			if rec.matchId == nil then
				if other.kind == "Dummy" then
					table.insert(out, other)
				end
			elseif other.matchId == rec.matchId and other.team ~= rec.team then
				table.insert(out, other)
			end
		end
	end
	return out
end

-- Все модели бойцов (для исключения из рейкастов стен).
function Combatants.models(): { Instance }
	local out: { Instance } = {}
	for model in byModel do
		table.insert(out, model)
	end
	return out
end

-- Игроки-зрители события: те же matchId (nil = все вне матча).
function Combatants.audience(matchId: string?): { Player }
	local out = {}
	for _, rec in byKey do
		if rec.player and rec.matchId == matchId then
			table.insert(out, rec.player)
		end
	end
	return out
end

return Combatants
