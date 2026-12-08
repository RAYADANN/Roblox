--!strict
-- Bat (coder-systems, часть StealService): бита у всех (GDD §7). Tool "Bat" в Backpack при появлении персонажа:
-- модель — ReplicatedStorage.Assets.Tools.Bat (Tool, 3d); нет — заглушка (Handle-палка). Взмах — клиент
-- (Systems/Bat: Tool.Activated → Net.HitWithBat), цель выбирает сервер: ближайший игрок перед атакующим.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local BaseConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BaseConfig"))
local RagdollService = require(script.Parent:WaitForChild("RagdollService"))

local S = BaseConfig.Steal
local Bat = {}

local lastSwing: { [Player]: number } = {}

local function makeTool(): Tool
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local tools = assets and assets:FindFirstChild("Tools")
	local src = tools and tools:FindFirstChild("Bat")
	if src and src:IsA("Tool") then
		return src:Clone()
	end
	local tool = Instance.new("Tool")
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.45, 0.45, 4)
	handle.Color = Color3.fromRGB(150, 100, 60)
	handle.Material = Enum.Material.Wood
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	tool.GripPos = Vector3.new(0, 0, 1.4)
	return tool
end

local function give(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack or backpack:FindFirstChild("Bat") or (player.Character and player.Character:FindFirstChild("Bat")) then
		return
	end
	local tool = makeTool()
	tool.Name = "Bat"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Parent = backpack
end

local function root(player: Player): BasePart?
	local char = player.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- Взмах: проверки и выбор цели. Всегда шлёт BatHit (промах тоже — для звука/анимации у всех). → цель или nil.
function Bat.Swing(attacker: Player, canAct: (Player) -> boolean): Player?
	local now = os.clock()
	if lastSwing[attacker] and now - lastSwing[attacker] < S.BatCooldown then
		return nil
	end
	local r = root(attacker)
	local hum = attacker.Character and attacker.Character:FindFirstChildOfClass("Humanoid")
	if not r or not hum or hum.Health <= 0 or not canAct(attacker) or RagdollService.IsRagdolled(attacker) then
		return nil
	end
	lastSwing[attacker] = now
	local best: Player? = nil
	local bestDist = S.BatRange
	for _, p in Players:GetPlayers() do
		local pr = if p ~= attacker then root(p) else nil
		if pr and canAct(p) and not RagdollService.IsRagdolled(p) then -- лежачего не бьём (без стан-лока)
			local off = pr.Position - r.Position
			local dist = off.Magnitude
			local flat = Vector3.new(off.X, 0, off.Z)
			local dot = if flat.Magnitude > 0.01 then r.CFrame.LookVector:Dot(flat.Unit) else 1
			if dist <= bestDist and dot >= S.BatMinDot then
				best, bestDist = p, dist
			end
		end
	end
	if not best then
		Net.BatHit.FireAll({ attacker = attacker.UserId, victim = 0, position = r.Position, dropped = false })
	end
	return best
end

-- Попадание: отклик всем + рэгдолл жертвы (ragdoll(dir) — направление отброса от атакующего).
function Bat.Hit(attacker: Player, victim: Player, dropped: boolean, ragdoll: (Vector3) -> ())
	local ra, rv = root(attacker), root(victim)
	if not ra or not rv then
		return
	end
	local flat = Vector3.new(rv.Position.X - ra.Position.X, 0, rv.Position.Z - ra.Position.Z)
	local dir = if flat.Magnitude > 0.01 then flat.Unit else ra.CFrame.LookVector
	Net.BatHit.FireAll({ attacker = attacker.UserId, victim = victim.UserId, position = rv.Position, dropped = dropped })
	ragdoll(dir)
end

function Bat.Start()
	local function onPlayer(p: Player)
		p.CharacterAdded:Connect(function()
			task.defer(give, p)
		end)
		if p.Character then
			task.defer(give, p)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		lastSwing[p] = nil
	end)
end

return Bat
