--!strict
-- AntiCheat (coder-core): проверка скорости игроков в мирах (GDD §11: сервер авторитетен).
-- Горизонтальное смещение за окно Window не больше Humanoid.WalkSpeed × Tolerance + Slack (WalkSpeed ставит
-- SpeedService). После наших телепортов и во время рэгдолла — пауза TeleportGrace. Нарушение → Check вернёт
-- последнюю честную позицию (Run откатывает игрока и роняет лутбокс). Дистанции действий проверяет Run.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WorldConfig"))

local A = WorldConfig.AntiCheat

type Track = { pos: Vector3, t: number, grace: number }

local AntiCheat = {}

local tracks: { [Player]: Track } = {}
local allowUntil: { [Player]: number } = {}

-- После серверного телепорта (вход/выход/откат) — не считать прыжок нарушением.
function AntiCheat.Reset(player: Player)
	tracks[player] = nil
end

-- Белый список на seconds (тест-хук Studio, будущие механики-телепорты): проверка не идёт, трек обновляется.
function AntiCheat.Allow(player: Player, seconds: number)
	allowUntil[player] = os.clock() + seconds
	tracks[player] = nil
end

local function horiz(v: Vector3): number
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

-- → nil (ок) или CFrame последней честной позиции (нарушение).
function AntiCheat.Check(player: Player, root: BasePart, hum: Humanoid): Vector3?
	local now = os.clock()
	local tr = tracks[player]
	local ragdolled = player.Character ~= nil and player.Character:GetAttribute("Ragdolled") == true
	local stopAt = allowUntil[player]
	local exempt = stopAt ~= nil and now < stopAt
	if stopAt and not exempt then
		allowUntil[player] = nil
	end
	if not tr or ragdolled or exempt then
		tracks[player] = { pos = root.Position, t = now, grace = now + A.TeleportGrace }
		return nil
	end
	local dt = now - tr.t
	if dt < A.Window then
		return nil
	end
	if now < tr.grace then
		tr.pos, tr.t = root.Position, now
		return nil
	end
	local allowed = (hum.WalkSpeed * A.Tolerance + A.Slack) * dt
	if horiz(root.Position - tr.pos) > allowed then
		warn(("[AntiCheat] %s moved too fast (%.0f studs in %.2fs, allowed %.0f)"):format(player.Name, horiz(root.Position - tr.pos), dt, allowed))
		local back = tr.pos
		tr.t, tr.grace = now, now + A.TeleportGrace
		return back
	end
	tr.pos, tr.t = root.Position, now
	return nil
end

Players.PlayerRemoving:Connect(function(p)
	tracks[p] = nil
	allowUntil[p] = nil
end)

return AntiCheat
