--!strict
-- RunClient (coder-systems, contracts v4 «Run»): клиент заезда и единственная точка API для ui.
--   v4 drop-in (GDD §3-bis): персонаж в зоне DropIn идёт к склону → RunStartReq(zone) → RunStart (сервер, без
--   отсчёта) → Ride.Start(текущий CFrame, zone, board, track, initialVelocity = скорость корня) → трюки/комбо
--   (Ride.ComboBanked копятся в заезд) → Ride.Crashed → Crash (рэгдолл, кости) → RunEnd | Ride.Finished →
--   FinishGlide → RunEnd → RunResult → экран итогов (ui) → Leave() → Return: затемнение, наверх к LobbyReturn.
--   R (Ride.Input.RestartPressed): прервать (платятся дистанция и забанкованные комбо) и сразу наверх.
--   Вылет с трассы (OffTrack) → принудительный крах. Чужие райдеры — поза в Others, настройки — Settings.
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
local Pickups = require(script:WaitForChild("Pickups"))
local OffTrack = require(script:WaitForChild("OffTrack"))
local DropIn = require(script:WaitForChild("DropIn"))
local Return = require(script:WaitForChild("Return"))
local Others = require(script:WaitForChild("Others"))
local Settings = require(script:WaitForChild("Settings"))

local player = Players.LocalPlayer

-- "Countdown" остался в типе для старого ui; в v4 не наступает.
export type Phase = "Lobby" | "Starting" | "Countdown" | "Riding" | "Crashed" | "Results"
export type Bank = { points: number, multiplier: number, cash: number, chain: { string }? }

local RunClient = {}
RunClient.Store = Store
RunClient.Settings = Settings
RunClient.PhaseChanged = Signal.new() -- (phase)
RunClient.Countdown = Signal.new() -- v4: не используется (старт без отсчёта)
RunClient.RunStarted = Signal.new() -- (zone, boardId) — drop-in подтверждён, едем
RunClient.BoneBroken = Signal.new() -- (info {bone,name,part,speed,cash}, part) — всплывашка «CRACK! Left Femur +$12»
RunClient.Stunt = Signal.new() -- coder-crash v2: трюк в падении ({kind = "Flip"|"Air"|"Tumble", value, cash})
RunClient.PickupTaken = Signal.new() -- (count)
RunClient.ComboChanged = Signal.new() -- v4: ({points, multiplier, timeLeft, chain}) — как Ride.ComboChanged
RunClient.ComboBanked = Signal.new() -- v4: (bank {points, multiplier, cash, chain}, runCombosCash) — BANKED +$
RunClient.ComboLost = Signal.new() -- v4: ({points, multiplier}) — COMBO LOST
RunClient.Result = Signal.new() -- (RunResult из net.zap) — экран итогов (+ combos, cashCombos, bestCombo, recordCombo)
RunClient.Returning = Signal.new() -- v4: (true) затемнение пошло / (false) проявились наверху
RunClient.ZoneLocked = Signal.new() -- (zone, price) — DropIn закрытого участка: ui показывает покупку подъёмника
RunClient.OffTrack = Signal.new() -- (why "far"|"below")

type Run = {
	Id: number,
	Zone: number,
	BoardId: string,
	Track: { Vector3 },
	Sent: boolean,
	Crashed: boolean,
	CrashInfo: any,
	Combos: { Bank },
	ComboCash: number,
}

local Ride: any = nil
local phase: Phase = "Lobby"
local run: Run? = nil
local lastZone = 1
local resultsUi = false
local dropDir = Vector3.new(0, 0, -1)
local startToken = 0

local function setPhase(p: Phase)
	if phase ~= p then
		phase = p
		RunClient.PhaseChanged:Fire(p)
	end
end

function RunClient.Phase(): Phase
	return phase
end

-- ui берёт экран итогов на себя: без этого через RunConfig.AutoLeaveSeconds игрок сам вернётся наверх.
function RunClient.SetResultsUi(on: boolean)
	resultsUi = on
end

-- Деньги заезда «на лету» для HUD (до множителя x2/VIP; сервер пересчитает): дистанция + пикапы.
-- БЕЗ банков комбо: ui v2 прибавляет их сам (useRide st.combos) — иначе двойной счёт.
function RunClient.LiveCash(): number
	local dist = if Ride and run then Ride.GetState().distance else 0
	return math.floor(dist * RunConfig.MetersPerStud * EconomyConfig.DistanceRate) + Pickups.Count() * EconomyConfig.PickupCash
end

-- Банки комбо текущего заезда (для HUD/итогов до прихода RunResult).
function RunClient.Combos(): { Bank }
	return if run then table.clone(run.Combos) else {}
end

