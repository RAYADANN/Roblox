--!strict
-- Живые персонажи (игроки и боты) не сталкиваются с трупами-рэгдоллами (movement_slowdown_fix).
-- Почему: конечности рэгдолла (CombatConfig.RagdollCollisionGroup) лежат на полу сталкиваемыми до респауна
-- (у игрока до 6 с); бегущий Humanoid цепляется за них корпусом/ступенькой — резкое «замедление на чём-то».
-- Персонажи получают группу MovementConfig.CharacterCollisionGroup; с полом/картой/друг другом сталкиваются как раньше.

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local CharacterCollision = {}

local GROUP = MovementConfig.CharacterCollisionGroup
local started = false

local function register(name: string)
	if not PhysicsService:IsCollisionGroupRegistered(name) then
		PhysicsService:RegisterCollisionGroup(name)
	end
end

-- Рэгдолл сам переводит конечности в свою группу (Ragdoll.apply) — их не трогаем.
local function tag(part: Instance)
	if part:IsA("BasePart") and part.CollisionGroup == "Default" then
		part.CollisionGroup = GROUP
	end
end

local function watch(character: Model)
	for _, d in character:GetDescendants() do
		tag(d)
	end
	character.DescendantAdded:Connect(tag)
end

function CharacterCollision.start()
	if started then
		return
	end
	started = true
	local ok, err = pcall(function()
		register(GROUP)
		register(CombatConfig.RagdollCollisionGroup)
		PhysicsService:CollisionGroupSetCollidable(GROUP, CombatConfig.RagdollCollisionGroup, false)
	end)
	if not ok then
		Logger.warn("Movement", `character collision group: {err}`)
		return
	end
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(watch)
		if player.Character then
			watch(player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	-- Боты (MatchServer кладёт участников в workspace.Participants, контракт docs/contracts.md).
	local function watchFolder(folder: Instance)
		folder.ChildAdded:Connect(function(child)
			if child:IsA("Model") and child:FindFirstChildOfClass("Humanoid") then
				watch(child)
			end
		end)
		for _, child in folder:GetChildren() do
			if child:IsA("Model") and child:FindFirstChildOfClass("Humanoid") then
				watch(child)
			end
		end
	end
	local participants = workspace:FindFirstChild("Participants")
	if participants then
		watchFolder(participants)
	else
		workspace.ChildAdded:Connect(function(child)
			if child.Name == "Participants" then
				watchFolder(child)
			end
		end)
	end
end

return CharacterCollision
