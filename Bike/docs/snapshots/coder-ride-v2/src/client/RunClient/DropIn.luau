--!strict
-- DropIn (coder-systems v4, GDD §3-bis): старт заезда шагом на склон, без кнопки и отсчёта.
-- Зоны — невидимые Parts тег `DropIn` (атрибут Zone, по умолчанию 1). Раз в RunConfig.DropInPoll проверяем: корень
-- персонажа внутри коробки (+DropInMargin) и персонаж идёт к склону (скорость или ввод по направлению вниз) →
-- onEnter(zone, dir). Опрос вместо Touched: Touched у невидимых частей дребезжит и пропускает касания на ходу.
-- Направление вниз: LookVector самого DropIn (если не вертикален) → от LobbyReturn к DropIn → LookVector LobbyReturn.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RunConfig"))

local DropIn = {}

local parts: { BasePart } = {}
local lastFire = -math.huge
local armed = true -- v12: одно срабатывание на вход; снова — только после выхода из всех зон DropIn

local function flat(v: Vector3): Vector3?
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else nil
end

local function zoneOf(p: BasePart): number
	return tonumber(p:GetAttribute("Zone")) or 1
end

function DropIn.LobbyReturn(): BasePart?
	for _, inst in CollectionService:GetTagged("LobbyReturn") do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) then
			return inst
		end
	end
	return nil
end

-- Горизонтальное направление «вниз по склону» для этой зоны DropIn.
-- zone2-wire: у DropIn LookVector смотрит вниз по склону → берём его; если он почти вертикален — старый путь.
function DropIn.Direction(p: BasePart): Vector3
	local own = flat(p.CFrame.LookVector)
	if own and math.abs(p.CFrame.LookVector.Y) < 0.7 then
		return own
	end
	local ret = DropIn.LobbyReturn()
	if ret then
		local d = flat(p.Position - ret.Position)
		if d then
			return d
		end
		local l = flat(ret.CFrame.LookVector)
		if l then
			return l
		end
	end
	return flat(p.CFrame.LookVector) or Vector3.new(0, 0, -1)
end

function DropIn.Inside(p: BasePart, pos: Vector3, margin: number): boolean
	local lp = p.CFrame:PointToObjectSpace(pos)
	local h = p.Size / 2 + Vector3.one * margin
	return math.abs(lp.X) <= h.X and math.abs(lp.Y) <= h.Y and math.abs(lp.Z) <= h.Z
end

-- v12: все зоны DropIn (для проверки «ниже края склона вне заезда»).
function DropIn.Parts(): { BasePart }
	return parts
end

-- Ближайшая зона DropIn участка (для RequestRun: Zones RIDE / RideDevAutoStart).
function DropIn.Nearest(zone: number, pos: Vector3): BasePart?
	local best: BasePart?, bestD = nil, math.huge
	for _, p in parts do
		if p.Parent and zoneOf(p) == zone then
			local d = (p.Position - pos).Magnitude
			if d < bestD then
				best, bestD = p, d
			end
		end
	end
	return best
end

local function check(onEnter: (zone: number, dir: Vector3, part: BasePart) -> (), enabled: () -> boolean)
	if not enabled() then
		return
	end
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and root and hum) or hum.Health <= 0 or char:GetAttribute("Ragdolled") == true then
		return
	end
	for _, p in parts do
		if p.Parent and DropIn.Inside(p, root.Position, RunConfig.DropInMargin) then
			local dir = DropIn.Direction(p)
			local v = root.AssemblyLinearVelocity
			local moving = Vector3.new(v.X, 0, v.Z):Dot(dir) > RunConfig.DropInMoveSpeed or hum.MoveDirection:Dot(dir) > 0.3
			local now = os.clock()
			if armed and moving and now - lastFire >= RunConfig.DropInDebounce then
				lastFire = now
				armed = false
				onEnter(zoneOf(p), dir, p)
			end
			return
		end
	end
	armed = true -- вне всех зон — следующий вход снова сработает
end

function DropIn.Start(onEnter: (zone: number, dir: Vector3, part: BasePart) -> (), enabled: () -> boolean)
	local function add(inst: Instance)
		if inst:IsA("BasePart") and not table.find(parts, inst) then
			table.insert(parts, inst)
		end
	end
	CollectionService:GetInstanceAddedSignal("DropIn"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("DropIn"):Connect(function(inst)
		local i = table.find(parts, inst :: any)
		if i then
			table.remove(parts, i)
		end
	end)
	for _, inst in CollectionService:GetTagged("DropIn") do
		add(inst)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= RunConfig.DropInPoll then
			acc = 0
			check(onEnter, enabled)
		end
	end)
end

-- Поставить персонажа перед зоной DropIn и повести к склону (Zones RIDE, RideDevAutoStart). false — зоны нет рядом.
function DropIn.StepIn(zone: number): boolean
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and root and hum) then
		return false
	end
	armed = true -- v12: автошаг (RequestRun / RideDevAutoStart) всегда срабатывает, даже если игрок стоял в зоне
	local p = DropIn.Nearest(zone, root.Position)
	if not p then
		warn("[RunClient] no DropIn for zone", zone, "(lobby not streamed / not built)")
		return false
	end
	local dir = DropIn.Direction(p)
	local depth = math.abs(p.CFrame.RightVector:Dot(dir)) * p.Size.X / 2 + math.abs(p.CFrame.LookVector:Dot(dir)) * p.Size.Z / 2
	local from = p.Position - dir * (depth + 4)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(from + Vector3.yAxis * 30, Vector3.yAxis * -80, params)
	local y = if hit then hit.Position.Y + hum.HipHeight + root.Size.Y / 2 + 0.5 else p.Position.Y
	local pos = Vector3.new(from.X, y, from.Z)
	char:PivotTo(CFrame.lookAt(pos, pos + dir))
	root.AssemblyLinearVelocity = Vector3.zero
	local target = pos + dir * (depth * 2 + 30)
	hum:MoveTo(target)
	task.delay(RunConfig.DevStepSeconds / 2, function() -- MoveTo мог сорваться (ввод, препятствие) — подтолкнуть
		if char.Parent and root.Parent and DropIn.Inside(p, root.Position, 6) then
			root.AssemblyLinearVelocity += dir * hum.WalkSpeed
		end
	end)
	return true
end

return DropIn