-- ── старт (drop-in) ────────────────────────────────────────────────────────────────────────────────────
local function onDropIn(zone: number, dir: Vector3)
	if phase ~= "Lobby" or Return.Busy() then
		return
	end
	if not Store.Unlocked(zone) then
		local z = EconomyConfig.Zones[zone]
		RunClient.ZoneLocked:Fire(zone, z and z.Price or 0)
		return
	end
	lastZone = zone
	dropDir = dir
	setPhase("Starting")
	Net.RunStartReq.Fire({ zone = zone })
	startToken += 1
	local my = startToken
	task.delay(RunConfig.StartReplyTimeout, function() -- сервер отказал / не ответил — можно шагнуть снова
		if phase == "Starting" and startToken == my then
			setPhase("Lobby")
		end
	end)
end

local function onRunStart(v: any)
	if phase ~= "Starting" and phase ~= "Lobby" then
		return -- старый ответ после рестарта/возврата
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (char and root and Ride) then
		warn("[RunClient] RunStart without character/Ride")
		return
	end
	Crash.Stop()
	Ride.Stop()
	local track = {}
	for i, p in v.track do
		track[i] = Vector3.new(p.X, p.Y, p.Z)
	end
	local r: Run = {
		Id = v.runId,
		Zone = v.zone,
		BoardId = v.boardId,
		Track = track,
		Sent = false,
		Crashed = false,
		CrashInfo = nil,
		Combos = {},
		ComboCash = 0,
	}
	run = r
	lastZone = v.zone
	-- старт с текущей скоростью ходьбы, но не медленнее DropInMinSpeed вниз (упёрся в край — подтолкнём)
	local vel = root.AssemblyLinearVelocity
	local along = vel:Dot(dropDir)
	if along < RunConfig.DropInMinSpeed then
		vel += dropDir * (RunConfig.DropInMinSpeed - along)
	end
	local flatVel = Vector3.new(vel.X, 0, vel.Z)
	local look = if flatVel.Magnitude > 1 then flatVel.Unit else dropDir
	local startCf = CFrame.lookAt(root.Position, root.Position + look)
	Pickups.Reset()
	Ride.Start(startCf, r.Zone, r.BoardId, r.Track, vel)
	if v.ghost and Settings.GhostEnabled() then -- призрак: по умолчанию выключен; стартует с нами от точки drop-in
		local ok, rec = pcall(Ride.Ghost.FromBuffer, v.ghost, r.BoardId)
		if ok and rec then
			Ride.PlayGhost(rec)
		end
	end
	setPhase("Riding")
	RunClient.RunStarted:Fire(r.Zone, r.BoardId)
end

-- ── конец ──────────────────────────────────────────────────────────────────────────────────────────────
local function ghostIfRecord(r: Run, finished: boolean, time: number, distance: number): buffer?
	if not Ride then
		return nil
	end
	local rec = Store.Record(r.Zone)
	local meters = distance * RunConfig.MetersPerStud
	local estCash = math.floor(meters * EconomyConfig.DistanceRate) + Pickups.Count() * EconomyConfig.PickupCash + r.ComboCash
	local better = (finished and (not rec or not rec.finished or time < rec.bestTime))
		or (not rec or (not rec.finished and meters > rec.bestDistance + 0.5))
		or (rec ~= nil and estCash > (rec.bestCash or 0))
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
	local combos = {}
	for i, b in r.Combos do
		if i > 64 then
			break
		end
		combos[i] = { points = b.points, multiplier = b.multiplier, cash = b.cash }
	end
	Net.RunEnd.Fire({
		runId = r.Id,
		zone = r.Zone,
		finished = finished,
		aborted = aborted,
		distance = st.distance or 0,
		time = st.time or 0,
		maxSpeed = st.maxSpeed or 0,
		pickups = math.min(Pickups.Count(), 65535),
		bones = list,
		stunts = stunts, -- coder-crash v2: { tumble, airtime, flips } после краха
		ghost = if aborted then nil else ghostIfRecord(r, finished, st.time or 0, st.distance or 0),
		combos = combos,
	})
	if not aborted then
		task.delay(RunConfig.ResultTimeout, function()
			if run == r and phase ~= "Results" then
				warn("[RunClient] no RunResult — back to the top")
				RunClient.Leave()
			end
		end)
	end
end

local function onCrashed(info: any)
	local r = run
	if not r or phase ~= "Riding" or r.Crashed or r.Sent then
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
	if not r or r.Crashed or r.Sent then
		return
	end
	task.delay(RunConfig.FinishGlide, function() -- банки комбо в скольжении тоже успевают попасть
		if run == r then
			sendEnd(r, true, false, info, {})
		end
	end)
end

local function onBanked(info: any)
	local r = run
	if not r or r.Sent or type(info) ~= "table" then
		return
	end
	local points = math.clamp(math.floor(tonumber(info.points) or 0), 0, 4294967295)
	local mult = math.clamp(math.floor(tonumber(info.multiplier) or 1), 1, EconomyConfig.Combo.MaxMultiplier)
	local cash = tonumber(info.cash)
	local bank: Bank = {
		points = points,
		multiplier = mult,
		cash = math.clamp(math.floor(cash or EconomyConfig.ComboCash(points, mult)), 0, 4294967295),
		chain = info.chain,
	}
	table.insert(r.Combos, bank)
	r.ComboCash += bank.cash
	RunClient.ComboBanked:Fire(bank, r.ComboCash)
