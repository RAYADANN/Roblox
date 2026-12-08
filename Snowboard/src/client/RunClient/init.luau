--!strict
-- RunClient (coder-systems, contracts v4 «Run»): клиент заезда и единственная точка API для ui.
--   v4 drop-in (GDD §3-bis): персонаж в зоне DropIn идёт к склону → RunStartReq(zone) → RunStart (сервер, без
--   отсчёта) → Ride.Start(текущий CFrame, zone, board, track, initialVelocity = скорость корня) → трюки/комбо
--   (Ride.ComboBanked копятся в заезд) → Ride.Crashed → Crash (рэгдолл, кости) → RunEnd | Ride.Finished →
--   FinishGlide → RunEnd → RunResult → экран итогов (ui) → Leave() → Return: затемнение, наверх к LobbyReturn.
--   R (Ride.Input.RestartPressed): прервать (платятся дистанция и забанкованные комбо) и сразу наверх.
--   Вылет с трассы (OffTrack) → принудительный крах. Чужие райдеры — поза в Others, настройки — Settings.
-- v3 systems: очки крутости (RunResult.styleScore), уровни (LevelUp), кастомизация и кейсы (Shop), возрождение за
--   Robux (Revive: ReviveOffered → Revive() → ReviveGo → заезд продолжается; банки комбо и пикапы сохраняются,
--   время заезда копится по отрезкам), пьедесталы (Podium), тег [VIP] в чате (ChatTag).
-- Для ui: сигналы и функции ниже, данные игрока — RunClient.Store (Store.Data, Store.DataChanged, …).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local PlayConfig = require(Shared:WaitForChild("PlayConfig")) -- play-menu: карты и точки старта
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local Crash = require(script.Parent:WaitForChild("Crash"))
local Store = require(script:WaitForChild("Store"))
local Pickups = require(script:WaitForChild("Pickups"))
local OffTrack = require(script:WaitForChild("OffTrack"))
local StreamAhead = require(script:WaitForChild("StreamAhead")) -- streaming-fix: стрим карты впереди райдера
local DropIn = require(script:WaitForChild("DropIn"))
local Return = require(script:WaitForChild("Return"))
local Gates = require(script:WaitForChild("Gates"))
local Others = require(script:WaitForChild("Others"))
local Settings = require(script:WaitForChild("Settings"))
local Revive = require(script:WaitForChild("Revive"))
local Shop = require(script:WaitForChild("Shop"))
local ChatTag = require(script:WaitForChild("ChatTag"))
local UberRelay = require(script:WaitForChild("UberRelay")) -- v4: Uber чужих райдеров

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
RunClient.StartLocked = Signal.new() -- play_unlocks: (zone, line) — старт закрыт: ui открывает PLAY на нём (UNLOCK)
RunClient.PlayFailed = Signal.new() -- play-menu: (error string?, zone?) — PLAY не стартовал (закрыт / занят / нет точки)
RunClient.LastStartChanged = Signal.new() -- play-menu: (zone, line) — для QUICK PLAY
RunClient.DropInMenu = Signal.new() -- v12 (Daniil 12.11): (zone, line?) — игрок вошёл в DropIn пешком → ui открывает PLAY
-- v3 systems
RunClient.ReviveOffered = Revive.Offered -- ({runId, price (Robux, 0 = жетон), seconds, expiresAt, revives, token}) — кнопка на экране краха
RunClient.ReviveEnded = Revive.Ended -- (reason "Revived"|"Expired"|"Declined"|"Failed"|"Cancelled") — спрятать кнопку
RunClient.Revived = Signal.new() -- (revives) — едем дальше с места краха
RunClient.LevelUp = Store.LevelUp -- ({level, cash, items}) — по одному на уровень, после Result
RunClient.CaseOpened = Store.CaseResult -- (CaseResult) — предметы уже в профиле
RunClient.PodiumChanged = Store.PodiumChanged -- (kind "Server"|"AllTime", entries)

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
	-- v3 возрождение: время и скорость прошлых отрезков, итоги краха, ждущие решения по возрождению
	Revives: number,
	TimeBase: number,
	MaxSpeedBase: number,
	CrashAt: number,
	LostCombo: { points: number, multiplier: number, at: number }?,
	PendingEnd: { any }?,
	OfferMade: boolean, -- crash-fix: кнопка REVIVE уже показана
}

