--!strict
-- Analytics/Session (analytics v2, 19.11, Daniil: «на каком шаге игрок реально уходит из игры»): сессия и выход.
--   • Joined + очередь ранних шагов онбординга после загрузки профиля; New / Returning (AnalyticsV2.Sessions).
--   • «Где игрок» (Where): клиент шлёт kind Where при смене (ClientEvents → A.SetWhere), сервер сверяет с RideState
--     RunManager — фаза заезда только серверная, деталь (окно, шаг туториала, оффер возрождения) — от клиента.
--   • Leave (ГЛАВНОЕ) в PlayerRemoving и BindToClose: value = секунды сессии, f1 Where, f2 заездов за сессию, f3 New|Returning.
--     Новичок — ещё FirstSession (последний шаг онбординга). Ушёл посреди заезда — RunEnd Reason = Quit.
--   • Шаги онбординга по заездам: RideStarted / Run2Start (старт), Go (старт принят), RunNEnd (от RunBase), туториал.
local Players = game:GetService("Players")

local Config = require(script.Parent:WaitForChild("Config"))
local DataService = require(script.Parent.Parent:WaitForChild("Services"):WaitForChild("DataService"))

local E = Config.Events

return function(A: any, states: { [Player]: any })
	local function rideState(player: Player): string
		local s = player:GetAttribute("RideState")
		return if type(s) == "string" then s else "Lobby"
	end

	-- ── «где игрок» ───────────────────────────────────────────────────────────────────────────────────
	function A.SetWhere(player: Player, w: string)
		local st = A.State(player)
		if st.where ~= w then
			st.where = w
			if A.IS_STUDIO and Config.StudioPrint and Config.StudioPrintWhere then
				print(("[Analytics] where → %s (RideState %s)"):format(w, rideState(player)))
			end
		end
	end

	local function whereNow(player: Player, st: any): string
		local cw: string? = st.where
		if not st.loaded then -- управление ещё не дано: экран загрузки или кат-сцена
			return if cw == "Cutscene" then "Cutscene" else "Loading"
		end
		local rs = rideState(player)
		if rs == "Riding" then
			return if cw and string.sub(cw, 1, 4) == "Tut:" then cw else "Riding"
		elseif rs == "Crashed" then
			return if cw == "ReviveOffer" then cw else "Crashed"
		elseif rs == "Results" then
			return "Results"
		end
		-- Lobby (сервер): деталь от клиента — окно / кейс / перелёт на старт / затемнение
		if cw == nil or cw == "Loading" or cw == "Cutscene" or cw == "Riding" or cw == "Crashed" or cw == "ReviveOffer"
			or cw == "Results" or string.sub(cw, 1, 4) == "Tut:" then
			return "Lobby" -- клиент ещё не прислал лобби (заезд только что кончился) — сервер прав
		end
		return cw
	end
	A.WhereNow = function(player: Player): string
		return whereNow(player, A.State(player))
	end

	-- ── онбординг по заездам ──────────────────────────────────────────────────────────────────────────
	-- Go: сервер принял старт (PlayService PLAY → GO! / RunManager вход на склон пешком)
	function A.OnbGo(player: Player)
		A.Onboarding(player, "Go")
	end

	function A.OnbRide(player: Player)
		if A.OnbHas(player, "Run1End") then
			A.Onboarding(player, "Run2Start")
		else
			A.Onboarding(player, "RideStarted")
		end
	end

	local function runBase(player: Player, st: any): number?
		if st.runBase then
			return st.runBase
		end
		local t = A.V2(player)
		return if t and not A.IS_STUDIO then tonumber(t.RunBase) else nil
	end

	-- после RunEnded (Stats.Runs уже увеличен): RunNEnd, считая заезд, в котором закончился туториал
	function A.OnbRunEnded(player: Player)
		if not A.OnbHas(player, "TutorialDone") then
			return -- туториал не закончен (крах до READY): шаги заездов ждут
		end
		local d = DataService.Get(player)
		local base = runBase(player, A.State(player))
		if not d or not base then
			return
		end
		local k = (tonumber(d.Stats.Runs) or 0) - base
		for _, s in Config.RunEndSteps do
			if k >= s[1] then
				A.Onboarding(player, s[2])
			end
		end
	end

	A.OnStep = function(player: Player, name: string)
		if name == "TutorialDone" then
			local st = A.State(player)
			st.tutorial = true
			local d = DataService.Get(player)
			local base = if d then tonumber(d.Stats.Runs) or 0 else 0 -- заездов до текущего (он ещё идёт)
			st.runBase = base
			local t = A.V2(player)
			if t then
				t.RunBase = base
			end
		end
	end

	-- client kind Tutorial: "1".."6" (TURN..READY) | "TuckShown" | "TuckHeld"
	function A.TutorialStep(player: Player, a: string)
		local st = A.State(player)
		if a == "TuckShown" then
			st.tuckShown = true
			A.Custom(player, E.TuckHint, 1, "Shown", st.device)
			return
		elseif a == "TuckHeld" then
			A.Custom(player, E.TuckHint, 1, "Held", st.device)
			return
		end
		local n = tonumber(a)
		local name = n and Config.TutorialSteps[n]
		if not name then
			return
		end
		if name == "TutorialJump" and not st.tuckShown and not st.tuckNoHint and not A.OnbHas(player, name) then
			st.tuckNoHint = true -- кикер был близко (или крах до подсказки): TUCK не показали
			A.Custom(player, E.TuckHint, 1, "NoHint", st.device)
		end
		A.Onboarding(player, name)
	end

	-- ── RunEnd (одно на заезд) ────────────────────────────────────────────────────────────────────────
	function A.RunEndEvent(player: Player, reason: string, important: boolean?)
		local st = A.State(player)
		if not st.inRun then
			return
		end
		st.inRun = false
		A.Custom(player, E.RunEnd, math.floor(os.clock() - st.runT0), reason, Config.Bucket(Config.RunBuckets, st.runs),
			"Z" .. tostring(st.zone), important)
	end

	-- ── сессия ────────────────────────────────────────────────────────────────────────────────────────
	local function onLoaded(player: Player, d: any)
		local st = A.State(player)
		if st.ready then
			return
		end
		st.tutorial = d.TutorialDone == true
		st.level = tonumber(d.Level) or 1
		local t = d.AnalyticsV2
		if type(t) == "table" then
			t.Sessions = (tonumber(t.Sessions) or 0) + 1
			st.new = t.Sessions <= 1
		end
		st.ready = true
		A.Onboarding(player, "Joined")
		if st.sessionPending then
			A.SessionStart(player)
		end
		local pending = st.pending
		st.pending = {}
		for _, name in pending do
			A.Onboarding(player, name)
		end
	end

	-- первое Device клиента; до загрузки профиля ждёт onLoaded (иначе New/Returning неизвестно)
	function A.SessionStart(player: Player)
		local st = A.State(player)
		if not st.ready then
			st.sessionPending = true
			return
		end
		st.sessionPending = nil
		local isNew = st.new == true
		A.Custom(player, E.Session, 1, st.device, if isNew then "New" else "Returning", Config.Bucket(Config.LevelBuckets, st.level))
	end

	-- Выход: Leave (+ FirstSession новичка, RunEnd Quit, ExitInfo). how — PlayerRemoving | Close (для Output).
	local function leave(player: Player, how: string)
		local st = states[player]
		if not st or st.left then
			return
		end
		st.left = true
		local secs = math.floor(os.clock() - st.t0)
		local where = whereNow(player, st)
		local runs = Config.Bucket(Config.RunBuckets, st.runs)
		local new = if st.new == nil then "Unknown" elseif st.new then "New" else "Returning"
		if A.IS_STUDIO and Config.StudioPrint then
			print(("[Analytics] leave via %s: %s after %d s"):format(how, where, secs))
		end
		local rs = rideState(player)
		if rs == "Riding" or rs == "Crashed" then
			A.RunEndEvent(player, "Quit", true)
		end
		A.Custom(player, E.Leave, secs, where, runs, new, "critical")
		if st.new then
			A.Custom(player, E.FirstSession, secs, A.OnbLast(player), runs, st.device, "critical")
		end
		A.Custom(player, E.ExitInfo, 1, if st.tutorial then "TutorialDone" else "TutorialNotDone", st.device,
			Config.Bucket(Config.LevelBuckets, st.level), true)
		if how == "PlayerRemoving" then
			task.defer(function()
				states[player] = nil
			end)
		end
	end

	function A.StartSession()
		Players.PlayerAdded:Connect(function(p)
			A.State(p) -- t0 = вход (а не первое сообщение клиента)
		end)
		for _, p in Players:GetPlayers() do
			A.State(p)
		end
		DataService.OnLoaded:Connect(onLoaded)
		for _, p in Players:GetPlayers() do
			local d = DataService.Get(p)
			if d then
				onLoaded(p, d)
			end
		end
		Players.PlayerRemoving:Connect(function(p)
			leave(p, "PlayerRemoving")
		end)
		game:BindToClose(function()
			for _, p in Players:GetPlayers() do
				leave(p, "Close")
			end
		end)
	end
end
