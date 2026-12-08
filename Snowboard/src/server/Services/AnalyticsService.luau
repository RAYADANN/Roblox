--!strict
-- AnalyticsService (coder analytics, 14.11; v2 19.11): обёртка над Roblox AnalyticsService (данные — Creator Hub →
-- Analytics). Единственный модуль, который его зовёт.
--   • pcall на каждый вызов; флаг Config.Enabled; Studio — только print "[Analytics] …" в Output (Roblox не
--     принимает события из Studio и не из клиента).
--   • Троттлинг: бюджет токенов на игрока (Config.Budget; важные события тратят до нуля, обычные — до резерва,
--     критичные — Leave / FirstSession — без проверки), повтор того же кастом-события с теми же полями чаще
--     Config.RepeatGap отбрасывается.
--   • Воронки с funnelSessionId (Run / RobuxPurchase / CaseOpen): шаг назад или повтор — не логируется.
--   • Онбординг v2 — один раз на игрока навсегда (маска Data.AnalyticsV2.Mask; в Studio — только на сессию), строго
--     по времени; пропущенные шаги закрываются явно + custom Skip. До загрузки профиля шаги ждут в очереди.
--   • Клиентские шаги (окна, вкладки, туториал, крах, промпт, «где игрок») — Zap AnalyticsClient → Analytics/ClientEvents
--     (белые списки, лимит частоты). Сессия и выход (Leave) — Analytics/Session. Список событий — docs/analytics.md.
-- Зависит только от DataService и конфигов: другие сервисы зовут его точечными вызовами (pcall не нужен — он внутри).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local RobloxAnalytics = game:GetService("AnalyticsService")

