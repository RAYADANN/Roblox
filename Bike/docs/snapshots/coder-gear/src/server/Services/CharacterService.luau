--!strict
-- CharacterService (coder-systems): персонаж райдера.
--   * Группа коллизий "Rider": райдеры не сталкиваются друг с другом (GDD §12.4) и сами с собой (рэгдолл без «желе»).
--   * Каждому персонажу при появлении строится рэгдолл-риг (Ragdoll.Build, выключен) — клиент владельца и сервер
--     только включают его при крахе.
--   * R15 обязателен (рэгдолл и поза райдера). Если в Game Settings → Avatar стоит R6/«Player choice» и пришёл R6,
--     персонаж пересобирается в R15 из HumanoidDescription игрока (один раз на спавн). Правильно: Game Settings →
--     Avatar → Avatar Type = R15 (делает Daniil в Studio, сохраняется в place).
--   * RideState сбрасывается в Lobby при каждом новом персонаже, если заезд не идёт (RunManager выставляет сам).
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ragdoll"))

local CharacterService = {}

local onCharacter = Instance.new("BindableEvent")
CharacterService.OnCharacter = onCharacter.Event -- (player, character) — после сборки рэгдолла

local replacing: { [Player]: boolean } = {}

local function toR15(player: Player, char: Model): Model?
	local ok, desc = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(math.max(player.UserId, 1))
	end)
	if not ok then
		desc = Instance.new("HumanoidDescription")
	end
	local ok2, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc :: HumanoidDescription, Enum.HumanoidRigType.R15)
	end)
	if not ok2 or not model then
		warn("[Character] R15 rebuild failed for", player.Name, model)
		return nil
	end
	local m = model :: Model
	m.Name = player.Name
	m:PivotTo(char:GetPivot())
	replacing[player] = true
	player.Character = m
	m.Parent = workspace
	char:Destroy()
	replacing[player] = nil
	return m
end

local function setup(player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum or char.Parent == nil then
		return
	end
	if hum.RigType ~= Enum.HumanoidRigType.R15 then
		if replacing[player] then
			return
		end
		warn("[Character] R6 character → rebuilding as R15 (set Game Settings → Avatar → R15)")
		toR15(player, char) -- новый персонаж придёт через CharacterAdded → setup
		return
	end
	char:WaitForChild("HumanoidRootPart", 10)
	Ragdoll.Build(char)
	-- v4 общий спуск: всё, что появится в персонаже позже (аксессуары после загрузки облика, доска), тоже в группе
	-- Rider — райдеры проезжают друг сквозь друга, с миром (Default) сталкиваются.
	char.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.CollisionGroup = Ragdoll.Group
		end
	end)
	onCharacter:Fire(player, char)
end

-- Респаун в лобби (SpawnLocation в workspace.Lobby). Безопасно звать многократно.
function CharacterService.Respawn(player: Player)
	if player.Parent ~= Players then
		return
	end
	local ok, err = pcall(function()
		player:LoadCharacter()
	end)
	if not ok then
		warn("[Character] LoadCharacter failed:", err)
	end
end

-- Живой персонаж или nil
function CharacterService.Alive(player: Player): (Model?, Humanoid?, BasePart?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if char and hum and hum.Health > 0 and root and root:IsA("BasePart") then
		return char, hum, root
	end
	return nil, nil, nil
end

function CharacterService.Start()
	pcall(function()
		PhysicsService:RegisterCollisionGroup(Ragdoll.Group)
	end)
	PhysicsService:CollisionGroupSetCollidable(Ragdoll.Group, Ragdoll.Group, false)
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(char)
			task.spawn(setup, player, char)
		end)
		if player.Character then
			task.spawn(setup, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
end

return CharacterService
