--!strict
-- Геометрия мира для серверных проверок: рейкасты стен (без персонажей), капсулы тел.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local CombatLogic = require(ReplicatedStorage.shared.combat.CombatLogic)
local Combatants = require(script.Parent.Combatants)
local LagHistory = require(script.Parent.LagHistory)

type Rec = Combatants.Rec

local World = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.IgnoreWater = true

local function refreshFilter(extra: { Instance }?)
	local list = Combatants.models()
	if extra then
		for _, inst in extra do
			table.insert(list, inst)
		end
	end
	params.FilterDescendantsInstances = list
end

-- Луч до стены. passBreakable = true → тонкие детали с тегом Breakable пропускаются (бросок клинка).
function World.wall(origin: Vector3, delta: Vector3, passBreakable: boolean?): RaycastResult?
	refreshFilter(nil)
	local from, remaining = origin, delta
	for _ = 1, 4 do
		local hit = workspace:Raycast(from, remaining, params)
		if hit == nil then
			return nil
		end
		if passBreakable and CollectionService:HasTag(hit.Instance, "Breakable") then
			local travelled = (hit.Position - from).Magnitude + 0.05
			local total = remaining.Magnitude
			if travelled >= total then
				return nil
			end
			local unit = remaining.Unit
			from = hit.Position + unit * 0.05
			remaining = unit * (total - travelled)
		else
			return hit
		end
	end
	return nil
end

function World.clear(a: Vector3, b: Vector3): boolean
	return World.wall(a, b - a, false) == nil
end

-- Капсула тела по позиции корня.
function World.capsule(rootPos: Vector3): (Vector3, Vector3)
	return CombatLogic.bodyCapsule(rootPos, CombatConfig.Body.capsuleDown, CombatConfig.Body.capsuleUp)
end

-- Точка «груди» для лучей между бойцами.
function World.chest(rootPos: Vector3): Vector3
	return rootPos + Vector3.new(0, 1.2, 0)
end

-- Позиция корня бойца на момент t (история) или текущая.
function World.rootAt(rec: Rec, t: number?): (Vector3?, Vector3?)
	if t then
		local pos, look = LagHistory.at(rec.history, t)
		if pos then
			return pos, look
		end
	end
	local root = Combatants.root(rec)
	if root then
		return root.Position, root.CFrame.LookVector
	end
	return nil, nil
end

function World.validVector(v: Vector3): boolean
	return v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

return World
