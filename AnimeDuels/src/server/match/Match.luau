--!strict
-- Один матч (GDD §3.1): арена → раунды до 5 побед (60 с, 3-2-1) → итоги. Выход = поражение.

local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Logger = require(ReplicatedStorage.shared.util.Logger)
local ProgressionLogic = require(ReplicatedStorage.shared.data.ProgressionLogic)
local CombatServer = require(script.Parent.Parent.combat.CombatServer)
local MatchConfig = require(script.Parent.MatchConfig)
local ArenaLoader = require(script.Parent.ArenaLoader)
local StateSync = require(script.Parent.StateSync)
local BotBridge = require(script.Parent.BotBridge)

export type Participant = {
	id: string,
	player: Player?,
	bot: Model?,
	team: string,
	slot: number,
	kills: number,
	left: boolean,
}
export type PlayerResult = {
	won: boolean,
	kills: number,
	roundsWon: number,
	mvp: boolean,
	vsBot: boolean,
	opponents: { number }, -- UserId соперников (анти-фарм повторов)
}
export type Deps = {
	onPlayerResult: (player: Player, result: PlayerResult) -> (),
	toLobby: (player: Player) -> (),
	onFinished: (match: any) -> (),
}

local Match = {}
Match.__index = Match

local function now(): number
	return workspace:GetServerTimeNow()
end

