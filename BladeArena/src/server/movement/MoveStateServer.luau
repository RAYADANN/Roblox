--!strict
-- Репликация MoveState игрока: клиент считает паркур сам (shared/movement) и шлёт смену состояния
-- (Zap MoveStateChanged, раздел «-- movement»); сервер ставит атрибут персонажа MoveState —
-- его видят другие клиенты (анимации 3-го лица, VFX/звук) и анти-чит. Клиенту не доверяем:
-- значение — enum Zap, частота ограничена, пишем только на текущего живого персонажа.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)
local CharacterCollision = require(script.Parent.CharacterCollision)
local Zap = require(script.Parent.Parent.net.NetServer)

local MoveStateServer = {}

local ATTR = "MoveState"
local RATE = 20 -- сообщений/с в среднем (смена состояния — несколько раз в секунду)
local BURST = 30 -- запас на серию быстрых смен

local buckets: { [Player]: { tokens: number, at: number } } = {}
local started = false

local function allow(player: Player): boolean
	local now = os.clock()
	local b = buckets[player]
	if not b then
		b = { tokens = BURST, at = now }
		buckets[player] = b
	end
	b.tokens = math.min(BURST, b.tokens + (now - b.at) * RATE)
	b.at = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function MoveStateServer.start()
	if started then
		return
	end
	started = true
	CharacterCollision.start()
	Zap.MoveStateChanged.SetCallback(function(player: Player, data)
		if not allow(player) then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid or humanoid.Health <= 0 then
			return
		end
		if character:GetAttribute(ATTR) ~= data.state then
			character:SetAttribute(ATTR, data.state)
		end
	end)
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character: Model)
			character:SetAttribute(ATTR, "Run")
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		buckets[player] = nil
	end)
	Logger.info("Movement", "MoveState replication started")
end

return MoveStateServer
