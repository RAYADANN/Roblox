--!strict
-- RunClient (coder-systems, contracts «Оркестрация заезда»): клиент заезда и единственная точка API для ui.
--   ворота LobbyStart / кнопка PLAY → RunClient.RequestRun(zone) → Zap RequestRun → RunStart (сервер поставил на
--   старт) → отсчёт 3-2-1 до goTime → Ride.Start (+ призрак) → Ride.Crashed → Crash (рэгдолл, кости) → RunEnd
--   | Ride.Finished → скольжение FinishGlide → RunEnd → RunResult → экран итогов (ui) → Again() / Leave().
--   Рестарт R (Ride.Input.RestartPressed): прерывает заезд (платится только дистанция) и сразу стартует заново.
--   Вылет с трассы (OffTrack) → принудительный крах.
-- Для ui: сигналы и функции ниже, данные игрока — RunClient.Store (Store.Data, Store.DataChanged, …).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local Crash = require(script.Parent:WaitForChild("Crash"))
local Store = require(script:WaitForChild("Store"))
local Gates = require(script:WaitForChild("Gates"))
local Pickups = require(script:WaitForChild("Pickups"))
local OffTrack = require(script:WaitForChild("OffTrack"))

local player = Players.LocalPlayer

export type Phase = "Lobby" | "Starting" | "Countdown" | "Riding" | "Crashed" | "Results"

local RunClient = {}
RunClient.Store = Store
RunClient.PhaseChanged = Signal.new() -- (phase)
RunClient.Countdown = Signal.new() -- (n) 3, 2, 1, затем 0 = GO
RunClient.RunStarted = Signal.new() -- (zone, boardId) в момент GO
RunClient.BoneBroken = Signal.new() -- (info {bone,name,part,speed,cash}, part) — всплывашка «CRACK! Left Femur +$12»
-- coder-crash v2: трюк в падении — всплывашка ({kind = "Flip"|"Air"|"Tumble", value, cash}); живые счётчики —
-- атрибуты персонажа CrashTumble (м) / CrashAirtime (с) / CrashFlips.
RunClient.Stunt = Signal.new()
RunClient.PickupTaken = Signal.new() -- (count)
RunClient.Result = Signal.new() -- (RunResult из net.zap) — экран итогов
RunClient.ZoneLocked = Signal.new() -- (zone, price) — ворота закрытого участка: ui показывает покупку подъёмника
RunClient.OffTrack = Signal.new() -- (why "far"|"below")

type Run = {
	Id: number,
	Zone: number,
	BoardId: string,
	StartCFrame: CFrame,
	GoTime: number,
	Track: { Vector3 },
	Ghost: buffer?,
	Started: boolean,
	Sent: boolean,
	Crashed: boolean,
	CrashInfo: any,
}

local Ride: any = nil
local phase: Phase = "Lobby"
local run: Run? = nil
local lastZone = 1
local resultsUi = false
local restartQueued = false

local function setPhase(p: Phase)
	if phase ~= p then
		phase = p
		RunClient.PhaseChanged:Fire(p)
		Gates.SetEnabled(p == "Lobby")
	end
end

function RunClient.Phase(): Phase
	return phase
end

-- ui берёт экран итогов на себя: без этого через RunConfig.AutoLeaveSeconds игрок сам вернётся в лобби.
function RunClient.SetResultsUi(on: boolean)
	resultsUi = on
end

-- Деньги заезда «на лету» для HUD (до множителя x2/VIP; сервер пересчитает): дистанция + пикапы + кости.
function RunClient.LiveCash(): number
	local dist = if Ride and run then Ride.GetState().distance else 0
	local cash = math.floor(dist * RunConfig.MetersPerStud * EconomyConfig.DistanceRate) + Pickups.Count() * EconomyConfig.PickupCash
	return cash
end

