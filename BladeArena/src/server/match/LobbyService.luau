--!strict
-- Поток лобби (UI v4 этап 3, ui-lobby 22.11): игрок появляется в лобби → PLAY → текущий FFA-матч → Lobby (L) → лобби.
-- В лобби игрок НЕ в составе матча (Roster: его место занимает бот), стоит на подиуме Workspace.Lobby, неуязвим,
-- атрибут InLobby = true на Player и персонаже. Матч, боты и фазы не меняются. Сеть: Zap LobbyRequest (C→S).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local Zap = require(script.Parent.Parent.net.NetServer)
local LobbyArena = require(script.Parent.LobbyArena)
local PlayerSpawner = require(script.Parent.PlayerSpawner)
local SpawnService = require(script.Parent.SpawnService)

export type Deps = {
	join: (player: Player) -> (), -- в состав матча + спавн на карте (Roster.join)
	leave: (player: Player) -> (), -- из состава матча (Roster.leave)
}

local LobbyService = {}

local ATTR = MatchConfig.InLobbyAttribute
local deps: Deps? = nil
local inLobby: { [Player]: boolean } = {}
local limiter = RateLimiter.new(MatchConfig.LobbyRequestRate, 1)
local playGate: ((player: Player) -> boolean)? = nil -- ranked (этап 8, MatchMode): false — PLAY закрыт

-- Ranked (этап 8): гейт PLAY обычного матча (во время ranked-матча — только его участники).
function LobbyService.setPlayGate(fn: (player: Player) -> boolean)
	playGate = fn
end

function LobbyService.isIn(player: Player): boolean
	return inLobby[player] == true
end

-- Игрок в лобби: место в матче отдано боту, персонаж — на подиум.
function LobbyService.enter(player: Player)
	if inLobby[player] or player.Parent ~= Players then
		return
	end
	inLobby[player] = true
	player:SetAttribute(ATTR, true)
	if deps then
		deps.leave(player)
	end
	PlayerSpawner.setLobby(player, function()
		return LobbyArena.spawnCFrame(true)
	end)
	PlayerSpawner.spawn(player)
	Logger.info("Lobby", `{player.Name} → lobby`)
end

-- PLAY: из лобби в текущий матч (вход в идущий матч — сразу в бой, как раньше).
function LobbyService.play(player: Player)
	if not inLobby[player] or player.Parent ~= Players then
		return
	end
	if playGate and not playGate(player) then
		return
	end
	inLobby[player] = nil
	player:SetAttribute(ATTR, false)
	PlayerSpawner.setLobby(player, nil)
	if deps then
		deps.join(player)
	end
	Logger.info("Lobby", `{player.Name} → match`)
end

-- Тип устройства (значок в списке сервера): клиент шлёт "pc" / "phone" в RemoteEvent DeviceType (вне Zap), сервер
-- проверяет значение и ставит Player-атрибут Device — его видят все клиенты.
local DEVICE_ATTR = "Device"
local function startDevice()
	local ev = ReplicatedStorage:FindFirstChild("DeviceType")
	if not ev then
		ev = Instance.new("RemoteEvent")
		ev.Name = "DeviceType"
		ev.Parent = ReplicatedStorage
	end
	local lim = RateLimiter.new(1, 1)
	local rem = ev :: RemoteEvent
	rem.OnServerEvent:Connect(function(player: Player, kind: any)
		if (kind == "pc" or kind == "phone") and lim:allow(player) then
			player:SetAttribute(DEVICE_ATTR, kind)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lim:clear(player)
	end)
end

function LobbyService.start(d: Deps)
	deps = d
	startDevice()
	LobbyArena.ensure(function()
		-- сцена лобби сменилась (BA_LobbyVariant) — игроки лобби встают на новый подиум
		for p in inLobby do
			local char = p.Character
			if char and char.Parent then
				SpawnService.place(char, LobbyArena.spawnCFrame()) -- + SpeedGuard.reset: не «рывок» для анти-чита
			end
		end
	end)
	Zap.LobbyRequest.SetCallback(function(player: Player, data)
		if not limiter:allow(player) then
			return
		end
		if data.play then
			LobbyService.play(player)
		else
			LobbyService.enter(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		inLobby[player] = nil
		limiter:clear(player)
	end)
end

return LobbyService