local Config = require(script.Parent.Parent:WaitForChild("Analytics"):WaitForChild("Config"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local A = {}
A.Config = Config

local IS_STUDIO = RunService:IsStudio()
A.IS_STUDIO = IS_STUDIO

type Funnel = { id: string, step: number }
type State = {
	t0: number,
	device: string,
	window: string?,
	runs: number,
	tokens: number,
	refill: number,
	onb: number, -- маска онбординга этой сессии
	seen: { [string]: number },
	funnels: { [string]: Funnel? },
	prompt: { key: string, src: string, at: number }?,
	trick: boolean,
	uber: boolean,
	zone: number,
	offerBought: boolean,
	tutorial: boolean, -- кэш профиля для события выхода (профиль к PlayerRemoving уже может быть отпущен)
	level: number,
	client: { n: number, since: number },
	-- v2
	ready: boolean, -- профиль загружен, Joined отправлен (до этого шаги онбординга — в pending)
	pending: { string },
	new: boolean?, -- первая сессия игрока (nil — профиль не загрузился)
	loaded: boolean, -- клиент сообщил: управление дано (LobbyControl)
	where: string?, -- последнее «где» от клиента (Config.Where)
	whereC: { n: number, since: number },
	inRun: boolean,
	runT0: number,
	runBase: number?, -- Stats.Runs на момент TutorialDone (сессия; в профиле — AnalyticsV2.RunBase)
	tuckShown: boolean,
	tuckNoHint: boolean,
	sessionPending: boolean?, -- SessionStart ждёт профиль
	left: boolean,
}
local states: { [Player]: State } = {}

-- ── низкий уровень ───────────────────────────────────────────────────────────────────────────────────────
local KEYS = { "CustomField01", "CustomField02", "CustomField03" }
pcall(function()
	local E = (Enum :: any).AnalyticsCustomFieldKeys
	KEYS = { E.CustomField01.Name, E.CustomField02.Name, E.CustomField03.Name }
end)

local function str(v: any): string
	return string.sub(tostring(v), 1, 50)
end

local function fields(a: any?, b: any?, c: any?): { [string]: string }?
	if a == nil and b == nil and c == nil then
		return nil
	end
	local t = {}
	for i, v in { a, b, c } :: { any } do
		if v ~= nil then
			t[KEYS[i]] = str(v)
		end
	end
	return t
end

local function describe(f: { [string]: string }?): string
	if not f then
		return ""
	end
	local out = {}
	for i, k in KEYS do
		if f[k] then
			table.insert(out, ("f%d=%s"):format(i, f[k]))
		end
	end
	return " {" .. table.concat(out, ", ") .. "}"
end

function A.Tx(name: string): string
	local ok, v = pcall(function()
		return ((Enum :: any).AnalyticsEconomyTransactionType[name] :: EnumItem).Name
	end)
	return if ok and type(v) == "string" then v else name
end

local function state(player: Player): State
	local st = states[player]
	if not st then
		local now = os.clock()
		st = {
			t0 = now, device = "?", window = nil, runs = 0, tokens = Config.Budget.Capacity, refill = now, onb = 0,
			seen = {}, funnels = {}, prompt = nil, trick = false, uber = false, zone = 0, offerBought = false,
			tutorial = false, level = 1, client = { n = 0, since = now },
			ready = false, pending = {}, new = nil, loaded = false, where = nil, whereC = { n = 0, since = now },
			inRun = false, runT0 = now, runBase = nil, tuckShown = false, tuckNoHint = false, left = false,
		}
		states[player] = st
	end
	return st :: State
end
A.State = state

-- prio: 0 обычное (не тратит резерв), 1 важное (до нуля), 2 критичное (без проверки бюджета)
local function take(st: State, prio: number): boolean
	local b = Config.Budget
	local now = os.clock()
	st.tokens = math.min(b.Capacity, st.tokens + (now - st.refill) * b.PerMinute / 60)
	st.refill = now
	if prio < 2 and st.tokens < (if prio == 1 then 1 else b.Reserve + 1) then
		return false
	end
	st.tokens -= 1
	return true
end

-- Отправить (или напечатать в Studio). line — читаемое описание для Output.
local function emit(player: Player, prio: number, line: string, fn: () -> ())
	if not Config.Enabled or player.Parent ~= Players then
		return
	end
	if not take(state(player), prio) then
		if IS_STUDIO and Config.StudioPrint then
			print("[Analytics] (throttled) " .. line)
		end
		return
	end
	if IS_STUDIO then
		if Config.StudioPrint then
			print("[Analytics] " .. line)
		end
		return
	end
	local ok, err = pcall(fn)
	if not ok then
		warn("[Analytics] " .. line .. " failed: " .. tostring(err))
	end
end

-- ── A) онбординг v2 ────────────────────────────────────────────────────────────────────────────────────
-- профильная таблица AnalyticsV2 = { Mask, Sessions, RunBase } (DataService: миграция + шаблон)
function A.V2(player: Player): any?
	local p = DataService.Profile(player)
	local t = p and (p.Data :: any).AnalyticsV2
	return if type(t) == "table" then t else nil
end

local function onbMask(player: Player, st: State): number
	local t = A.V2(player)
	local saved = if t and not IS_STUDIO then tonumber(t.Mask) or 0 else 0
	return bit32.bor(st.onb, saved)
end

function A.OnbHas(player: Player, name: string): boolean
	local n = table.find(Config.Onboarding, name)
	return n ~= nil and bit32.band(onbMask(player, state(player)), bit32.lshift(1, n - 1)) ~= 0
end

-- последний (наибольший) пройденный шаг — для FirstSession
function A.OnbLast(player: Player): string
	local mask = onbMask(player, state(player))
	for i = #Config.Onboarding, 1, -1 do
		if bit32.band(mask, bit32.lshift(1, i - 1)) ~= 0 then
			return Config.Onboarding[i]
		end
	end
	return "None"
end

A.OnStep = nil :: ((Player, string) -> ())? -- Analytics/Session: реакция на шаг (RunBase у TutorialDone)

function A.Onboarding(player: Player, name: string)
	local n = table.find(Config.Onboarding, name)
	if not n then
		warn("[Analytics] unknown onboarding step " .. name)
		return
	end
	local st = state(player)
	if not st.ready then -- профиль ещё не загружен: Joined должен уйти первым
		if not table.find(st.pending, name) then
			table.insert(st.pending, name)
		end
		return
	end
	local mask = onbMask(player, st)
	local bit = bit32.lshift(1, n - 1)
	if bit32.band(mask, bit) ~= 0 then
		return
	end
	-- пропущенные шаги < n закрываются явно (Roblox закрыл бы их сам) + Skip: воронка не рвётся, пропуск виден
	local add = bit
	local skipped: { number } = {}
	for i = 1, n - 1 do
		local b = bit32.lshift(1, i - 1)
		if bit32.band(mask, b) == 0 then
			add = bit32.bor(add, b)
			table.insert(skipped, i)
		end
	end
	st.onb = bit32.bor(st.onb, add)
	local t = A.V2(player)
	if t then
		t.Mask = bit32.bor(tonumber(t.Mask) or 0, add)
	end
	for _, i in skipped do
		if IS_STUDIO and Config.StudioPrint then
			print(("[Analytics] onboarding %d %s — skipped, closed by %d %s"):format(i, Config.Onboarding[i], n, name))
		end
		A.Custom(player, Config.Events.Skip, i, Config.Onboarding[i], name, nil, true)
	end
	local f = fields(st.device)
	emit(player, 1, ("onboarding %d %s%s"):format(n, name, describe(f)), function()
		RobloxAnalytics:LogOnboardingFunnelStepEvent(player, n, name, f)
	end)
	local hook = A.OnStep
	if hook then
		hook(player, name)
	end
end

-- ── B) воронки ─────────────────────────────────────────────────────────────────────────────────────────
-- Шаг воронки. fresh = начать новую сессию. Шаг не дальше текущего (повтор) не логируется. a/b → поля 1/2, 3 = устройство.
function A.Funnel(player: Player, funnel: string, stepName: string, fresh: boolean?, a: any?, b: any?)
	local steps = Config.Funnels[funnel]
	local n = steps and table.find(steps, stepName)
	if not n then
		warn(("[Analytics] unknown funnel step %s.%s"):format(funnel, stepName))
		return
	end
	local st = state(player)
	local f = st.funnels[funnel]
	if fresh or not f then
		f = { id = HttpService:GenerateGUID(false), step = 0 }
		st.funnels[funnel] = f
	end
	local cur = f :: Funnel
	if n <= cur.step then
		return
	end
	cur.step = n
	local id = cur.id
	local fl = fields(a, b, st.device)
	emit(player, if n >= #steps - 1 then 1 else 0, ("funnel %s %d %s [%s]%s"):format(funnel, n, stepName, string.sub(id, 1, 8), describe(fl)), function()
		RobloxAnalytics:LogFunnelStepEvent(player, funnel, id, n, stepName, fl)
	end)
	if n == #steps then
		st.funnels[funnel] = nil -- воронка пройдена
	end
