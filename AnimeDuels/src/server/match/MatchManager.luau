--!strict
-- Лобби → площадки → очередь → матч → лобби (GDD §3.1, §3.3). MatchAction: LeavePad/PlayAgain/ToLobby/AcceptBot.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Zap = require(script.Parent.Parent.net.NetServer)
local CombatServer = require(script.Parent.Parent.combat.CombatServer)
local MatchConfig = require(script.Parent.MatchConfig)
local Pads = require(script.Parent.Pads)
local StateSync = require(script.Parent.StateSync)
local Match = require(script.Parent.Match)
local BotBridge = require(script.Parent.BotBridge)
local ArenaLoader = require(script.Parent.ArenaLoader)

export type Deps = {
	onPlayerResult: (player: Player, result: Match.PlayerResult) -> (),
	getLevel: (player: Player) -> number,
	notify: (player: Player, kind: string, payload: string) -> (),
}

type PadState = {
	pad: BasePart,
	mode: string,
	capacity: number,
	queue: { Player },
	since: { [Player]: number },
	offered: { [Player]: boolean },
	countdownToken: number?,
}

local MatchManager = {}

local deps: Deps
local pads: { [BasePart]: PadState } = {}
local matchOf: { [Player]: any } = {}
local matchesById: { [string]: any } = {}
local lastMode: { [Player]: string } = {}
local nextMatchId = 0
local tokenSeq = 0

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function lobbyCFrame(): CFrame
	local lobby = workspace:FindFirstChild("Lobby")
	local spawn = lobby and lobby:FindFirstChild("SpawnLocation")
	if spawn == nil then
		spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	end
	if spawn and spawn:IsA("BasePart") then
		return CFrame.new(spawn.Position + Vector3.new(0, 4, 0))
	end
	return CFrame.new(0, 6, 0)
end

local function padOfPlayer(player: Player): PadState?
	for _, ps in pads do
		if table.find(ps.queue, player) then
			return ps
		end
	end
	return nil
end

local function sendQueued(ps: PadState, player: Player)
	local offerAt = (ps.since[player] or os.clock()) + MatchConfig.BotOfferAfter - os.clock() + serverNow()
	StateSync.send(player, {
		state = if ps.countdownToken then "Countdown" else "Queued",
		mode = ps.mode,
		endsAt = if ps.countdownToken then serverNow() + MatchConfig.PadCountdown elseif ps.capacity == 2 then offerAt else 0,
		result = if ps.offered[player] then "BotOffer" else nil,
	})
end