local Ride: any = nil
local phase: Phase = "Lobby"
local run: Run? = nil
local lastZone = 1
local resultsUi = false
local dropDir = Vector3.new(0, 0, -1)
local startToken = 0
-- play-menu: последняя точка старта (QUICK PLAY / AGAIN). По умолчанию — рекомендуемая линия карты 1. Только сессия.
local lastStart = { zone = 1, line = PlayConfig.Recommended(1) or "Center" }
local playPending = false -- PLAY: ждём RunStart под затемнением
local playStarted = false
local playFailed = false -- сервер отказал (ShopReply Play)
local playPressAt, playFireAt, playRecvAt = 0, 0, 0 -- run_start_speed: нажатие / PlayStart ушёл / RunStart пришёл (замер)
-- loading-dataready (19.11): профиль ещё не загружен (атрибут DataReady от DataService) → PLAY не шлём / ответ NotLoaded
-- не роняет игрока: ждём DataReady и повторяем этот старт ОДИН раз (повтор уже не повторяется)
local DATA_RETRY_WAIT = 60 -- с: дольше профиль не ждём (сервер к этому времени кикнет при сбое)
local playReq: { zone: number, line: string, retry: boolean }? = nil
local retryArmed = false

local function dataReady(): boolean
	return player:GetAttribute("DataReady") == true
end

local function setLastStart(zone: number, line: string?)
	if line and PlayConfig.Line(zone, line) and (lastStart.zone ~= zone or lastStart.line ~= line) then
		lastStart = { zone = zone, line = line }
		RunClient.LastStartChanged:Fire(zone, line)
	end
end

-- run_start_speed (19.11): подсказка серверу «скоро PLAY/AGAIN сюда» — он заранее стримит точку старта и держит
-- запасного персонажа. Та же линия повторно не шлётся чаще PrepResend с.
local PREP_RESEND = 20
local prepKey, prepAt = "", -math.huge
function RunClient.PlayPrep(zone: number, line: string?)
	local id = line or PlayConfig.Recommended(zone)
	if not id or not PlayConfig.Line(zone, id) then
		return
	end
	local key = zone .. ":" .. id
	if key == prepKey and os.clock() - prepAt < PREP_RESEND then
		return
	end
	prepKey, prepAt = key, os.clock()
	Net.PlayPrep.Fire({ zone = zone, line = id })
end

local function setPhase(p: Phase)
	if phase ~= p then
		phase = p
		RunClient.PhaseChanged:Fire(p)
		if p == "Riding" then
			StreamAhead.Reset() -- streaming-fix: первый запрос вперёд сразу на старте/после REVIVE
		end
		if p == "Crashed" or p == "Results" then -- AGAIN / REVIVE скоро: старт и персонаж — заранее
			RunClient.PlayPrep(lastStart.zone, lastStart.line)
		end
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
-- v12 (лид 12.11): пока меню PLAY открыто из зоны DropIn — персонаж стоит (WalkSpeed/Jump = 0); закрыл без выбора —
-- скорость назад и мягкий шаг ~DROPIN_BACK studs к лобби (против направления склона). PLAY выбран — просто вернуть.
local DROPIN_BACK = 8
type Freeze = { hum: Humanoid, root: BasePart, ws: number, jp: number, jh: number, dir: Vector3, part: BasePart? }
local frozen: Freeze? = nil

local function dropInFreeze(dir: Vector3, part: BasePart?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (hum and root) or frozen then
		return
	end
	frozen = { hum = hum, root = root, ws = hum.WalkSpeed, jp = hum.JumpPower, jh = hum.JumpHeight, dir = dir, part = part }
	hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 0, 0, 0
	hum:Move(Vector3.zero)
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0), 0)
end