function Match.new(id: string, mode: string, players: { Player }, vsBot: boolean, botDifficulty: number, deps: Deps)
	local self = setmetatable({
		id = id,
		mode = mode,
		vsBot = vsBot,
		botDifficulty = botDifficulty,
		deps = deps,
		participants = {} :: { Participant },
		score = { A = 0, B = 0 } :: { [string]: number },
		round = 0,
		phase = "Countdown",
		phaseEndsAt = 0,
		arena = nil :: Model?,
		arenaId = "",
		finished = false,
		forfeitWinner = nil :: string?,
		abortReason = nil :: string?,
	}, Match)
	local perTeam = math.max(1, math.ceil(#players / 2))
	for i, p in players do
		local team = if vsBot then "A" elseif i <= perTeam then "A" else "B"
		local slot = if team == "A" then i else i - perTeam
		table.insert(self.participants, { id = `P{p.UserId}`, player = p, bot = nil, team = team, slot = slot, kills = 0, left = false })
	end
	if vsBot then
		table.insert(self.participants, { id = "BOT", player = nil, bot = nil, team = "B", slot = 1, kills = 0, left = false })
	end
	return self
end

function Match.keyOf(self: any, p: Participant): (Player | Model)?
	return p.player or p.bot
end

function Match.isAlive(self: any, p: Participant): boolean
	if p.left then
		return false
	end
	local key = self:keyOf(p)
	local rec = key and CombatServer.get(key)
	return rec ~= nil and rec.alive
end

function Match.aliveCounts(self: any): (number, number)
	local a, b = 0, 0
	for _, p in self.participants do
		if self:isAlive(p) then
			if p.team == "A" then
				a += 1
			else
				b += 1
			end
		end
	end
	return a, b
end

-- Разослать состояние всем живым участникам-игрокам. override — для одного игрока (Dead).
function Match.broadcast(self: any, result: string?)
	local a, b = self:aliveCounts()
	for _, p in self.participants do
		local player = p.player
		if player and not p.left then
			local state = self.phase
			if state == "Round" and not self:isAlive(p) then
				state = "Dead"
			end
			StateSync.send(player, {
				state = state,
				mode = self.mode,
				team = p.team,
				scoreA = self.score.A,
				scoreB = self.score.B,
				round = self.round,
				aliveA = a,
				aliveB = b,
				endsAt = self.phaseEndsAt,
				arena = self.arenaId,
				matchId = tostring(self.id),
				result = if state == "Results" then self:resultFor(p, result) else result,
			})
		end
	end
end

function Match.winnerTeam(self: any): string?
	if self.forfeitWinner then
		return self.forfeitWinner
	end
	if self.score.A >= MatchConfig.WinsToWin then
		return "A"
	elseif self.score.B >= MatchConfig.WinsToWin then
		return "B"
	end
	return nil
end

function Match.resultFor(self: any, p: Participant, _r: string?): string
	return if self:winnerTeam() == p.team then "Win" else "Lose"
end

local function setFrozen(model: Model?, frozen: boolean)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if hum == nil then
		return
	end
	hum.WalkSpeed = if frozen then 0 else StarterPlayer.CharacterWalkSpeed
	if hum.UseJumpPower then
		hum.JumpPower = if frozen then 0 else StarterPlayer.CharacterJumpPower
	else
		hum.JumpHeight = if frozen then 0 else StarterPlayer.CharacterJumpHeight
	end
end

function Match.spawnParticipant(self: any, p: Participant)
	local arena = self.arena :: Model
	local cf = ArenaLoader.spawnCFrame(arena, p.team, p.slot)
	local player = p.player
	if player then
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if char == nil or hum == nil or hum.Health <= 0 then
			player:LoadCharacter()
			char = player.Character
		end
		if char then
			CombatServer.teleported(player, 1.5)
			char:PivotTo(cf)
			setFrozen(char, true)
		end
		return
	end
	-- бот: новый, если прошлый погиб
	local rec = p.bot and CombatServer.get(p.bot)
	if p.bot == nil or rec == nil or not rec.alive then
		if p.bot then
			BotBridge.despawn(p.bot)
			CombatServer.unregister(p.bot)
		end
		p.bot = BotBridge.spawn(self, p.team, self.botDifficulty)
		if p.bot then
			CombatServer.registerBot(p.bot, self.id, p.team)
		end
	end
	if p.bot then
		p.bot:PivotTo(cf)
		setFrozen(p.bot, true)
	end
end

function Match.setFight(self: any, value: boolean)
	for _, p in self.participants do
		local key = self:keyOf(p)
		if key and not p.left then
			CombatServer.setCanFight(key, value)
			if value then
				local model = if p.player then p.player.Character else p.bot
				setFrozen(model, false)
			end
		end
	end
end

function Match.teamEmpty(self: any, team: string): boolean
	for _, p in self.participants do
		if p.team == team and not p.left then
			return false
		end
	end
	return true
end

function Match.playRound(self: any)
	self.round += 1
	self.phase = "Countdown"
	self:setFight(false)
	for _, p in self.participants do
		if not p.left then
			self:spawnParticipant(p)
		end
	end
	if self.vsBot and self.participants[#self.participants].bot == nil then
		self.abortReason = "BotUnavailable"
		error("bot unavailable")
	end
	self.phaseEndsAt = now() + MatchConfig.RoundCountdown
	self:broadcast(nil)
	task.wait(MatchConfig.RoundCountdown)
	if self.forfeitWinner then
		return
	end
	self.phase = "Round"
	self.phaseEndsAt = now() + MatchConfig.RoundTime
	self:setFight(true)
	self:broadcast(nil)
	local deadline = os.clock() + MatchConfig.RoundTime
	while os.clock() < deadline and not self.forfeitWinner do
		local a, b = self:aliveCounts()
		if a == 0 or b == 0 then
			break
		end
		task.wait(0.1)
	end
	self:setFight(false)
	local a, b = self:aliveCounts()
	local winner = if a > b then "A" elseif b > a then "B" else "Draw"
	if winner ~= "Draw" and not self.forfeitWinner then
		self.score[winner] += 1
	end
	self.phase = "RoundEnd"
	self.phaseEndsAt = now() + MatchConfig.RoundEndTime
	self:broadcast(winner)
	task.wait(MatchConfig.RoundEndTime)
end

function Match.finish(self: any)
	local winner = self:winnerTeam()
	local kills: { [string]: number } = {}
	local order: { string } = {}
	for _, p in self.participants do
		kills[p.id] = p.kills
		table.insert(order, p.id)
	end
	local mvp = ProgressionLogic.pickMvp(kills, order)
	self.phase = "Results"
	self.phaseEndsAt = now() + MatchConfig.ResultsTime
	for _, p in self.participants do
		local player = p.player
		if player and not p.left then
			local opponents = {}
			for _, o in self.participants do
				if o.team ~= p.team and o.player then
					table.insert(opponents, o.player.UserId)
				end
			end
			self.deps.onPlayerResult(player, {
				won = winner == p.team,
				kills = p.kills,
				roundsWon = self.score[p.team] or 0,
				mvp = mvp == p.id,
				vsBot = self.vsBot,
				opponents = opponents,
			})
		end
	end
	self:broadcast(mvp)
	task.wait(MatchConfig.ResultsTime)
end

function Match.run(self: any)
	local arena, arenaId = ArenaLoader.load(self.id)
	self.arena, self.arenaId = arena, arenaId
	for _, p in self.participants do
		if p.player then
			CombatServer.setMatch(p.player, self.id, p.team)
			CombatServer.setCanFight(p.player, false)
		end
	end
	local ok, err = pcall(function()
		while self:winnerTeam() == nil do
			self:playRound()
		end
		self:finish()
	end)
	if not ok then
		Logger.warn("Match", `{self.id} aborted: {err}`)
	end
	self:cleanup()
end

-- Kill в этом матче (из CombatServer.onKill).
function Match.onKill(self: any, victimKey: any, killerKey: any)
	for _, p in self.participants do
		if killerKey ~= nil and killerKey ~= victimKey and self:keyOf(p) == killerKey then
			p.kills += 1
		end
	end
	if self.phase == "Round" then
		self:broadcast(nil)
	end
end

-- Игрок ушёл (выход из игры или ToLobby во время матча) = поражение.
function Match.leave(self: any, player: Player)
	for _, p in self.participants do
		if p.player == player and not p.left then
			p.left = true
			CombatServer.setMatch(player, nil, nil)
			if self.phase ~= "Results" then
				if self:teamEmpty(p.team) then
					self.forfeitWinner = if p.team == "A" then "B" else "A"
				end
				self:broadcast(nil)
			end
		end
	end
end

function Match.hasPlayer(self: any, player: Player): boolean
	for _, p in self.participants do
		if p.player == player and not p.left then
			return true
		end
	end
	return false
end

function Match.cleanup(self: any)
	if self.finished then
		return
	end
	self.finished = true
	for _, p in self.participants do
		if p.player and not p.left then
			p.left = true
			self.deps.toLobby(p.player)
		end
		if p.bot then
			CombatServer.unregister(p.bot)
			BotBridge.despawn(p.bot)
			p.bot = nil
		end
	end
	if self.arena then
		ArenaLoader.release(self.arena)
		self.arena = nil
	end
	self.deps.onFinished(self)
end

-- Контекст для src/server/bots (Bots.spawn(match, team, difficulty)).
function Match.enemyModels(self: any, team: string): { Model }
	local out = {}
	for _, p in self.participants do
		if p.team ~= team and not p.left then
			local m = if p.player then p.player.Character else p.bot
			if m then
				table.insert(out, m)
			end
		end
	end
	return out
end

function Match.spawnCFrame(self: any, team: string, i: number): CFrame
	return ArenaLoader.spawnCFrame(self.arena :: Model, team, i)
end

return Match
