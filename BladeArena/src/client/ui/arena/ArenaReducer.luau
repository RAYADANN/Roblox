--!strict
-- Чистый редьюсер состояния экранов матча (без Roblox API, кроме чисел). Время приходит в действиях.

local ArenaTypes = require(script.Parent.ArenaTypes)
local UiConfig = require(script.Parent.UiConfig)
local LevelLogic = require(script.Parent.LevelLogic)

type State = ArenaTypes.State

local ArenaReducer = {}

function ArenaReducer.initial(): State
	return {
		phase = "None",
		endsAt = 0,
		mode = "Free for all",
		mapName = "",
		top = {},
		you = nil,
		knives = 8,
		capacity = 8,
		reloading = false,
		aiming = false,
		streak = 0,
		feed = {},
		killLines = {},
		rewards = {},
		banner = nil,
		hitSeq = 0,
		hitAt = -math.huge,
		hitHead = false,
		multiCount = 0,
		lastKillAt = -math.huge,
		alive = true,
		death = nil,
		results = nil,
		vote = nil,
		scoreboardOpen = false,
		scoreRows = {},
		editControls = false,
		seq = 0,
		weapon = nil,
		level = 1,
		xp = 0,
		xpNeed = LevelLogic.need(1),
		levelUpAt = -math.huge,
		levelUp = nil,
		coins = nil,
		coinBursts = {},
	}
end