-- ── старт ──────────────────────────────────────────────────────────────────────────────────────────────
function RunClient.RequestRun(zone: number)
	if phase == "Starting" or phase == "Countdown" then
		return
	end
	if not Store.Unlocked(zone) then
		local z = EconomyConfig.Zones[zone]
		RunClient.ZoneLocked:Fire(zone, z and z.Price or 0)
		return
	end
	lastZone = zone
	if phase == "Riding" or phase == "Crashed" then
		RunClient.Restart()
		return
	end
	setPhase("Starting")
	Net.RequestRun.Fire({ zone = zone })
	task.delay(8, function() -- сервер отказал или не ответил — не зависаем в Starting
		if phase == "Starting" then
			setPhase("Lobby")
		end
	end)
end

function RunClient.Again()
	RunClient.RequestRun(lastZone)
end

local function waitCharacter(): Model?
	for _ = 1, 60 do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if char and hum and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") and char:GetAttribute("Ragdolled") ~= true then
			return char
		end
		task.wait(0.1)
	end
	return nil
end

local function hold(char: Model, cf: CFrame, on: boolean)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		if on then
			char:PivotTo(cf)
			root.AssemblyLinearVelocity = Vector3.zero
		end
		root.Anchored = on -- стоим на воротах во время отсчёта (локально, у владельца)
	end
end

local function go(r: Run)
	if run ~= r or r.Started then
		return
	end
	r.Started = true
	local char = player.Character
	if char then
		hold(char, r.StartCFrame, false)
	end
	Pickups.Reset()
	if Ride then
		Ride.Start(r.StartCFrame, r.Zone, r.BoardId, r.Track)
		if r.Ghost then
			local ok, rec = pcall(Ride.Ghost.FromBuffer, r.Ghost, r.BoardId)
			if ok and rec then
				Ride.PlayGhost(rec)
			end
		end
	else
		warn("[RunClient] Ride module missing — cannot ride")
	end
	setPhase("Riding")
	RunClient.Countdown:Fire(0)
	RunClient.RunStarted:Fire(r.Zone, r.BoardId)
end

local function onRunStart(v: any)
	Crash.Stop()
	if Ride then
		Ride.Stop()
	end
	local track = {}
	for i, p in v.track do
		track[i] = Vector3.new(p.X, p.Y, p.Z)
	end
	local r: Run = {
		Id = v.runId,
		Zone = v.zone,
		BoardId = v.boardId,
		StartCFrame = v.startCFrame,
		GoTime = v.goTime,
		Track = track,
		Ghost = v.ghost,
		Started = false,
		Sent = false,
		Crashed = false,
		CrashInfo = nil,
	}
	run = r
	lastZone = v.zone
	restartQueued = false
	setPhase("Countdown")
	task.spawn(function()
		-- StreamingEnabled: the start area must be on the client before we stand on it / probe the ground
		pcall(function()
			player:RequestStreamAroundAsync(r.StartCFrame.Position, 3)
		end)
		local char = waitCharacter()
		if run ~= r then
			return
		end
		if char then
			hold(char, r.StartCFrame, true)
		end
		for n = RunConfig.CountdownSeconds, 1, -1 do
			local at = r.GoTime - n
			local wait = at - workspace:GetServerTimeNow()
			if wait > 0 then
				task.wait(wait)
			end
			if run ~= r then
				return
			end
			RunClient.Countdown:Fire(n)
		end
		local rest = r.GoTime - workspace:GetServerTimeNow()
		if rest > 0 then
			task.wait(rest)
		end
		go(r)
	end)
end

-- ── конец ──────────────────────────────────────────────────────────────────────────────────────────────
local function ghostIfRecord(r: Run, finished: boolean, time: number, distance: number): buffer?
	if not Ride then
		return nil
	end
	local rec = Store.Record(r.Zone)
	local meters = distance * RunConfig.MetersPerStud
	local better = if finished then (not rec or not rec.finished or time < rec.bestTime)
		else (not rec or (not rec.finished and meters > rec.bestDistance + 0.5))
	if not better then
		return nil
	end
	local recording = Ride.GetGhostRecording()
	if not recording then
		return nil
	end
	local ok, b = pcall(Ride.Ghost.ToBuffer, recording)
	if ok and b and buffer.len(b) <= 24576 then
		return b
	end
	return nil