local function dropInRelease(pushBack: boolean)
	local f = frozen
	frozen = nil
	if not f then
		return
	end
	local hum, root = f.hum, f.root
	if hum.Parent then
		hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = f.ws, f.jp, f.jh
	end
	if not (pushBack and hum.Parent and root.Parent and hum.Health > 0) then
		return
	end
	local target = root.Position - f.dir * DROPIN_BACK
	hum:MoveTo(target)
	task.delay(1.2, function() -- ввод перебил MoveTo / застрял — переставить
		local part = f.part
		if root.Parent and phase == "Lobby" and part and part.Parent and DropIn.Inside(part, root.Position, RunConfig.DropInMargin) then
			local char = root.Parent :: Model
			local pos = target + Vector3.yAxis * 1
			char:PivotTo(CFrame.lookAt(pos, pos - f.dir))
		end
	end)
end

-- ui: окно PLAY, открытое из DropIn, закрылось (chosen = старт выбран → без отступа)
function RunClient.DropInMenuClosed(chosen: boolean?)
	dropInRelease(not chosen and not playPending)
end

local STEP_IN_WINDOW = 5 -- с: StepIn ставит перед зоной и ведёт к склону (≈1–2 с)
local stepInUntil = 0 -- v12: окно, в котором вход в DropIn сделан DropIn.StepIn (RequestRun / RideDevAutoStart) → сразу заезд
local function onDropIn(zone: number, dir: Vector3, part: BasePart?)
	if phase ~= "Lobby" or Return.Busy() then
		return
	end
	-- v12 (Daniil 12.11 14:54): пешком в зону DropIn у арки → меню PLAY (выбор старта), заезд только после выбора.
	-- Повторно — после выхода из зоны (DropIn.check). Автошаг StepIn (AGAIN-фолбэк, RideDevAutoStart) стартует как раньше.
	if os.clock() > stepInUntil then
		local line = part and part:GetAttribute("Line")
		dropInFreeze(dir, part)
		RunClient.DropInMenu:Fire(zone, if type(line) == "string" then line else nil)
		return
	end
	stepInUntil = 0
	if not Store.Unlocked(zone) then
		local z = EconomyConfig.Zones[zone]
		RunClient.ZoneLocked:Fire(zone, z and z.Price or 0)
		return
	end
	local line = part and part:GetAttribute("Line")
	if type(line) == "string" and not Store.StartOpen(zone, line) then
		RunClient.StartLocked:Fire(zone, line) -- play_unlocks: старт закрыт — пешком тоже нельзя
		return
	end
	lastZone = zone
	dropDir = dir
	setLastStart(zone, if type(line) == "string" then line else nil) -- AGAIN после drop-in пешком = та же линия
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
	local play = playPending
	playRecvAt = os.clock()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if play then -- play-menu: после краха персонаж новый — дождаться его (сервер уже поставил на точку старта)
		local t0 = os.clock()
		while not (char and root and char:FindFirstChild("Board") and char:GetAttribute("Ragdolled") ~= true)
			and os.clock() - t0 < RunConfig.RespawnWait do
			task.wait(0.05)
			char = player.Character
			root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		end
	end
	if not (char and root and Ride) then
		warn("[RunClient] RunStart without character/Ride")
		return
	end
	Crash.Stop()
	Ride.Stop()
	if play then -- точка старта от сервера: телом владеет клиент — ставим сами, скорость вниз по склону
		local cf: CFrame = v.startCFrame
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		dropDir = if look.Magnitude > 1e-3 then look.Unit else dropDir
		char:PivotTo(cf)
		-- другая зона: Terrain может ещё догружаться у клиента — держим тело, пока под точкой нет земли (≤ GroundWait)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char }
		local t0 = os.clock()
		if not workspace:Raycast(cf.Position, Vector3.yAxis * -20, params) then
			root.Anchored = true
			-- errors 19.11 («no ground under the start» ×5): ask the server for the area at once instead of only polling
			if workspace.StreamingEnabled then
				pcall(player.RequestStreamAroundAsync, player, cf.Position, PlayConfig.GroundWait)
			end
			while not workspace:Raycast(cf.Position, Vector3.yAxis * -20, params) and os.clock() - t0 < PlayConfig.GroundWait do
				task.wait(0.05)
			end
			root.Anchored = false
		end
		root.AssemblyAngularVelocity = Vector3.zero
		root.AssemblyLinearVelocity = dropDir * math.max(PlayConfig.StartSpeed, RunConfig.DropInMinSpeed)
	end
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
		Revives = 0,
		TimeBase = 0,
		MaxSpeedBase = 0,
		CrashAt = 0,
		LostCombo = nil,
		PendingEnd = nil,
		OfferMade = false,
	}
	run = r
	OffTrack.Reset()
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
	if v.ghost and Settings.GhostEnabled() then -- призрак: по умолчанию включён (Daniil 12.11); стартует с нами от точки drop-in
		local ok, rec = pcall(Ride.Ghost.FromBuffer, v.ghost, r.BoardId)
		if ok and rec then
			Ride.PlayGhost(rec)
		end
	end
	setPhase("Riding")
	if play and RunService:IsStudio() then -- run_start_speed: замер «нажал → едет» (без проявления 0.4 с)
		print(("[PlayTime] client press→Riding %.2f s (fade+prep %.2f, server %.2f, char/ground %.2f)"):format(
			os.clock() - playPressAt, playFireAt - playPressAt, playRecvAt - playFireAt, os.clock() - playRecvAt))
	end
	playStarted = play or playStarted
	playPending = false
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
	-- v3: после возрождения Ride считает время/скорость с нуля — прибавляем прошлые отрезки
	st = { distance = st.distance or 0, time = (st.time or 0) + r.TimeBase, maxSpeed = math.max(st.maxSpeed or 0, r.MaxSpeedBase) }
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
		ghost = if aborted or r.Revives > 0 then nil else ghostIfRecord(r, finished, st.time or 0, st.distance or 0),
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

