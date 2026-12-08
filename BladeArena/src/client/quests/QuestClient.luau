--!strict
-- Клиент заданий и уровней (UI v4 этап 6). Состояние из QuestSync (JSON) + события QuestEvent. Ничего не решает:
-- прогресс, Claim, награды — сервер (server/quests/QuestServer). UI (окно Tasks, лобби, HUD) читает только отсюда.
-- Время в игре клиент докручивает сам между синками: pt.today + (сейчас − время синка).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local QuestLogic = require(ReplicatedStorage.shared.quests.QuestLogic)
local Zap = require(script.Parent.Parent.net.NetClient)

export type State = {
	loaded: boolean,
	q: any?, -- QuestLogic.State без служебных полей (daily, weekly, monthly, pt)
	resets: { daily: number, weekly: number, monthly: number },
	syncAt: number, -- workspace:GetServerTimeNow() в момент синка (для докрутки времени)
	rev: number,
}

local QuestClient = {}

QuestClient.Changed = Signal.new() -- (state)
QuestClient.Claimed = Signal.new() -- ({ kind, id, coins, case? }) — награда выдана (анимация монет)
QuestClient.LevelUp = Signal.new() -- ({ level, case, tiles, win }) — рулетка уровня (награда уже выдана)

local state: State = { loaded = false, q = nil, resets = { daily = 0, weekly = 0, monthly = 0 }, syncAt = 0, rev = 0 }
local listeners: { (State) -> () } = {}

function QuestClient.getState(): State
	return state
end

function QuestClient.subscribe(fn: (State) -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

local function emit()
	for _, fn in table.clone(listeners) do
		task.spawn(fn, state)
	end
	QuestClient.Changed:Fire(state)
end

-- Время в игре сейчас (с докруткой): today / week / month / total, секунды.
function QuestClient.playtime(now: number?): { today: number, week: number, month: number, total: number }
	local q = state.q
	if not q then
		return { today = 0, week = 0, month = 0, total = 0 }
	end
	local dt = math.max(0, (now or workspace:GetServerTimeNow()) - state.syncAt)
	return { today = q.pt.today + dt, week = q.pt.week + dt, month = q.pt.month + dt, total = q.pt.total + dt }
end

-- Сколько наград готово к Claim (бейдж дока Tasks) — та же логика, что у сервера, с докрученным временем.
function QuestClient.readyCount(now: number?): number
	local q = state.q
	if not q then
		return 0
	end
	local view = table.clone(q)
	view.pt = table.clone(q.pt)
	view.pt.today = QuestClient.playtime(now).today
	return QuestLogic.readyCount(view)
end

function QuestClient.claim(kind: string, id: string)
	Zap.QuestClaim.Fire({ kind = kind, id = id })
end

function QuestClient.request()
	Zap.QuestRequest.Fire({ v = 1 })
end

local function decode(json: string): any?
	local ok, v = pcall(HttpService.JSONDecode, HttpService, json)
	return if ok then v else nil
end

-- JSON превращает пустые таблицы в [] и ключи-строки оставляет строками — приводим к форме QuestLogic.State.
local function normalize(raw: any): any
	local function map(t: any): { [string]: any }
		local out = {}
		if type(t) == "table" then
			for k, v in t do
				out[tostring(k)] = v
			end
		end
		return out
	end
	for _, name in { "weekly", "monthly" } do
		local p = raw[name] or {}
		raw[name] = { p = map(p.p), claimed = map(p.claimed), bonus = p.bonus == true }
	end
	raw.daily = raw.daily or {}
	raw.daily.slots = raw.daily.slots or {}
	raw.daily.used = raw.daily.used or {}
	raw.daily.claims = raw.daily.claims or 0
	raw.daily.caseClaimed = raw.daily.caseClaimed == true
	raw.pt = raw.pt or {}
	raw.pt.claimed = map(raw.pt.claimed)
	for _, k in { "today", "week", "month", "total" } do
		raw.pt[k] = tonumber(raw.pt[k]) or 0
	end
	return raw
end

local started = false
function QuestClient.start()
	if started then
		return
	end
	started = true
	Zap.QuestSync.On(function(data)
		local raw = decode(data.json)
		if type(raw) ~= "table" then
			return
		end
		local q = normalize(raw)
		state = {
			loaded = true,
			q = q,
			resets = raw.resets or state.resets,
			syncAt = workspace:GetServerTimeNow(),
			rev = state.rev + 1,
		}
		emit()
	end)
	Zap.QuestEvent.On(function(data)
		local payload = decode(data.json)
		if type(payload) ~= "table" then
			return
		end
		if data.kind == "claimed" then
			QuestClient.Claimed:Fire(payload)
		elseif data.kind == "levelUp" then
			QuestClient.LevelUp:Fire(payload)
		end
	end)
	QuestClient.request()
end

return QuestClient
