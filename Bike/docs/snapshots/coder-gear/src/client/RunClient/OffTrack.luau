--!strict
-- OffTrack (coder-systems; v3 [Решение lead 10.11] «хоть по всей карте летать»): вылет = принудительный крах только если
--   "far"   — дальше RunConfig.OffTrackFarDistance (по горизонтали) от любой линии TrackNode дольше OffTrackFarSeconds;
--   "below" — под картой: ниже самой низкой точки трассы на OffTrackKillDepth (kill-plane) ИЛИ под рельефом
--             (луч вверх упирается в Terrain, а вниз опоры нет) дольше OffTrackBelowSeconds.
-- Никакого порога 120 studs и «ниже ломаной» больше нет. Дистанцию сервер по-прежнему считает по прогрессу вдоль TrackNode.
-- Точки ломаной приходят с RunStart (при StreamingEnabled клиент видит не всю трассу).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RunConfig"))

local OffTrack = {}

local farT, belowT = 0, 0
local minYCache: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any

function OffTrack.Reset()
	farT, belowT = 0, 0
end

local function horizontalDistance(points: { Vector3 }, pos: Vector3): number
	local best = math.huge
	local p2 = Vector2.new(pos.X, pos.Z)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local a2, b2 = Vector2.new(a.X, a.Z), Vector2.new(b.X, b.Z)
		local ab = b2 - a2
		local len2 = ab:Dot(ab)
		local t = if len2 > 1e-6 then math.clamp((p2 - a2):Dot(ab) / len2, 0, 1) else 0
		best = math.min(best, (p2 - (a2 + ab * t)).Magnitude)
	end
	return best
end

local function minY(points: { Vector3 }): number
	local m = minYCache[points]
	if not m then
		m = math.huge
		for _, p in points do
			m = math.min(m, p.Y)
		end
		minYCache[points] = m
	end
	return m
end

local function underTerrain(pos: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ex, p.Character)
		end
	end
	params.FilterDescendantsInstances = ex
	local up = workspace:Raycast(pos, Vector3.new(0, RunConfig.OffTrackProbe, 0), params)
	if not (up and up.Instance == workspace.Terrain) then
		return false
	end
	return workspace:Raycast(pos, Vector3.new(0, -RunConfig.OffTrackProbe, 0), params) == nil
end

-- dt — с с прошлой проверки. Возвращает "far" | "below" | nil.
function OffTrack.Step(points: { Vector3 }, pos: Vector3, dt: number): string?
	if #points < 2 then
		return nil
	end
	farT = if horizontalDistance(points, pos) > RunConfig.OffTrackFarDistance then farT + dt else 0
	local below = pos.Y < minY(points) - RunConfig.OffTrackKillDepth or underTerrain(pos)
	belowT = if below then belowT + dt else 0
	if farT >= RunConfig.OffTrackFarSeconds then
		return "far"
	elseif belowT >= RunConfig.OffTrackBelowSeconds then
		return "below"
	end
	return nil
end

-- Старый API (без состояния): только мгновенные условия.
function OffTrack.Check(points: { Vector3 }, pos: Vector3): string?
	if #points < 2 then
		return nil
	end
	if pos.Y < minY(points) - RunConfig.OffTrackKillDepth then
		return "below"
	end
	return nil
end

return OffTrack