-- v3: кнопка возрождения; пока окно открыто, итоги краха ждут в r.PendingEnd. true — окно открыто.
local function offerRevive(r: Run): boolean
	if r.OfferMade or r.Sent or not r.Crashed then
		return Revive.Pending()
	end
	r.OfferMade = true
	return Revive.Offer(r.Id, r.Revives, function(revived: boolean)
		local pend = r.PendingEnd
		r.PendingEnd = nil
		if not revived and pend and run == r then
			sendEnd(r, pend[1], pend[2], pend[3], pend[4], pend[5])
		end
	end)
end

local function onCrashed(info: any)
	local r = run
	if not r or phase ~= "Riding" or r.Crashed or r.Sent then
		return
	end
	r.Crashed = true
	r.CrashInfo = info
	r.CrashAt = os.clock()
	Net.RunCrashed.Fire({ runId = r.Id })
	setPhase("Crashed")
	-- crash-fix: REVIVE показываем, когда тело остановилось (Crash.Ended), но не позже OfferAfterMax с — полёт не обрываем
	task.delay(EconomyConfig.Revive.OfferAfterMax, function()
		if run == r then
			offerRevive(r)
		end
	end)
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
	Revive.Cancel()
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
	Revive.Cancel() -- R во время предложения: итоги краха уходят сразу
	if r then
		r.PendingEnd = nil
		r.OfferMade = true -- R: итоги уходят сразу, без новой кнопки REVIVE
	end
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

