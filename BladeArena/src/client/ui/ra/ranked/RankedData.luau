--!strict
-- Окно Ranked (UI v4 этап 8): данные и хелперы. Состояние — RankedClient (RankedSync / RankedBoard / RankedEvent),
-- ранги/пороги/награды — общая логика shared/ranked/RankedLogic (та же, что на сервере), тексты — здесь.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local RankedConfig = require(ReplicatedStorage.shared.config.RankedConfig)
local RankedLogic = require(ReplicatedStorage.shared.ranked.RankedLogic)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local Tokens = require(script.Parent.Parent.kit.Tokens)

local RankedData = {}

RankedData.Text = {
	tabs = { Play = "Play", Leaderboard = "Leaderboard", Pass = "Ranked Pass", Quests = "Quests" },
	head = {
		Play = { title = "Ranked", sub = "Free for All against real players. Finish higher to climb." },
		Leaderboard = { title = "Leaderboard", sub = "The top 100 by Elo this season." },
		Pass = { title = "Ranked Pass", sub = "Season %d · ranked matches only" },
		Quests = { title = "Ranked Quests", sub = "Ranked matches only. New ones every day." },
	},
	seasonEnds = "Season %d ends in",
	seasonEndsShort = "Season ends in",
	elo = "Elo",
	eloTo = "%d Elo to",
	topRank = "Top rank reached",
	matches = "MATCHES",
	wins = "WINS",
	best = "BEST",
	ffa = "Free for All",
	perKill = "+%s per elimination",
	places = { "1ST", "2ND", "3RD", "4TH", "5TH", "6TH", "7TH", "8TH" },
	play = "Play",
	searching = "Searching",
	cancel = "Cancel",
	queueInfo = "%d / %d players · starts with the next match in %s",
	queueWait = "%d / %d players · waiting for players",
	rankedLive = "Ranked match in progress",
	rankedPass = "Ranked Pass",
	nextAt = "NEXT AT %s",
	allClaimedPass = "ALL RANKS REACHED",
	openPass = "Open Pass",
	notTop = "Not in the top 100 yet",
	topPos = "#%d this season",
	colRank = "RANK",
	colPlayer = "PLAYER",
	colElo = "ELO",
	boardEmpty = "No ranked players yet this season",
	boardLocal = "Showing this server (leaderboard service offline)",
	bestElo = "%s · best Elo %s",
	eloBar = "%s / %s Elo",
	passLabel = "RANKED\nPASS",
	freeLabel = "FREE",
	claim = "CLAIM",
	claimed = "CLAIMED",
	season = "SEASON",
	finale = "PRO · FINALE",
	passOnly = "%s %s · PASS ONLY",
	finaleDesc = "A pass reward at every rank, rarer as you climb.\nBuy now and claim the ones you already reached.",
	getPass = "GET PASS",
	owned = "PASS OWNED",
	kinds = { coins = "COINS", gems = "GEMS", case = "CASE", skin = "SKIN" },
	-- события
	toastMatch = "%s%s Elo · %s",
	toastUp = "Rank up! %s",
	toastDown = "Rank down: %s",
	toastLeft = "Left a ranked match: counted as last place",
	toastMoved = "A ranked match started — you're back in the lobby. Casual resumes next match.",
	toastLive = "A ranked match is in progress. Casual matches resume after it.",
	toastQueueLeft = "You left the ranked queue",
	toastStarted = "Ranked match! %d players. Good luck!",
	toastNotInLobby = "Go back to the lobby to queue for ranked",
	coinsN = "%s coins",
	gemsN = "%s gems",
}

local function clientModule(path: { string }): any
	local lp = Players.LocalPlayer
	local ps = lp and lp:FindFirstChild("PlayerScripts")
	local node: Instance? = ps and ps:FindFirstChild("client")
	for _, n in path do
		node = node and node:FindFirstChild(n)
	end
	if node and node:IsA("ModuleScript") then
		local ok, m = pcall(require, node)
		if ok then
			return m
		end
	end
	return nil
end

function RankedData.client(): any
	return clientModule({ "ranked", "RankedClient" })
end

