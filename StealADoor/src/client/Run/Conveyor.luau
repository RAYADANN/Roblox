--!strict
-- Conveyor (coder-core, клиент): рисует и двигает двери на ленте по ConveyorSync (локальные модели в
-- workspace.ClientConveyor). Позиция = progress + (ServerTime − at) / travelTime вдоль пути из
-- ReplicatedStorage.CoreRuntime (атрибуты ConveyorP<i>). У каждой двери — табличка (Signs) и промпт «Buy»
-- (BuyPrompt) → Net.BuyDoor; сервер проверяет деньги, место на базе и дистанцию.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DoorConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DoorConfig"))
local Signs = require(script.Parent:WaitForChild("Signs"))

local C = DoorConfig.Conveyor

type Entry = { data: any, model: Model }

local Conveyor = {}

local entries: { [number]: Entry } = {}
local path: { Vector3 } = {}
local cum: { number } = {}
local total = 0
local folder: Folder
local onBuy: (id: number) -> () = function() end

local function readPath(runtime: Instance)
	local n = tonumber(runtime:GetAttribute("ConveyorCount")) or 0
	path, cum, total = {}, { 0 }, 0
	for i = 1, n do
		local p = runtime:GetAttribute("ConveyorP" .. i)
		if typeof(p) ~= "Vector3" then
			path, total = {}, 0
			return
		end
		path[i] = p
		if i > 1 then
			total += (p - path[i - 1]).Magnitude
			cum[i] = total
		end
	end
end

-- CFrame на пути для времени жизни t (0..1). Направление (ConveyorReverse) — в DoorConfig.ConveyorAlpha.
-- Разворот считается от направления пути узел1→узелN (не от хода), поэтому Reverse не крутит дверь:
-- yaw = FacingYaw (v1, лицом к базам) + ConveyorYawDeg (тюнинг Daniil).
local YAW = CFrame.Angles(0, math.rad(C.FacingYaw + C.ConveyorYawDeg), 0)

local function cframeAt(t: number): CFrame?
	if total <= 0 then
		return nil
	end
	local dist = DoorConfig.ConveyorAlpha(t) * total
	for i = 2, #path do
		if dist <= cum[i] or i == #path then
			local seg = cum[i] - cum[i - 1]
			local a = if seg > 0 then math.clamp((dist - cum[i - 1]) / seg, 0, 1) else 0
			local pos = path[i - 1]:Lerp(path[i], a)
			local dir = path[i] - path[i - 1]
			dir = Vector3.new(dir.X, 0, dir.Z)
			if dir.Magnitude < 0.01 then
				dir = Vector3.zAxis
			end
			return CFrame.lookAt(pos, pos + dir) * YAW
		end
	end
	return nil
end

local function makeEntry(d: any): Entry
	local model = DoorConfig.MakeModel(d.rarity)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanTouch = false
		end
	end
	model.Name = "ConveyorDoor" .. d.id
	model:SetAttribute("DoorId", d.id)
	model:PivotTo(CFrame.new(0, -1000, 0))
	model.Parent = folder
	Signs.Make(DoorConfig.SignAnchor(model) :: BasePart, d.rarity, "$" .. DoorConfig.Short(d.price))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyPrompt"
	prompt.ActionText = "Buy"
	prompt.ObjectText = ("%s  $%s"):format((DoorConfig.ById[d.rarity] or DoorConfig.List[1]).Name, DoorConfig.Short(d.price))
	prompt.MaxActivationDistance = C.BuyRange - 4
	prompt.RequiresLineOfSight = false
	prompt.Parent = DoorConfig.PromptHolder(model)
	local id = d.id
	prompt.Triggered:Connect(function()
		onBuy(id)
	end)
	return { data = d, model = model }
end

function Conveyor.Apply(doors: { any })
	local seen: { [number]: boolean } = {}
	for _, d in doors do
		seen[d.id] = true
		local e = entries[d.id]
		if e then
			e.data = d
		else
			entries[d.id] = makeEntry(d)
		end
	end
	for id, e in entries do
		if not seen[id] then
			e.model:Destroy()
			entries[id] = nil
		end
	end
end

local function step()
	local t = workspace:GetServerTimeNow()
	for _, e in entries do
		local d = e.data
		local cf = cframeAt(d.progress + (t - d.at) / d.travelTime)
		if cf then
			e.model:PivotTo(cf)
		end
	end
end

function Conveyor.Start(buy: (id: number) -> ())
	onBuy = buy
	folder = Instance.new("Folder")
	folder.Name = "ClientConveyor"
	folder.Parent = workspace
	task.spawn(function()
		local runtime = ReplicatedStorage:WaitForChild(C.RuntimeFolder)
		readPath(runtime)
		runtime.AttributeChanged:Connect(function(name)
			if name == "ConveyorCount" then
				readPath(runtime)
			end
		end)
	end)
	RunService.RenderStepped:Connect(step)
end

return Conveyor