-- play-menu (11.11): PLAY → сразу на точку старта карты и в заезд (без ходьбы). zone + line из PlayConfig.
-- Из лобби или с экрана итогов (AGAIN). Под затемнением: остановить прошлый заезд → PlayStart → сервер ставит на
-- точку (другая зона — перелёт со стримингом) → RunStart → Ride.Start. Отказ / нет ответа — обратно в Lobby + PlayFailed.
local function retryWhenReady(zone: number, line: string)
	if retryArmed then
		return
	end
	retryArmed = true
	task.spawn(function()
		local t0 = os.clock()
		while not dataReady() and os.clock() - t0 < DATA_RETRY_WAIT do
			task.wait(0.2)
		end
		while (playPending or Return.Busy()) and os.clock() - t0 < DATA_RETRY_WAIT + 10 do
			task.wait(0.1)
		end
		retryArmed = false
		if dataReady() and (phase == "Lobby" or phase == "Results") then
			print("[RunClient] profile ready — retrying PLAY once", zone, line)
			RunClient.PlayStart(zone, line, true)
		end
	end)
end

function RunClient.PlayStart(zone: number, line: string?, isRetry: boolean?): boolean
	local id = line or PlayConfig.Recommended(zone)
	local map = PlayConfig.Map(zone)
	if not id or not map or map.Soon or not PlayConfig.Line(zone, id) then
		RunClient.PlayFailed:Fire("BadId", zone)
		return false
	end
	if phase ~= "Lobby" and phase ~= "Results" then
		return false
	end
	if Return.Busy() or playPending then
		return false
	end
	if not dataReady() then -- профиль не готов: Store пуст, сервер ответит NotLoaded — ждём и стартуем сами
		RunClient.PlayFailed:Fire("NotLoaded", zone)
		if not isRetry then
			retryWhenReady(zone, id)
		end
		return false
	end
	if not Store.Unlocked(zone) then
		local z = EconomyConfig.Zones[zone]
		RunClient.ZoneLocked:Fire(zone, z and z.Price or 0)
		return false
	end
	if not Store.StartOpen(zone, id) then
		RunClient.StartLocked:Fire(zone, id) -- play_unlocks: старт не куплен
		return false
	end
	setLastStart(zone, id)
	lastZone = zone
	dropInRelease(false) -- v12: старт выбран из меню DropIn — вернуть скорость, без отступа
	local fromResults = phase == "Results"
	playPending, playStarted, playFailed = true, false, false
	playReq = { zone = zone, line = id, retry = isRetry == true }
	playPressAt = os.clock()
	RunClient.Returning:Fire(true)
	return Return.Play(function()
		Revive.Cancel()
		Crash.Stop()
		if Ride then
			Ride.Stop()
		end
		run = nil
		Pickups.Reset()
		setPhase("Starting")
	end, function()
		playFireAt = os.clock()
		Net.PlayStart.Fire({ zone = zone, line = id })
	end, function()
		return playStarted or playFailed -- стартовали или сервер отказал
	end, PlayConfig.ReplyTimeout, function()
		RunClient.Returning:Fire(false)
		if not playStarted then
			if not playFailed then
				RunClient.PlayFailed:Fire("Timeout", zone)
			end
			playPending = false
			if phase == "Starting" then
				setPhase("Lobby")
			end
			if fromResults then
				RunClient.Leave() -- AGAIN не вышел: тело осталось на склоне — наверх, как LOBBY
			end
		end
	end) == true
end

-- QUICK PLAY: последняя выбранная карта/линия (в начале сессии — рекомендуемая линия карты 1).
function RunClient.QuickPlay(): boolean
	return RunClient.PlayStart(lastStart.zone, lastStart.line)
end

function RunClient.LastStart(): (number, string)
	return lastStart.zone, lastStart.line
end

-- AGAIN на экране итогов: тот же старт (карта + линия), сразу в заезд.
function RunClient.Again()
	if playPending or Return.Busy() then
		return -- run_start_speed: старт уже идёт — второе нажатие не шлём (раньше уходило в RequestRun → Busy)
	end
	if not RunClient.PlayStart(lastStart.zone, lastStart.line) and dataReady() then -- без профиля: PlayStart сам повторит
		RunClient.RequestRun(lastZone)
	end