end

local function sendEnd(r: Run, finished: boolean, aborted: boolean, st: any, bones: { any }, stunts: any?)
	if r.Sent then
		return
	end
	r.Sent = true
	local list = {}
	for i, b in bones do
		if i > 32 then
			break
		end
		list[i] = { bone = b.bone, speed = b.speed }
	end
	Net.RunEnd.Fire({
		runId = r.Id,
		zone = r.Zone,
		finished = finished,
		aborted = aborted,
		distance = st.distance,
		time = st.time,
		maxSpeed = st.maxSpeed,
		pickups = math.min(Pickups.Count(), 65535),
		bones = list,
		stunts = stunts, -- coder-crash v2: { tumble, airtime, flips } после краха
		ghost = if aborted then nil else ghostIfRecord(r, finished, st.time, st.distance),
	})
	if not aborted then
		task.delay(RunConfig.ResultTimeout, function()
			if run == r and phase ~= "Results" then
				warn("[RunClient] no RunResult — back to lobby")
				RunClient.Leave()
			end
		end)
	end
end

local function onCrashed(info: any)
	local r = run
	if not r or not r.Started or r.Crashed or r.Sent then
		return
	end
	r.Crashed = true
	r.CrashInfo = info
	Net.RunCrashed.Fire({ runId = r.Id })
	setPhase("Crashed")
	local char = player.Character
	if char then
		Crash.Begin(char, info)
	else
		sendEnd(r, false, false, info, {})
	end
end

local function onFinished(info: any)
	local r = run
	if not r or not r.Started or r.Crashed or r.Sent then
		return
	end
	task.delay(RunConfig.FinishGlide, function()
		if run == r then
			sendEnd(r, true, false, info, {})
		end
	end)
end

local function onResult(v: any)
	if run and run.Id ~= v.runId then
		return
	end
	if restartQueued or v.aborted then
		RunClient.Result:Fire(v) -- ui может показать тост; экран итогов не нужен
		return
	end
	setPhase("Results")
	RunClient.Result:Fire(v)
	if v.newRecord and player.Character then
		local f = (require(Shared:WaitForChild("Fx")) :: any).Record
		if type(f) == "function" then
			pcall(f, player.Character)
		end
	end
	if not resultsUi then
		local id = v.runId
		task.delay(RunConfig.AutoLeaveSeconds, function()
			if phase == "Results" and (run == nil or run.Id == id) then
				RunClient.Leave()
			end
		end)
	end
end

-- Экран итогов → LOBBY (и выход из краха без итогов). Сервер респаунит персонажа в лобби.
function RunClient.Leave()
	Crash.Stop()
	if Ride then
		Ride.Stop()
	end
	run = nil
	Pickups.Reset()
	Net.LeaveResults.Fire()
	setPhase("Lobby")
end

-- R / Y: прервать и заново. В отсчёте — игнор; в итогах = AGAIN.
function RunClient.Restart()
	local r = run
	if phase == "Results" or phase == "Lobby" then
		RunClient.Again()
		return
	end
	if not r or not r.Started then
		return
	end
	restartQueued = true
	if phase == "Crashed" then
		Crash.FinishNow() -- отдаст сломанные кости → RunEnd (крах засчитан)
	elseif not r.Sent and Ride then
		local st = Ride.GetState()
		Ride.Stop()
		sendEnd(r, false, true, st, {})
	end
	run = nil
	setPhase("Starting")
	Net.RequestRun.Fire({ zone = lastZone })
	task.delay(8, function()
		if phase == "Starting" then
			setPhase("Lobby")
		end
	end)
end

