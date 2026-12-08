--!strict
-- Режим матча (UI v4 этап 8 → gameplay_v2 «Ranked = обычный режим»). ОДИН place, ОДИН матч на сервер.
-- Ranked — флаг ИГРОКА, а не матча: тот же FFA, те же правила, боты добивают состав как обычно.
--   PLAY в окне Ranked (RankedRequest "queue") → игрок сразу идёт в текущий матч в ranked-режиме (без очереди).
--   Матч засчитывается в Elo, если игрок был в нём с начала или вошёл не позже RankedConfig.LateJoinSeconds после
--   старта; иначе он доигрывает этот матч без Elo, а со следующего — в зачёт (остаётся в ranked-режиме, пока не
--   уйдёт в лобби/с сервера).
--   Итог: MatchServer.Ended → RankedServer (место среди ВСЕХ участников, ботов тоже; Elo — как было).
--   Ушёл из засчитываемого матча до итогов (Lobby / выход) — сигнал Left: последнее место (как было).
-- Подбор по Elo: на сервере один матч, поэтому игроки сервера своего диапазона всегда в нём же (см. отчёт
-- gameplay_v2 — межсерверный подбор с телепортом не делался, решение за Daniil).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RankedConfig = require(ReplicatedStorage.shared.config.RankedConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Roster = require(script.Parent.Roster)
local LobbyService = require(script.Parent.LobbyService)

local MatchMode = {}

MatchMode.QueueChanged = Signal.new() -- () — состав ranked-игроков изменился (синк окон)
MatchMode.Started = Signal.new() -- (ranked: boolean, counted: { Player }, moved: { Player }) — матч засчитывается им
MatchMode.Left = Signal.new() -- (player, count) — ранний уход из засчитываемого матча
MatchMode.Denied = Signal.new() -- (player, reason)

type Entry = { counted: boolean }

local entries: { [Player]: Entry } = {} -- игроки в ranked-режиме (в матче)
local matchStart = os.clock() -- первый матч сервера стартует при запуске
local finished = false -- итоги текущего матча применены (уход после Results — не «уход»)
local joining: Player? = nil -- свой вызов LobbyService.play — гейт пропускает

local RANKED_ATTR = "RankedMode" -- Player: в ranked-режиме (для HUD/окна; ставит только сервер)

local function setEntry(player: Player, entry: Entry?)
	entries[player] = entry
	if player.Parent == Players then
		player:SetAttribute(RANKED_ATTR, if entry then true else nil)
	end
end

-- Текущий матч засчитывается хотя бы одному игроку.
function MatchMode.isRanked(): boolean
	for _, e in entries do
		if e.counted then
			return true
		end
	end
	return false
end

-- Участников для шкалы мест / последнего места при уходе (состав всегда полный — боты добивают).
function MatchMode.count(): number
	return MatchConfig.Participants
end

-- Текущий матч идёт игроку в Elo.
function MatchMode.isParticipant(player: Player): boolean
	local e = entries[player]
	return e ~= nil and e.counted
end

-- Игрок в ranked-режиме (засчитывается сейчас или со следующего матча).
function MatchMode.inRankedMode(player: Player): boolean
	return entries[player] ~= nil
end

function MatchMode.rankedPlayers(): { Player }
	local out: { Player } = {}
	for p in entries do
		if p.Parent == Players then
			table.insert(out, p)
		end
	end
	return out
end

function MatchMode.label(): string
	return MatchConfig.Mode -- ranked ничем не отличается от обычного FFA
end

-- Совместимость с окном Ranked (очереди больше нет).
function MatchMode.minPlayers(): number
	return 1
end

function MatchMode.queued(_player: Player): boolean
	return false
end

function MatchMode.queueSize(): number
	return 0
end

-- PLAY в окне Ranked: из лобби сразу в текущий матч в ranked-режиме. Возвращает ok, причина.
function MatchMode.join(player: Player): (boolean, string?)
	if not LobbyService.isIn(player) then
		return false, "notInLobby"
	end
	local counted = not finished and os.clock() - matchStart <= RankedConfig.LateJoinSeconds
	setEntry(player, { counted = counted })
	joining = player
	LobbyService.play(player)
	joining = nil
	if LobbyService.isIn(player) then -- не пустили (персонаж/игрок пропал)
		setEntry(player, nil)
		return false, "notInLobby"
	end
	Logger.info("Ranked", `{player.Name} → ranked ({if counted then "this match counts" else "counts from next match"})`)
	if counted then
		MatchMode.Started:Fire(true, { player }, {})
	end
	MatchMode.QueueChanged:Fire()
	return true, nil
end

-- Совместимость: «отмена очереди» — очереди нет, ничего не делает.
function MatchMode.cancel(_player: Player) end

-- Гейт PLAY обычного матча: обычный PLAY выводит из ranked-режима (на случай рассинхрона).
local function playGate(player: Player): boolean
	if player ~= joining and entries[player] then
		setEntry(player, nil)
		MatchMode.QueueChanged:Fire()
	end
	return true
end

-- MatchServer.enterPlaying: новый матч — всем ranked-игрокам он засчитывается. Боты — как в обычном матче.
function MatchMode.beginMatch()
	matchStart = os.clock()
	finished = false
	Roster.setBotsEnabled(true)
	local list: { Player } = {}
	for p in table.clone(entries) do
		if p.Parent ~= Players or LobbyService.isIn(p) then
			setEntry(p, nil)
		else
			entries[p].counted = true
			table.insert(list, p)
		end
	end
	if #list > 0 then
		Logger.info("Ranked", `match counts for {#list} ranked player(s)`)
		MatchMode.Started:Fire(true, list, {})
		MatchMode.QueueChanged:Fire()
	end
end

-- MatchServer.enterVoting: ranked-игроки остаются в матче (как в обычном режиме), следующий матч — снова в зачёт.
function MatchMode.afterMatch() end

-- MatchServer: игрок вышел из состава (Lobby / выход с сервера).
function MatchMode.onLeft(player: Player)
	local e = entries[player]
	if not e then
		return
	end
	setEntry(player, nil)
	if e.counted and not finished then
		MatchMode.Left:Fire(player, MatchMode.count())
	end
	MatchMode.QueueChanged:Fire()
end

-- RankedServer: итоги матча применены — до следующего старта никто не «уходит» и не засчитывается.
function MatchMode.markFinished()
	finished = true
	for _, e in entries do
		e.counted = false
	end
end

-- Тест-хук (RankedDev, только Studio): текущий матч засчитывается всем ranked-игрокам (как будто вошли вовремя).
function MatchMode.forceNextRanked()
	matchStart = os.clock()
	finished = false
	local list: { Player } = {}
	for p, e in entries do
		e.counted = true
		table.insert(list, p)
	end
	if #list > 0 then
		MatchMode.Started:Fire(true, list, {})
	end
end

function MatchMode.start()
	LobbyService.setPlayGate(playGate)
	Players.PlayerRemoving:Connect(function(player)
		entries[player] = nil
	end)
end

return MatchMode
