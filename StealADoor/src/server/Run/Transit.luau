--!strict
-- Transit (coder-core, сервер): проверки «живого портала» (GDD §21). Клиент сам переносит персонажа сквозь проём
-- в тот же кадр (client/Run/Portals) и шлёт EnterDoor/ExitDoor; сервер решает по геометрии пары проёмов
-- (shared/PortalMath): персонаж уже у проёма-назначения — принять как есть; ещё у исходного — подождать репликацию
-- (Run.TransitWait), потом запасной серверный телепорт. Плюс копия мира игрокам у двери (Persist, зрители тоже).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared:WaitForChild("WorldConfig"))
local PortalMath = require(Shared:WaitForChild("PortalMath"))
local Types = require(script.Parent.Parent:WaitForChild("Doors"):WaitForChild("Types"))

type Door = Types.Door
type Anchor = PortalMath.Anchor

local R = WorldConfig.Run

local Transit = {}

local cache: { [Model]: { door: Anchor, exit: Anchor } } = setmetatable({}, { __mode = "k" }) :: any
local persisted: { [Model]: { [Player]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

-- Пара проёмов двери (кэш на модель двери: дверь и копия неподвижны).
function Transit.Anchors(door: Door): (Anchor, Anchor)
	local c = cache[door.Model]
	if not c then
		local parts = door.Parts
		c = { door = PortalMath.DoorAnchor(door.Model), exit = PortalMath.ExitAnchor(parts.Exit, parts.Entry, door.Copy) }
		cache[door.Model] = c
	end
	return c.door, c.exit
end

function Transit.NearDoor(door: Door, pos: Vector3): boolean
	local a = Transit.Anchors(door)
	return PortalMath.Distance(a, pos) <= R.TransitAccept
end

function Transit.NearExit(door: Door, pos: Vector3?, range: number): boolean
	if not pos then
		return false
	end
	local _, a = Transit.Anchors(door)
	return PortalMath.Distance(a, pos) <= range
end

-- Точка прибытия (запасной телепорт / отскок).
function Transit.ArriveWorld(door: Door): CFrame
	local _, a = Transit.Anchors(door)
	return PortalMath.Arrive(a, R.TeleportUp)
end

-- Ждать (до R.TransitWait), пока позиция root не удовлетворит pred — репликация клиентского переноса.
function Transit.Await(root: BasePart, pred: (Vector3) -> boolean): boolean
	local t0 = os.clock()
	while true do
		if pred(root.Position) then
			return true
		end
		if os.clock() - t0 >= R.TransitWait or not root.Parent then
			return false
		end
		RunService.Heartbeat:Wait()
	end
end

-- Копия мира (PersistentPerPlayer) — игрокам у двери и внутри: живой вид и переход без догрузки (зрители тоже).
-- Владелец — всегда (добавлен при покупке). Дальше 2×StreamRadius и не внутри — снимаем (память клиента).
function Transit.Persist(door: Door, isInside: (Player) -> boolean)
	local pos = door.Model:GetPivot().Position
	local list = persisted[door.Copy]
	if not list then
		list = {}
		persisted[door.Copy] = list
	end
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local dist = if root and root:IsA("BasePart") then (root.Position - pos).Magnitude else math.huge
		local want = p == door.Owner or isInside(p) or dist <= R.StreamRadius
		local drop = not want and dist > R.StreamRadius * 2
		if want and not list[p] then
			list[p] = true
			pcall(door.Copy.AddPersistentPlayer, door.Copy, p)
		elseif drop and list[p] then
			list[p] = nil
			pcall(door.Copy.RemovePersistentPlayer, door.Copy, p)
		end
	end
end

-- Игрок прошёл за плоскость Exit (сторона «не мир») внутри проёма: клиент не перенёс себя — нужен серверный выход.
function Transit.PastExit(door: Door, pos: Vector3): boolean
	local _, a = Transit.Anchors(door)
	local l = PortalMath.Local(a, pos)
	return l.Z >= 0 and l.Z <= WorldConfig.Portal.MaxPass + 2 and math.abs(l.X) <= a.HalfWidth + 1 and l.Y <= a.Height + 2
end

Players.PlayerRemoving:Connect(function(p)
	for _, list in persisted do
		list[p] = nil
	end
end)

return Transit
