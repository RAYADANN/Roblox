--!strict
-- OffTrack (coder-systems, lead 09.11): вылет с трассы → принудительный конец заезда.
-- Точки ломаной TrackNode приходят с RunStart (сервер), т.к. при StreamingEnabled клиент видит не всю трассу.
-- Вылет = по горизонтали дальше RunConfig.OffTrackDistance от ближайшего отрезка ИЛИ ниже ломаной на OffTrackBelow.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RunConfig"))

local OffTrack = {}

-- points: Vector3 по порядку Index. Возвращает "far" | "below" | nil.
function OffTrack.Check(points: { Vector3 }, pos: Vector3): string?
	if #points < 2 then
		return nil
	end
	local best, bestY = math.huge, pos.Y
	local p2 = Vector2.new(pos.X, pos.Z)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local a2, b2 = Vector2.new(a.X, a.Z), Vector2.new(b.X, b.Z)
		local ab = b2 - a2
		local len2 = ab:Dot(ab)
		local t = if len2 > 1e-6 then math.clamp((p2 - a2):Dot(ab) / len2, 0, 1) else 0
		local d = (p2 - (a2 + ab * t)).Magnitude
		if d < best then
			best = d
			bestY = a.Y + (b.Y - a.Y) * t
		end
	end
	if best > RunConfig.OffTrackDistance then
		return "far"
	end
	if pos.Y < bestY - RunConfig.OffTrackBelow then
		return "below"
	end
	return nil
end

return OffTrack