end

-- zone2-wire: пад LobbyStart / далёкий участок → перенос на вершину (ZoneTravel), потом onDone(ok).
local TRAVEL_FAR = 150 -- studs: DropIn дальше этого от персонажа → сначала перелёт
function RunClient.TravelToZone(zone: number, onDone: ((ok: boolean) -> ())?)
	if phase ~= "Lobby" or Return.Busy() then
		return
	end
	if not Store.Unlocked(zone) then
		local z = EconomyConfig.Zones[zone]
		RunClient.ZoneLocked:Fire(zone, z and z.Price or 0)
		return
	end
	lastZone = zone
	Return.Travel(zone, function()
		Net.ZoneTravel.Fire({ zone = zone })
	end, onDone)
end

local function dropInFar(zone: number): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local p = if root then DropIn.Nearest(zone, root.Position) else nil
	return not (root and p and (p.Position - root.Position).Magnitude < TRAVEL_FAR)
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
				if dropInFar(zone) and zone > 1 then
					RunClient.TravelToZone(zone, function(ok)
						if ok and phase == "Lobby" then
							stepInUntil = os.clock() + STEP_IN_WINDOW
							DropIn.StepIn(zone)
						end
					end)
				else
					stepInUntil = os.clock() + STEP_IN_WINDOW
					DropIn.StepIn(zone)
				end
			end
		end)
	elseif phase ~= "Starting" then
		RunClient.Restart()
	end
end

-- ── вылет с трассы ─────────────────────────────────────────────────────────────────────────────────────
-- ── v3 возрождение ─────────────────────────────────────────────────────────────────────────────────────
local function onReviveGo(v: any)
	local r = run
	if not r or r.Id ~= v.runId or r.Sent then
		return
	end
	Revive.Succeeded(r.Id)
	local info = r.CrashInfo or {}
	r.TimeBase += tonumber(info.time) or 0
	r.MaxSpeedBase = math.max(r.MaxSpeedBase, tonumber(info.maxSpeed) or 0)
	r.Crashed = false
	r.CrashInfo = nil
	r.PendingEnd = nil
	r.Revives = v.revives
	Crash.Stop()
	task.spawn(function()
		-- сервер уже поставил нового персонажа; ждём, пока он придёт к нам (≤ RespawnWait)
		local t0 = os.clock()
		local root: BasePart? = nil
		while os.clock() - t0 < RunConfig.RespawnWait do
			local char = player.Character
			root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if char and root and char:GetAttribute("Ragdolled") ~= true and char:FindFirstChild("Board") then
				break
			end
			root = nil
			task.wait(0.05)
		end
		if run ~= r or not root or not Ride then
			warn("[RunClient] revive: no character — back to the top")
			if run == r then
				RunClient.Leave()
			end
			return
		end
		local vel = Vector3.new(v.velocity.X, v.velocity.Y, v.velocity.Z)
		Ride.Start(v.cframe, r.Zone, r.BoardId, r.Track, vel)
		OffTrack.Reset()
		setPhase("Riding")
		local lost = r.LostCombo
		r.LostCombo = nil
		if EconomyConfig.Revive.RestoreLostCombo and lost and lost.points > 0 and math.abs(lost.at - r.CrashAt) < 1.5 then
			local mult = math.clamp(math.floor(lost.multiplier), 1, EconomyConfig.Combo.MaxMultiplier)
			onBanked({ points = lost.points, multiplier = mult, cash = EconomyConfig.ComboCash(lost.points, mult) })
		end
		RunClient.Revived:Fire(r.Revives)
	end)
end

-- ui: кнопка REVIVE на экране краха (после ReviveOffered). false = окно закрыто / уже покупаем.
function RunClient.Revive(): boolean
	return Revive.Request()
end

-- ui: «нет, спасибо» / тап мимо — итоги сразу.
function RunClient.DeclineRevive()
	Revive.Decline()
end

