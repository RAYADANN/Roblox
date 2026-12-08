--!strict
-- Данные заданий для лобби (панель Daily Quests, кнопка Daily Case, бейдж Tasks на доке) — из QuestClient (этап 6).
-- Пока QuestSync не пришёл — пустой список (панель показывает заглушку LobbyConfig.StubQuests).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local QuestConfig = require(ReplicatedStorage.shared.config.QuestConfig)
local Tokens = require(script.Parent.Parent.kit.Tokens)
local TasksConfig = require(script.Parent.TasksConfig)

export type LobbyRow = { id: string, icon: string, name: string, progress: number, goal: number, reward: number, ready: boolean, stat: string }
export type Lobby = {
	loaded: boolean,
	rows: { LobbyRow },
	caseLeft: number, -- сколько Daily-квестов ещё забрать до бесплатного кейса
	caseStatus: string, -- "locked" | "claim" | "claimed"
	caseText: string,
	ready: number, -- готово к Claim (бейдж Tasks)
}

local QuestData = {}

-- «Get a 5 kill streak» → «Get A 5 Kill Streak» (панель лобби RA — каждое слово с прописной).
local function titleCase(s: string): string
	return (string.gsub(s, "(%a)([%w']*)", function(a: string, b: string)
		return string.upper(a) .. b
	end))
end

local cached: any = nil
function QuestData.client(): any
	if cached then
		return cached
	end
	local ps = Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local client = ps and ps:FindFirstChild("client")
	local folder = client and client:FindFirstChild("quests")
	local mod = folder and folder:FindFirstChild("QuestClient")
	if mod and mod:IsA("ModuleScript") then
		local ok, qc = pcall(require, mod)
		if ok then
			cached = qc
		end
	end
	return cached
end

function QuestData.useState(): any
	local qc = QuestData.client()
	local st, setSt = React.useState(if qc then qc.getState() else nil)
	React.useEffect(function()
		if not qc then
			return nil
		end
		setSt(qc.getState())
		return qc.subscribe(setSt)
	end, {})
	return st
end

function QuestData.useLobby(now: number): Lobby
	local st = QuestData.useState()
	local qc = QuestData.client()
	local out: Lobby = { loaded = false, rows = {}, caseLeft = QuestConfig.Daily.caseEvery, caseStatus = "locked", caseText = "", ready = 0 }
	if not st or not st.loaded or not st.q then
		out.caseText = string.format(TasksConfig.Text.questsToCase, out.caseLeft)
		return out
	end
	local d = st.q.daily
	out.loaded = true
	local pt = if qc then qc.playtime(now).today else 0
	for _, s in d.slots do
		local q = QuestConfig.get(s.id)
		if q then
			local p = if q.stat == "playtime" then math.min(q.goal, s.p + math.max(0, pt - st.q.pt.today)) else s.p
			table.insert(out.rows, {
				id = q.id,
				icon = (Tokens.Icon :: any)[q.icon] or Tokens.Icon.target,
				name = titleCase(q.title),
				progress = p,
				goal = q.goal,
				reward = q.reward.coins or 0,
				ready = p >= q.goal,
				stat = q.stat,
			})
		end
	end
	out.caseLeft = math.max(0, QuestConfig.Daily.caseEvery - d.claims)
	out.caseStatus = if d.caseClaimed then "claimed" elseif out.caseLeft == 0 then "claim" else "locked"
	out.caseText = if out.caseStatus == "claimed"
		then TasksConfig.Text.caseTaken
		elseif out.caseStatus == "claim" then TasksConfig.Text.caseReady
		else string.format(TasksConfig.Text.questsToCase, out.caseLeft)
	out.ready = if qc then qc.readyCount(now) else 0
	return out
end

return QuestData
