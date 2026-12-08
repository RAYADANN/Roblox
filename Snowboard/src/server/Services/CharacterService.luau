--!strict
-- CharacterService (coder-systems): персонаж райдера.
--   * Группа коллизий "Rider": райдеры не сталкиваются друг с другом (GDD §12.4) и сами с собой (рэгдолл без «желе»).
--   * Каждому персонажу при появлении строится рэгдолл-риг (Ragdoll.Build, выключен) — клиент владельца и сервер
--     только включают его при крахе.
--   * R15 обязателен (рэгдолл и поза райдера). Если в Game Settings → Avatar стоит R6/«Player choice» и пришёл R6,
--     персонаж пересобирается в R15 из HumanoidDescription игрока (один раз на спавн). Правильно: Game Settings →
--     Avatar → Avatar Type = R15 (делает Daniil в Studio, сохраняется в place).
--   * RideState сбрасывается в Lobby при каждом новом персонаже, если заезд не идёт (RunManager выставляет сам).
--   * run_start_speed (19.11): запасной персонаж. LoadCharacter (облик с сайта + аксессуары + риг) — до ~6 с, а нужен
--     он после каждого краха (AGAIN / REVIVE / LOBBY). Поэтому с чистого персонажа в лобби (облик загружен, риг готов,
--     не рэгдолл) один раз снимается шаблон (Clone), а из него заранее собирается запасной — он ждёт в
--     ServerStorage._SpareChars (streaming-fix 19.11: было ReplicatedStorage — каждый запасной реплицировался ВСЕМ
--     клиентам, память/трафик × игроки × крахи; меши у владельца и так в кэше — те же MeshId, что у его живого тела,
--     в workspace долетают только инстансы, ~1 пакет). UseSpare: запасной → workspace на точку,
--     player.Character = он, старое тело удаляется (≈1 кадр вместо LoadCharacter). Новый запасной строится сразу.
--     Экипировка (Gear) и доска приходят как обычно: OnCharacter → CosmeticService, BeginRun → BoardService.
--     Нет шаблона / запасного → прежний путь LoadCharacter.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ragdoll"))

local CharacterService = {}

local onCharacter = Instance.new("BindableEvent")
CharacterService.OnCharacter = onCharacter.Event -- (player, character) — после сборки рэгдолла

local replacing: { [Player]: boolean } = {}
local ready = setmetatable({} :: { [Model]: boolean }, { __mode = "k" }) -- OnCharacter уже отработал для модели
onCharacter.Event:Connect(function(_, char: Model) -- подключено первым: остальные подписчики идут после этого
	ready[char] = true
end)

-- ── run_start_speed: шаблон и запасной персонаж ──────────────────────────────────────────────────────────
local SPARE_FOLDER = "_SpareChars"
local SNAPSHOT_DELAY = 1.5 -- с после появления облика: Gear.Apply + HeadFit.refit успевают отработать
local templates: { [Player]: Model } = {}
local spares: { [Player]: Model } = {}
local snapshotting: { [Player]: boolean } = {}

local function spareFolder(): Folder
	local f = ServerStorage:FindFirstChild(SPARE_FOLDER)
	if not f then
		f = Instance.new("Folder")
		f.Name = SPARE_FOLDER
		f.Parent = ServerStorage
	end
	return f :: Folder
end

-- Чистый персонаж для шаблона: текущий, живой, R15 с ригом, не рэгдолл, облик загружен, игрок в лобби.
local function isClean(player: Player, char: Model): boolean
	local hum = char:FindFirstChildOfClass("Humanoid")
	return player.Character == char and char.Parent == workspace and hum ~= nil and hum.Health > 0
		and hum.RigType == Enum.HumanoidRigType.R15 and Ragdoll.IsBuilt(char) and char:GetAttribute("Ragdolled") ~= true
		and player:HasAppearanceLoaded() and (player:GetAttribute("RideState") or "Lobby") == "Lobby"
end