local offAcc = 0
-- v12 (лид 12.11): в лобби (не заезд) персонаж оказался ниже края склона за зоной DropIn (упал / обошёл) → к LobbyReturn.
local BELOW_EDGE = 14 -- studs ниже низа зоны DropIn
local BELOW_RADIUS = 260 -- studs по горизонтали от зоны: дальше — не наш склон (другие карты)
local belowAcc = 0
local function belowEdgeStep(dt: number)
	belowAcc += dt
	if belowAcc < 0.5 then
		return
	end
	belowAcc = 0
	if phase ~= "Lobby" or Return.Busy() or playPending then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and root and hum) or hum.Health <= 0 or char:GetAttribute("Ragdolled") == true then
		return
	end
	local pos = root.Position
	for _, p in DropIn.Parts() do
		if p.Parent then
			local off = pos - p.Position
			local flatOff = Vector3.new(off.X, 0, off.Z)
			local dir = DropIn.Direction(p)
			-- вниз по склону от зоны, близко по горизонтали и заметно ниже её низа
			if flatOff.Magnitude < BELOW_RADIUS and flatOff:Dot(dir) > 0 and pos.Y < p.Position.Y - p.Size.Y / 2 - BELOW_EDGE then
				local cf = Return.Target()
				if cf then
					dropInRelease(false)
					root.AssemblyLinearVelocity = Vector3.zero
					char:PivotTo(cf)
					print("[RunClient] below the slope edge outside a run → LobbyReturn")
				end
				return
			end
		end
	end
end

-- streaming-fix 19.11: в заезде просим сервер стримить карту впереди (по ломаной трассы), см. StreamAhead.
local function streamAheadStep(dt: number)
	local r = run
	if phase ~= "Riding" or not r then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		StreamAhead.Step(dt, root.Position, r.Track)
	end
