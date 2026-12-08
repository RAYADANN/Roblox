--!strict
-- Данные для Hoarcekat stories: состояния экранов матча без сервера.

local ArenaReducer = require(script.Parent.ArenaReducer)
local ArenaTypes = require(script.Parent.ArenaTypes)
local Motion = require(script.Parent.Motion)

type State = ArenaTypes.State

local MockArena = {}

local NAMES = { "BloxBoi", "Daniil", "KunaiQueen", "Slider", "NoScope", "Wallrunner", "Tumble", "Zed" }

function MockArena.top(): ({ ArenaTypes.ScoreEntry }, ArenaTypes.ScoreEntry)
	local top = {}
	local kills = { 17, 14, 11, 9, 8, 6, 4, 2 }
	for i = 1, 5 do
		table.insert(top, {
			key = "k" .. i,
			name = NAMES[i],
			userId = if i == 2 then 1 else 0,
			isBot = i ~= 2,
			kills = kills[i],
			deaths = i + 2,
			streak = if i == 1 then 5 else 1,
			place = i,
		})
	end
	return top, top[2]
end

function MockArena.actions(): ArenaTypes.Actions
	local function log(name: string)
		return function(...)
			print("[story action]", name, ...)
		end
	end
	return {
		respawn = log("respawn"),
		vote = log("vote") :: any,
		setScoreboard = log("setScoreboard") :: any,
		setEditControls = log("setEditControls") :: any,
		setTrigger = log("setTrigger") :: any,
		toggleAim = log("toggleAim"),
		reload = log("reload"),
		setJump = log("setJump") :: any,
		setSlide = log("setSlide") :: any,
		openLoadout = log("openLoadout"),
	}
end

-- Матч идёт: топ, фид, стрик, 5/8 ножей.
function MockArena.playing(): State
	local s = ArenaReducer.initial()
	local top, you = MockArena.top()
	s.phase = "Playing"
	s.endsAt = Motion.serverNow() + 297
	s.top = top
	s.you = you
	s.knives = 5
	s.streak = 3
	local now = os.clock()
	s.feed = {
		{ id = 3, killerName = "Daniil", victimName = "Slider", mine = true, killerStreak = 3, at = now },
		{ id = 2, killerName = "BloxBoi", victimName = "NoScope", mine = false, killerStreak = 5, at = now - 1 },
		{ id = 1, killerName = "Tumble", victimName = "Zed", mine = false, killerStreak = 1, at = now - 2 },
	}
	s.seq = 3
	return s
end

-- Своё убийство: хитмаркер, ELIMINATED, TRIPLE KILL, строки наград.
function MockArena.kill(): State
	local s = MockArena.playing()
	local now = os.clock() + 0.2
	s.banner = { id = 10, victimName = "Slider", multi = 3, at = now }
	s.killLines = {
		{ id = 10, victimName = "Slider", value = 10, at = now },
		{ id = 9, victimName = "NoScope", value = 10, at = now - 0.8 },
	}
	s.rewards = { { id = 10, label = "Elimination", value = 10, at = now } }
	s.hitAt = now
	s.hitSeq = 1
	return s
end

function MockArena.death(): State
	local s = MockArena.playing()
	s.alive = false
	local serverNow = Motion.serverNow()
	s.death = {
		killerName = "BloxBoi",
		killerUserId = 0,
		killerIsBot = true,
		readyAt = serverNow + 2.5,
		autoAt = serverNow + 6,
		at = os.clock(),
	}
	return s
end

function MockArena.results(): State
	local s = MockArena.playing()
	s.phase = "Results"
	s.endsAt = Motion.serverNow() + 8
	local entries = {}
	for i, name in NAMES do
		table.insert(entries, {
			key = "k" .. i,
			name = name,
			userId = 0,
			isBot = true,
			place = i,
			kills = 20 - i * 2,
			deaths = i + 3,
			bestStreak = 9 - i,
		})
	end
	s.results = { entries = entries, winnerKey = "k1", youKey = "k1", at = os.clock() }
	return s
end

function MockArena.vote(): State
	local s = MockArena.playing()
	s.phase = "Voting"
	s.endsAt = Motion.serverNow() + 15
	s.vote = {
		options = {
			{ mapId = "Docks", name = "Docks" },
			{ mapId = "Blocks", name = "Blocks" },
			{ mapId = "Rooftops", name = "Rooftops" },
		},
		endsAt = s.endsAt,
		counts = { 2, 3, 1 },
		yourVote = 2,
		winner = nil,
		at = os.clock(),
	}
	return s
end

function MockArena.scoreboard(): State
	local s = MockArena.playing()
	s.scoreboardOpen = true
	local rows = {}
	for i, name in NAMES do
		table.insert(rows, {
			key = "k" .. i,
			name = name,
			userId = 0,
			isBot = true,
			kills = 20 - i * 2,
			deaths = i + 1,
			streak = math.max(0, 5 - i),
			place = i,
			isYou = i == 2,
		})
	end
	s.scoreRows = rows
	return s
end

return MockArena
