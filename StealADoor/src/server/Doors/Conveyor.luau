--!strict
-- Conveyor (coder-core): лента дверей в лобби (GDD §2–§3). Сервер ведёт ЛОГИЧЕСКИЙ список (редкость, время старта);
-- клиенты рисуют и двигают модели сами по ConveyorSync (плавно, без репликации каждого кадра).
-- Путь: workspace.Lobby.Conveyor — BaseParts (ConveyorNode) с атрибутом Index, по возрастанию; направление езды —
-- DoorConfig.Conveyor.ConveyorReverse (v1.2: от последнего узла к первому). Путь копируется в
-- ReplicatedStorage.CoreRuntime (атрибуты ConveyorCount, ConveyorP<i>) — клиент не зависит от стриминга лобби.
-- Пока пути нет — двери живут FallbackTravelTime секунд, покупка без проверки дистанции (только для теста без карты).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local DoorConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DoorConfig"))

local C = DoorConfig.Conveyor

export type CDoor = {
	id: number,
	rarity: string,
	price: number,
	recSpeed: number, -- стат Speed (DoorConfig)
	at: number, -- серверное время старта (progress 0)
	travelTime: number,
}

local Conveyor = {}

local doors: { CDoor } = {}
local nextId = 0
local rng = Random.new()
local path: { Vector3 } = {}
local cum: { number } = {} -- накопленная длина до узла i
local total = 0
local runtime: Folder

local function now(): number
	return workspace:GetServerTimeNow()
end

local function readPath()
	local lobby = workspace:FindFirstChild("Lobby")
	local conv = lobby and lobby:FindFirstChild("Conveyor")
	if not conv then
		return
	end
	local nodes: { BasePart } = {}
	for _, d in conv:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "ConveyorNode" and tonumber(d:GetAttribute("Index")) then
			table.insert(nodes, d)
		end
	end
	if #nodes < 2 then
		return
	end
	table.sort(nodes, function(a, b)
		return (tonumber(a:GetAttribute("Index")) or 0) < (tonumber(b:GetAttribute("Index")) or 0)
	end)
	path, cum, total = {}, { 0 }, 0
	for i, n in nodes do
		-- дверь стоит на верхней грани узла
		path[i] = n.Position + n.CFrame.UpVector * (n.Size.Y / 2)
		if i > 1 then
			total += (path[i] - path[i - 1]).Magnitude
			cum[i] = total
		end
		runtime:SetAttribute("ConveyorP" .. i, path[i])
	end
	runtime:SetAttribute("ConveyorCount", #path)
	print(("[Conveyor] path: %d nodes, %.0f studs"):format(#path, total))
end

-- Позиция двери на ленте сейчас (nil — пути нет).
function Conveyor.PositionOf(d: CDoor): Vector3?
	if total <= 0 then
		return nil
	end
	local dist = DoorConfig.ConveyorAlpha((now() - d.at) / d.travelTime) * total -- ConveyorReverse учтён
	for i = 2, #path do
		if dist <= cum[i] then
			local seg = cum[i] - cum[i - 1]
			local a = if seg > 0 then (dist - cum[i - 1]) / seg else 0
			return path[i - 1]:Lerp(path[i], a)
		end
	end
	return path[#path]
end

local function packet(): any
	local list = {}
	for _, d in doors do
		table.insert(list, {
			id = d.id,
			rarity = d.rarity,
			price = d.price,
			recSpeed = d.recSpeed,
			progress = 0,
			at = d.at,
			travelTime = d.travelTime,
			vip = false,
		})
	end
	return { doors = list }
end

local function sync(player: Player?)
	if player then
		Net.ConveyorSync.Fire(player, packet())
	else
		Net.ConveyorSync.FireAll(packet())
	end
end

function Conveyor.Find(id: number): CDoor?
	for _, d in doors do
		if d.id == id then
			return d
		end
	end
	return nil
end

function Conveyor.Remove(id: number)
	for i, d in doors do
		if d.id == id then
			table.remove(doors, i)
			sync()
			return
		end
	end
end

local function spawnDoor()
	if total <= 0 then
		readPath()
	end
	if #doors >= C.MaxDoors then
		return
	end
	local info = DoorConfig.Roll(rng)
	nextId = nextId % 65535 + 1
	table.insert(doors, {
		id = nextId,
		rarity = info.Id,
		price = info.Price,
		recSpeed = info.RecSpeed,
		at = now(),
		travelTime = if total > 0 then total / C.Speed else C.FallbackTravelTime,
	})
end

local function expire(): boolean
	local t, changed = now(), false
	for i = #doors, 1, -1 do
		local d = doors[i]
		if t - d.at >= d.travelTime then
			table.remove(doors, i)
			changed = true
		end
	end
	return changed
end

function Conveyor.Start()
	runtime = Instance.new("Folder")
	runtime.Name = C.RuntimeFolder
	runtime.Parent = ReplicatedStorage
	readPath()
	Players.PlayerAdded:Connect(function(p)
		sync(p)
	end)
	task.spawn(function()
		local acc = C.SpawnInterval
		while true do
			local dt = task.wait(0.25)
			acc += dt
			local changed = expire()
			if acc >= C.SpawnInterval then
				acc = 0
				spawnDoor()
				changed = true
			end
			if changed then
				sync()
			end
		end
	end)
end

return Conveyor
