--!strict
-- TrackService (coder-systems): что сервер знает о трассе участка (contracts.md «Трасса»).
--   workspace.Mountain.Zone<N>.StartGate (тег StartGate, атрибут Zone, LookVector = вниз по склону)
--   TrackNode (атрибуты Zone, Index) → ломаная центральной линии: длина для проверки дистанции, точки для клиента
--   Pickup — число пикапов участка (потолок для проверки)
-- Кэш строится лениво и сбрасывается при изменении тегов (builder может доделывать трассу в Studio).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RunConfig"))

local TrackService = {}

export type Track = {
	Zone: number,
	Points: { Vector3 },
	Length: number, -- studs
	Pickups: number, -- групп пикапов (модель с несколькими частями = 1)
}

local cache: { [number]: Track } = {}

local function zoneOf(inst: Instance): number?
	local z = inst:GetAttribute("Zone")
	if typeof(z) == "number" then
		return z
	end
	local node: Instance? = inst.Parent
	while node and node ~= workspace do
		local n = string.match(node.Name, "^Zone(%d+)$")
		if n then
			return tonumber(n)
		end
		node = node.Parent
	end
	return nil
end
TrackService.ZoneOf = zoneOf

-- Пикап = модель с тегированными частями (снежинка: Flake×3 + Core) или одиночная часть.
function TrackService.PickupGroup(part: Instance): Instance
	local parent = part.Parent
	if parent and parent:IsA("Model") and not CollectionService:HasTag(parent, "Pickup") then
		return parent
	end
	return part
end

function TrackService.StartGate(zone: number): BasePart?
	local mountain = workspace:FindFirstChild("Mountain")
	local z = mountain and mountain:FindFirstChild("Zone" .. zone)
	local gate = z and z:FindFirstChild("StartGate")
	if gate and gate:IsA("BasePart") then
		return gate
	end
	for _, g in CollectionService:GetTagged("StartGate") do
		if g:IsA("BasePart") and zoneOf(g) == zone then
			return g
		end
	end
	return nil
end

-- Стартовая точка: над воротами, взгляд вдоль LookVector ворот (горизонтально).
function TrackService.StartCFrame(zone: number): CFrame?
	local gate = TrackService.StartGate(zone)
	if not gate then
		return nil
	end
	local look = gate.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.new(0, 0, -1)
	end
	local pos = gate.Position + Vector3.new(0, RunConfig.StartHeight, 0)
	return CFrame.lookAt(pos, pos + flat.Unit)
end

-- v4: зоны старта (тег DropIn, атрибут Zone). Возвращает DropIn участка, ближайший к pos, и расстояние до его коробки.
function TrackService.NearestDropIn(pos: Vector3, zone: number?): (BasePart?, number, number)
	local best: BasePart?, bestD, bestZone = nil, math.huge, 0
	for _, inst in CollectionService:GetTagged("DropIn") do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) then
			local z = zoneOf(inst) or 1
			if zone == nil or z == zone then
				local lp = inst.CFrame:PointToObjectSpace(pos)
				local h = inst.Size / 2
				local out = Vector3.new(math.max(math.abs(lp.X) - h.X, 0), math.max(math.abs(lp.Y) - h.Y, 0),
					math.max(math.abs(lp.Z) - h.Z, 0))
				if out.Magnitude < bestD then
					best, bestD, bestZone = inst, out.Magnitude, z
				end
			end
		end
	end
	return best, bestD, bestZone
end

-- v4: точка возврата наверх (тег LobbyReturn, LookVector к краю). Запасной вариант — SpawnLocation лобби.
function TrackService.LobbyReturnCFrame(): CFrame?
	local part: BasePart? = nil
	for _, inst in CollectionService:GetTagged("LobbyReturn") do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) then
			part = inst
			break
		end
	end
	if not part then
		local lobby = workspace:FindFirstChild("Lobby")
		local spawn = lobby and lobby:FindFirstChildWhichIsA("SpawnLocation", true)
		part = spawn
	end
	if not part then
		return nil
	end
	local look = part.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.new(0, 0, -1)
	end
	local pos = part.Position + Vector3.new(0, part.Size.Y / 2 + RunConfig.ReturnHeight, 0)
	return CFrame.lookAt(pos, pos + flat.Unit)
end

-- zone2-wire: точка прибытия участка (тег ZoneArrival, атрибут Zone; запасной — Mountain.ZoneN.Arrival).
-- Позиция над Parts, взгляд по LookVector (горизонтально, вниз по склону).
function TrackService.ZoneArrivalCFrame(zone: number): CFrame?
	local part: BasePart? = nil
	for _, inst in CollectionService:GetTagged("ZoneArrival") do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) and zoneOf(inst) == zone then
			part = inst
			break
		end
	end
	if not part then
		local mountain = workspace:FindFirstChild("Mountain")
		local z = mountain and mountain:FindFirstChild("Zone" .. zone)
		local a = z and z:FindFirstChild("Arrival")
		part = if a and a:IsA("BasePart") then a else nil
	end
	if not part then
		return nil
	end
	local look = part.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.new(0, 0, -1)
	end
	local pos = part.Position + Vector3.new(0, part.Size.Y / 2 + RunConfig.ReturnHeight, 0)
	return CFrame.lookAt(pos, pos + flat.Unit)
end

function TrackService.Get(zone: number): Track
	local t = cache[zone]
	if t then
		return t
	end
	local nodes: { BasePart } = {}
	for _, inst in CollectionService:GetTagged("TrackNode") do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) and zoneOf(inst) == zone then
			table.insert(nodes, inst)
		end
	end
	table.sort(nodes, function(a, b)
		return (tonumber(a:GetAttribute("Index")) or 0) < (tonumber(b:GetAttribute("Index")) or 0)
	end)
	local points: { Vector3 } = {}
	local length = 0
	for i, p in nodes do
		points[i] = p.Position
		if i > 1 then
			length += (points[i] - points[i - 1]).Magnitude
		end
	end
	if #points < 2 then
		warn(("[Track] zone %d: %d TrackNode — длина трассы = FallbackTrackLength"):format(zone, #points))
		length = RunConfig.FallbackTrackLength
	end
	local groups: { [Instance]: boolean } = {}
	local pickups = 0
	for _, inst in CollectionService:GetTagged("Pickup") do
		if inst:IsDescendantOf(workspace) and zoneOf(inst) == zone then
			local g = TrackService.PickupGroup(inst)
			if not groups[g] then
				groups[g] = true
				pickups += 1
			end
		end
	end
	t = { Zone = zone, Points = points, Length = length, Pickups = pickups }
	cache[zone] = t
	return t
end

function TrackService.Start()
	for _, tag in { "TrackNode", "Pickup", "StartGate" } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(function()
			table.clear(cache)
		end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function()
			table.clear(cache)
		end)
	end
end

return TrackService