-- Состояние RankedClient как хук (+ RankedLogic.State для расчётов).
function RankedData.useRanked(rc: any): any
	local st, setSt = React.useState(if rc then rc.getState() else { loaded = false })
	React.useEffect(function()
		if not rc then
			return nil
		end
		setSt(rc.getState())
		local c = rc.Changed:Connect(function(s)
			setSt(table.clone(s))
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	return st
end

function RankedData.useBoard(rc: any): any
	local b, setB = React.useState(if rc then rc.getBoard() else nil)
	React.useEffect(function()
		if not rc then
			return nil
		end
		setB(rc.getBoard())
		local c = rc.BoardChanged:Connect(setB)
		return function()
			c:Disconnect()
		end
	end, {})
	return b
end

-- Payload RankedSync → RankedLogic.State (для порогов/наград).
function RankedData.logic(st: any): RankedLogic.State
	local s = RankedLogic.new(st.season or 1, st.qday or 0)
	s.season = st.season or s.season
	s.elo = st.elo or 0
	s.best = st.best or s.elo
	s.matches = st.matches or 0
	s.wins = st.wins or 0
	s.passSeason = st.passSeason or 0
	s.free = st.free or {}
	s.pass = st.pass or {}
	s.q = st.q or {}
	s.qc = st.qc or {}
	return s
end

function RankedData.emblem(rank: RankedLogic.Rank): string
	return RankedConfig.Emblem[rank.emblem] or Tokens.Icon.shield
end

function RankedData.emblemFor(elo: number): string
	return RankedData.emblem((RankedLogic.rankOf(elo)))
end

-- Бейдж дока «Ranked»: награды пасса + квесты, которые можно забрать.
function RankedData.badge(st: any): (number, number)
	if not st or not st.loaded then
		return 0, 0
	end
	return RankedLogic.readyCounts(RankedData.logic(st))
end

function RankedData.fmtElo(v: number): string
	return Tokens.comma(math.floor(v))
end

-- «14d 05h» / «05:12:33»
function RankedData.fmtLeft(sec: number): string
	sec = math.max(0, math.floor(sec))
	if sec >= 86400 then
		return string.format("%dd %02dh", sec // 86400, (sec // 3600) % 24)
	end
	return string.format("%02d:%02d:%02d", sec // 3600, (sec // 60) % 60, sec % 60)
end

function RankedData.fmtPoints(v: number): string
	if v > 0 then
		return "+" .. tostring(v)
	end
	return if v < 0 then "-" .. tostring(-v) else "0"
end

-- Когда начнётся следующий матч (по фазе MatchClient): серверное время или nil.
function RankedData.nextMatchAt(match: any): number?
	if not match or not match.endsAt then
		return nil
	end
	if match.phase == "Playing" then
		return match.endsAt + MatchConfig.ResultsDuration + MatchConfig.VoteDuration
	elseif match.phase == "Results" then
		return match.endsAt + MatchConfig.VoteDuration
	end
	return match.endsAt
end

function RankedData.rewardIcon(r: RankedConfig.Reward): string
	if r.kind == "coins" then
		return Tokens.Icon.coin
	elseif r.kind == "gems" then
		return Tokens.Icon.gem
	elseif r.kind == "case" then
		local map = { Rookie = Tokens.Icon.case_daily, Crown = Tokens.Icon.case_royal, Nebula = Tokens.Icon.case_holo, Ronin = Tokens.Icon.case_shogun }
		return map[r.id or ""] or Tokens.Icon.case_daily
	end
	return Tokens.Icon.knife
end

function RankedData.rewardText(r: RankedConfig.Reward): string
	if r.kind == "coins" or r.kind == "gems" then
		return Tokens.comma(r.amount or 0)
	elseif r.kind == "case" then
		local names = { Rookie = "Rookie", Crown = "Crown", Nebula = "Nebula", Ronin = "Ronin" }
		return names[r.id or ""] or (r.id or "")
	end
	return r.name or (r.id or "")
end

-- Звук через SoundManager (ids — SoundDatabase; свои звуки не добавлял).
function RankedData.sfx(id: string, pitch: number?)
	local sm = clientModule({ "core", "SoundManager" })
	if sm and sm.playWithPitch then
		pcall(sm.playWithPitch, id, pitch or 1)
	end
end

function RankedData.avatar(userId: number): string
	return `rbxthumb://type=AvatarHeadShot&id={math.max(1, userId)}&w=150&h=150`
end

return RankedData