end

local function onResult(v: any)
	local r = run
	if not r or r.Id ~= v.runId or phase == "Lobby" then
		return -- итоги прерванного (R) или уже покинутого заезда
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
			if phase == "Results" and run and run.Id == id then
				RunClient.Leave()
			end
		end)
	end
end

-- Наверх к LobbyReturn: затемнение → остановить езду/падение → LeaveResults (сервер переносит, после краха —
-- новый персонаж) → камера за спину → проявление. Экран итогов → LOBBY/AGAIN, рестарт R, нет ответа сервера.
function RunClient.Leave(onDone: (() -> ())?)
	if Return.Busy() then
		return
	end
	RunClient.Returning:Fire(true)
	Return.Run(function()
		Crash.Stop()
		if Ride then
			Ride.Stop()
		end
		run = nil
		Pickups.Reset()
		Net.LeaveResults.Fire()
		setPhase("Lobby")
	end, function()
		RunClient.Returning:Fire(false)
		if onDone then
			onDone()
		end
	end)
end

-- R / Y: прервать заезд и сразу наверх. Падение засчитывается (кости), езда — как прерванная (дистанция + комбо).
function RunClient.Restart()
	if phase == "Starting" or Return.Busy() then
		return
	end
	local r = run
	if r and not r.Sent then
		if phase == "Crashed" then
			Crash.FinishNow() -- отдаст сломанные кости → RunEnd (крах засчитан)
		elseif phase == "Riding" and Ride then
			local st = Ride.GetState()
			Ride.Stop()
			sendEnd(r, false, true, st, {})
		end
	end
	RunClient.Leave()
end

-- AGAIN на экране итогов: наверх (дальше игрок сам шагает на склон). В лобби — к краю и вниз.
function RunClient.Again()
	RunClient.RequestRun(lastZone)
end

-- Zones RIDE / RideDevAutoStart (Ride/DevStart): встать перед DropIn участка и шагнуть на склон.
function RunClient.RequestRun(zone: number)
	if not Store.Unlocked(zone) then
		local z = EconomyConfig.Zones[zone]
		RunClient.ZoneLocked:Fire(zone, z and z.Price or 0)
		return
	end
	lastZone = zone
	if phase == "Lobby" then
		task.spawn(function()
			local t0 = os.clock()
			while Return.Busy() and os.clock() - t0 < 6 do -- идёт возврат наверх — дождаться
				task.wait(0.1)
			end
			if phase == "Lobby" and not Return.Busy() then
				DropIn.StepIn(zone)
			end
		end)
	elseif phase ~= "Starting" then
		RunClient.Restart()
	end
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
	if phase ~= "Riding" or not r or r.Crashed or r.Sent or not Ride or not Ride.GetState().active then
		return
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

local function connectRide(mod: any)
	Ride = mod
	Ride.Crashed:Connect(onCrashed)
	Ride.Finished:Connect(onFinished)
	Ride.Event:Connect(function(kind: string, value: any)
		if kind == "Pickup" and phase == "Riding" and typeof(value) == "Instance" and Pickups.Take(value) then
			RunClient.PickupTaken:Fire(Pickups.Count())
		end
	end)
	-- v4 комбо (coder-ride v4; до его сдачи сигналов может не быть)
	if Ride.ComboBanked then
		Ride.ComboBanked:Connect(onBanked)
	else
		warn("[RunClient] Ride.ComboBanked missing (Ride v4 not shipped) — combos pay nothing")
	end
	if Ride.ComboLost then
		Ride.ComboLost:Connect(function(info)
			if run then
				RunClient.ComboLost:Fire(info)
			end
		end)
	end
	if Ride.ComboChanged then
		Ride.ComboChanged:Connect(function(info)
			RunClient.ComboChanged:Fire(info)
		end)
	end
	if Ride.Input and Ride.Input.RestartPressed then
		Ride.Input.RestartPressed:Connect(RunClient.Restart)
	end
end

function RunClient.Start()
	Store.Start()
	Settings.Start()
	local ok, mod = pcall(function()
		return require(script.Parent:WaitForChild("Ride", 10) :: ModuleScript)
	end)
	if ok and mod then
		connectRide(mod)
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
	DropIn.Start(onDropIn, function()
		return phase == "Lobby" and not Return.Busy()
	end)
	Others.Start()
	RunService.Heartbeat:Connect(offTrackStep)
	player.CharacterAdded:Connect(function()
		-- смерть/сброс во время езды: заезд пропал (сервер отменит сам), возвращаемся в лобби
		if phase == "Riding" or phase == "Starting" then
			if Ride then
				Ride.Stop()
			end
			run = nil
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
