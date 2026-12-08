--!strict
-- История положений частей тела одного бойца (~1 с) для лаг-компенсации.
-- Список частей фиксируется при регистрации; CFrame пишутся в заранее созданные
-- массивы по слотам TimeHistory — без аллокаций в Heartbeat.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local TimeHistory = require(ReplicatedStorage.shared.combat.TimeHistory)

local HitboxHistory = {}
HitboxHistory.__index = HitboxHistory

export type HitboxHistory = typeof(setmetatable(
	{} :: {
		_parts: { BasePart },
		_sizes: { Vector3 }, -- размер хитбокса части: стандартный по имени (CombatConfig.StandardHitbox), не меш аватара
		_root: BasePart,
		_rootIndex: number,
		_history: TimeHistory.History,
		_frames: { { CFrame } }, -- [slot][partIndex]
		_lastRecord: number,
	},
	HitboxHistory
))

-- Часть тела = BasePart, прямой ребёнок модели (аксессуары и торчащие ножи не считаются:
-- волосы/шляпы не должны «ловить» нож, а сама модель ножа — тем более).
local function collectBodyParts(model: Model): { BasePart }
	local parts: { BasePart } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(parts, child)
		end
	end
	return parts
end

-- Хитбокс одинаков для всех (gameplay_tune_v1): размер стандартной R15-части по имени, а не меш аватара.
local function hitboxSize(part: BasePart): Vector3
	local standard = CombatConfig.StandardHitbox[part.Name]
	return if standard then standard else part.Size
end

function HitboxHistory.new(model: Model, root: BasePart): HitboxHistory
	local parts = collectBodyParts(model)
	local rootIndex = table.find(parts, root) or 1
	local sizes: { Vector3 } = table.create(#parts)
	for i, part in parts do
		sizes[i] = hitboxSize(part)
	end
	local capacity = math.ceil(CombatConfig.HistorySeconds * CombatConfig.HistoryHz) + 2
	local frames: { { CFrame } } = table.create(capacity)
	for slot = 1, capacity do
		frames[slot] = table.create(#parts, CFrame.identity)
	end
	return setmetatable({
		_parts = parts,
		_sizes = sizes,
		_root = root,
		_rootIndex = rootIndex,
		_history = TimeHistory.new(capacity),
		_frames = frames,
		_lastRecord = -math.huge,
	}, HitboxHistory)
end

function HitboxHistory.record(self: HitboxHistory, now: number)
	if now - self._lastRecord < 1 / CombatConfig.HistoryHz - 1e-4 then
		return
	end
	self._lastRecord = now
	local slot = TimeHistory.push(self._history, now)
	local frame = self._frames[slot]
	for i, part in self._parts do
		frame[i] = part.CFrame
	end
end

-- CFrame части i на момент t (интерполяция между записями).
function HitboxHistory.partCFrameAt(self: HitboxHistory, index: number, t: number): CFrame
	local a, b, alpha = TimeHistory.bracket(self._history, t)
	if not a or not b then
		return self._parts[index].CFrame
	end
	local fa = self._frames[a][index]
	if a == b or alpha <= 0 then
		return fa
	end
	return fa:Lerp(self._frames[b][index], alpha)
end

function HitboxHistory.rootPositionAt(self: HitboxHistory, t: number): Vector3
	return self:partCFrameAt(self._rootIndex, t).Position
end

function HitboxHistory.parts(self: HitboxHistory): { BasePart }
	return self._parts
end

-- Ближайшее попадание отрезка в части тела на момент t: (доля 0..1, часть) или nil.
function HitboxHistory.raycastAt(
	self: HitboxHistory,
	origin: Vector3,
	segment: Vector3,
	t: number,
	segmentTest: (Vector3, Vector3, CFrame, Vector3, number) -> number?
): (number?, BasePart?)
	local bestT: number? = nil
	local bestPart: BasePart? = nil
	local pad = CombatConfig.HitboxPadding
	for i, part in self._parts do
		if part.Parent ~= nil then
			local hitT = segmentTest(origin, segment, self:partCFrameAt(i, t), self._sizes[i], pad)
			if hitT and (bestT == nil or hitT < bestT) then
				bestT = hitT
				bestPart = part
			end
		end
	end
	return bestT, bestPart
end

return HitboxHistory