end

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
	local why = OffTrack.Step(r.Track, root.Position, RunConfig.OffTrackCheckInterval)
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
		UberRelay.OnRideEvent(kind, value)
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
			local r = run
			if r then
				if type(info) == "table" then -- v3: сгоревшее при крахе комбо вернётся банком при возрождении
					r.LostCombo = { points = tonumber(info.points) or 0, multiplier = tonumber(info.multiplier) or 1, at = os.clock() }
				end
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
			if offerRevive(r) then
				r.PendingEnd = { false, false, st, bones, stunts } -- v3: ждём решения по возрождению
			else
				sendEnd(r, false, false, st, bones, stunts)
			end
		end
	end)
	Net.RunStart.On(onRunStart)
	Net.ReviveGo.On(onReviveGo)
	Revive.Start()
	ChatTag.Start()
	UberRelay.Start()
	Net.RunResult.On(onResult)
	Net.ShopReply.On(function(v)
		if v.action == "Play" and not v.ok and playPending then -- play-menu: сервер отказал
			playPending, playFailed = false, true
			RunClient.PlayFailed:Fire(v.error, tonumber(v.id))
			local req = playReq
			if v.error == "NotLoaded" and req and not req.retry then -- loading-dataready: повтор после DataReady
				retryWhenReady(req.zone, req.line)
			end
			if v.error == "Locked" then
				RunClient.ZoneLocked:Fire(tonumber(v.id) or 0, 0)
			end
		end
		if v.action == "Run" and not v.ok and phase == "Starting" then
			setPhase("Lobby")
			if v.error == "Locked" then
				RunClient.ZoneLocked:Fire(tonumber(v.id) or 0, v.amount or 0)
			end
		end
	end)
	Gates.Start(function(zone: number)
		if zone > 1 then -- участок 1 — это само лобби C (DropIn рядом), перелёт не нужен
			RunClient.TravelToZone(zone)
		end
	end, Store.Unlocked)
	DropIn.Start(onDropIn, function()
		return phase == "Lobby" and not Return.Busy()
	end)
	Others.Start()
	RunService.Heartbeat:Connect(offTrackStep)
	RunService.Heartbeat:Connect(streamAheadStep)
	RunService.Heartbeat:Connect(belowEdgeStep)
	if RunService:IsStudio() then -- play-menu: Studio-проверка без кликов — атрибут игрока DevPlayStart = "zone:line"
		player:GetAttributeChangedSignal("DevPlayStart"):Connect(function()
			local v = player:GetAttribute("DevPlayStart")
			local z, l = string.match(tostring(v or ""), "^(%d+):(%w+)$")
			if z then
				print("[RunClient] dev PlayStart", z, l, RunClient.PlayStart(tonumber(z) :: number, l))
			end
		end)
	end
	player.CharacterAdded:Connect(function()
		frozen = nil -- v12: новый персонаж — заморозка DropIn-меню к нему не относится
		-- смерть/сброс во время езды: заезд пропал (сервер отменит сам), возвращаемся в лобби
		if playPending then
			return -- play-menu: AGAIN после краха — новый персонаж ждём под затемнением
		end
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
-- play_unlocks: открыть старт карты за Cash (сервер проверяет порядок / уровень / баланс; ответ ShopReply UnlockStart).
function RunClient.UnlockStart(zone: number, line: string)
	Net.UnlockStart.Fire({ zone = zone, line = line })
end
function RunClient.ClaimDaily()
	Net.ClaimDaily.Fire()
end
-- group-reward (11.11): забрать доску за группу (сервер проверяет членство; ответ ShopReply{action = Group} + DataChanged).
function RunClient.ClaimGroupReward()
	Net.ClaimGroupReward.Fire()
end
function RunClient.Leaderboard(zone: number): { Store.Entry }
	return Store.Leaderboards[zone] or {}
end
RunClient.LeaderboardChanged = Store.LeaderboardChanged
-- ── v3 кастомизация / Robux (ответы: Store.ShopReply, RunClient.CaseOpened, Store.DataChanged) ──
RunClient.BuyItem = Shop.BuyItem -- (id) за Cash (Source "Shop") или Robux (Source "Robux")
RunClient.EquipItem = Shop.EquipItem -- (id) райдер/эффект; слот из CosmeticConfig
RunClient.UnequipSlot = Shop.UnequipSlot -- (slot)
RunClient.SetBoardCustom = Shop.SetBoardCustom -- (boardId, "Graphic"|"EdgeColor"|"Bindings"|"Sticker", id|"")
RunClient.OpenCase = Shop.OpenCase -- (caseId, 1|3|10) за Cash
RunClient.BuyCaseRobux = Shop.BuyCaseRobux -- (caseId, 1|3|10)
RunClient.BuyPass = Shop.BuyPass -- ("CashX2"|"VIP"|"XpX2"; "ExclusiveBoard" → доска Comet за Robux)
RunClient.BuyCashPack = Shop.BuyCashPack -- (1..4)
RunClient.BuyProduct = Shop.BuyProduct -- v5: (key ProductConfig) любой Robux-товар
RunClient.BuyWeekly = Shop.BuyWeekly -- v5: (id) витрина недели — Cash или Robux по WeeklyConfig
RunClient.Weekly = Shop.Weekly -- v5: () → { week, items, endsAt }
RunClient.WeeklySecondsLeft = Shop.WeeklySecondsLeft -- v5: () → с до смены витрины
RunClient.OfferSecondsLeft = Shop.OfferSecondsLeft -- offers_onboarding: () → с до конца Limited Offer, 0 = нет
RunClient.BuyOffer = Shop.BuyOffer -- offers_onboarding: купить Limited Offer (Offer.<Board>)
function RunClient.Podium(kind: string): { Store.PodiumEntry }
	return Store.Podiums[kind] or {}
end

-- Studio-отладка (сервер игнорирует вне Studio): "Cash.Add", "Zones.All", "Robux.X2", "Xp.Add", "Items.All", ...
function RunClient.Dev(key: string)
	if RunService:IsStudio() then
		Net.DevAction.Fire({ key = key })
	end
end

return RunClient