end

function A.FunnelStep(player: Player, funnel: string): number
	local f = state(player).funnels[funnel]
	return if f then f.step else 0
end

function A.EndFunnel(player: Player, funnel: string)
	state(player).funnels[funnel] = nil
end

-- ── C) экономика ───────────────────────────────────────────────────────────────────────────────────────
-- flow "Source" | "Sink"; tx — имя Enum.AnalyticsEconomyTransactionType (Gameplay/Shop/IAP/TimedReward/Onboarding/…).
function A.Cash(player: Player, flow: "Source" | "Sink", amount: number, tx: string, sku: string, a: any?, b: any?)
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return
	end
	local d = DataService.Get(player)
	local balance = if d then d.Cash else 0
	local txName = A.Tx(tx)
	local fl = fields(a, b, state(player).device)
	local flowType = if flow == "Source" then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
	emit(player, 1, ("economy %s %s %d %s sku=%s balance=%d%s"):format(flow, Config.Currency, amount, txName, sku, balance, describe(fl)), function()
		RobloxAnalytics:LogEconomyEvent(player, flowType, Config.Currency, amount, balance, txName, sku, fl)
	end)
end

-- ── D) прогресс ────────────────────────────────────────────────────────────────────────────────────────
function A.Progress(player: Player, path: string, level: number, levelName: string, a: any?)
	local fl = fields(a, nil, state(player).device)
	emit(player, 1, ("progression %s complete %d %s%s"):format(path, level, levelName, describe(fl)), function()
		RobloxAnalytics:LogProgressionCompleteEvent(player, path, level, levelName, fl)
	end)
end

-- ── E) кастом ──────────────────────────────────────────────────────────────────────────────────────────
-- important: true = важное (бюджет до нуля), "critical" = без проверки бюджета (Leave / FirstSession)
function A.Custom(player: Player, name: string, value: number?, a: any?, b: any?, c: any?, important: any?)
	local st = state(player)
	local fl = fields(a, b, c)
	local key = name .. describe(fl)
	local now = os.clock()
	local prio = if important == "critical" then 2 elseif important == true then 1 else 0
	if prio < 2 and st.seen[key] and now - st.seen[key] < Config.RepeatGap then
		return
	end
	st.seen[key] = now
	local v = tonumber(value) or 1
	emit(player, prio, ("custom %s = %s%s"):format(name, tostring(v), describe(fl)), function()
		RobloxAnalytics:LogCustomEvent(player, name, v, fl)
	end)
end

require(script.Parent.Parent.Analytics:WaitForChild("Hooks"))(A, states)
require(script.Parent.Parent.Analytics:WaitForChild("Session"))(A, states)

function A.Start()
	require(script.Parent.Parent.Analytics:WaitForChild("ClientEvents"))(A)
	A.StartHooks()
	A.StartSession()
end

return A