-- ── вылет с трассы ─────────────────────────────────────────────────────────────────────────────────────
local offAcc = 0
local function offTrackStep(dt: number)
	offAcc += dt
	if offAcc < RunConfig.OffTrackCheckInterval then
		return
	end
	offAcc = 0
	local r = run
	if phase ~= "Riding" or not r or not r.Started or r.Crashed or r.Sent or not Ride then
		return
	end
	if not Ride.GetState().active then
		return -- после финиша (скольжение) и до старта не проверяем
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local why = OffTrack.Check(r.Track, root.Position)
	if not why then
		return
	end
	RunClient.OffTrack:Fire(why)
	if type(Ride.ForceCrash) == "function" then
		Ride.ForceCrash("offtrack") -- coder-ride: штатный крах (камера, звук)
		return
	end
	local st = Ride.GetState()
	local vel = root.AssemblyLinearVelocity
	Ride.Stop()
	root.AssemblyLinearVelocity = vel
	onCrashed({ speed = st.speed, velocity = vel, reason = "offtrack", distance = st.distance, time = st.time, maxSpeed = st.maxSpeed })
end

function RunClient.Start()
	Store.Start()
	local ok, mod = pcall(function()
		return require(script.Parent:WaitForChild("Ride", 10) :: ModuleScript)
	end)
	if ok and mod then
		Ride = mod
		Ride.Crashed:Connect(onCrashed)
		Ride.Finished:Connect(onFinished)
		Ride.Event:Connect(function(kind: string, value: any)
			if kind == "Pickup" and phase == "Riding" and typeof(value) == "Instance" and Pickups.Take(value) then
				RunClient.PickupTaken:Fire(Pickups.Count())
			end
		end)
		if Ride.Input and Ride.Input.RestartPressed then
			Ride.Input.RestartPressed:Connect(RunClient.Restart)
		end
	else
		warn("[RunClient] Ride module failed to load:", mod)
	end
	Crash.BoneBroken:Connect(function(info, part)
		RunClient.BoneBroken:Fire(info, part)
	end)
	Crash.Stunt:Connect(function(ev)
		RunClient.Stunt:Fire(ev)
	end)
	Crash.Ended:Connect(function(bones, stunts)
		local r = run
		if r and r.Crashed then
			local st = r.CrashInfo or {}
			if Ride then
				local s = Ride.GetState()
				st = { distance = math.max(st.distance or 0, s.distance), time = st.time or s.time, maxSpeed = math.max(st.maxSpeed or 0, s.maxSpeed) }
			end
			sendEnd(r, false, false, st, bones, stunts)
		end
	end)
	Net.RunStart.On(onRunStart)
	Net.RunResult.On(onResult)
	Net.ShopReply.On(function(v)
		if v.action == "Run" and not v.ok and phase == "Starting" then
			setPhase("Lobby")
			if v.error == "Locked" then
				RunClient.ZoneLocked:Fire(tonumber(v.id) or 0, v.amount or 0)
			end
		end
	end)
	Gates.Start(function(zone: number)
		if phase == "Lobby" then
			RunClient.RequestRun(zone)
		end
	end, Store.Unlocked)
	Store.DataChanged:Connect(function()
		Gates.Refresh()
	end)
	RunService.Heartbeat:Connect(offTrackStep)
	player.CharacterAdded:Connect(function()
		if phase == "Results" or phase == "Crashed" then
			return
		end
		if phase ~= "Starting" and phase ~= "Countdown" then
			setPhase("Lobby")
		end
	end)
end

-- ── магазин (ui вызывает, ответ — Store.ShopReply + Store.DataChanged) ─────────────────────────────────
function RunClient.BuyBoard(id: string)
	Net.BuyBoard.Fire({ id = id })
end
function RunClient.EquipBoard(id: string)
	Net.EquipBoard.Fire({ id = id })
end
function RunClient.UnlockZone(zone: number)
	Net.UnlockZone.Fire({ zone = zone })
end
function RunClient.ClaimDaily()
	Net.ClaimDaily.Fire()
end
function RunClient.Leaderboard(zone: number): { Store.Entry }
	return Store.Leaderboards[zone] or {}
end
RunClient.LeaderboardChanged = Store.LeaderboardChanged
-- Studio-отладка (сервер игнорирует вне Studio): "Cash.Add", "Zones.All", "Robux.X2", ...
function RunClient.Dev(key: string)
	if RunService:IsStudio() then
		Net.DevAction.Fire({ key = key })
	end
end

return RunClient