local function pushFront<T>(list: { T }, item: T, max: number): { T }
	local out = { item }
	for i = 1, math.min(#list, max - 1) do
		table.insert(out, list[i])
	end
	return out
end

local function prune<T>(list: { T & { at: number } }, now: number, life: number): ({ T }, boolean)
	local out = {}
	local changed = false
	for _, item in list do
		if now - item.at < life then
			table.insert(out, item)
		else
			changed = true
		end
	end
	return if changed then out else list, changed
end

local function onKill(state: State, a: any): State
	local s = table.clone(state)
	s.seq += 1
	local now: number = a.now
	if a.killerName then -- смерть без убийцы (падение) в фид не идёт
		s.feed = pushFront(state.feed, {
			id = s.seq,
			killerName = a.killerName,
			victimName = a.victimName,
			mine = a.mineKiller or a.mineVictim,
			killerStreak = a.killerStreak or 0,
			at = now,
			knifeKey = a.knifeKey,
			killerIsYou = a.mineKiller == true,
			victimIsYou = a.mineVictim == true,
			headshot = a.headshot == true,
		}, UiConfig.FeedMax)
	end

	if a.mineKiller then
		-- награда — от сервера (KnifeKill.coins); тест-хук без суммы — UiConfig.EliminationReward
		local reward: number = if typeof(a.coins) == "number" then a.coins else UiConfig.EliminationReward
		if reward > 0 then
			s.coinBursts = pushFront(state.coinBursts, { id = s.seq, value = reward, at = now, before = state.coins }, 4)
		end
		s.multiCount = if now - state.lastKillAt <= UiConfig.MultiKillWindow then state.multiCount + 1 else 1
		s.lastKillAt = now
		s.banner = { id = s.seq, victimName = a.victimName, multi = s.multiCount, at = now, headshot = a.headshot == true }
		s.killLines = pushFront(state.killLines, {
			id = s.seq,
			victimName = a.victimName,
			value = reward,
			at = now,
			headshot = a.headshot == true,
		}, UiConfig.KillLinesMax)
		-- RA C6: столбиком «+10 Elimination», «+5 Headshot»; бонус хедшота считает мост (a.headshotCoins)
		local hsCoins: number = if a.headshot == true and typeof(a.headshotCoins) == "number" then math.min(a.headshotCoins, reward) else 0
		local rewards = state.rewards
		if hsCoins > 0 then
			rewards = pushFront(rewards, { id = -s.seq, label = "Headshot", value = hsCoins, at = now }, UiConfig.RewardLogMax)
		end
		s.rewards = pushFront(rewards, {
			id = s.seq,
			label = "Elimination",
			value = reward - hsCoins,
			at = now,
			total = reward,
		}, UiConfig.RewardLogMax)
		if a.headshot == true then
			-- хедшот знает только сервер: красный маркер предсказания (Hit) перезапускается золотым
			s.hitSeq += 1
			s.hitAt = now
			s.hitHead = true
		elseif now - state.hitAt > UiConfig.HitmarkerDedup then
			s.hitSeq += 1
			s.hitAt = now
			s.hitHead = false
		end
		-- XP-заглушка (пока нет системы уровней и сервер не ставит атрибут Level)
		if not state.levelSynced then
			local level, xp, ups = LevelLogic.add(state.level, state.xp, UiConfig.XpPerKill)
			s.level, s.xp, s.xpNeed = level, xp, LevelLogic.need(level)
			if ups > 0 then
				local tiles, win = LevelLogic.roll(s.seq * 7919 + level, 34)
				s.levelUpAt = now
				s.levelUp = { id = s.seq, level = level, case = LevelLogic.caseFor(level - 1), tiles = tiles, win = win, at = now }
			end
		end
	end

	if a.mineVictim then
		local prev = state.death
		s.alive = false
		s.death = {
			killerName = a.killerName,
			killerUserId = a.killerUserId or 0,
			killerIsBot = a.killerIsBot == true,
			killerKey = a.killerKey,
			readyAt = if prev then prev.readyAt else nil,
			autoAt = if prev then prev.autoAt else nil,
			at = if prev then prev.at else now,
			knifeKey = a.knifeKey,
			headshot = a.headshot == true,
		}
		s.multiCount = 0
		s.banner = nil
		s.aiming = false
	end
	return s
end

function ArenaReducer.reduce(state: State, a: any): State
	local t = a.type
	if t == "MatchState" then
		local s = table.clone(state)
		s.phase = a.phase
		s.endsAt = a.endsAt
		s.mode = if a.mode and a.mode ~= "" then a.mode else state.mode
		s.mapName = a.mapName or state.mapName
		if a.phase == "Playing" then
			s.results = nil
			s.vote = nil
			if state.phase ~= "Playing" and state.phase ~= "None" then
				-- новый матч: счёт и ленты с нуля
				s.feed, s.killLines, s.rewards, s.banner = {}, {}, {}, nil
				s.multiCount, s.lastKillAt = 0, -math.huge
			end
		else
			s.scoreboardOpen = false
			s.death = nil
			s.banner = nil
		end
		return s
	elseif t == "Score" then
		local s = table.clone(state)
		s.top = a.top
		s.you = a.you
		return s
	elseif t == "Ammo" then
		if state.knives == a.knives and state.reloading == a.reloading then
			return state
		end
		local s = table.clone(state)
		s.knives = a.knives
		s.reloading = a.reloading
		if a.capacity then
			s.capacity = a.capacity
		end
		return s
	elseif t == "Aim" then
		if state.aiming == a.value then
			return state
		end
		local s = table.clone(state)
		s.aiming = a.value
		return s
	elseif t == "Streak" then
		if state.streak == a.value then
			return state
		end
		local s = table.clone(state)
		s.streak = a.value
		return s
	elseif t == "Hit" then
		if a.now - state.hitAt < UiConfig.HitmarkerDedup then
			return state
		end
		local s = table.clone(state)
		s.hitSeq += 1
		s.hitAt = a.now
		s.hitHead = false
		return s
	elseif t == "Kill" then
		return onKill(state, a)
	elseif t == "RespawnTimer" then
		local s = table.clone(state)
		local prev = state.death
		s.alive = false
		s.aiming = false
		s.death = {
			killerName = if prev then prev.killerName else nil,
			killerUserId = if prev then prev.killerUserId else 0,
			killerIsBot = if prev then prev.killerIsBot else false,
			killerKey = if prev then prev.killerKey else nil,
			readyAt = a.readyAt,
			autoAt = a.autoAt,
			at = if prev then prev.at else a.now,
			knifeKey = if prev then prev.knifeKey else nil,
		}
		return s
	elseif t == "Respawned" then
		if state.alive and state.death == nil then
			return state
		end
		local s = table.clone(state)
		s.alive = true
		s.death = nil
		return s
	elseif t == "MatchEnded" then
		local s = table.clone(state)
		s.results = { entries = a.results, winnerKey = a.winnerKey, youKey = a.youKey, at = a.now }
		s.death = nil
		s.banner = nil
		s.scoreboardOpen = false
		s.editControls = false
		return s
	elseif t == "VoteStarted" then
		local s = table.clone(state)
		local counts = {}
		for i = 1, #a.options do
			counts[i] = 0
		end
		s.vote = { options = a.options, endsAt = a.endsAt, counts = counts, yourVote = nil, winner = nil, at = a.now, voters = {}, wonAt = nil }
		return s
	elseif t == "VoteUpdated" then
		local vote = state.vote
		if not vote then
			return state
		end
		local s = table.clone(state)
		local v = table.clone(vote)
		v.counts = a.counts
		v.yourVote = a.yourVote
		v.voters = a.voters or {}
		s.vote = v
		return s
	elseif t == "VoteEnded" then
		local vote = state.vote
		if not vote then
			return state
		end
		local s = table.clone(state)
		local v = table.clone(vote)
		v.winner = a.winner
		v.wonAt = a.now
		s.vote = v
		return s
	elseif t == "Scoreboard" then
		if state.scoreboardOpen == a.open then
			return state
		end
		local s = table.clone(state)
		s.scoreboardOpen = a.open
		return s
	elseif t == "ScoreRows" then
		local s = table.clone(state)
		s.scoreRows = a.rows
		return s
	elseif t == "EditControls" then
		local s = table.clone(state)
		s.editControls = a.value
		if a.value then
			s.scoreboardOpen = false
		end
		return s
	elseif t == "Coins" then
		if state.coins == a.value then
			return state
		end
		local s = table.clone(state)
		s.coins = a.value
		return s
	elseif t == "Weapon" then
		local w = state.weapon
		if w and w.knife == a.knife and w.skin == a.skin then
			return state
		end
		local s = table.clone(state)
		s.weapon = { knife = a.knife, skin = a.skin }
		return s
	elseif t == "LevelSync" then -- настоящая система уровней (атрибуты Player Level/XP)
		local s = table.clone(state)
		s.levelSynced = true
		if a.level > state.level and state.levelSynced then
			s.levelUpAt = a.now
		end
		s.level, s.xp, s.xpNeed = a.level, a.xp, a.need or LevelLogic.need(a.level)
		return s
	elseif t == "LevelUp" then -- событие повышения (заглушка или будущая система)
		local s = table.clone(state)
		s.levelUpAt = a.now
		s.levelUp = { id = a.id, level = a.level, case = a.case, tiles = a.tiles, win = a.win, at = a.now }
		return s
	elseif t == "Tick" then
		local now: number = a.now
		local feed, c1 = prune(state.feed, now, UiConfig.FeedTime)
		local lines, c2 = prune(state.killLines, now, UiConfig.KillLineTime)
		local rewards, c3 = prune(state.rewards, now, UiConfig.RewardLogTime)
		local banner = state.banner
		local c4 = banner ~= nil and now - banner.at >= UiConfig.BannerTime
		local c5 = state.levelUp ~= nil and now - (state.levelUp :: any).at >= UiConfig.LevelUpTime
		if not (c1 or c2 or c3 or c4 or c5) then
			return state
		end
		local s = table.clone(state)
		s.feed, s.killLines, s.rewards = feed, lines, rewards
		if c4 then
			s.banner = nil
		end
		if c5 then
			s.levelUp = nil
		end
		return s
	end
	return state
end

return ArenaReducer