-- Копия персонажа без доски и всего, что живёт только в заезде; скорости нулевые.
local function cloneClean(char: Model): Model?
	local was = char.Archivable
	char.Archivable = true
	local ok, copy = pcall(char.Clone, char)
	char.Archivable = was
	if not ok or not copy then
		warn("[Character] spare clone failed:", copy)
		return nil
	end
	local m = copy :: Model
	local board = m:FindFirstChild("Board")
	if board then
		board:Destroy()
	end
	local root = m:FindFirstChild("HumanoidRootPart")
	local weld = root and root:FindFirstChild("BoardWeld")
	if weld then
		weld:Destroy()
	end
	m:SetAttribute("Ragdolled", nil)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.AssemblyLinearVelocity = Vector3.zero
			d.AssemblyAngularVelocity = Vector3.zero
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = false
		hum.AutoRotate = true
		hum.Health = hum.MaxHealth
	end
	return m
end

-- Запасной есть (и не испорчен)?
local function spareOk(player: Player): boolean
	local m = spares[player]
	return m ~= nil and m.Parent ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil and m:FindFirstChild("HumanoidRootPart") ~= nil
end

-- Собрать запасного из шаблона (быстро: Clone в памяти). Безопасно звать многократно.
function CharacterService.Prepare(player: Player)
	if player.Parent ~= Players or spareOk(player) then
		return
	end
	local t = templates[player]
	if not t then
		return
	end
	local m = t:Clone()
	m.Name = player.Name
	m.Parent = spareFolder()
	spares[player] = m
end

-- Снять шаблон с чистого персонажа (раз за сессию), затем собрать запасного.
local function trySnapshot(player: Player)
	if templates[player] or snapshotting[player] then
		return
	end
	snapshotting[player] = true
	task.spawn(function()
		local t0 = os.clock()
		while player.Parent == Players and not player:HasAppearanceLoaded() and os.clock() - t0 < 20 do
			task.wait(0.25)
		end
		task.wait(SNAPSHOT_DELAY)
		local char = player.Character
		if player.Parent == Players and char and not templates[player] and isClean(player, char) then
			local m = cloneClean(char)
			if m then
				templates[player] = m
				CharacterService.Prepare(player)
			end
		end
		snapshotting[player] = nil
	end)
end

-- Поставить запасного персонажа вместо текущего (тело после краха удаляется). Возвращает модель, когда OnCharacter
-- (рэгдолл-риг, экипировка, RunManager) уже отработал; nil — запасного нет (тогда LoadCharacter).
function CharacterService.UseSpare(player: Player, at: CFrame?): Model?
	if not spareOk(player) or player.Parent ~= Players then
		return nil
	end
	local m = spares[player]
	spares[player] = nil
	local old = player.Character
	m:PivotTo(at or (if old and old.Parent then old:GetPivot() else m:GetPivot()))
	m.Parent = workspace
	player.Character = m
	if old and old ~= m then
		old:Destroy()
	end
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		pcall(root.SetNetworkOwner, root, player)
	end
	local t0 = os.clock()
	while not ready[m] and player.Character == m and os.clock() - t0 < 3 do
		task.wait()
	end
	task.defer(CharacterService.Prepare, player) -- следующий запасной (к следующему краху)
	return if ready[m] and player.Character == m then m else nil
end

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
	-- run_start_speed: шаблон снимается с первого чистого персонажа в лобби (повтор — при каждом возврате в Lobby)
	onCharacter.Event:Connect(function(player: Player)
		trySnapshot(player)
	end)
	local function watch(player: Player)
		player:GetAttributeChangedSignal("RideState"):Connect(function()
			if player:GetAttribute("RideState") == "Lobby" then
				trySnapshot(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		local m = spares[p]
		if m then
			m:Destroy()
		end
		local t = templates[p]
		if t then
			t:Destroy()
		end
		spares[p], templates[p], snapshotting[p] = nil, nil, nil
	end)
end

return CharacterService
