--!strict
-- Спавн и респаун игроков (GDD §3.4; RA §5): персонажи грузит матч (CharacterAutoLoads = false).
-- Смерть → через RespawnDelay активна кнопка RESPAWN (событие RespawnTimer для UI) → RequestRespawn
-- или авто через AutoRespawnDelay. Появление — в самой безопасной точке, с неуязвимостью.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local MatchNet = require(script.Parent.MatchNet)
local AvatarNormalizer = require(script.Parent.AvatarNormalizer)
local OutfitService = require(script.Parent.OutfitService)

export type Deps = {
	pickSpawn: (model: Model?) -> CFrame,
	place: (model: Model, cf: CFrame) -> (),
	protect: (model: Model, duration: number?) -> (),
	noteDeath: (model: Model) -> (),
}

type DeathInfo = { token: number, readyAt: number }

local PlayerSpawner = {}

local READY_TOLERANCE = 0.1 -- с: кнопка нажата чуть раньше readyAt из-за расхождения часов

local deps: Deps? = nil
local tokens: { [Player]: number } = {}
local dead: { [Player]: DeathInfo } = {}
local loading: { [Player]: boolean } = {}
local watched: { [Player]: RBXScriptConnection } = {}
-- Лобби (ui-lobby 22.11): игрок с точкой лобби появляется на подиуме, неуязвим, без отсчёта RESPAWN.
local lobbySpot: { [Player]: () -> CFrame } = {}
local LOBBY_PROTECT = 1e6 -- с: «навсегда», пока стоит в лобби (новый персонаж в матче получит обычную защиту)
local LOBBY_RESPAWN = 1 -- с: упал с площадки лобби — обратно на подиум

local function now(): number
	return workspace:GetServerTimeNow()
end

local function nextToken(player: Player): number
	local t = (tokens[player] or 0) + 1
	tokens[player] = t
	return t
end

local spawnPlayer: (player: Player) -> ()

local function onDied(player: Player, character: Model, token: number)
	if tokens[player] ~= token or not deps then
		return
	end
	deps.noteDeath(character)
	local t = now()
	local info: DeathInfo = { token = token, readyAt = t + MatchConfig.RespawnDelay }
	dead[player] = info
	local autoAt = if MatchConfig.AutoRespawn then t + MatchConfig.AutoRespawnDelay else nil
	MatchNet.sendRespawnTimer(player, info.readyAt, autoAt)
	if autoAt then
		task.delay(MatchConfig.AutoRespawnDelay, function()
			if dead[player] == info then
				spawnPlayer(player)
			end
		end)
	end
end

local function onCharacter(player: Player, character: Model)
	local d = deps
	if not d then
		return
	end
	local token = tokens[player] or 0
	OutfitService.stripAccessories(character) -- волосы/брови без коллизий и лучей
	task.delay(1, function()
		if character.Parent then
			OutfitService.stripAccessories(character) -- аксессуары, догруженные после CharacterAdded
		end
	end)
	local lobby = lobbySpot[player]
	if lobby then
		d.protect(character, LOBBY_PROTECT)
		character:SetAttribute(MatchConfig.InLobbyAttribute, true)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		local hum = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
		if not root or player.Character ~= character then
			return
		end
		d.place(character, lobby())
		if hum and hum:IsA("Humanoid") then
			hum.Died:Once(function()
				task.delay(LOBBY_RESPAWN, function()
					if tokens[player] == token and lobbySpot[player] then
						spawnPlayer(player)
					end
				end)
			end)
		end
		return
	end
	-- Защита — сразу, до ожидания частей: иначе до PivotTo персонаж уязвим в точке по умолчанию.
	d.protect(character, MatchConfig.PlayerInvulnerableTime)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local found: Instance? = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
	local humanoid = if found and found:IsA("Humanoid") then found else nil
	if not root or not humanoid or player.Character ~= character then
		Logger.warn("Match", `character of {player.Name} has no HumanoidRootPart/Humanoid`)
		return
	end
	d.place(character, d.pickSpawn(character))
	Logger.info("Match", `spawn {player.Name} at {root.Position}, protected {MatchConfig.PlayerInvulnerableTime}s`)
	humanoid.Died:Once(function()
		local alive = now() - (character:GetAttribute(MatchConfig.SpawnedAtAttribute) or now())
		Logger.info("Match", `{player.Name} died after {string.format("%.1f", alive)}s alive`)
	end)
	humanoid.Died:Once(function()
		onDied(player, character, token)
	end)
end

local function ensureWatched(player: Player)
	if watched[player] then
		return
	end
	watched[player] = player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
end

-- Загрузить персонажа (новая жизнь). Повторные вызовы во время загрузки игнорируются.
spawnPlayer = function(player: Player)
	if loading[player] or player.Parent ~= Players then
		return
	end
	ensureWatched(player)
	nextToken(player)
	dead[player] = nil
	loading[player] = true
	task.spawn(function()
		local ok, err = pcall(function()
			AvatarNormalizer.loadCharacter(player) -- единый размер бойцов (AvatarConfig)
		end)
		loading[player] = nil
		if not ok then
			Logger.error("Match", `LoadCharacter({player.Name}) failed: {tostring(err)}`)
		end
	end)
end

-- Кнопка RESPAWN. Раньше readyAt — игнор (клиент покажет отсчёт сам).
function PlayerSpawner.request(player: Player)
	local info = dead[player]
	if info and now() >= info.readyAt - READY_TOLERANCE then
		spawnPlayer(player)
	end
end

-- Новый матч: все игроки заново (живые тоже — в новые точки на новой карте).
function PlayerSpawner.respawnAll()
	for _, player in Players:GetPlayers() do
		if lobbySpot[player] then
			continue -- в лобби: новый матч его не трогает
		end
		spawnPlayer(player)
	end
end

function PlayerSpawner.spawn(player: Player)
	spawnPlayer(player)
end

-- Лобби: fn — CFrame подиума (игрок появится там), nil — обычный спавн матча. Сам не возрождает: звать spawn.
function PlayerSpawner.setLobby(player: Player, fn: (() -> CFrame)?)
	lobbySpot[player] = fn
	if fn then
		dead[player] = nil
	end
end

function PlayerSpawner.isDead(player: Player): boolean
	return dead[player] ~= nil
end

function PlayerSpawner.start(d: Deps)
	deps = d
	Players.CharacterAutoLoads = false
	for _, player in Players:GetPlayers() do
		ensureWatched(player)
	end
	Players.PlayerAdded:Connect(ensureWatched)
	Players.PlayerRemoving:Connect(function(player)
		tokens[player] = nil
		dead[player] = nil
		loading[player] = nil
		lobbySpot[player] = nil
		AvatarNormalizer.forget(player)
		local c = watched[player]
		if c then
			c:Disconnect()
			watched[player] = nil
		end
	end)
end

return PlayerSpawner