local function removeFromPad(ps: PadState, player: Player)
	local i = table.find(ps.queue, player)
	if i then
		table.remove(ps.queue, i)
	end
	ps.since[player], ps.offered[player] = nil, nil
	if ps.countdownToken and #ps.queue < ps.capacity then
		ps.countdownToken = nil
		for _, p in ps.queue do
			sendQueued(ps, p)
		end
	end
	ps.pad:SetAttribute("Waiting", #ps.queue)
end

local function toLobby(player: Player)
	matchOf[player] = nil
	CombatServer.setMatch(player, nil, nil)
	StateSync.lobby(player)
	if player.Parent == nil then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if char and hum and hum.Health > 0 then
		CombatServer.teleported(player, 1.5)
		char:PivotTo(lobbyCFrame())
		hum.WalkSpeed = StarterPlayer.CharacterWalkSpeed
		if hum.UseJumpPower then
			hum.JumpPower = StarterPlayer.CharacterJumpPower
		else
			hum.JumpHeight = StarterPlayer.CharacterJumpHeight
		end
	else
		task.spawn(function()
			player:LoadCharacter()
		end)
	end
end

local function startMatch(mode: string, players: { Player }, vsBot: boolean)
	nextMatchId += 1
	local id = `M{nextMatchId}`
	local difficulty = 1
	if vsBot then
		local lvl = deps.getLevel(players[1])
		difficulty = if lvl >= 20 then 3 elseif lvl >= 5 then 2 else 1
	end
	local match = Match.new(id, mode, players, vsBot, difficulty, {
		onPlayerResult = deps.onPlayerResult,
		toLobby = toLobby,
		onFinished = function(m: any)
			matchesById[m.id] = nil
			if m.abortReason then
				for _, p in players do
					deps.notify(p, m.abortReason, mode)
				end
			end
		end,
	})
	matchesById[id] = match
	for _, p in players do
		local ps = padOfPlayer(p)
		if ps then
			removeFromPad(ps, p)
		end
		matchOf[p] = match
		lastMode[p] = mode
	end
	Logger.info("MatchManager", `start {id} {mode} players={#players} bot={vsBot}`)
	task.spawn(function()
		match:run()
	end)
end

local function beginCountdown(ps: PadState)
	tokenSeq += 1
	local token = tokenSeq
	ps.countdownToken = token
	for _, p in ps.queue do
		sendQueued(ps, p)
	end
	task.delay(MatchConfig.PadCountdown, function()
		if ps.countdownToken == token and #ps.queue >= ps.capacity then
			ps.countdownToken = nil
			local players = table.clone(ps.queue)
			startMatch(ps.mode, players, false)
		end
	end)
end

local function pollPad(ps: PadState)
	local now = os.clock()
	-- кто стоит на площадке
	for _, player in Players:GetPlayers() do
		local inQueue = table.find(ps.queue, player) ~= nil
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local on = root ~= nil and root:IsA("BasePart") and matchOf[player] == nil and Pads.contains(ps.pad, root.Position)
		if inQueue and not on then
			removeFromPad(ps, player)
			if matchOf[player] == nil then
				StateSync.lobby(player)
			end
		elseif on and not inQueue and #ps.queue < ps.capacity and padOfPlayer(player) == nil then
			table.insert(ps.queue, player)
			ps.since[player] = now
			ps.pad:SetAttribute("Waiting", #ps.queue)
			sendQueued(ps, player)
		end
	end
	if #ps.queue >= ps.capacity and ps.countdownToken == nil then
		beginCountdown(ps)
	end
	-- 1v1: один игрок ждёт 20 с → предложить бота
	if ps.capacity == 2 and #ps.queue == 1 then
		local p = ps.queue[1]
		if not ps.offered[p] and now - (ps.since[p] or now) >= MatchConfig.BotOfferAfter and BotBridge.available() then
			ps.offered[p] = true
			deps.notify(p, "BotOffer", ps.mode)
			sendQueued(ps, p)
		end
	end
end

local function onAction(player: Player, value: { action: string })
	local action = value.action
	local match = matchOf[player]
	if action == "AcceptBot" then
		local ps = padOfPlayer(player)
		if ps and ps.capacity == 2 and #ps.queue == 1 and ps.offered[player] then
			startMatch(ps.mode, { player }, true)
		end
	elseif action == "LeavePad" then
		local ps = padOfPlayer(player)
		if ps then
			removeFromPad(ps, player)
			StateSync.lobby(player)
			local char = player.Character
			if char then
				CombatServer.teleported(player, 1)
				char:PivotTo(lobbyCFrame())
			end
		end
	elseif action == "ToLobby" or action == "PlayAgain" then
		if match then
			match:leave(player) -- во время боя = поражение (GDD §3.1.7)
			toLobby(player)
		end
		if action == "PlayAgain" then
			local mode = lastMode[player]
			for _, ps in pads do
				if ps.mode == mode and #ps.queue < ps.capacity and ps.countdownToken == nil then
					task.delay(0.2, function()
						local char = player.Character
						if char and matchOf[player] == nil then
							CombatServer.teleported(player, 1.5)
							char:PivotTo(Pads.standCFrame(ps.pad))
						end
					end)
					break
				end
			end
		end
	end
end

local function onKill(victim: any, killer: any, _cause: string)
	local matchId = victim.matchId or (killer and killer.matchId)
	local match = if matchId then matchesById[matchId] else nil
	if match then
		match:onKill(victim.key, killer and killer.key)
	elseif victim.player and victim.matchId == nil then
		-- смерть в лобби (падение) → возрождение
		local player = victim.player
		task.delay(MatchConfig.RespawnInLobby, function()
			if player.Parent and matchOf[player] == nil then
				player:LoadCharacter()
			end
		end)
	end
end

-- Studio: чат «/bot» — сразу матч с ботом (без 20 с ожидания); BindableEvent ServerStorage.DevBotMatch — для агентов.
function MatchManager.devHooks()
	if not RunService:IsStudio() then
		return
	end
	local function startBot(player: Player)
		if matchOf[player] == nil and player.Character then
			local ps = padOfPlayer(player)
			if ps then
				removeFromPad(ps, player)
			end
			startMatch("1v1", { player }, true)
		end
	end
	local be = Instance.new("BindableEvent")
	be.Name = "DevBotMatch"
	be.Event:Connect(startBot)
	be.Parent = game:GetService("ServerStorage")
	local TextChatService = game:GetService("TextChatService")
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		local cmd = Instance.new("TextChatCommand")
		cmd.Name = "DevBotMatch"
		cmd.PrimaryAlias = "/bot"
		cmd.Triggered:Connect(function(source)
			local player = Players:GetPlayerByUserId(source.UserId)
			if player then
				startBot(player)
			end
		end)
		cmd.Parent = TextChatService
	end
end

function MatchManager.start(d: Deps)
	deps = d
	Players.CharacterAutoLoads = false -- персонажей грузит сервер (раунды, лобби)
	ArenaLoader.publishLightingPresets()
	Pads.ensureDevPads()
	for _, pad in Pads.list() do
		local mode, capacity = Pads.modeOf(pad)
		if mode then
			pads[pad] = { pad = pad, mode = mode, capacity = capacity, queue = {}, since = {}, offered = {}, countdownToken = nil }
			pad:SetAttribute("Waiting", 0)
			pad:SetAttribute("Capacity", capacity)
		end
	end
	CombatServer.onKill(onKill)
	Zap.MatchAction.On(function(player, value)
		onAction(player, value :: any)
	end)
	local function onJoin(player: Player)
		StateSync.lobby(player)
		task.spawn(function()
			player:LoadCharacter()
		end)
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		if p.Character == nil then
			onJoin(p)
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		local ps = padOfPlayer(player)
		if ps then
			removeFromPad(ps, player)
		end
		local match = matchOf[player]
		if match then
			match:leave(player)
		end
		matchOf[player], lastMode[player] = nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(MatchConfig.PadPollInterval)
			for _, ps in pads do
				pollPad(ps)
			end
		end
	end)
	MatchManager.devHooks()
	Logger.info("MatchManager", `started, pads={#Pads.list()}`)
end

return MatchManager
