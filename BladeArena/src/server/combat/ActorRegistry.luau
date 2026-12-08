--!strict
-- Реестр бойцов на сервере: персонажи игроков + модели в workspace.Participants (боты)
-- + явная регистрация. У каждого — обойма, история хитбоксов, счётчик бросков.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeMagazine = require(ReplicatedStorage.shared.combat.KnifeMagazine)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local HitboxHistory = require(script.Parent.HitboxHistory)
local Ragdoll = require(script.Parent.Ragdoll)

export type Actor = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	player: Player?,
	history: HitboxHistory.HitboxHistory,
	magazine: KnifeMagazine.State,
	seq: number, -- счётчик бросков бота (у игроков seq приходит с клиента)
	alive: boolean,
	knifeId: string,
	connections: { RBXScriptConnection },
}

local ActorRegistry = {}

local actors: { [Model]: Actor } = {}
local list: { Actor } = {}
local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.RespectCanCollide = true
raycastParams.IgnoreWater = true

local onAdded: ((Actor) -> ())? = nil
local onRemoved: ((Actor) -> ())? = nil

local function rebuildFilter()
	local filter: { Instance } = {}
	for _, actor in list do
		table.insert(filter, actor.model)
	end
	raycastParams.FilterDescendantsInstances = filter
end

local function removeFromList(actor: Actor)
	local i = table.find(list, actor)
	if i then
		table.remove(list, i)
	end
end

function ActorRegistry.unregister(model: Model)
	local actor = actors[model]
	if not actor then
		return
	end
	actors[model] = nil
	removeFromList(actor)
	for _, c in actor.connections do
		c:Disconnect()
	end
	rebuildFilter()
	if onRemoved then
		onRemoved(actor)
	end
end

function ActorRegistry.register(model: Model): Actor?
	local existing = actors[model]
	if existing then
		return existing
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		Logger.warn("Combat", `register: {model:GetFullName()} has no Humanoid/HumanoidRootPart`)
		return nil
	end
	Ragdoll.prepare(humanoid)
	local actor: Actor = {
		model = model,
		humanoid = humanoid,
		root = root,
		player = Players:GetPlayerFromCharacter(model),
		history = HitboxHistory.new(model, root),
		magazine = KnifeMagazine.new(CombatConfig.MagazineSize),
		seq = 0,
		alive = humanoid.Health > 0,
		knifeId = CombatConfig.DefaultKnifeId,
		connections = {},
	}
	-- Loadout (ui_loadout_v1): нож игрока — атрибут KnifeId на Player (ставит LoadoutServer), иначе по умолчанию.
	local chosen = actor.player and actor.player:GetAttribute("KnifeId")
	if type(chosen) == "string" and chosen ~= "" then
		actor.knifeId = chosen
	end
	actors[model] = actor
	model:SetAttribute("KnifeId", actor.knifeId) -- animator: нож в руках от 3-го лица (HeldKnives)
	table.insert(list, actor)
	table.insert(
		actor.connections,
		humanoid.Died:Connect(function()
			actor.alive = false
		end)
	)
	table.insert(
		actor.connections,
		model.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				ActorRegistry.unregister(model)
			end
		end)
	)
	-- Внешность (HumanoidDescription) может заменить части тела после спавна:
	-- пересобираем список хитбоксов, иначе история смотрела бы на удалённые части.
	local rebuildQueued = false
	local function queueRebuild(child: Instance)
		if rebuildQueued or not child:IsA("BasePart") then
			return
		end
		rebuildQueued = true
		task.defer(function()
			rebuildQueued = false
			if actors[model] == actor and actor.alive then
				actor.history = HitboxHistory.new(model, actor.root)
			end
		end)
	end
	table.insert(actor.connections, model.ChildAdded:Connect(queueRebuild))
	table.insert(actor.connections, model.ChildRemoved:Connect(queueRebuild))

	rebuildFilter()
	if onAdded then
		onAdded(actor)
	end
	return actor
end

function ActorRegistry.get(model: Model): Actor?
	return actors[model]
end

function ActorRegistry.all(): { Actor }
	return list
end

function ActorRegistry.raycastParams(): RaycastParams
	return raycastParams
end

-- Пишет историю хитбоксов всех живых бойцов (Heartbeat).
function ActorRegistry.record(now: number)
	for _, actor in list do
		if actor.alive then
			actor.history:record(now)
		end
	end
end

local function watchCharacter(player: Player, character: Model)
	-- HumanoidRootPart может появиться не сразу (CharacterAutoLoads / кастомные риги).
	task.spawn(function()
		local root = character:WaitForChild("HumanoidRootPart", 10)
		local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
		if root and humanoid and character.Parent and player.Character == character then
			ActorRegistry.register(character)
		end
	end)
end

local function watchParticipantsFolder(folder: Folder)
	local function tryAdd(child: Instance)
		if child:IsA("Model") and not Players:GetPlayerFromCharacter(child) then
			task.defer(function()
				if child.Parent == folder then
					ActorRegistry.register(child)
				end
			end)
		end
	end
	for _, child in folder:GetChildren() do
		tryAdd(child)
	end
	folder.ChildAdded:Connect(tryAdd)
end

function ActorRegistry.start(callbacks: { added: (Actor) -> (), removed: (Actor) -> () })
	onAdded = callbacks.added
	onRemoved = callbacks.removed

	local function onPlayer(player: Player)
		if player.Character then
			watchCharacter(player, player.Character)
		end
		player.CharacterAdded:Connect(function(character)
			watchCharacter(player, character)
		end)
		player.CharacterRemoving:Connect(function(character)
			ActorRegistry.unregister(character)
		end)
	end
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerAdded:Connect(onPlayer)

	local folder = workspace:FindFirstChild(CombatConfig.ParticipantsFolder)
	if not folder then
		local created = Instance.new("Folder")
		created.Name = CombatConfig.ParticipantsFolder
		created.Parent = workspace
		folder = created
	end
	if folder and folder:IsA("Folder") then
		watchParticipantsFolder(folder)
	else
		Logger.warn("Combat", `workspace.{CombatConfig.ParticipantsFolder} is not a Folder`)
	end
end

return ActorRegistry
